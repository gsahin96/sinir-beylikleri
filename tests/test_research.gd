extends TestCase
## Silahhane: donanım araştırması (maliyet, süre, sınırlar, kuyruk, iptal), savaşa etkisi ve kayıt v5.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## Kışla 1 ve Silahhane seviyesi verilen durum (hız ×1).
func _state(armory_level: int = 1) -> GameStateData:
	var s := new_state(1000.0)
	s.building_levels["kisla"] = 1
	s.building_levels["silahhane"] = armory_level
	return s


func test_rules_come_from_data() -> void:
	var db := real_db()
	check_eq(Research.building(db).id, "silahhane")
	check_eq(Research.max_level(db), 10)
	var s := _state(3)
	check_eq(Research.level_cap(db, s), 3, "donanım seviyesi Silahhane seviyesini aşamaz")
	s.building_levels["silahhane"] = 10
	check_eq(Research.level_cap(db, s), 10)
	var levels := new_state().unit_levels
	for unit_id in db.unit_ids:
		check_eq(levels.get(unit_id), 0, "her birimin donanımı 0'dan başlar: " + unit_id)


func test_cost_and_time_by_level() -> void:
	var db := real_db()
	var s := _state()
	check_eq(Research.cost(db, s, "mizrakci"), {"wood": 285, "clay": 225, "iron": 120, "crop": 120} as Dictionary[String, int],
			"birlik maliyeti × 3")
	check_approx(Research.time(db, s, "mizrakci"), 1800.0, 0.001, "eğitim süresi × 2")
	s.unit_levels["mizrakci"] = 1
	# × 3 × 1,3 = × 3,9 → 370,5 / 292,5 / 156 / 156, 5'e yuvarlanır
	check_eq(Research.cost(db, s, "mizrakci"), {"wood": 370, "clay": 295, "iron": 155, "crop": 155} as Dictionary[String, int])
	check_approx(Research.time(db, s, "mizrakci"), 2340.0, 0.001)
	s.unit_levels["akinci"] = 9
	check_eq(Research.cost(db, s, "akinci")["iron"], 10815, "Akıncı 9→10 demiri depo 10'a sığar")
	check(Research.cost(db, s, "akinci")["iron"] <= 11800)
	s.speed = 25
	check_approx(Research.time(db, s, "mizrakci"), 2340.0 / 25.0, 0.001, "oyun hızı uygulanır")


func test_checks() -> void:
	var db := real_db()
	var s := _state(0)
	check_eq(Research.check(db, s, "mizrakci"), Research.FAIL_BUILDING_LEVEL, "Silahhane yok")
	s.building_levels["silahhane"] = 1
	check_eq(Research.check(db, s, "mizrakci"), Research.RESULT_OK)
	check_eq(Research.check(db, s, "kilic"), Research.FAIL_LOCKED, "kilitli birlik güçlendirilemez")
	check_eq(Research.check(db, s, "ayi"), Research.FAIL_INVALID, "NPC")
	s.unit_levels["mizrakci"] = 1
	check_eq(Research.check(db, s, "mizrakci"), Research.FAIL_BUILDING_LEVEL, "seviye 1 Silahhane 1'le sınırlı")
	s.building_levels["silahhane"] = 10
	s.unit_levels["mizrakci"] = 10
	check_eq(Research.check(db, s, "mizrakci"), Research.FAIL_MAX_LEVEL)
	s.unit_levels["mizrakci"] = 5
	check_eq(Research.check(db, s, "mizrakci"), Research.FAIL_CAPACITY, "≈1.060 kereste depo 0 (800) kapasitesine sığmaz")
	s.unit_levels["mizrakci"] = 1
	s.resources["wood"] = 100.0
	check_eq(Research.check(db, s, "mizrakci"), Research.FAIL_RESOURCES)


func test_start_is_single_and_cancel_refunds() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["kisla"] = 2
	check_eq(Research.start(db, s, "mizrakci", 1000.0), Research.RESULT_OK)
	check_approx(s.resources["wood"], 750.0 - 285.0)
	check_eq(s.research.to_level, 1)
	check_approx(s.research.end_time, 1000.0 + 1800.0)
	check_eq(Research.check(db, s, "gozcu"), Research.FAIL_BUSY, "aynı anda tek araştırma")
	check(Research.cancel(db, s), "iptal")
	check(s.research == null)
	check_approx(s.resources["wood"], 750.0, 0.0001, "tam iade")
	check(not Research.cancel(db, s), "iptal edilecek araştırma yok")


func test_research_completes_in_simulation() -> void:
	var db := real_db()
	var s := _state()
	Research.start(db, s, "mizrakci", 1000.0)
	var events := Simulation.advance(db, s, 1000.0 + 1800.0 + 1.0)
	var done := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RESEARCH_FINISHED)
	check_eq(done.size(), 1)
	check_eq(s.unit_levels["mizrakci"], 1)
	check(s.research == null)
	check_approx(Research.stat_factor(db, s, "mizrakci"), 1.02)
	check_approx(Research.stat_factor(db, s, "eskiya"), 1.0, 0.0001, "NPC birlikleri güçlenmez")


func test_research_runs_in_parallel_with_construction_and_training() -> void:
	var db := real_db()
	var s := _state()
	Construction.start_building_upgrade(db, s, "depo", 1000.0)
	Training.start(db, s, "mizrakci", 1, 1000.0)
	check_eq(Research.start(db, s, "mizrakci", 1000.0), Research.RESULT_OK, "diğer kuyruklar engellemez")


func test_factors_raise_attack_and_defense() -> void:
	var db := real_db()
	var base := Combat.fight(db, _troops({"kilic": 10}), _troops({"eskiya": 10}))
	check_approx(base["attack"], 450.0)
	var boosted := Combat.fight(db, _troops({"kilic": 10}), _troops({"eskiya": 10}), 1.0, 0.0,
			{"kilic": 1.1} as Dictionary[String, float])
	check_approx(boosted["attack"], 495.0, 0.0001, "saldırı × 1,1")
	check_approx(boosted["defense"], 200.0, 0.0001, "NPC savunması değişmez")
	var defended := Combat.fight(db, _troops({"eskiya": 3}), _troops({"mizrakci": 10}), 1.0, 10.0, {},
			{"mizrakci": 1.2} as Dictionary[String, float])
	check_approx(defended["defense"], 10.0 + 10 * 35 * 1.2, 0.0001, "savunma × 1,2, sabit savunma değişmez")


func test_upgrades_apply_to_expeditions() -> void:
	var db := real_db()
	var s := _state()
	var camp := MapSite.new()
	camp.kind = MapSite.KIND_CAMP
	camp.level = 1
	camp.x = 3
	camp.y = 0
	camp.base_troops = {"eskiya": 10}
	camp.troops = {"eskiya": 10}
	camp.stash = {"wood": 0.0, "clay": 0.0, "iron": 0.0, "crop": 0.0}
	camp.last = 1000.0
	s.sites = {camp.key(): camp}
	s.building_levels["kisla"] = 3
	s.troops["kilic"] = 10
	s.unit_levels["kilic"] = 10  # × 1,2
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"kilic": 10}), 1000.0)
	Simulation.advance(db, s, s.moves[0].end_time + 0.001)
	check_eq(int(s.reports[0]["attack"]), 540, "10 × 45 × 1,2")


func test_upgrades_apply_to_raid_defense() -> void:
	var db := real_db()
	var s := _state()
	s.raid_enabled = true
	s.troops["mizrakci"] = 10
	s.unit_levels["mizrakci"] = 5  # × 1,1
	Simulation.advance(db, s, raid_arrival(db, s) + 1.0)
	var report := s.reports[0]
	check_eq(report["kind"], Expeditions.REPORT_DEFENSE)
	check_eq(int(report["defense"]), roundi(10.0 + 10 * 35 * 1.1), "köy taban savunması + 10 × 35 × 1,1")


func test_save_v5_round_trip_and_v4_migration() -> void:
	var db := real_db()
	var s := _state()
	s.unit_levels["mizrakci"] = 2
	s.building_levels["silahhane"] = 3
	Research.start(db, s, "mizrakci", 1000.0)
	var text := JSON.stringify(SaveCodec.encode(s), "", false, true)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1500.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check(SaveCodec.CURRENT_VERSION >= 5, "v5 veya sonrası")
	check_eq(loaded.unit_levels["mizrakci"], 2)
	check(loaded.research != null, "süren araştırma korunur")
	check_eq(loaded.research.to_level, 3)
	check_approx(loaded.research.end_time, s.research.end_time)

	var old := SaveCodec.encode(new_state())
	old = flatten_villages(old)
	old["version"] = 4
	old.erase("unit_levels")
	old.erase("research")
	warnings.clear()
	var migrated := SaveCodec.decode(db, old, 2000.0, warnings)
	check(warnings.is_empty(), "göç uyarısız olmalı: %s" % warnings)
	check_eq(migrated.unit_levels["akinci"], 0)
	check(migrated.research == null)


func test_invalid_research_is_refunded() -> void:
	var db := real_db()
	var s := _state()
	Research.start(db, s, "mizrakci", 1000.0)
	var d := SaveCodec.encode(s)
	d["players"][0]["research"]["to_level"] = 4  # mevcut seviye 0 → yalnızca 1 geçerli
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1500.0, warnings)
	check(loaded.research == null)
	check_approx(loaded.resources["wood"], 750.0, 0.0001, "bedel iade edilir")
	check(not warnings.is_empty())


func test_research_data_is_validated() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	var fx: Dictionary = files["buildings"]["buildings"]["silahhane"]["effects"]
	fx["unit_upgrades"]["cost_grwoth"] = 1.3
	files["buildings"]["buildings"]["kisla"]["effects"]["unit_upgrades"] = fx["unit_upgrades"].duplicate()
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["silahhane.effects.unit_upgrades.cost_grwoth", "bilinmeyen alan"])
	check_error_contains(db.errors, ["unit_upgrades", "en fazla bir binada"])


## İptal bedeli ödeyen köye iade edilir, o an açık köye değil (2026-12-18; önceden kervansız taşınıyordu). Kayıtta da.
func test_cancel_refunds_paying_village() -> void:
	var db := real_db()
	var s := _state()
	var home := s.village
	var other := Villages.add_village(db, s, 3, 3)
	check_eq(Research.start(db, s, "mizrakci", s.last), Research.RESULT_OK)
	var paid := home.resources["wood"]
	s = SaveCodec.decode(db, SaveCodec.encode(s), s.last, PackedStringArray())
	home = s.village_by_id(home.id)
	other = s.village_by_id(other.id)
	var other_wood := other.resources["wood"]
	s.use_village(other)
	check(Research.cancel(db, s))
	check(home.resources["wood"] > paid, "iade ödeyen köye")
	check_eq(other.resources["wood"], other_wood, "açık köy değişmez")
	check(s.village == other, "bağlam geri konur")
