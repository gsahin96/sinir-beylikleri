extends TestCase
## Oyun öncesi lobi (ServerLobby + ServerCore): giriş, takım seçimi, kurucunun yetkileri, yapay zekâ, başlatma, geç
## katılım.


func _core() -> ServerCore:
	var core := ServerCore.new(real_db(), ServerAccounts.new(), null, 2, 25, "teams")
	core.enable_lobby()
	return core


func _hello(core: ServerCore, name: String, password: String, invite: String = "", civ: String = "") -> String:
	return JSON.stringify({"t": "hello", "protocol": ServerCore.PROTOCOL, "data": core.db.fingerprint,
			"save_version": SaveCodec.CURRENT_VERSION, "name": name, "password": password, "invite": invite, "civ": civ})


func _cmd(core: ServerCore, conn: int, cmd: String, args: Dictionary = {}) -> Array[Dictionary]:
	return core.handle_message(conn, JSON.stringify({"t": "lobby_cmd", "cmd": cmd, "args": args}), 1000.0)


## Son lobi mesajı (bağlantıya giden).
func _last_lobby(out: Array[Dictionary], conn: int) -> Dictionary:
	var result := {}
	for o in out:
		if o.has("msg") and int(o["conn"]) == conn and str(o["msg"]["t"]) == "lobby":
			result = o["msg"]
	return result


func _codes(core: ServerCore, n: int) -> PackedStringArray:
	return core.accounts.create_invites(n)


func test_players_gather_in_lobby_before_world() -> void:
	var core := _core()
	var codes := _codes(core, 3)
	var out := core.handle_message(1, _hello(core, "Görkem", "sifre1", codes[0], "japon"), 1000.0)
	check(core.world == null, "dünya henüz yok")
	var view := _last_lobby(out, 1)
	check(view["is_host"], "ilk giren kurucu")
	check_eq((view["codes"] as Array).size(), 2, "kurucu kullanılmamış kodları görür")
	check_eq(view["members"][0]["civ"], "japon")
	out = core.handle_message(2, _hello(core, "Ali", "sifre2", codes[1]), 1000.0)
	var ali := _last_lobby(out, 2)
	check(not ali["is_host"])
	check(ali["codes"].is_empty(), "kodlar yalnızca kurucuya")
	check_eq(ali["members"].size(), 2)
	check_eq(int(ali["members"][1]["team"]), 1, "üyesi az olan takıma")
	check(_last_lobby(out, 1).size() > 0, "kurucuya da yeni durum gider")
	var info: Dictionary = core.info()
	check(info["lobby"])


func test_team_choice_and_host_rights() -> void:
	var core := _core()
	var codes := _codes(core, 2)
	core.handle_message(1, _hello(core, "Görkem", "sifre1", codes[0]), 1000.0)
	core.handle_message(2, _hello(core, "Ali", "sifre2", codes[1]), 1000.0)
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


func test_bots_need_test_tools_and_room() -> void:
	var core := _core()
	var codes := _codes(core, 1)
	core.handle_message(1, _hello(core, "Görkem", "sifre1", codes[0]), 1000.0)
	core.db.balance.test_tools = false
	var out := _cmd(core, 1, "add_bot", {"team": 1})
	check_eq(out[0]["msg"]["code"], ServerLobby.FAIL_NO_BOTS)
	core.db.balance.test_tools = true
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
	core.db.balance.test_tools = real_db().balance.test_tools


func test_start_builds_world_with_everyone() -> void:
	var core := _core()
	var codes := _codes(core, 3)
	core.handle_message(1, _hello(core, "Görkem", "sifre1", codes[0], "japon"), 1000.0)
	core.handle_message(2, _hello(core, "Ali", "sifre2", codes[1], "roma"), 1000.0)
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
	# Sonradan gelen davetle boş yere katılır (takım başına 3: yer var).
	var late_code := core.accounts.create_invites(1)[0]
	out = core.handle_message(3, _hello(core, "Veli", "sifre3", late_code), 1000.0)
	check(out.any(func(o: Dictionary) -> bool: return o.has("msg") and o["msg"]["t"] == "welcome"), "geç katılım")
	check_eq(core.world.players.size(), 5)


func test_disconnected_member_leaves_lobby_but_host_stays() -> void:
	var core := _core()
	var codes := _codes(core, 2)
	core.handle_message(1, _hello(core, "Görkem", "sifre1", codes[0]), 1000.0)
	core.handle_message(2, _hello(core, "Ali", "sifre2", codes[1]), 1000.0)
	var out := core.on_disconnect(2)
	check_eq(_last_lobby(out, 1)["members"].size(), 1, "Ali çıktı")
	core.on_disconnect(1)
	check_eq(core.lobby.members.size(), 1, "kurucu kalır")
	out = core.handle_message(3, _hello(core, "Ali", "sifre2"), 1000.0)
	check_eq(_last_lobby(out, 3)["members"].size(), 2, "hesabıyla geri döner")
