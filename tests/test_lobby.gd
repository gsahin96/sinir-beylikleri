extends TestCase
## Oyun öncesi lobi (ServerLobby + ServerCore): giriş, takım seçimi, kurucunun yetkileri, yapay zekâ, başlatma, geç
## katılım.


func _core() -> ServerCore:
	var core := ServerCore.new(real_db(), ServerAccounts.new(), null, 2, 25, "teams")
	core.enable_lobby()
	return core


func _hello(core: ServerCore, name: String, password: String, civ: String = "") -> String:
	return JSON.stringify({"t": "hello", "protocol": ServerCore.PROTOCOL, "data": core.db.fingerprint,
			"save_version": SaveCodec.CURRENT_VERSION, "name": name, "password": password, "civ": civ})


func _cmd(core: ServerCore, conn: int, cmd: String, args: Dictionary = {}) -> Array[Dictionary]:
	return core.handle_message(conn, JSON.stringify({"t": "lobby_cmd", "cmd": cmd, "args": args}), 1000.0)


## Son lobi mesajı (bağlantıya giden).
func _last_lobby(out: Array[Dictionary], conn: int) -> Dictionary:
	var result := {}
	for o in out:
		if o.has("msg") and int(o["conn"]) == conn and str(o["msg"]["t"]) == "lobby":
			result = o["msg"]
	return result



func test_players_gather_in_lobby_before_world() -> void:
	var core := _core()
	var out := core.handle_message(1, _hello(core, "Görkem", "sifre1", "japon"), 1000.0)
	check(core.world == null, "dünya henüz yok")
	var view := _last_lobby(out, 1)
	check(view["is_host"], "ilk giren kurucu")
	check(not view.has("codes"), "davet kodu yok")
	check_eq(view["members"][0]["civ"], "japon")
	out = core.handle_message(2, _hello(core, "Ali", "sifre2"), 1000.0)
	var ali := _last_lobby(out, 2)
	check(not ali["is_host"])
	check_eq(ali["members"].size(), 2)
	check_eq(int(ali["members"][1]["team"]), 1, "üyesi az olan takıma")
	check(_last_lobby(out, 1).size() > 0, "kurucuya da yeni durum gider")
	var info: Dictionary = core.info()
	check(info["lobby"])


func test_team_choice_and_host_rights() -> void:
	var core := _core()
	core.handle_message(1, _hello(core, "Görkem", "sifre1"), 1000.0)
	core.handle_message(2, _hello(core, "Ali", "sifre2"), 1000.0)
	var out := _cmd(core, 2, "set_team", {"team": 0})
	check_eq(int(_last_lobby(out, 2)["members"][1]["team"]), 0, "kendi takımını seçer")
	out = _cmd(core, 2, "settings", {"speed": 10})
	check_eq(out[0]["msg"]["code"], ServerLobby.FAIL_NOT_HOST)
	out = _cmd(core, 2, "move", {"index": 0, "team": 1})
	check_eq(out[0]["msg"]["code"], ServerLobby.FAIL_NOT_HOST)
	out = _cmd(core, 1, "move", {"index": 1, "team": 1})
	check_eq(int(_last_lobby(out, 1)["members"][1]["team"]), 1, "kurucu taşır")
	out = _cmd(core, 1, "settings", {"speed": 10, "map_size": 51})
	check_eq(int(_last_lobby(out, 2)["speed"]), 10)
	check_eq(int(_last_lobby(out, 2)["team_limit"]), 6, "51×51'de takım başına 6")
	out = _cmd(core, 1, "settings", {"mode": TeamsDef.FFA})
	check_eq(int(_last_lobby(out, 1)["members"][0]["team"]), -1, "herkes tek")


## Görkem (2026-12-21): kurucu lobide YZ zorluğunu seçer; dünyaya geçer, kayıtta kalır.
func test_host_sets_bot_difficulty() -> void:
	var core := _core()
	core.handle_message(1, _hello(core, "Görkem", "sifre1"), 1000.0)
	core.handle_message(2, _hello(core, "Ali", "sifre2"), 1000.0)
	var out := _cmd(core, 1, "settings", {})
	check_eq(_last_lobby(out, 1)["bot_difficulty"], core.db.bots.default_difficulty, "varsayılan")
	out = _cmd(core, 2, "settings", {"bot_difficulty": "hard"})
	check_eq(out[0]["msg"]["code"], ServerLobby.FAIL_NOT_HOST)
	out = _cmd(core, 1, "settings", {"bot_difficulty": "ejderha"})
	check_eq(out[0]["msg"]["code"], ServerLobby.FAIL_BAD, "bilinmeyen zorluk")
	out = _cmd(core, 1, "settings", {"bot_difficulty": "hard"})
	check_eq(_last_lobby(out, 2)["bot_difficulty"], "hard", "herkes görür")
	_cmd(core, 1, "start")
	check_eq(core.world.bot_difficulty, "hard")
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(core.db, JSON.parse_string(JSON.stringify(SaveCodec.encode(core.world))), 1000.0, warnings)
	check_eq(back.bot_difficulty, "hard", "kayıtta")


## Görkem (2026-12-15): yapay zekâ oyuncu test araçları kapalıyken de eklenir; yer sınırı sürer.
func test_bots_need_room() -> void:
	var core := _core()
	core.handle_message(1, _hello(core, "Görkem", "sifre1"), 1000.0)
	core.db.balance.test_tools = false
	var out: Array
	for i in 3:
		out = _cmd(core, 1, "add_bot", {"team": 1})
	var view := _last_lobby(out, 1)
	check_eq(view["members"].size(), 4)
	check(view["members"][3]["bot"])
	out = _cmd(core, 1, "add_bot", {"team": 1})
	check_eq(out[0]["msg"]["code"], ServerLobby.FAIL_TEAM_FULL, "25×25'te takım başına 3")
	out = _cmd(core, 1, "remove", {"index": 3})
	check_eq(_last_lobby(out, 1)["members"].size(), 3)
	out = _cmd(core, 1, "remove", {"index": 0})
	check_eq(out[0]["msg"]["code"], ServerLobby.FAIL_BAD, "insan çıkarılamaz")
	check(bool(_last_lobby(_cmd(core, 1, "add_bot", {"team": 1}), 1)["bots_allowed"]))
	core.db.balance.test_tools = real_db().balance.test_tools


func test_start_builds_world_with_everyone() -> void:
	var core := _core()
	core.handle_message(1, _hello(core, "Görkem", "sifre1", "japon"), 1000.0)
	core.handle_message(2, _hello(core, "Ali", "sifre2", "roma"), 1000.0)
	core.db.balance.test_tools = true
	_cmd(core, 1, "add_bot", {"team": 0})
	_cmd(core, 1, "add_bot", {"team": 1})
	core.db.balance.test_tools = real_db().balance.test_tools
	var out := _cmd(core, 2, "start")
	check_eq(out[0]["msg"]["code"], ServerLobby.FAIL_NOT_HOST, "yalnızca kurucu başlatır")
	out = _cmd(core, 1, "start")
	check(core.world != null, "dünya kuruldu")
	check(core.lobby == null)
	check_eq(core.world.players.size(), 4)
	check_eq(core.world.team_mode, "teams")
	check_eq(core.world.players[0].name, "Görkem")
	check_eq(core.world.players[0].civilization, "japon")
	var ali := core.world.players[1]
	check_eq(ali.name, "Ali")
	check_eq(ali.civilization, "roma")
	check(not Alliances.are_allied(core.world, 1, ali.id), "Ali öbür takımda")
	check_eq(Bots.bot_count(core.world), 2)
	var welcomes := out.filter(func(o: Dictionary) -> bool: return o.has("msg") and o["msg"]["t"] == "welcome")
	check_eq(welcomes.size(), 2, "lobidekilere welcome")
	check(out.any(func(o: Dictionary) -> bool: return o.has("msg") and o["msg"]["t"] == "view"), "görüntü gider")
	check_eq(core.accounts.login("Ali", "sifre2"), ali.id, "hesap oyuncusuna bağlandı")
	# Sonradan gelen (yeni ad) boş yere katılır (takım başına 3: yer var).
	out = core.handle_message(3, _hello(core, "Veli", "sifre3"), 1000.0)
	check(out.any(func(o: Dictionary) -> bool: return o.has("msg") and o["msg"]["t"] == "welcome"), "geç katılım")
	check_eq(core.world.players.size(), 5)


func test_disconnected_member_leaves_lobby_but_host_stays() -> void:
	var core := _core()
	core.handle_message(1, _hello(core, "Görkem", "sifre1"), 1000.0)
	core.handle_message(2, _hello(core, "Ali", "sifre2"), 1000.0)
	var out := core.on_disconnect(2)
	check_eq(_last_lobby(out, 1)["members"].size(), 1, "Ali çıktı")
	core.on_disconnect(1)
	check_eq(core.lobby.members.size(), 1, "kurucu kalır")
	out = core.handle_message(3, _hello(core, "Ali", "sifre2"), 1000.0)
	check_eq(_last_lobby(out, 3)["members"].size(), 2, "hesabıyla geri döner")


## "--teams 3v3" ile açılan lobi 51×51'de de 3'e 3 kalır (önceden "Takım 1 / Takım 2" kurup takım başına yarım
## harita alıyordu; QA raporu, 2026-12-18).
func test_fixed_team_size_survives_lobby() -> void:
	var core := ServerCore.new(real_db(), ServerAccounts.new(), null, 2, 51, "3v3")
	core.enable_lobby()
	core.handle_message(1, _hello(core, "Görkem", "sifre1"), 1000.0)
	check_eq(core.lobby.team_limit(core.db), 3, "takım başına 3")
	check_eq(core.lobby.max_players(core.db), 6, "en çok 6 oyuncu")
	for i in 2:
		check_eq(core.lobby.apply(core.db, "görkem", "add_bot", {"team": 0}), ServerLobby.RESULT_OK)
	check_eq(core.lobby.apply(core.db, "görkem", "add_bot", {"team": 0}), ServerLobby.FAIL_TEAM_FULL, "4. üye sığmaz")
	_cmd(core, 1, "start")
	check(core.world != null, "dünya kuruldu")
	check_eq(core.world.team_mode, "3v3", "dünya da 3'e 3")
