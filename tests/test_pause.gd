extends TestCase
## Oyunu durdurma (Görkem'in isteği ve kararları, 2026-12-13; bkz. Pause): zaman durur, her şey kilitli; çevrimiçide
## yalnızca kurucu durdurur ve devam ettirir.


func _single() -> GameStateData:
	var s := new_state()
	return s


func test_pause_freezes_time_and_resume_continues_from_there() -> void:
	var db := real_db()
	var s := _single()
	var offset := 0.0
	var start := s.last
	check(not Pause.is_paused(s))
	check_eq(Pause.pause(s, start + 10.0), Pause.RESULT_OK)
	check(Pause.is_paused(s))
	check_eq(Pause.pause(s, start + 20.0), Pause.FAIL_NO_CHANGE, "zaten durdurulmuş")
	check_approx(Pause.game_time(s, start + 5000.0, offset), start + 10.0, 0.001, "saat durduğu anda kalır")
	# 5000 sn sonra devam: saat durduğu andan sürer.
	offset = Pause.resume(s, start + 5000.0, offset)
	check(not Pause.is_paused(s))
	check_approx(Pause.game_time(s, start + 5000.0, offset), start + 10.0, 0.001)
	check_approx(Pause.game_time(s, start + 5060.0, offset), start + 70.0, 0.001)
	check_approx(Pause.resume(s, start + 6000.0, offset), offset, 0.001, "durdurulmamışsa kayma aynı")
	var _db := db


func test_paused_state_does_not_advance() -> void:
	var db := real_db()
	var s := _single()
	check_eq(Construction.start_field_upgrade(db, s, 0, s.last), Construction.RESULT_OK)
	var end: float = s.job_in(GameStateData.SLOT_FIELD).end_time
	Pause.pause(s, s.last)
	var frozen := Pause.game_time(s, end + 99999.0, 0.0)
	Simulation.advance(db, s, frozen)
	check(s.job_in(GameStateData.SLOT_FIELD) != null, "durdurulmuşken inşaat bitmez")


func test_commands_locked_while_paused() -> void:
	var db := real_db()
	var s := _single()
	Pause.pause(s, s.last)
	var result := Commands.execute(db, s, s.player.id, "upgrade_field", {"index": 0}, s.last)
	check(not result["ok"])
	check_eq(result["code"], Pause.FAIL_PAUSED)
	check(Commands.execute(db, s, s.player.id, "mark_reports_read", {}, s.last)["code"] != Pause.FAIL_PAUSED,
			"görünüş komutları serbest")
	check(Commands.execute(db, s, s.player.id, "set_speed", {"speed": 10}, s.last, true)["ok"], "yönetici komutu")
	Pause.resume(s, s.last, 0.0)
	check(Commands.execute(db, s, s.player.id, "upgrade_field", {"index": 0}, s.last)["ok"], "devam edince açılır")


func test_save_round_trip_keeps_pause_and_host() -> void:
	var db := real_db()
	var s := _single()
	Pause.pause(s, s.last + 5.0)
	s.host_player = 1
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, SaveCodec.encode(s), s.last, warnings)
	check_approx(back.paused_at, s.last + 5.0, 0.001)
	check_eq(back.host_player, 1)
	# Eski kayıtta alan yok: akıyor.
	var d := SaveCodec.encode(_single())
	d.erase("paused_at")
	d.erase("host_player")
	back = SaveCodec.decode(db, d, s.last, warnings)
	check(not Pause.is_paused(back))
	check_eq(back.host_player, 0)


func test_host_and_control() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	var tile := World.spawn_tile(db, s)
	GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	check_eq(Pause.host_id(s), s.players[0].id, "kayıtta yoksa ilk insan oyuncu")
	s.host_player = s.players[1].id
	check_eq(Pause.host_id(s), s.players[1].id)
	check(Pause.can_control(s, s.players[1].id))
	check(not Pause.can_control(s, s.players[0].id), "kurucu olmayan durduramaz")
	check(Pause.can_control(_single(), 1), "tek oyunculuda hep")


# --- Sunucu ---

func _core() -> ServerCore:
	return ServerCore.new(real_db(), ServerAccounts.new(), null, 2)


func _hello(core: ServerCore, name: String, password: String, invite: String) -> Dictionary:
	return {"t": "hello", "protocol": ServerCore.PROTOCOL, "data": core.db.fingerprint,
			"save_version": SaveCodec.CURRENT_VERSION, "name": name, "password": password, "invite": invite}


func _send(core: ServerCore, conn: int, msg: Dictionary, now: float) -> Array[Dictionary]:
	return core.handle_message(conn, JSON.stringify(msg), now)


func _result(out: Array[Dictionary]) -> Dictionary:
	for o in out:
		if not o.get("close", false) and str(o["msg"]["t"]) == "result":
			return o["msg"]["result"]
	return {}


func test_server_only_host_pauses_and_world_clock_shifts() -> void:
	var core := _core()
	var codes := core.accounts.create_invites(2)
	_send(core, 1, _hello(core, "Onur", "sifre1", codes[0]), 1000.0)
	_send(core, 2, _hello(core, "Ali", "sifre2", codes[1]), 1000.0)
	check_eq(core.world.host_player, core.world.players[0].id, "dünyayı kuran kurucu")
	var denied := _result(_send(core, 2, {"t": "cmd", "id": 1, "cmd": "pause", "args": {}}, 1100.0))
	check(not denied["ok"])
	check_eq(denied["code"], Pause.FAIL_NOT_HOST)
	var ok := _result(_send(core, 1, {"t": "cmd", "id": 2, "cmd": "pause", "args": {}}, 1100.0))
	check(ok["ok"], str(ok))
	check(Pause.is_paused(core.world))
	check(core.pause_changed, "ağ katmanı hemen kaydetsin")
	check_approx(core.game_now(5000.0), 1100.0, 0.001, "dünyanın saati durdu")
	# Durdurulmuşken oyuncu komutu reddedilir.
	var cmd := _result(_send(core, 2, {"t": "cmd", "id": 3, "cmd": "upgrade_field", "args": {"index": 0}}, 2000.0))
	check_eq(cmd["code"], Pause.FAIL_PAUSED)
	# Görüntülerde durma anı ve dünyanın saati.
	var out := core.tick(3000.0)
	for o in out:
		if not o.get("close", false) and str(o["msg"]["t"]) == "view":
			check_approx(float(o["msg"]["server_time"]), 1100.0, 0.001)
			check_approx(float(o["msg"]["state"]["paused_at"]), 1100.0, 0.001)
	# Devam: dünyanın saati durduğu andan sürer.
	check(_result(_send(core, 1, {"t": "cmd", "id": 4, "cmd": "resume", "args": {}}, 6000.0))["ok"])
	check(not Pause.is_paused(core.world))
	check_approx(core.game_now(6000.0), 1100.0, 0.001)
	check_approx(core.game_now(6060.0), 1160.0, 0.001)
	check_approx(core.world.clock_offset, 1100.0 - 6000.0, 0.001)
