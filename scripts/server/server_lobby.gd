class_name ServerLobby
extends RefCounted
## Oyun öncesi lobi (Görkem'in isteği, 2026-12-12; "Oyun kur" ile açılan sunucu, `--lobby`): dünya kurulmadan önce
## bağlanan oyuncular burada toplanır. Mod "Takım 1 / Takım 2" (`teams`; takımlar eşit olmak zorunda değil, takım başına
## en fazla haritanın oyuncu sınırının yarısı) veya herkes tek. Her oyuncu kendi takımını ve medeniyetini seçer;
## yalnızca kurucu (ilk giren hesap): modu, hızı ve haritayı değiştirir, oyuncuyu başka takıma taşır, yapay zekâ
## ekler/çıkarır (2026-12-15'ten beri her zaman; önceden yalnızca balance.test_tools açıkken) ve oyunu başlatır. Başlatınca dünya kurulur, herkes aynı anda
## takım arkadaşlarının yanında başlar (`start`). Ağdan bağımsız; ServerCore kullanır.

const MODE_TEAMS := "teams"
const MODE_FFA := TeamsDef.FFA
const RESULT_OK := ""
const FAIL_NOT_HOST := "lobby_not_host"
const FAIL_FULL := "lobby_full"
const FAIL_TEAM_FULL := "lobby_team_full"
const FAIL_BAD := "lobby_bad_command"
const FAIL_MAP := "lobby_map_too_small"
const FAIL_NO_BOTS := "lobby_bots_off"
const FAIL_EMPTY := "lobby_empty"

var mode := MODE_TEAMS
## Takımlıyken kurulacak dünyanın takım modu (teams.json): sunucu "--teams 3v3" ile açıldıysa "3v3" (takım başına
## team_size), yoksa "teams" (takım başına haritanın yarısı). Önceden lobi hep "teams" kuruyordu: 51×51'de 3'e 3 yerine
## takım başına yarı harita (QA raporu, 2026-12-18).
var team_mode := MODE_TEAMS
var speed := 2
var map_size := 25
## YZ zorluğu (bots.json › difficulties; "" = varsayılan). Başlarken dünyaya yazılır (GameStateData.bot_difficulty).
var bot_difficulty := ""
## Kurucunun hesap anahtarı (küçük harfli ad).
var host := ""
## Üyeler, katılma sırasıyla: {"key" (hesap; yapay zekâda ""), "name", "civ", "team" (0/1; herkes tekte −1), "bot"}.
var members: Array[Dictionary] = []


func max_players(db: GameDb) -> int:
	var rules := db.world.size_def(map_size)
	var spawn := rules.spawn_order.size() if rules != null else 0
	if mode == MODE_TEAMS and int(db.teams.mode(team_mode)["team_size"]) > 0:
		return mini(spawn, db.teams.player_count(team_mode, spawn))
	return spawn


func team_count() -> int:
	return 2 if mode == MODE_TEAMS else 0


## Takım başına en fazla üye (herkes tekte toplam sınır).
func team_limit(db: GameDb) -> int:
	if mode != MODE_TEAMS:
		return max_players(db)
	var size := int(db.teams.mode(team_mode)["team_size"])
	return size if size > 0 else max_players(db) / 2


func count_in(team: int) -> int:
	var n := 0
	for m in members:
		if int(m["team"]) == team:
			n += 1
	return n


func index_of(key: String) -> int:
	for i in members.size():
		if not bool(members[i]["bot"]) and str(members[i]["key"]) == key:
			return i
	return -1


## Oyuncu lobiye girer (zaten varsa yalnızca adı tazelenir). Takımı üyesi az olan ve yeri olan takım.
func join(db: GameDb, key: String, player_name: String, civ: String) -> String:
	var i := index_of(key)
	if i >= 0:
		members[i]["name"] = player_name
		return RESULT_OK
	if members.size() >= max_players(db):
		return FAIL_FULL
	members.append({"key": key, "name": player_name, "civ": db.civilizations.valid_or_default(civ),
			"team": _open_team(db), "bot": false})
	if host.is_empty():
		host = key
	return RESULT_OK


## Bağlantısı kopan oyuncu lobiden çıkar (kurucu kalır: geri gelince yerini bulur).
func leave(key: String) -> void:
	if key == host:
		return
	var i := index_of(key)
	if i >= 0:
		members.remove_at(i)


## Komut: set_team {team}, set_civ {civ, index?}, add_bot {team}, remove {index}, move {index, team},
## settings {mode?, speed?, map_size?, bot_difficulty?}. Dönen sonuç kodu ("" başarılı). `start` ServerCore'da.
func apply(db: GameDb, actor: String, cmd: String, args: Dictionary) -> String:
	var me := index_of(actor)
	if me < 0:
		return FAIL_BAD
	var is_host := actor == host
	match cmd:
		"set_team":
			return _move(db, me, int(args.get("team", -1)))
		"set_civ":
			var civ := str(args.get("civ", ""))
			if not db.civilizations.ids.has(civ):
				return FAIL_BAD
			var target := int(args.get("index", me))
			if target < 0 or target >= members.size():
				return FAIL_BAD
			if target != me and not (is_host and bool(members[target]["bot"])):
				return FAIL_NOT_HOST
			members[target]["civ"] = civ
			return RESULT_OK
		"add_bot":
			if not is_host:
				return FAIL_NOT_HOST
			if members.size() >= max_players(db):
				return FAIL_FULL
			var team := int(args.get("team", -1)) if mode == MODE_TEAMS else -1
			if mode == MODE_TEAMS and (team < 0 or team >= team_count()):
				return FAIL_BAD
			if mode == MODE_TEAMS and count_in(team) >= team_limit(db):
				return FAIL_TEAM_FULL
			var bots := 0
			for m in members:
				if bool(m["bot"]):
					bots += 1
			var civs := db.civilizations.ids
			members.append({"key": "", "name": Bots.bot_display_name(db, bots), "civ": civs[bots % civs.size()],
					"team": team, "bot": true})
			return RESULT_OK
		"remove":
			if not is_host:
				return FAIL_NOT_HOST
			var target := int(args.get("index", -1))
			if target < 0 or target >= members.size() or not bool(members[target]["bot"]):
				return FAIL_BAD
			members.remove_at(target)
			return RESULT_OK
		"move":
			if not is_host:
				return FAIL_NOT_HOST
			return _move(db, int(args.get("index", -1)), int(args.get("team", -1)))
		"settings":
			if not is_host:
				return FAIL_NOT_HOST
			return _settings(db, args)
	return FAIL_BAD


func _move(db: GameDb, index: int, team: int) -> String:
	if mode != MODE_TEAMS or index < 0 or index >= members.size() or team < 0 or team >= team_count():
		return FAIL_BAD
	if int(members[index]["team"]) == team:
		return RESULT_OK
	if count_in(team) >= team_limit(db):
		return FAIL_TEAM_FULL
	members[index]["team"] = team
	return RESULT_OK


func _settings(db: GameDb, args: Dictionary) -> String:
	var new_mode := str(args.get("mode", mode))
	var new_speed := int(args.get("speed", speed))
	var new_size := int(args.get("map_size", map_size))
	var new_difficulty := str(args.get("bot_difficulty", bot_difficulty))
	if new_mode not in [MODE_TEAMS, MODE_FFA] or new_speed not in db.balance.speed_options \
			or new_size not in db.world.sizes_for(GameStateData.MODE_MULTIPLAYER) \
			or not (new_difficulty.is_empty() or db.bots.has_difficulty(new_difficulty)):
		return FAIL_BAD
	bot_difficulty = new_difficulty
	var old := [mode, map_size]
	mode = new_mode
	map_size = new_size
	# Yeni düzene sığıyor mu (takım başına ya da toplam sınır).
	var fits := members.size() <= max_players(db)
	if fits and mode == MODE_TEAMS and old[0] == MODE_TEAMS:
		fits = count_in(0) <= team_limit(db) and count_in(1) <= team_limit(db)
	if not fits:
		mode = old[0]
		map_size = old[1]
		return FAIL_MAP
	speed = new_speed
	if old[0] != mode:
		# Herkes tek ↔ takımlar: takımlar sırayla yeniden dağıtılır.
		for i in members.size():
			members[i]["team"] = -1
		if mode == MODE_TEAMS:
			for i in members.size():
				members[i]["team"] = _open_team(db)
	return RESULT_OK


## Yeri olan ve üyesi en az takım (herkes tekte −1).
func _open_team(db: GameDb) -> int:
	if mode != MODE_TEAMS:
		return -1
	var best := 0
	for t in team_count():
		if count_in(t) < count_in(best):
			best = t
	return best if count_in(best) < team_limit(db) else -1


## Oyuncuya gönderilen lobi durumu (davet kodu yok, 2026-12-13).
func view(db: GameDb, viewer: String) -> Dictionary:
	var list := []
	for m in members:
		list.append({"name": m["name"], "civ": m["civ"], "team": m["team"], "bot": m["bot"],
				"you": not bool(m["bot"]) and str(m["key"]) == viewer, "host": not bool(m["bot"]) and str(m["key"]) == host})
	var host_name := ""
	var hi := index_of(host)
	if hi >= 0:
		host_name = str(members[hi]["name"])
	return {"t": "lobby", "mode": mode, "speed": speed, "map_size": map_size, "members": list,
			"bot_difficulty": db.bots.difficulty(bot_difficulty)["id"],
			"is_host": viewer == host, "host_name": host_name, "max_players": max_players(db),
			"team_limit": team_limit(db), "bots_allowed": true}   # 2026-12-15: test araçlarından bağımsız (Görkem)


## Oyunu başlatır: dünyayı kurar (önce kurucu, sonra katılma sırasıyla; yapay zekâlar Bots.add_bot). Dönen
## {"world": GameStateData, "ids": {hesap anahtarı: oyuncu kimliği}} veya hata için {"code"}.
func start(db: GameDb, now: float, map_seed: int) -> Dictionary:
	var order: Array[Dictionary] = []
	var hi := index_of(host)
	if hi < 0:
		return {"code": FAIL_EMPTY}
	order.append(members[hi])
	for m in members:
		if m != members[hi]:
			order.append(m)
	var first: Dictionary = order[0]
	var world := GameStateData.create_new(db, now, map_seed, GameStateData.MODE_MULTIPLAYER, speed, map_size,
			str(first["civ"]), team_mode if mode == MODE_TEAMS else MODE_FFA, maxi(int(first["team"]), 0))
	world.players[0].name = str(first["name"])
	world.bot_difficulty = str(db.bots.difficulty(bot_difficulty)["id"])
	var ids := {str(first["key"]): world.players[0].id}
	for i in range(1, order.size()):
		var m: Dictionary = order[i]
		var team := int(m["team"])
		if bool(m["bot"]):
			Bots.add_bot(db, world, team, str(m["civ"]), now, str(m["name"]))
			continue
		var tile := World.spawn_tile(db, world, maxi(team, 0))
		if tile == World.NO_TILE:
			continue
		var p := GameStateData.add_player(db, world, tile.x, tile.y, now, str(m["civ"]))
		p.name = str(m["name"])
		if team >= 0 and Alliances.has_teams(db, world):
			Alliances.join(db, world, p.id, team)
		ids[str(m["key"])] = p.id
	return {"world": world, "ids": ids}
