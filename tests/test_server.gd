extends TestCase
## Çok oyunculu adım 3: sunucu mantığı (ağsız): hesaplar, giriş, komutlar, görüntü, ilerletme.


func _core() -> ServerCore:
	var accounts := ServerAccounts.new()
	return ServerCore.new(real_db(), accounts, null, 2)


func _hello(core: ServerCore, name: String, password: String) -> Dictionary:
	return {"t": "hello", "protocol": ServerCore.PROTOCOL, "data": core.db.fingerprint,
			"save_version": SaveCodec.CURRENT_VERSION, "name": name, "password": password}


func _send(core: ServerCore, conn: int, msg: Dictionary, now: float = 1000.0) -> Array[Dictionary]:
	return core.handle_message(conn, JSON.stringify(msg), now)


func _types(out: Array[Dictionary]) -> Array:
	return out.map(func(o: Dictionary) -> String: return "close" if o.get("close", false) else str(o["msg"]["t"]))


func test_accounts_register_login() -> void:
	var a := ServerAccounts.new()
	check_eq(a.register("O", "sifre1", 1), ServerAccounts.FAIL_BAD_NAME)
	check_eq(a.register("Onur", "123", 1), ServerAccounts.FAIL_BAD_PASSWORD)
	check_eq(a.register(" Onur ", "sifre1", 1), ServerAccounts.RESULT_OK, "davet kodu gerekmez")
	check(a.has_user("ONUR"))
	check_eq(a.register("onur", "sifre1", 2), ServerAccounts.FAIL_NAME_TAKEN, "ad büyük/küçük harf duyarsız")
	check_eq(a.login("ONUR", "sifre1"), 1)
	check_eq(a.login("Onur", "yanlis"), 0)
	check(not JSON.stringify(a.to_dict()).contains("sifre1"), "şifre düz metin saklanmaz")
	var b := ServerAccounts.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	check_eq(b.login("Onur", "sifre1"), 1, "kaydedilip okununca da giriş")


## Türkçe i: "İrem", "Irem", "ırem", "irem" tek hesap (QA raporu, 2026-12-18); eski dosyadaki "ı"lı anahtar da bulunur.
func test_turkish_i_names_are_one_account() -> void:
	var a := ServerAccounts.new()
	check_eq(a.register("İrem", "sifre1", 1), ServerAccounts.RESULT_OK)
	for other in ["Irem", "ırem", "IREM", "irem"]:
		check_eq(a.register(other, "sifre2", 2), ServerAccounts.FAIL_NAME_TAKEN, other)
		check_eq(a.login(other, "sifre1"), 1, other)
	var old := ServerAccounts.from_dict({"users": {"ışık": {"name": "Işık", "salt": "s",
			"hash": ServerAccounts.hash_password("s", "sifre1"), "player_id": 3}}})
	check_eq(old.login("IŞIK", "sifre1"), 3, "eski anahtar yeniden kuruldu")
	check_eq(old.display_name("işık"), "Işık")


func test_first_player_creates_world_and_gets_view() -> void:
	var core := _core()
	var out := _send(core, 1, _hello(core, "Onur", "sifre1"))
	check_eq(_types(out), ["welcome", "view"])
	check(core.world != null, "dünya kuruldu")
	check_eq(core.world.speed, 2)
	check_eq(int(out[0]["msg"]["player_id"]), 1)
	check_eq(core.world.players[0].name, "Onur")
	var view: Dictionary = out[1]["msg"]["state"]
	check_eq(int(view["players"][0]["id"]), 1)
	check(core.accounts_changed)


func test_second_player_joins_and_everyone_gets_view() -> void:
	var core := _core()
	_send(core, 1, _hello(core, "Onur", "sifre1"))
	var out := _send(core, 2, _hello(core, "Ali", "sifre2"))
	check_eq(core.world.players.size(), 2)
	var p2 := core.world.players[1]
	check(p2.villages[0].x != 0 or p2.villages[0].y != 0, "ortadan uzakta doğar")
	var conns := out.filter(func(o: Dictionary) -> bool: return o.has("msg") and o["msg"]["t"] == "view").map(
			func(o: Dictionary) -> int: return int(o["conn"]))
	check(conns.has(1) and conns.has(2), "iki oyuncu da yeni köyü görür")


func test_login_and_rejections() -> void:
	var core := _core()
	_send(core, 1, _hello(core, "Onur", "sifre1"))
	core.on_disconnect(1)
	var bad := _send(core, 2, _hello(core, "Onur", "yanlis"))
	check_eq(_types(bad), ["error", "close"])
	check_eq(bad[0]["msg"]["code"], ServerAccounts.FAIL_WRONG_PASSWORD, "hesap var, şifre yanlış")
	var good := _send(core, 3, _hello(core, "onur", "sifre1"))
	check_eq(_types(good), ["welcome", "view"])
	var old_version := _hello(core, "Onur", "sifre1")
	old_version["save_version"] = 1
	check_eq(_send(core, 4, old_version)[0]["msg"]["code"], ServerCore.FAIL_PROTOCOL)
	var second_login := _send(core, 5, _hello(core, "Onur", "sifre1"))
	check(second_login.any(func(o: Dictionary) -> bool: return o.get("close", false) and int(o["conn"]) == 3),
			"aynı oyuncunun eski bağlantısı kapanır")


func test_command_runs_for_session_player() -> void:
	var core := _core()
	_send(core, 1, _hello(core, "Onur", "sifre1"))
	_send(core, 2, _hello(core, "Ali", "sifre2"))
	check_eq(_types(_send(core, 9, {"t": "cmd", "id": 1, "cmd": "upgrade_field", "args": {"index": 0}}))[0], "error",
			"girişsiz komut")
	var out := _send(core, 2, {"t": "cmd", "id": 7, "cmd": "upgrade_field", "args": {"index": 0.0}})
	check_eq(_types(out), ["result", "view"])
	check_eq(int(out[0]["msg"]["id"]), 7)
	check(out[0]["msg"]["result"]["ok"])
	check(core.world.players[1].villages[0].queue.has("field"), "Ali'nin köyünde")
	check(not core.world.players[0].villages[0].queue.has("field"))
	var admin := _send(core, 2, {"t": "cmd", "id": 8, "cmd": "set_speed", "args": {"speed": 100}})
	check_eq(admin[0]["msg"]["result"]["code"], Commands.FAIL_NOT_ALLOWED, "ağdan yönetici komutu yok")


## Sıralama istemcide görüntüden hesaplanır: başkasının köylerindeki ZP ve savaş puanları görüntüde olmalı
## (Görkem, 2026-12-21, 3'e 3 çevrimiçi deneme; önceden 0 görünüyordu).
func test_view_keeps_other_players_vp_and_battle_points() -> void:
	var core := _core()
	_send(core, 1, _hello(core, "Onur", "sifre1"))
	_send(core, 2, _hello(core, "Ali", "sifre2"))
	var ali := core.world.players[1]
	ali.villages[0].vp = 4.5
	ali.attack_points = 12.0
	ali.defense_points = 3.0
	var view := ViewBuilder.build(core.world, 1)
	var warnings := PackedStringArray()
	var decoded := SaveCodec.decode(core.db, JSON.parse_string(JSON.stringify(view)), 1000.0, warnings)
	check_approx(decoded.players[1].villages[0].vp, 4.5, 0.001, "köyün ZP'si")
	var found := 0
	for row in Victory.standings(core.db, decoded):
		if row["kind"] == Victory.HOLDER_PLAYER and int(row["player_id"]) == ali.id:
			found += 1
			check_approx(float(row["vp"]), 4.5, 0.001, "sıralamada ZP")
			check_approx(float(row["attack"]), 12.0, 0.001, "sıralamada saldırı puanı")
			check_approx(float(row["defense"]), 3.0, 0.001, "sıralamada savunma puanı")
	check_eq(found, 1, "Ali sıralamada")


## Görkem (2026-12-21, ×200 çevrimiçi): eşkıyalar ve maceradaki kahraman yürümüyor, geri sayımlar tutmuyor. Anasayfa
## tek oyunculu oyunun saatini dondurmuştu; çevrimiçi oyuna geçince anasayfa kapanırken (net_status "online" →
## TitleScreen._close → GameClock.unfreeze) saat donmuş tek oyunculu ana kuruluyordu: istemci sunucudan anasayfada ve
## lobide geçen süre kadar geride kalıyordu (ilerleme 0'da, sürelere o fark ekleniyordu).
func test_online_clock_follows_server_after_home_freeze() -> void:
	var core := _core()
	var real := Time.get_unix_time_from_system()
	var out := _send(core, 1, _hello(core, "Onur", "sifre1"), real)
	var previous_data := GameState.data
	var previous_online := GameState.online
	var previous_offset := GameClock.offset
	GameClock.offset = 0.0
	GameClock._frozen_at = real - 600.0   # anasayfada 10 dk önce donmuş tek oyunculu oyun
	var close_home := func(state: String, _detail: String) -> void:
		if state == "online":
			GameClock.unfreeze()   # TitleScreen._close
	EventBus.net_status.connect(close_home)
	for o in out:
		GameState._on_net_message(JSON.parse_string(JSON.stringify(o["msg"])))
	EventBus.net_status.disconnect(close_home)
	var now := GameClock.now()
	GameState.data = previous_data
	GameState.online = previous_online
	GameState._last_view = {}
	GameClock.clear_freeze()
	GameClock.offset = previous_offset
	check_approx(now, real, 5.0, "istemcinin saati sunucununki")


func test_view_hides_other_players_private_data() -> void:
	var core := _core()
	_send(core, 1, _hello(core, "Onur", "sifre1"))
	_send(core, 2, _hello(core, "Ali", "sifre2"))
	core.world.players[1].villages[0].troops["mizrakci"] = 12
	var view := ViewBuilder.build(core.world, 1)
	check_eq(int(view["players"][0]["id"]), 1, "kendisi ilk sırada")
	var other: Dictionary = view["players"][1]
	check(not other.has("moves") and not other.has("reports"))
	var ov: Dictionary = other["villages"][0]
	check(not ov.has("troops") and not ov.has("resources") and not ov.has("queue"))
	check(ov.has("building_levels"), "nüfus için seviyeler açık")
	var warnings := PackedStringArray()
	var decoded := SaveCodec.decode(core.db, JSON.parse_string(JSON.stringify(view)), 1000.0, warnings)
	check_eq(decoded.player.id, 1, "istemcide bağlam kendisi")
	check_eq(decoded.players.size(), 2)
	check_eq(int(decoded.players[1].villages[0].troops.get("mizrakci", 0)), 0, "başkasının birlikleri gelmez")


## Keşif bilgisi oyuncuya göre: Ali'nin keşfi Onur'un görüntüsüne gitmez (QA raporu, 2026-12-18; önceden yerde tek
## "intel" vardı, çevrimiçinde herkes "SON BİLGİ" görüyordu).
func test_view_keeps_only_own_intel() -> void:
	var core := _core()
	_send(core, 1, _hello(core, "Onur", "sifre1"))
	_send(core, 2, _hello(core, "Ali", "sifre2"))
	var site: MapSite = core.world.sites.values()[0]
	site.intel["2"] = {"time": 1000.0, "troops": {"eskiya": 7}, "stash": {}}
	var onur := SaveCodec.decode(core.db, JSON.parse_string(JSON.stringify(ViewBuilder.build(core.world, 1))), 1000.0,
			PackedStringArray())
	check(onur.sites[site.key()].intel_of(1).is_empty(), "Onur keşfetmedi")
	check(onur.sites[site.key()].intel_of(2).is_empty(), "Ali'nin keşfi Onur'a gelmez")
	var ali := SaveCodec.decode(core.db, JSON.parse_string(JSON.stringify(ViewBuilder.build(core.world, 2))), 1000.0,
			PackedStringArray())
	check_eq(int(ali.sites[site.key()].intel_of(2)["troops"]["eskiya"]), 7, "Ali kendi keşfini görür")
	check(site.intel.has("2"), "dünyadaki kayıt değişmedi")


func test_tick_sends_periodic_and_event_views() -> void:
	var core := _core()
	_send(core, 1, _hello(core, "Onur", "sifre1"), 1000.0)
	check_eq(core.tick(1000.5).size(), 1, "ilk tick: süresi gelen görüntü")
	check(core.tick(1001.0).is_empty(), "değişiklik yoksa görüntü yok")
	check_eq(core.tick(1000.0 + ServerCore.VIEW_INTERVAL_SEC + 1.0).size(), 1, "en geç aralıkta bir görüntü")
	# Olay (inşaat bitişi) oyuncuyu kirletir.
	var p := core.world.players[0]
	var previous := core.world.use_player(p)
	Construction.start_field_upgrade(core.db, core.world, 0, 1010.0)
	var end := core.world.job_in("field").end_time
	core.world.use_player(previous)
	check_eq(core.tick(end + 0.1).size(), 1, "inşaat bitince görüntü")


func test_json_safe_converts_objects() -> void:
	var safe: Variant = ServerCore.json_safe({"ok": true, "item": PlanItem.for_building("depo"), "list": [1, "a"]})
	check(safe["item"] is Dictionary, "PlanItem to_dict ile")
	check_eq(safe["item"]["building_id"], "depo")
	check(JSON.parse_string(JSON.stringify(safe)) is Dictionary)


func test_first_player_creates_multiplayer_world_until_full() -> void:
	var core := _core()
	var n := core.db.world.size_def(core.db.world.default_multiplayer_size).spawn_order.size()
	for i in n:
		var out := _send(core, i + 1, _hello(core, "Oyuncu%d" % i, "sifre1"))
		check(_types(out).has("welcome"), "oyuncu %d girdi" % i)
	check(core.world.is_multiplayer(), "sunucu dünyası çok oyunculu")
	check_eq(core.world.players.size(), n)
	var out := _send(core, 99, _hello(core, "Fazla", "sifre1"))
	check_eq(out[0]["msg"]["code"], ServerCore.FAIL_WORLD_FULL)
	check(core.accounts.login("Fazla", "sifre1") == 0, "dolu dünyada hesap açılmaz")


## Davet kodu kapalı (2026-12-13): bilinmeyen adla ilk giriş hesabı açar ve dünyaya katılır.
func test_new_name_joins_without_invite() -> void:
	var core := _core()
	check_eq(_types(_send(core, 1, _hello(core, "Onur", "sifre1"))), ["welcome", "view"])
	var out := _send(core, 2, _hello(core, "Ali", "sifre2"))
	check(_types(out).has("welcome"), "ikinci oyuncu da kodsuz girer")
	check_eq(core.world.players.size(), 2)
	check_eq(core.accounts.login("Ali", "sifre2"), core.world.players[1].id)
	check_eq(_send(core, 3, _hello(core, "Yeni", "123"))[0]["msg"]["code"], ServerAccounts.FAIL_BAD_PASSWORD,
			"yeni hesapta kısa şifre")


## Katılma formunun bağlanmadan önceki denetimi: doğru, şifre yanlış, yeni ad, kurallar, dolu dünya, sürüm.
func test_check_tells_what_is_wrong() -> void:
	var core := _core()
	var ask := func(name: String, password: String) -> String:
		var msg := _hello(core, name, password)
		msg["t"] = "check"
		var out := _send(core, 50, msg)
		check_eq(_types(out), ["check"], "denetim bağlantıyı kapatmaz, giriş yapmaz")
		return str(out[0]["msg"]["result"])
	check_eq(ask.call("Onur", "sifre1"), ServerCore.CHECK_NEW, "dünya yokken yeni ad")
	_send(core, 1, _hello(core, "Onur", "sifre1"))
	check_eq(ask.call("onur", "sifre1"), ServerCore.CHECK_OK)
	check_eq(ask.call("Onur", "yanlis"), ServerAccounts.FAIL_WRONG_PASSWORD)
	check_eq(ask.call("Ali", "sifre2"), ServerCore.CHECK_NEW)
	check_eq(ask.call("A", "sifre2"), ServerAccounts.FAIL_BAD_NAME)
	check_eq(ask.call("Ali", "12"), ServerAccounts.FAIL_BAD_PASSWORD)
	check(not core.accounts.has_user("Ali"), "denetim hesap açmaz")
	var old := _hello(core, "Onur", "sifre1")
	old["t"] = "check"
	old["save_version"] = 1
	check_eq(str(_send(core, 51, old)[0]["msg"]["result"]), ServerCore.FAIL_PROTOCOL)
	var n := core.db.world.size_def(core.db.world.default_multiplayer_size).spawn_order.size()
	for i in n - 1:
		_send(core, 10 + i, _hello(core, "Oyuncu%d" % i, "sifre1"))
	check_eq(core.world.players.size(), n)
	check_eq(ask.call("Fazla", "sifre1"), ServerCore.FAIL_WORLD_FULL, "yer yoksa yeni ad giremez")
	check_eq(ask.call("Onur", "sifre1"), ServerCore.CHECK_OK, "dolu dünyada var olan oyuncu girer")


## Şifre tahminine sınır: LOGIN_TRIES yanlıştan sonra o ad LOGIN_LOCK_SEC gerçek saniye kilitli (doğru şifre de);
## süre dolunca doğru şifre girer, sayaç sıfırlanır. Başka ad etkilenmez.
func test_too_many_wrong_passwords_lock_the_name() -> void:
	var core := _core()
	_send(core, 1, _hello(core, "Onur", "sifre1"))
	_send(core, 2, _hello(core, "Ali", "sifre2"))
	var ask := func(name: String, password: String, now: float) -> String:
		var msg := _hello(core, name, password)
		msg["t"] = "check"
		return str(_send(core, 50, msg, now)[0]["msg"]["result"])
	for i in ServerCore.LOGIN_TRIES:
		check_eq(ask.call("Onur", "yanlis%d" % i, 1000.0), ServerAccounts.FAIL_WRONG_PASSWORD)
	check_eq(ask.call("Onur", "sifre1", 1001.0), ServerCore.FAIL_TOO_MANY_TRIES, "kilitliyken doğru şifre de denetlenmez")
	var out := _send(core, 3, _hello(core, "Onur", "sifre1"), 1001.0)
	check_eq(_types(out), ["error", "close"], "giriş de kilitli")
	check_eq(str(out[0]["msg"]["code"]), ServerCore.FAIL_TOO_MANY_TRIES)
	check_eq(ask.call("Ali", "sifre2", 1001.0), ServerCore.CHECK_OK, "başka ad etkilenmez")
	check_eq(ask.call("Onur", "sifre1", 1000.0 + ServerCore.LOGIN_LOCK_SEC + 1.0), ServerCore.CHECK_OK, "süre dolunca girer")
	check_eq(ask.call("Onur", "yanlis", 1100.0), ServerAccounts.FAIL_WRONG_PASSWORD, "sayaç sıfırlandı: hemen kilit yok")


func test_admin_reset_password() -> void:
	var a := ServerAccounts.new()
	a.register("Onur", "sifre1", 1)
	check_eq(a.set_password("onur", "123"), ServerAccounts.FAIL_BAD_PASSWORD)
	check_eq(a.set_password("Yok", "yenisifre"), ServerAccounts.FAIL_BAD_LOGIN)
	check_eq(a.set_password(" ONUR ", "yenisifre"), ServerAccounts.RESULT_OK)
	check_eq(a.login("Onur", "sifre1"), 0, "eski şifre geçmez")
	check_eq(a.login("Onur", "yenisifre"), 1)


func test_client_url_normalized() -> void:
	check_eq(_norm("100.101.102.103"), "ws://100.101.102.103:7777")
	check_eq(_norm(" ws://100.1.2.3:7777 "), "ws://100.1.2.3:7777")
	check_eq(_norm("192.168.1.20:8000"), "ws://192.168.1.20:8000")
	check_eq(_norm("http://ornek.com"), "ws://ornek.com:7777")
	check_eq(_norm("https://ornek.com"), "wss://ornek.com:7777")
	check_eq(_norm(""), "ws://127.0.0.1:7777")


func _norm(text: String) -> String:
	var script: GDScript = load("res://scripts/ui/title_screen.gd")
	return script.call("normalize_url", text)


func test_new_world_timers_use_server_speed() -> void:
	# Sunucu hızı dünya kurulurken verilir: ilk oyuncunun koruması ve beylik büyümesi de o hızla.
	var core := _core()
	_send(core, 1, _hello(core, "Onur", "sifre1"), 1000.0)
	_send(core, 2, _hello(core, "Ali", "sifre2"), 1000.0)
	check_eq(core.world.speed, 2)
	var expected := Pvp.protection_seconds(core.db, core.world)
	check_eq(core.world.players[0].protected_until, 1000.0 + expected, "ilk oyuncu")
	check_eq(core.world.players[1].protected_until, 1000.0 + expected, "ikinci oyuncu")
	for k: String in core.world.sites:
		var site: MapSite = core.world.sites[k]
		if site.is_rival() and site.level < core.db.rivals.max_level:
			check_eq(site.next_level_at, 1000.0 + Rivals.level_up_seconds(core.db, site.level, 2), "beylik büyümesi ×2")


func test_view_shares_public_stats_of_others() -> void:
	# İstatistikler: başka oyuncunun unvanı ve kahramanının adı/deneyimi herkese açık; kaynakları gizli.
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	var tile := World.spawn_tile(db, s)
	var other := GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	other.title_rank = 1
	other.hero_name = "Alp"
	other.hero_xp = 450.0
	var view := ViewBuilder.build(s, s.players[0].id)
	var pd: Dictionary = view["players"][1]
	check_eq(int(pd["title_rank"]), 1)
	check_eq(pd["hero"]["name"], "Alp")
	check_eq(float(pd["hero"]["xp"]), 450.0)
	check(not (pd["villages"][0] as Dictionary).has("resources"), "kaynaklar gizli")
	var warnings := PackedStringArray()
	var client := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(view)), 1000.0, warnings)
	check_eq(client.players[1].hero_xp, 450.0)
	check_eq(Hero.level_for_xp(db, client.players[1].hero_xp), Hero.level_for_xp(db, 450.0))
	check(client.players[1].title_rank >= 1)


func test_team_mode_info_and_join() -> void:
	var core := ServerCore.new(real_db(), ServerAccounts.new(), null, 2, 25, "2v2")
	var info := _send(core, 9, {"t": "info"})
	check_eq(_types(info), ["info"])
	var msg: Dictionary = info[0]["msg"]
	check_eq(msg["team_mode"], "2v2")
	check(not msg["world"], "dünya henüz yok")
	check_eq((msg["teams"] as Array).size(), 2)
	check_eq(int(msg["max_players"]), 4)
	var hello := _hello(core, "Onur", "sifre1")
	hello["team"] = 1
	check(_types(_send(core, 1, hello)).has("welcome"))
	check_eq(core.world.team_mode, "2v2")
	check_eq(Alliances.of(core.world, 1), core.world.alliances[1], "kurucu seçtiği takımda")
	hello = _hello(core, "Ali", "sifre2")
	hello["team"] = 1
	check(_types(_send(core, 2, hello)).has("welcome"))
	check(Alliances.are_allied(core.world, 1, 2))
	hello = _hello(core, "Veli", "sifre3")
	hello["team"] = 1
	var out := _send(core, 3, hello)
	check_eq(out[0]["msg"]["code"], ServerCore.FAIL_TEAM, "dolu takım")
	hello = _hello(core, "Veli", "sifre3")   # takım seçmeyen boş olan ilk takıma girer
	check(_types(_send(core, 3, hello)).has("welcome"))
	check_eq(Alliances.index_of(core.world, Alliances.of(core.world, 3).id), 0)
	msg = _send(core, 9, {"t": "info"})[0]["msg"]
	check(msg["world"])
	check_eq(msg["teams"][1]["members"], ["Onur", "Ali"])
	check_eq(msg["teams"][0]["members"], ["Veli"])


func test_support_reaches_host_view() -> void:
	var core := _core()
	_send(core, 1, _hello(core, "Onur", "sifre1"))
	_send(core, 2, _hello(core, "Ali", "sifre2"))
	make_team(core.world, [1, 2])
	var own := core.world.players[0].villages[0]
	var host := core.world.players[1].villages[0]
	own.troops["kilic"] = 8
	var out := _send(core, 1, {"t": "cmd", "id": 3, "cmd": "send", "args": {"type": "support", "x": host.x, "y": host.y,
			"troops": {"kilic": 8}, "with_hero": false, "village": own.id}})
	check(out[0]["msg"]["result"]["ok"], str(out[0]))
	var arrival: float = core.world.players[0].moves[0].end_time
	out = core.tick(arrival + 1.0)
	check_eq(host.support.size(), 1, "destek vardı")
	var host_view := {}
	var owner_view := {}
	for o in out:
		if o.has("msg") and o["msg"]["t"] == "view":
			if int(o["conn"]) == 2:
				host_view = o["msg"]["state"]
			else:
				owner_view = o["msg"]["state"]
	check(not host_view.is_empty(), "ev sahibi (müttefik) görüntü alır")
	check_eq(host_view["players"][0]["villages"][0]["support"].size(), 1)
	check(not owner_view.is_empty(), "sahibi görüntü alır")
	check_eq(owner_view["players"][1]["villages"][0]["support"].size(), 1, "sahibi desteğini müttefik köyünde görür")


func test_first_player_builds_world_with_chosen_size() -> void:
	var accounts := ServerAccounts.new()
	var core := ServerCore.new(real_db(), accounts, null, 5, 51)
	core.handle_message(1, JSON.stringify(_hello(core, "Onur", "sifre1")), 1000.0)
	check(core.world != null)
	check_eq(core.world.map_size, 51)
	check_eq(core.world.speed, 5)


func test_server_settings_resolve() -> void:
	var db := real_db()
	var warnings := PackedStringArray()
	var s := ServerSettings.resolve(db, {}, {}, warnings)
	check_eq(s, {"speed": db.balance.multiplayer_default_speed, "map_size": db.world.default_multiplayer_size,
			"team_mode": TeamsDef.FFA, "bots": 0})
	s = ServerSettings.resolve(db, {"map": "51", "teams": "3v3"}, {"speed": 10, "map_size": 25, "team_mode": "2v2"},
			warnings)
	check_eq(s, {"speed": 10, "map_size": 51, "team_mode": "3v3", "bots": 0}, "komut satırı saklananı geçer")
	check_eq(ServerSettings.resolve(db, {}, {"team_mode": "2v2"}, warnings)["team_mode"], "2v2", "saklanan mod")
	check_eq(warnings.size(), 0)
	check_eq(ServerSettings.resolve(db, {"teams": "9v9"}, {}, warnings)["team_mode"], TeamsDef.FFA, "bilinmeyen mod")
	check_eq(warnings.size(), 1)
	warnings.clear()
	s = ServerSettings.resolve(db, {"map": "15"}, {}, warnings)
	check_eq(s["map_size"], db.world.default_multiplayer_size, "15×15 çevrimiçide yok")
	check_eq(warnings.size(), 1)
