extends TestCase
## Saray, seçkin birlikler ve hükümdarlar (Görkem'in isteği, 2026-12-11; CLAUDE.md §4.39).


func _state(db: GameDb, civ: String, palace: int) -> GameStateData:
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_SINGLE, 1, 0, civ)
	s.raid_enabled = false
	s.round_over = true
	s.building_levels["saray"] = palace
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in db.resource_ids:
		s.resources[res_id] = 10000.0
	return s


func test_data() -> void:
	var db := real_db()
	check_eq(db.rulers.ids_of("osmanli"), ["osman_gazi", "fatih", "yavuz", "kanuni"] as Array[String])
	check_eq(db.rulers.ids_of("roma"), ["caesar", "augustus", "traianus", "marcus_aurelius"] as Array[String])
	check(db.buildings["saray"].capital_only)
	check_eq(Rulers.unlock_level(db), 5)
	check_eq(Training.units_trained_at(db, "saray", "osmanli"), ["yeniceri"] as Array[String])
	check_eq(Training.units_trained_at(db, "saray", "roma"), ["praetorianus"] as Array[String])
	check_eq(db.unit_role("praetorianus"), "yeniceri")
	for ruler_id in db.rulers.ids:
		check(db.visuals.portraits.has(VisualsDef.RULER_PORTRAIT_PREFIX + ruler_id), "%s portresi" % ruler_id)
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors)
	files["rulers"]["rulers"]["fatih"]["effects"].append({"type": "ucmak", "value": 1})
	check_error_contains(GameDb.from_dicts(files).errors, ["fatih", "ucmak"] as Array[String])
	files = GameDb.read_files("res://data", errors)
	files["rulers"]["rulers"]["fatih"]["civ"] = "pers"
	check_error_contains(GameDb.from_dicts(files).errors, ["fatih", "pers"] as Array[String])


func test_palace_only_in_capital() -> void:
	var db := real_db()
	var s := _state(db, "osmanli", 0)
	s.building_levels["konak"] = 10
	check_eq(Construction.check_building_upgrade(db, s, "saray"), Construction.RESULT_OK)
	var other := Villages.add_village(db, s, 2, 2)
	s.use_village(other)
	other.building_levels["konak"] = 10
	for res_id in db.resource_ids:
		other.resources[res_id] = 5000.0
	check_eq(Construction.check_building_upgrade(db, s, "saray"), Construction.FAIL_CAPITAL_ONLY)


func test_training_a_ruler() -> void:
	var db := real_db()
	var s := _state(db, "osmanli", 4)
	check_eq(Rulers.check(db, s, "fatih"), Rulers.FAIL_LEVEL)
	s.building_levels["saray"] = 5
	check_eq(Rulers.check(db, s, "caesar"), Rulers.FAIL_INVALID, "başka medeniyetin hükümdarı")
	check_eq(Rulers.start(db, s, "fatih", 1000.0), Rulers.RESULT_OK)
	check_approx(s.resources["wood"], 10000.0 - db.rulers.cost_each, 0.001, "bedel başkentten")
	check_eq(Rulers.check(db, s, "yavuz"), Rulers.FAIL_BUSY)
	var events := Simulation.advance(db, s, 1000.0 + Rulers.time(db, s) + 1.0)
	var got := false
	for e in events:
		got = got or e["type"] == Simulation.EVENT_RULER
	check(got, "olay")
	check_eq(s.rulers, ["fatih"] as Array[String])
	check(s.ruler_job == null)
	check_eq(Rulers.check(db, s, "fatih"), Rulers.FAIL_CURRENT)
	# İptal tam iade, sahip olunan kalır.
	var before := s.resources["iron"]
	check_eq(Rulers.start(db, s, "kanuni", s.last), Rulers.RESULT_OK)
	check(Rulers.cancel(db, s))
	check_approx(s.resources["iron"], before, 0.001)
	check_eq(s.rulers, ["fatih"] as Array[String], "iptalde sahip olunan kalır")
	# İkinci hükümdar birincinin yanına katılır (Görkem'in kararı, 2026-12-11: hepsine sahip olunur).
	check_eq(Rulers.start(db, s, "kanuni", s.last), Rulers.RESULT_OK)
	Simulation.advance(db, s, s.last + Rulers.time(db, s) + 1.0)
	check_eq(s.rulers, ["fatih", "kanuni"] as Array[String])


func test_effects() -> void:
	var db := real_db()
	var plain := _state(db, "osmanli", 5)
	var s := _state(db, "osmanli", 5)
	s.rulers = ["yavuz"] as Array[String]
	check_approx(Research.battle_factor(db, s, "mizrakci", true) - Research.battle_factor(db, plain, "mizrakci", true), 0.12)
	var troops: Dictionary[String, int] = {"mizrakci": 10}
	check_approx(Expeditions.travel_time(db, s, troops, 3, 0), Expeditions.travel_time(db, plain, troops, 3, 0) / 1.15, 0.01)
	s.rulers = ["kanuni"] as Array[String]
	check_approx(Economy.upkeep_per_hour(db, s), Economy.upkeep_per_hour(db, plain) * 0.9, 0.0001)
	check_approx(float(Raids.village_defense(db, s)["bonus"]) - float(Raids.village_defense(db, plain)["bonus"]), 0.12)
	s.rulers = ["osman_gazi"] as Array[String]
	check_approx(Economy.production_bonus(db, s).get("wood", 0.0) - Economy.production_bonus(db, plain).get("wood", 0.0), 0.08)
	check_approx(Training.unit_time(db, s, "gocer"), Training.unit_time(db, plain, "gocer") * 0.75)
	var r := _state(db, "roma", 5)
	var r_plain := _state(db, "roma", 5)
	r.rulers = ["augustus"] as Array[String]
	check_approx(Construction.build_time_factor(db, r), Construction.build_time_factor(db, r_plain) * 0.9)
	r.rulers = ["marcus_aurelius"] as Array[String]
	check_approx(Combat.heal_ratio(db, r) - Combat.heal_ratio(db, r_plain), 0.1)
	# Birden çok hükümdarın etkileri toplanır: Caesar (saldırı +%12) + Traianus (surlu hedefe +%15 vb.).
	var both := _state(db, "osmanli", 5)
	both.rulers = ["yavuz", "kanuni"] as Array[String]
	check_approx(Research.battle_factor(db, both, "mizrakci", true) - Research.battle_factor(db, plain, "mizrakci", true), 0.12)
	check_approx(Economy.upkeep_per_hour(db, both), Economy.upkeep_per_hour(db, plain) * 0.9, 0.0001)


func test_save_round_trip_and_migration() -> void:
	var db := real_db()
	var s := _state(db, "roma", 5)
	s.rulers = ["caesar"] as Array[String]
	Rulers.start(db, s, "augustus", 1000.0)
	var d := SaveCodec.encode(s)
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(back.rulers, ["caesar"] as Array[String])
	check(back.ruler_job != null and back.ruler_job.ruler_id == "augustus")
	# Başka medeniyetin hükümdarı okunmaz.
	d["players"][0]["ruler"]["owned"] = ["fatih"]
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	check(back.rulers.is_empty())
	# v40 biçimi: tek hükümdar "id" → sahip olunanlar.
	d["players"][0]["ruler"] = {"id": "traianus", "job": null}
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(back.rulers, ["traianus"] as Array[String])
	# v38 kaydında hükümdar yok.
	d = SaveCodec.encode(_state(db, "osmanli", 0))
	d["version"] = 38
	d["players"][0].erase("ruler")
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	check(back.rulers.is_empty())
	check(back.ruler_job == null)
