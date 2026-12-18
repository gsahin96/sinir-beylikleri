class_name ServerCore
extends RefCounted
## Sunucunun ağdan bağımsız mantığı (çok oyunculu tasarım §7): giriş/kayıt, komutlar, dünyanın ilerletilmesi,
## kimin görüntüsünün gönderileceği. Ağ katmanı (ServerMain) gelen metni `handle_message`'a verir, `tick`'i düzenli
## çağırır ve dönen giden mesajları ilgili bağlantılara yollar. Giden her eleman: {"conn": int, "msg": Dictionary}
## veya bağlantıyı kapatmak için {"conn": int, "close": true}.
##
## Protokol (JSON metin):
##   istemci → {"t": "hello", "protocol", "data", "save_version", "name", "password", "civ" ve "team" (ilk
##   girişte; civ: medeniyet, bilinmeyen/boş ise varsayılan; team: takımlı modda takımın sırası, 0'dan)}
##             Davet kodu yok (2026-12-13): bu adla hesap yoksa ilk giriş hesabı açar, varsa şifre denetlenir.
##             {"t": "info"}  (giriş gerekmez: katılma ekranı için dünyanın takım modu ve takımları)
##             {"t": "check", "protocol", "data", "save_version", "name", "password"}  (giriş gerekmez: katılma
##             formu bağlanmadan önce sorar; cevap {"t": "check", "result", "lobby"}, bkz. `check`)
##             {"t": "lobby_cmd", "cmd", "args"}  (lobide; ServerLobby.apply, kurucu "start" ile oyunu başlatır)
##             {"t": "cmd", "id": int, "cmd": String, "args": {...}}  ("pause" / "resume": oyunu durdurur, devam
##             ettirir; yalnızca kurucu, bkz. Pause)
##   sunucu  → {"t": "welcome", "player_id", "server_time", "name"}
##             {"t": "view", "state": {...}, "server_time"}   (ViewBuilder; her komuttan, oyuncuyu ilgilendiren
##             olaydan sonra ve en geç VIEW_INTERVAL_SEC'de bir)
##             {"t": "result", "id", "result": {...}}          (Commands sonucu)
##             {"t": "error", "code": String}                 (giriş/protokol hatası; ardından bağlantı kapanır)
##             {"t": "info", "team_mode", "mode_name", "teams": [{index, name, tag, size, members}], "players",
##              "max_players", "world": bool, "lobby": bool}
##             {"t": "lobby", ...}  (ServerLobby.view; lobideki herkese her değişiklikte)  {"t": "lobby_error", "code"}
## Lobi (`enable_lobby`, "Oyun kur" ile açılan sunucu): dünya yokken giriş yapan lobiye girer (hesap açılır, oyuncusu
## yok); kurucu başlatınca dünya kurulur, lobidekilere welcome + görüntü gider. Lobisiz sunucuda eskisi gibi ilk kayıt
## dünyayı kurar. Oyuncusu olmayan hesap dünya kurulduktan sonra girerse boş yere yeni oyuncu olarak katılır.
## Saat: ağ katmanı gerçek saati verir; dünyanın saati gerçek saat + `world.clock_offset`, durdurulmuşsa durduğu an
## (`game_now`, Pause). Görüntülerin ve welcome'ın "server_time"ı dünyanın saatidir.

const PROTOCOL := 1
const VIEW_INTERVAL_SEC := 5.0
const FAIL_PROTOCOL := "protocol"
const FAIL_DATA := "data_mismatch"
const FAIL_NOT_LOGGED_IN := "not_logged_in"
const FAIL_BAD_MESSAGE := "bad_message"
const CMD_PAUSE := "pause"
const CMD_RESUME := "resume"
## Doğma yeri kalmadı (en fazla oyuncu = world.json › multiplayer.spawn_order uzunluğu).
const FAIL_WORLD_FULL := "world_full"
## Takımlı modda seçilen takım yok veya dolu.
const FAIL_TEAM := "team_full"
## `check` sonuçları (ServerAccounts'unkilerle birlikte: bad_name, bad_password, wrong_password).
const CHECK_OK := "ok"
const CHECK_NEW := "new"
## Şifre tahminine sınır (denetim 2026-12-18; en kısa şifre 4 karakter): bir ada LOGIN_TRIES yanlış şifreden sonra
## LOGIN_LOCK_SEC gerçek saniye boyunca şifre denetlenmez, bu kod döner.
const FAIL_TOO_MANY_TRIES := "too_many_tries"
const LOGIN_TRIES := 5
const LOGIN_LOCK_SEC := 60.0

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
## Oyun öncesi lobi (dünya kurulana kadar; null = lobi yok) ve lobideki bağlantılar → hesap anahtarı.
var lobby: ServerLobby = null
var lobby_sessions: Dictionary = {}
## Görüntüsü gönderilecek oyuncular.
var _dirty: Dictionary = {}
var _next_view_at := 0.0
## Hesaplar veya dünya değişti (kaydedilmeli).
var accounts_changed := false
## Oyun durduruldu / devam etti (ağ katmanı dünyayı hemen kaydeder).
var pause_changed := false
## Hesap anahtarı → {"count": art arda yanlış şifre, "until": kilidin bittiği gerçek an} (yalnızca var olan hesaplar).
var _failed_logins: Dictionary = {}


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
	var real := now
	now = game_now(real)
	var out: Array[Dictionary] = []
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		out.append(_msg(conn, {"t": "error", "code": FAIL_BAD_MESSAGE}))
		return out
	var msg: Dictionary = json.data
	match str(msg.get("t", "")):
		"hello":
			_hello(conn, msg, now, real, out)
		"cmd":
			if str(msg.get("cmd", "")) in [CMD_PAUSE, CMD_RESUME]:
				_pause_command(conn, msg, real, out)
			else:
				_command(conn, msg, now, out)
		"info":
			out.append(_msg(conn, info()))
		"check":
			out.append(_msg(conn, {"t": "check", "result": check(msg, real), "lobby": lobby != null and world == null}))
		"lobby_cmd":
			_lobby_command(conn, msg, now, out)
		_:
			out.append(_msg(conn, {"t": "error", "code": FAIL_BAD_MESSAGE}))
	return out


## Bağlantı kapandı. Lobideyse lobidekilere yeni durum gider.
func on_disconnect(conn: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	sessions.erase(conn)
	if lobby_sessions.has(conn):
		var key: String = lobby_sessions[conn]
		lobby_sessions.erase(conn)
		if lobby != null and not lobby_sessions.values().has(key):
			lobby.leave(key)
			_broadcast_lobby(out)
	return out


## Sunucuyu lobiyle başlatır (dünya henüz yoksa): hız, harita ve mod sunucunun ayarından.
func enable_lobby() -> void:
	if world != null:
		return
	lobby = ServerLobby.new()
	lobby.speed = speed
	lobby.map_size = map_size if map_size > 0 else db.world.default_multiplayer_size
	lobby.mode = ServerLobby.MODE_FFA if int(db.teams.mode(team_mode)["teams"]) <= 0 else ServerLobby.MODE_TEAMS
	if lobby.mode == ServerLobby.MODE_TEAMS:
		lobby.team_mode = team_mode


## Lobiye giriş (dünya yok): hesap yoksa açar, varsa şifreyi denetler; lobiye ekler, herkese yeni durum.
func _lobby_hello(conn: int, msg: Dictionary, real: float, out: Array[Dictionary]) -> void:
	var name := str(msg.get("name", ""))
	var password := str(msg.get("password", ""))
	if not accounts.has_user(name):
		var reg := accounts.register(name, password, 0)
		if reg != ServerAccounts.RESULT_OK:
			_reject(conn, reg, out)
			return
		accounts_changed = true
	else:
		var verified := _verify(name, password, real)
		if verified != ServerAccounts.RESULT_OK:
			_reject(conn, verified, out)
			return
	var key := ServerAccounts.key_of(name)
	var joined := lobby.join(db, key, accounts.display_name(name), str(msg.get("civ", "")))
	if joined != ServerLobby.RESULT_OK:
		_reject(conn, joined, out)
		return
	for other: int in lobby_sessions.keys():
		if lobby_sessions[other] == key and other != conn:
			lobby_sessions.erase(other)
			out.append({"conn": other, "close": true})
	lobby_sessions[conn] = key
	_broadcast_lobby(out)


func _lobby_command(conn: int, msg: Dictionary, now: float, out: Array[Dictionary]) -> void:
	if lobby == null or not lobby_sessions.has(conn):
		out.append(_msg(conn, {"t": "lobby_error", "code": FAIL_NOT_LOGGED_IN}))
		return
	var key: String = lobby_sessions[conn]
	var cmd := str(msg.get("cmd", ""))
	var args: Dictionary = msg.get("args") if msg.get("args") is Dictionary else {}
	if cmd == "start":
		if key != lobby.host:
			out.append(_msg(conn, {"t": "lobby_error", "code": ServerLobby.FAIL_NOT_HOST}))
			return
		_start_lobby(now, out)
		return
	var result := lobby.apply(db, key, cmd, args)
	if result != ServerLobby.RESULT_OK:
		out.append(_msg(conn, {"t": "lobby_error", "code": result}))
		return
	_broadcast_lobby(out)


## Kurucu başlattı: dünya kurulur, hesaplar oyuncularına bağlanır, lobidekilere welcome ve görüntü gider.
func _start_lobby(now: float, out: Array[Dictionary]) -> void:
	var started := lobby.start(db, now, randi())
	if started.has("code"):
		for conn: int in lobby_sessions:
			out.append(_msg(conn, {"t": "lobby_error", "code": started["code"]}))
		return
	world = started["world"]
	var ids: Dictionary = started["ids"]
	world.host_player = int(ids.get(lobby.host, 0))   # oyunu durdurabilen kurucu
	for key: String in ids:
		accounts.set_player_id(key, int(ids[key]))
	accounts_changed = true
	lobby = null
	_next_view_at = now
	for conn: int in lobby_sessions:
		var key: String = lobby_sessions[conn]
		if not ids.has(key):
			continue
		var player_id: int = ids[key]
		sessions[conn] = player_id
		out.append(_msg(conn, {"t": "welcome", "player_id": player_id, "server_time": now,
				"name": world.player_by_id(player_id).name}))
	lobby_sessions.clear()
	for p in world.players:
		_dirty[p.id] = true
	_flush_views(now, out)


func _broadcast_lobby(out: Array[Dictionary]) -> void:
	if lobby == null:
		return
	for conn: int in lobby_sessions:
		out.append(_msg(conn, lobby.view(db, str(lobby_sessions[conn]))))


## Dünyayı `now`a ilerletir; olaydan etkilenen ve süresi gelen oyunculara görüntü gönderir.
func tick(now: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if world == null:
		return out
	now = game_now(now)
	_advance(now)
	if now >= _next_view_at:
		_next_view_at = now + VIEW_INTERVAL_SEC
		for conn: int in sessions:
			_dirty[sessions[conn]] = true
	_flush_views(now, out)
	return out


func _hello(conn: int, msg: Dictionary, now: float, real: float, out: Array[Dictionary]) -> void:
	if int(msg.get("protocol", 0)) != PROTOCOL or int(msg.get("save_version", 0)) != SaveCodec.CURRENT_VERSION:
		_reject(conn, FAIL_PROTOCOL, out)
		return
	if not db.fingerprint.is_empty() and str(msg.get("data", "")) != db.fingerprint:
		_reject(conn, FAIL_DATA, out)
		return
	if lobby != null and world == null:
		_lobby_hello(conn, msg, real, out)
		return
	var name := str(msg.get("name", ""))
	var password := str(msg.get("password", ""))
	var player_id := 0
	var joined_new := false   # yeni oyuncu katıldı: herkes yeni köyü görsün
	var known := accounts.has_user(name)
	if known:
		var verified := _verify(name, password, real)
		if verified != ServerAccounts.RESULT_OK:
			_reject(conn, verified, out)
			return
	if known and world != null and accounts.login(name, password) == 0:
		# Lobide hesap açmış ama başlangıçta yoktu: boş yere yeni oyuncu.
		var late_team := _first_open_team() if _has_teams() else 0
		if (_has_teams() and not _team_open(late_team)) or World.spawn_tile(db, world, late_team) == World.NO_TILE:
			_reject(conn, FAIL_WORLD_FULL, out)
			return
		var late_player := _new_player(now, str(msg.get("civ", "")), late_team)
		late_player.name = accounts.display_name(name)
		accounts.set_player_id(ServerAccounts.key_of(name), late_player.id)
		accounts_changed = true
		player_id = late_player.id
		joined_new = true
	elif not known:
		var allowed := accounts.can_register(name, password)
		if allowed != ServerAccounts.RESULT_OK:
			_reject(conn, allowed, out)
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
		accounts.register(name, password, player.id)
		accounts_changed = true
		player_id = player.id
		joined_new = true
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
	if joined_new:
		for p in world.players:
			_dirty[p.id] = true
	_dirty[player_id] = true
	_flush_views(now, out)


## Katılma formunun bağlanmadan önceki sorusu (Görkem'in isteği, 2026-12-13: "ad ve şifre doğruysa Bağlan çıksın,
## değilse ad mı şifre mi yanlış söylesin"). Sonuç: protocol / data_mismatch (sürüm uyuşmuyor), bad_name (ad
## kurallara uymuyor), ok (hesap var, şifre doğru), wrong_password, new (bu adla hesap yok, yeni oyuncu olarak
## katılabilir), bad_password (yeni hesapta şifre kısa), world_full (hesap yok ya da oyuncusu yok, dünyada da yer yok),
## too_many_tries (bu ada art arda çok yanlış şifre). `real`: gerçek saat.
func check(msg: Dictionary, real: float) -> String:
	if int(msg.get("protocol", 0)) != PROTOCOL or int(msg.get("save_version", 0)) != SaveCodec.CURRENT_VERSION:
		return FAIL_PROTOCOL
	if not db.fingerprint.is_empty() and str(msg.get("data", "")) != db.fingerprint:
		return FAIL_DATA
	var name := str(msg.get("name", ""))
	var password := str(msg.get("password", ""))
	if accounts.has_user(name):
		var verified := _verify(name, password, real)
		if verified != ServerAccounts.RESULT_OK:
			return verified
		var has_player := world == null or accounts.login(name, password) != 0
		return CHECK_OK if has_player or _has_room() else FAIL_WORLD_FULL
	if ServerAccounts.clean_name(name).is_empty():
		return ServerAccounts.FAIL_BAD_NAME
	if password.length() < ServerAccounts.PASSWORD_MIN:
		return ServerAccounts.FAIL_BAD_PASSWORD
	return CHECK_NEW if world == null or _has_room() else FAIL_WORLD_FULL


## Var olan hesabın şifresini denetler, yanlışları sayar (LOGIN_TRIES'ta kilit). Dönen: RESULT_OK, wrong_password
## veya too_many_tries. `real`: gerçek saat (durdurulmuş oyunda dünyanın saati ilerlemez).
func _verify(name: String, password: String, real: float) -> String:
	var key := ServerAccounts.key_of(name)
	var entry: Dictionary = _failed_logins.get(key, {})
	if float(entry.get("until", 0.0)) > real:
		return FAIL_TOO_MANY_TRIES
	if accounts.verify(name, password):
		_failed_logins.erase(key)
		return ServerAccounts.RESULT_OK
	var count := int(entry.get("count", 0)) + 1
	_failed_logins[key] = {"count": 0, "until": real + LOGIN_LOCK_SEC} if count >= LOGIN_TRIES \
			else {"count": count, "until": 0.0}
	return ServerAccounts.FAIL_WRONG_PASSWORD


## Kurulu dünyada yeni oyuncuya yer var mı (takımlı modda boş takım ve doğma yeri).
func _has_room() -> bool:
	if world == null:
		return true
	var team := _first_open_team() if _has_teams() else 0
	return not (_has_teams() and not _team_open(team)) and World.spawn_tile(db, world, team) != World.NO_TILE


## Sunucu kapalıyken geçen süreyi işler (açılışta, bağlantı kabul edilmeden önce; Görkem'in sunucusu 2026-12-13'te
## ×200 hızda 11,8 saatlik boşluğu ~35 sn'de yetiştirirken bağlanan oyuncu 25 sn bekleyip "Sunucu cevap vermiyor"
## alıyordu). İşlenen oyun saatini döndürür (0 = dünya yok ya da durdurulmuş).
func catch_up(real: float) -> float:
	if world == null or Pause.is_paused(world):
		return 0.0
	var target := game_now(real)
	var gap := maxf(0.0, target - world.last)
	_advance(target)
	_dirty.clear()   # henüz kimse bağlı değil
	return gap


## Dünyanın saati: gerçek saat + dünyanın saat kayması; durdurulmuşsa durduğu an (dünya yoksa gerçek saat).
func game_now(real: float) -> float:
	return real if world == null else Pause.game_time(world, real, world.clock_offset)


## Oyunu durdurur / devam ettirir (yalnızca kurucu). Herkese yeni görüntü gider (durdurulmuş saat ve server_time).
func _pause_command(conn: int, msg: Dictionary, real: float, out: Array[Dictionary]) -> void:
	if not sessions.has(conn) or world == null:
		_reject(conn, FAIL_NOT_LOGGED_IN, out)
		return
	var player_id: int = sessions[conn]
	var result := {"ok": false, "code": Pause.FAIL_NOT_HOST}
	if Pause.can_control(world, player_id):
		if str(msg.get("cmd", "")) == CMD_PAUSE:
			_advance(game_now(real))
			var code := Pause.pause(world, game_now(real))
			result = {"ok": code == Pause.RESULT_OK, "code": code}
		elif Pause.is_paused(world):
			world.clock_offset = Pause.resume(world, real, world.clock_offset)
			result = {"ok": true, "code": Pause.RESULT_OK}
		else:
			result = {"ok": false, "code": Pause.FAIL_NO_CHANGE}
	out.append(_msg(conn, {"t": "result", "id": msg.get("id", 0), "result": result}))
	if result["ok"]:
		pause_changed = true
		for p in world.players:
			_dirty[p.id] = true
	_flush_views(game_now(real), out)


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
		world.host_player = world.players[0].id   # dünyayı kuran: oyunu durdurabilen kurucu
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
	var limit_rules := db.world.size_def(world.map_size if world != null else map_size)
	var teams: Array[Dictionary] = Alliances.choices(db, world) if world != null \
			else Alliances.choices_for_mode(db, mode_id, limit_rules.spawn_order.size() if limit_rules != null else 0)
	var size := world.map_size if world != null else map_size
	var map_rules := db.world.size_def(world.map_size if world != null else map_size)
	var max_players := db.teams.player_count(mode_id, map_rules.spawn_order.size() if map_rules != null else 0)
	if max_players <= 0:
		var rules := db.world.size_def(size)
		max_players = rules.spawn_order.size() if rules != null else 0
	return {"t": "info", "team_mode": mode_id, "mode_name": db.teams.mode(mode_id)["name"], "teams": teams,
			"players": world.players.size() if world != null else 0, "max_players": max_players,
			"world": world != null, "lobby": lobby != null and world == null}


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
	var encoded := {}   # dünya bir kez kodlanır, her oyuncunun görüntüsü ondan (51×51'de kodlama ~3 ms)
	for conn: int in sessions:
		var player_id: int = sessions[conn]
		if _dirty.has(player_id):
			if encoded.is_empty():
				encoded = SaveCodec.encode(world)
			out.append(_msg(conn, {"t": "view", "state": ViewBuilder.build(world, player_id, encoded),
					"server_time": now}))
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
