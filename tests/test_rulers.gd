extends TestCase
## Saray, seçkin birlikler ve hükümdarlar (Görkem'in isteği, 2026-12-11; CLAUDE.md §4.39).


func _state(db: GameDb, civ: String, palace: int) -> GameStateData:
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_SINGLE, 1, 0, civ)
	s.raid_enabled = false
	s.round_over = true
	s.gold = 10000.0   # hükümdarın altın bedeli (Gold)
	s.building_levels["saray"] = palace
	for animal: String in s.village.herd:
		s.village.herd[animal] = 0.0   # koyunlar tahıl yer (Livestock); Kanuni yalnızca nüfus ve ordu tüketimini azaltır
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in db.resource_ids:
		s.resources[res_id] = 15000.0
	return s


## Kaynakları yeniden doldurur (hükümdar bedeli her kaynaktan 10.000).
func _refill(db: GameDb, s: GameStateData) -> void:
	for res_id in db.resource_ids:
		s.resources[res_id] = 15000.0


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
	check_approx(s.resources["wood"], 15000.0 - db.rulers.cost_each, 0.001, "bedel başkentten")
	check_eq(db.rulers.cost_each, 10000, "Görkem 2026-12-13: 4.000'den")
	check_approx(db.rulers.train_hours, 8.0, 0.001, "Görkem 2026-12-13: 24 saatten")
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
	_refill(db, s)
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
	# Savaş etkileri yalnızca katıldığı orduda (Görkem'in kararı, 2026-12-13).
	check_approx(Research.battle_factor(db, s, "mizrakci", true) - Research.battle_factor(db, plain, "mizrakci", true), 0.0,
			0.0001, "orduda değilken saldırı etkisi yok")
	var army := Rulers.begin_army(s, ["yavuz"] as Array[String])
	check_approx(Research.battle_factor(db, s, "mizrakci", true) - Research.battle_factor(db, plain, "mizrakci", true), 0.12)
	Rulers.end_army(s, army)
	var troops: Dictionary[String, int] = {"mizrakci": 10}
	check_approx(Expeditions.travel_time(db, s, troops, 3, 0), Expeditions.travel_time(db, plain, troops, 3, 0), 0.01,
			"hükümdarsız ordu hızlanmaz")
	check_approx(Expeditions.travel_time(db, s, troops, 3, 0, false, ["yavuz"] as Array[String]),
			Expeditions.travel_time(db, plain, troops, 3, 0) / 1.15, 0.01)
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
	check_approx(Combat.heal_ratio(db, r) - Combat.heal_ratio(db, r_plain), 0.0, 0.0001, "iyileşme yalnızca orduda")
	army = Rulers.begin_army(r, ["marcus_aurelius"] as Array[String])
	check_approx(Combat.heal_ratio(db, r) - Combat.heal_ratio(db, r_plain), 0.1)
	check_approx(float(Raids.village_defense(db, r)["bonus"]) - float(Raids.village_defense(db, r_plain)["bonus"]), 0.12,
			0.0001, "köy savunması her yerde")
	Rulers.end_army(r, army)
	# Birden çok hükümdarın etkileri toplanır: Caesar (saldırı +%12) + Traianus (surlu hedefe +%15 vb.).
	var both := _state(db, "osmanli", 5)
	both.rulers = ["yavuz", "kanuni"] as Array[String]
	army = Rulers.begin_army(both, both.rulers)
	check_approx(Research.battle_factor(db, both, "mizrakci", true) - Research.battle_factor(db, plain, "mizrakci", true), 0.12)
	Rulers.end_army(both, army)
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


# --- Hükümdar orduyla yürür (Görkem'in kararları, 2026-12-13) ---

## Hükümdarlı oyun: başkentte mızrakçı ve gözcü; (x, y)'de seviyesi 1 oba (savunanlar verilir).
func _army_state(db: GameDb, defenders: Dictionary[String, int]) -> Array:
	var s := _state(db, "osmanli", 5)
	s.rulers = ["yavuz", "kanuni"] as Array[String]
	s.troops["mizrakci"] = 50
	s.troops["gozcu"] = 5
	var site := MapSite.new()
	site.kind = MapSite.KIND_CAMP
	site.x = 3
	site.y = 0
	site.level = 1
	site.troops = defenders.duplicate()
	s.sites[site.key()] = site
	return [s, site]


func test_ruler_joins_only_attacks_from_capital() -> void:
	var db := real_db()
	var pair := _army_state(db, {"eskiya": 1} as Dictionary[String, int])
	var s: GameStateData = pair[0]
	var yavuz: Array[String] = ["yavuz"]
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, {"mizrakci": 5} as Dictionary[String, int],
			false, yavuz), Expeditions.RESULT_OK)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SCOUT, 3, 0, {"gozcu": 2} as Dictionary[String, int],
			false, yavuz), Expeditions.FAIL_RULER_ARMY, "keşfe katılmaz")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, {"gozcu": 2} as Dictionary[String, int],
			false, yavuz), Expeditions.FAIL_RULER_ARMY, "yalnızca gözcülerle gitmez")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, {} as Dictionary[String, int],
			true, yavuz), Expeditions.FAIL_RULER_ARMY, "askersiz (yalnızca kahramanla) gitmez")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, {"mizrakci": 5} as Dictionary[String, int],
			false, ["fatih"] as Array[String]), Expeditions.FAIL_RULER_UNAVAILABLE, "yetiştirilmemiş")
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, {"mizrakci": 5} as Dictionary[String, int],
			1000.0, false, yavuz), Expeditions.RESULT_OK)
	check_eq(s.moves[0].rulers, yavuz)
	check(not Rulers.is_home(s, "yavuz"), "seferde")
	check_eq(Rulers.at_home(s), ["kanuni"] as Array[String])
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, {"mizrakci": 5} as Dictionary[String, int],
			false, yavuz), Expeditions.FAIL_RULER_UNAVAILABLE, "zaten seferde")
	# Başka köyden çıkan sefere katılamaz.
	var other := Villages.add_village(db, s, 2, 2)
	other.troops["mizrakci"] = 10
	s.use_village(other)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, {"mizrakci": 5} as Dictionary[String, int],
			false, ["kanuni"] as Array[String]), Expeditions.FAIL_RULER_ARMY, "yalnızca başkentten")


func test_ruler_speeds_and_strengthens_only_his_army() -> void:
	var db := real_db()
	var pair := _army_state(db, {"eskiya": 1} as Dictionary[String, int])
	var s: GameStateData = pair[0]
	var troops: Dictionary[String, int] = {"mizrakci": 5}
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, troops, 1000.0, false, ["yavuz"] as Array[String])
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, troops, 1000.0)
	var with_ruler := s.moves[0].end_time - s.moves[0].start_time
	var without := s.moves[1].end_time - s.moves[1].start_time
	check_approx(with_ruler, without / 1.15, 0.01, "Yavuz: yalnızca kendi ordusu +%15 hızlı")
	# Bağlam dışarıda temiz kalır.
	check(s.army_rulers.is_empty() and s.army_player == null)
	check_approx(Rulers.bonus(db, s, RulersDef.ATTACK), 0.0, 0.0001)
	check_approx(Rulers.bonus(db, s, RulersDef.UPKEEP), 0.1, 0.0001, "Kanuni'nin tüketim etkisi her yerde")


func test_ruler_returns_after_victory() -> void:
	var db := real_db()
	var pair := _army_state(db, {"eskiya": 1} as Dictionary[String, int])
	var s: GameStateData = pair[0]
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, {"mizrakci": 20} as Dictionary[String, int], 1000.0, false,
			["yavuz"] as Array[String])
	var arrival := s.moves[0].end_time
	Simulation.advance(db, s, arrival + 1.0)
	var report: Dictionary = s.reports[0]
	check(report["win"])
	check_eq(report["rulers"]["joined"], ["yavuz"])
	check(report["rulers"]["fallen"].is_empty(), "zaferde düşmez")
	check_eq(s.moves[0].rulers, ["yavuz"] as Array[String], "dönüşte orduyla")
	Simulation.advance(db, s, s.moves[0].end_time + 1.0)
	check(Rulers.is_home(s, "yavuz"), "başkente döndü")
	check_eq(s.rulers, ["yavuz", "kanuni"] as Array[String])


func test_ruler_falls_with_his_army_and_can_be_trained_again() -> void:
	var db := real_db()
	var pair := _army_state(db, {"eskiya": 200} as Dictionary[String, int])
	var s: GameStateData = pair[0]
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, {"mizrakci": 5} as Dictionary[String, int], 1000.0, false,
			["yavuz"] as Array[String])
	Simulation.advance(db, s, s.moves[0].end_time + 1.0)
	var report: Dictionary = s.reports[0]
	check(not report["win"])
	check_eq(report["rulers"]["fallen"], ["yavuz"])
	check_eq(s.rulers, ["kanuni"] as Array[String], "düşen hükümdar sahip olunanlardan çıkar")
	check(s.moves.is_empty())
	# Sarayda ilk yetiştirmeyle aynı bedel ve süreyle yeniden.
	_refill(db, s)
	check_eq(Rulers.start(db, s, "yavuz", s.last), Rulers.RESULT_OK)
	check_approx(s.ruler_job.duration(), Rulers.time(db, s), 0.01)
	var expected_cost := Rulers.cost(db)
	expected_cost[Gold.ID] = db.rulers.gold_cost
	check_eq(s.ruler_job.cost, expected_cost, "bedel ve altın")


func test_ruler_in_save_and_command() -> void:
	var db := real_db()
	var pair := _army_state(db, {"eskiya": 1} as Dictionary[String, int])
	var s: GameStateData = pair[0]
	var result := Commands.execute(db, s, s.player.id, "send", {"type": "attack", "x": 3, "y": 0,
			"troops": {"mizrakci": 5}, "with_hero": false, "rulers": ["yavuz"]}, 1000.0)
	check(result["ok"], str(result))
	check_eq(s.moves[0].rulers, ["yavuz"] as Array[String])
	check(not Commands.execute(db, s, s.player.id, "send", {"type": "attack", "x": 3, "y": 0,
			"troops": {"mizrakci": 5}, "with_hero": false, "rulers": "yavuz"}, 1000.0)["ok"], "liste olmalı")
	var warnings := PackedStringArray()
	var d := SaveCodec.encode(s)
	var back := SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(back.moves[0].rulers, ["yavuz"] as Array[String])
	# Sahip olunmayan hükümdar seferden atılır.
	d["players"][0]["ruler"]["owned"] = ["kanuni"]
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	check(back.moves[0].rulers.is_empty())
	check(SaveCodec.CURRENT_VERSION >= 43)
