class_name ServerCore
extends RefCounted
## Sunucunun ağdan bağımsız mantığı (çok oyunculu tasarım §7): giriş/kayıt, komutlar, dünyanın ilerletilmesi,
## kimin görüntüsünün gönderileceği. Ağ katmanı (ServerMain) gelen metni `handle_message`'a verir, `tick`'i düzenli
## çağırır ve dönen giden mesajları ilgili bağlantılara yollar. Giden her eleman: {"conn": int, "msg": Dictionary}
## veya bağlantıyı kapatmak için {"conn": int, "close": true}.
##
## Protokol (JSON metin):
##   istemci → {"t": "hello", "protocol", "data", "save_version", "name", "password", "invite", "civ" ve "team" (ilk
##   girişte; civ: medeniyet, bilinmeyen/boş ise varsayılan; team: takımlı modda takımın sırası, 0'dan)}
##             {"t": "info"}  (giriş gerekmez: katılma ekranı için dünyanın takım modu ve takımları)
##             {"t": "cmd", "id": int, "cmd": String, "args": {...}}
##   sunucu  → {"t": "welcome", "player_id", "server_time", "name"}
##             {"t": "view", "state": {...}, "server_time"}   (ViewBuilder; her komuttan, oyuncuyu ilgilendiren
##             olaydan sonra ve en geç VIEW_INTERVAL_SEC'de bir)
##             {"t": "result", "id", "result": {...}}          (Commands sonucu)
##             {"t": "error", "code": String}                 (giriş/protokol hatası; ardından bağlantı kapanır)
##             {"t": "info", "team_mode", "mode_name", "teams": [{index, name, tag, size, members}], "players",
##              "max_players", "world": bool}

const PROTOCOL := 1
const VIEW_INTERVAL_SEC := 5.0
const FAIL_PROTOCOL := "protocol"
const FAIL_DATA := "data_mismatch"
const FAIL_NOT_LOGGED_IN := "not_logged_in"
const FAIL_BAD_MESSAGE := "bad_message"
## Doğma yeri kalmadı (en fazla oyuncu = world.json › multiplayer.spawn_order uzunluğu).
const FAIL_WORLD_FULL := "world_full"
## Takımlı modda seçilen takım yok veya dolu.
const FAIL_TEAM := "team_full"

var db: GameDb
var accounts: ServerAccounts
## Dünya (ilk oyuncu katılana kadar null).
var world: GameStateData = null
## Yeni dünyanın hızı ve harita boyutu (ServerSettings).
var speed: int = 2
var map_size: int = 0
var team_mode: String = TeamsDef.FFA
## Dünya kurulurken eklenecek yapay zekâ oyuncu sayısı (Bots; deneme için).
var bots: int = 0
## Bağlantı → oyuncu kimliği (giriş yapmış olanlar).
var sessions: Dictionary = {}
## Görüntüsü gönderilecek oyuncular.
var _dirty: Dictionary = {}
var _next_view_at := 0.0
## Hesaplar veya dünya değişti (kaydedilmeli).
var accounts_changed := false


func _init(p_db: GameDb, p_accounts: ServerAccounts, p_world: GameStateData, p_speed: int,
		p_map_size: int = 0, p_team_mode: String = TeamsDef.FFA, p_bots: int = 0) -> void:
	db = p_db
	accounts = p_accounts
	world = p_world
	speed = p_speed
	map_size = p_map_size
	team_mode = p_team_mode if db.teams.has_mode(p_team_mode) else TeamsDef.FFA
	bots = maxi(0, p_bots)


## Gelen bir mesajı işler. `now`: sunucu saati.
func handle_message(conn: int, text: String, now: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		out.append(_msg(conn, {"t": "error", "code": FAIL_BAD_MESSAGE}))
		return out
	var msg: Dictionary = json.data
	match str(msg.get("t", "")):
		"hello":
			_hello(conn, msg, now, out)
		"cmd":
			_command(conn, msg, now, out)
		"info":
			out.append(_msg(conn, info()))
		_:
			out.append(_msg(conn, {"t": "error", "code": FAIL_BAD_MESSAGE}))
	return out


## Bağlantı kapandı.
func on_disconnect(conn: int) -> void:
	sessions.erase(conn)


## Dünyayı `now`a ilerletir; olaydan etkilenen ve süresi gelen oyunculara görüntü gönderir.
func tick(now: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if world == null:
		return out
	_advance(now)
	if now >= _next_view_at:
		_next_view_at = now + VIEW_INTERVAL_SEC
		for conn: int in sessions:
			_dirty[sessions[conn]] = true
	_flush_views(now, out)
	return out


func _hello(conn: int, msg: Dictionary, now: float, out: Array[Dictionary]) -> void:
	if int(msg.get("protocol", 0)) != PROTOCOL or int(msg.get("save_version", 0)) != SaveCodec.CURRENT_VERSION:
		_reject(conn, FAIL_PROTOCOL, out)
		return
	if not db.fingerprint.is_empty() and str(msg.get("data", "")) != db.fingerprint:
		_reject(conn, FAIL_DATA, out)
		return
	var name := str(msg.get("name", ""))
	var password := str(msg.get("password", ""))
	var invite := str(msg.get("invite", "")).strip_edges()
	var player_id := 0
	if not invite.is_empty():
		var check := accounts.can_register(invite, name, password)
		if check != ServerAccounts.RESULT_OK:
			_reject(conn, check, out)
			return
		var team := int(msg["team"]) if (msg.get("team") is float or msg.get("team") is int) else -1
		if _has_teams():
			if team < 0:
				team = _first_open_team()
			if not _team_open(team):
				_reject(conn, FAIL_TEAM, out)
				return
		else:
			team = 0
		if world != null and World.spawn_tile(db, world, team) == World.NO_TILE:
			_reject(conn, FAIL_WORLD_FULL, out)
			return
		var player := _new_player(now, str(msg.get("civ", "")), team)
		player.name = ServerAccounts.clean_name(name)
		accounts.register(invite, name, password, player.id)
		accounts_changed = true
		player_id = player.id
	else:
		player_id = accounts.login(name, password)
		if player_id == 0 or world == null or world.player_by_id(player_id) == null:
			_reject(conn, ServerAccounts.FAIL_BAD_LOGIN, out)
			return
	# Aynı oyuncunun eski bağlantısı kapatılır (tek oturum).
	for other: int in sessions.keys():
		if sessions[other] == player_id and other != conn:
			sessions.erase(other)
			out.append({"conn": other, "close": true})
	sessions[conn] = player_id
	_advance(now)
	out.append(_msg(conn, {"t": "welcome", "player_id": player_id, "server_time": now,
			"name": world.player_by_id(player_id).name}))
	# Yeni oyuncu katıldıysa herkes yeni köyü görsün; aksi halde yalnızca giren oyuncu.
	if not invite.is_empty():
		for p in world.players:
			_dirty[p.id] = true
	_dirty[player_id] = true
	_flush_views(now, out)


func _command(conn: int, msg: Dictionary, now: float, out: Array[Dictionary]) -> void:
	if not sessions.has(conn):
		_reject(conn, FAIL_NOT_LOGGED_IN, out)
		return
	var player_id: int = sessions[conn]
	var args: Dictionary = msg.get("args") if msg.get("args") is Dictionary else {}
	_advance(now)
	var result := Commands.execute(db, world, player_id, str(msg.get("cmd", "")), args, now, false)
	out.append(_msg(conn, {"t": "result", "id": msg.get("id", 0), "result": json_safe(result)}))
	_dirty[player_id] = true
	if str(msg.get("cmd", "")) in Commands.AFFECTS_OTHERS and result.get("ok", false):
		for p in world.players:
			_dirty[p.id] = true   # saldırıyı savunan, desteği ilgili oyuncular hemen görsün
	_flush_views(now, out)


## İlk oyuncu çok oyunculu dünyayı kurar (büyük harita, başkenti ilk doğma yerinde); sonrakiler sıradaki boş
## doğma yerine (World.spawn_tile; dünya doluysa çağrılmaz). Adım 3'te kurulmuş eski (tek oyunculu kipteki)
## dünyalarda da aynı kural: doğma yeri o haritada aranır.
func _new_player(now: float, civ: String = "", team: int = 0) -> PlayerState:
	if world == null:
		world = GameStateData.create_new(db, now, randi(), GameStateData.MODE_MULTIPLAYER, speed, map_size, civ,
				team_mode, team)
		Bots.add_bots(db, world, bots, now)
		_next_view_at = now
		return world.players[0]
	var tile := World.spawn_tile(db, world, team)
	var player := GameStateData.add_player(db, world, tile.x, tile.y, now, civ)
	if Alliances.has_teams(db, world):
		Alliances.join(db, world, player.id, team)
	return player


## Katılma ekranı için dünyanın takım modu ve takımları (dünya kurulmadıysa sunucunun ayarından).
func info() -> Dictionary:
	var mode_id := world.team_mode if world != null else team_mode
	var teams: Array[Dictionary] = Alliances.choices(db, world) if world != null \
			else Alliances.choices_for_mode(db, mode_id)
	var size := world.map_size if world != null else map_size
	var max_players := db.teams.player_count(mode_id)
	if max_players <= 0:
		var rules := db.world.size_def(size)
		max_players = rules.spawn_order.size() if rules != null else 0
	return {"t": "info", "team_mode": mode_id, "mode_name": db.teams.mode(mode_id)["name"], "teams": teams,
			"players": world.players.size() if world != null else 0, "max_players": max_players,
			"world": world != null}


func _has_teams() -> bool:
	return Alliances.has_teams(db, world) if world != null else int(db.teams.mode(team_mode)["teams"]) > 0


func _team_open(index: int) -> bool:
	if world == null:
		return index >= 0 and index < int(db.teams.mode(team_mode)["teams"])
	return Alliances.check_join_index(db, world, index) == Alliances.RESULT_OK


func _first_open_team() -> int:
	return Alliances.first_open_index(db, world) if world != null else 0


func _advance(now: float) -> void:
	for event in Simulation.advance(db, world, now):
		if event.get("type", "") == Simulation.EVENT_BOT:
			for p in world.players:
				_dirty[p.id] = true   # yapay zekânın yağması/desteği hedef oyuncuyu ilgilendirir
		elif event.has("player"):
			_dirty[int(event["player"])] = true
			# Müttefikler de etkilenebilir (ev sahibine varan destek, destek sahibine savunma raporu).
			var alliance := Alliances.of(world, int(event["player"]))
			if alliance != null:
				for member_id in alliance.members:
					_dirty[member_id] = true
		else:
			for p in world.players:
				_dirty[p.id] = true


func _flush_views(now: float, out: Array[Dictionary]) -> void:
	for conn: int in sessions:
		var player_id: int = sessions[conn]
		if _dirty.has(player_id):
			out.append(_msg(conn, {"t": "view", "state": ViewBuilder.build(world, player_id), "server_time": now}))
	_dirty.clear()


func _reject(conn: int, code: String, out: Array[Dictionary]) -> void:
	out.append(_msg(conn, {"t": "error", "code": code}))
	out.append({"conn": conn, "close": true})


static func _msg(conn: int, msg: Dictionary) -> Dictionary:
	return {"conn": conn, "msg": msg}


## Komut sonucunu JSON'a uygun hale getirir (nesneler to_dict ile, diğerleri metin).
static func json_safe(value: Variant) -> Variant:
	if value is Dictionary:
		var d := {}
		for k: Variant in value:
			d[str(k)] = json_safe(value[k])
		return d
	if value is Array:
		var a := []
		for item: Variant in value:
			a.append(json_safe(item))
		return a
	if value is Object:
		return (value as Object).call("to_dict") if (value as Object).has_method("to_dict") else str(value)
	return value
