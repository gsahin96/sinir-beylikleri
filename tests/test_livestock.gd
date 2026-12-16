extends TestCase
## Hayvancılık (Görkem'in isteği ve sayıları, 2026-12-16; data/livestock.json, core/Livestock): doğum ve mevsim,
## kapasite, kış yemi ve açlık sırası, bonuslar, at ve öküz bedeli, satış, yağma payı, kayıt v54.


func _herd(s: GameStateData, koyun: float, sigir: float, at: float) -> void:
	s.village.herd["koyun"] = koyun
	s.village.herd["sigir"] = sigir
	s.village.herd["at"] = at


func _at_day(s: GameStateData, day: float) -> GameStateData:
	s.round_elapsed_days = day
	return s


func test_data() -> void:
	var db := real_db()
	check_eq(db.livestock.ids, ["koyun", "sigir", "at"] as Array[String])
	check_eq(Livestock.housing(db, "koyun"), "agil")
	check_eq(Livestock.housing(db, "sigir"), "agil")
	check_eq(Livestock.housing(db, "at"), "ahir")
	check_eq(db.buildings["agil"].requires, {"konak": 2} as Dictionary[String, int])
	check_eq(db.units["akinci"].animals, {"at": 1} as Dictionary[String, int])
	check_eq(db.units["eques"].animals, {"at": 1} as Dictionary[String, int])
	check_eq(db.units["kocbasi"].animals, {"sigir": 2} as Dictionary[String, int])
	check_eq(db.units["tosekiki"].animals, {"sigir": 4} as Dictionary[String, int])
	check(db.units["mizrakci"].animals.is_empty())
	check_eq(str(db.civilizations.building_names["roma"].get("agil", "")), "Ovile")


func test_new_village_starts_with_small_herd() -> void:
	var db := real_db()
	var v := VillageState.create(db, 2, 3, 3, false)
	check_approx(v.herd["koyun"], 10.0)
	check_approx(v.herd["sigir"], 4.0)
	check_approx(v.herd["at"], 0.0)


func test_births_follow_building_level_season_and_capacity() -> void:
	var db := real_db()
	var s := _at_day(new_state(), 0.0)   # ilkbahar ×2
	check_approx(Livestock.births_per_hour(db, s, "koyun"), 1.0, 0.0001, "köy otlağı 0,5 × ilkbahar 2")
	check_approx(Livestock.births_per_hour(db, s, "at"), 0.0, 0.0001, "Ahır yoksa at doğmaz")
	check_eq(Livestock.capacity(db, s, "at"), 0)
	s.building_levels["agil"] = 5
	s.building_levels["ahir"] = 1
	check_approx(Livestock.births_per_hour(db, s, "koyun"), 6.0)
	check_approx(Livestock.births_per_hour(db, s, "sigir"), 2.4)
	check_approx(Livestock.births_per_hour(db, s, "at"), 1.2)
	_at_day(s, 25.0)   # kış ×0,3
	check_approx(Livestock.births_per_hour(db, s, "koyun"), 0.9)
	_at_day(s, 10.0)   # yaz ×1
	s.speed = 25
	check_approx(Livestock.births_per_hour(db, s, "at"), 0.6 * 25)
	s.speed = 1
	Economy.accumulate(db, s, 3600.0 * 10)
	check_approx(s.village.herd["koyun"], 30.0, 0.001, "10 saatte 3 × 10")
	check_approx(s.village.herd["at"], 6.0, 0.001)
	Economy.accumulate(db, s, 3600.0 * 1000)
	check_approx(s.village.herd["koyun"], 160.0, 0.001, "Ağıl 5 kapasitesi")
	check_approx(s.village.herd["sigir"], 60.0, 0.001)
	check_approx(s.village.herd["at"], 20.0, 0.001, "Ahır 1 kapasitesi")


func test_herd_above_capacity_does_not_grow_or_die() -> void:
	var db := real_db()
	var s := new_state()
	_herd(s, 50.0, 0.0, 0.0)   # köy otlağı 20
	Economy.accumulate(db, s, 3600.0 * 10)
	check_approx(s.village.herd["koyun"], 50.0)


func test_bonuses_reduce_upkeep_and_raise_crop() -> void:
	var db := real_db()
	var s := _at_day(new_state(), 0.0)
	var upkeep := Economy.upkeep_per_hour(db, s)
	var crop := Economy.production_per_hour(db, s)["crop"]
	_herd(s, 39.0, 25.0, 0.0)
	check_approx(Livestock.upkeep_reduction(db, s), 0.03, 0.00001, "39 koyun → 3 × %1")
	check_approx(Livestock.production_bonus(db, s).get("crop", 0.0), 0.02, 0.00001, "25 sığır → 2 × %1")
	check_approx(Economy.upkeep_per_hour(db, s), upkeep * 0.97, 0.0001)
	check(Economy.production_per_hour(db, s)["crop"] > crop, "sığır tahılı artırır")
	var parts: Array = Economy.production_breakdown(db, s)["crop"]
	check(parts.any(func(p: Dictionary) -> bool: return p["source"] == Economy.SOURCE_HERD), "dökümde sürü satırı")
	_herd(s, 400.0, 400.0, 0.0)
	check_approx(Livestock.upkeep_reduction(db, s), 0.10, 0.00001, "en çok %10")
	check_approx(Livestock.production_bonus(db, s)["crop"], 0.10, 0.00001, "en çok %10")


func test_animals_eat_crop_only_in_winter() -> void:
	var db := real_db()
	var s := _at_day(new_state(), 10.0)
	var summer := Economy.upkeep_per_hour(db, s)
	_herd(s, 100.0, 20.0, 10.0)
	check_approx(Livestock.feed_per_hour(db, s), 0.0, 0.00001, "yazın otlarlar")
	_at_day(s, 25.0)
	check_approx(Livestock.feed_per_hour(db, s), 100 * 0.1 + 20 * 0.3 + 10 * 0.5)
	s.speed = 10
	check_approx(Livestock.feed_per_hour(db, s), (100 * 0.1 + 20 * 0.3 + 10 * 0.5) * 10)
	s.speed = 1
	check(Economy.upkeep_per_hour(db, s) > summer, "kış yemi tüketime eklenir")


func test_starvation_kills_animals_before_troops() -> void:
	var db := real_db()
	var s := _at_day(new_state(), 25.0)
	_herd(s, 2.0, 1.0, 1.0)
	s.troops["mizrakci"] = 5
	for res_id in db.resource_ids:
		s.resources[res_id] = 0.0
	s.starvation = 20.0 * 3 + 5.0   # 3 hayvan ölür, 5 birim artar
	var starved := {}
	var deserted := Economy.accumulate(db, s, 0.001, {}, starved)
	check_eq(starved, {"koyun": 2, "sigir": 1})
	check(deserted.is_empty(), "hayvan varken birlik kaçmaz")
	check_approx(s.village.herd["at"], 1.0)
	check_eq(s.troops["mizrakci"], 5)
	s.starvation = 20.0 + db.balance.starvation_deficit_per_desertion
	starved = {}
	deserted = Economy.accumulate(db, s, 0.001, {}, starved)
	check_eq(starved, {"at": 1})
	check_eq(deserted.size(), 1, "hayvan bitince birlikler")


func test_simulation_reports_starved_animals() -> void:
	var db := real_db()
	var s := _at_day(new_state(), 25.0)
	_herd(s, 300.0, 0.0, 0.0)
	for res_id in db.resource_ids:
		s.resources[res_id] = 0.0
	for i in s.field_levels.size():
		s.field_levels[i] = 0
	var events := Simulation.advance(db, s, s.last + 3600.0 * 24)
	var herd_events := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_HERD_STARVED)
	# Olay yalnızca araya bir olay girdiğinde ya da sonda yazılır; burada sonda bir kez.
	check(not herd_events.is_empty(), "açlıktan ölen hayvanlar olay olarak bildirilir")
	check(s.village.herd["koyun"] < 300.0)


func test_cavalry_and_siege_need_animals() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["ahir"] = 1
	s.building_levels["kisla"] = 5
	s.building_levels["atolye"] = 5
	for res_id in db.resource_ids:
		s.resources[res_id] = 100000.0
	check_eq(Training.check_train(db, s, "akinci", 1), Training.FAIL_ANIMALS)
	check_eq(Training.max_affordable(db, s, "akinci"), 0)
	_herd(s, 0.0, 9.0, 3.0)
	check_eq(Training.max_affordable(db, s, "akinci"), 3)
	check_eq(Training.check_train(db, s, "akinci", 4), Training.FAIL_ANIMALS)
	check_eq(Training.start(db, s, "akinci", 3, s.last), Training.RESULT_OK)
	check_approx(s.village.herd["at"], 0.0, 0.0001, "atlar harcandı")
	check_eq(Training.max_affordable(db, s, "kocbasi"), 4, "9 sığır → 4 koçbaşı")
	check_eq(Training.max_affordable(db, s, "mancinik"), 2)
	check_eq(Training.start(db, s, "mancinik", 2, s.last), Training.RESULT_OK)
	check_approx(s.village.herd["sigir"], 1.0)
	check_eq(Training.check_train(db, s, "mizrakci", 10), Training.RESULT_OK, "piyade hayvan istemez")


func test_selling_needs_market_and_full_batches() -> void:
	var db := real_db()
	var s := new_state()
	_herd(s, 25.0, 10.0, 0.0)
	s.building_levels["pazar"] = 0
	check_eq(Livestock.check_sell(db, s, "koyun", 1), Livestock.FAIL_LOCKED)
	s.building_levels["pazar"] = 1
	check_eq(Livestock.check_sell(db, s, "koyun", 3), Livestock.FAIL_COUNT, "25 koyun 2 parti eder")
	check_eq(Livestock.check_sell(db, s, "deve", 1), Livestock.FAIL_INVALID)
	var gold := s.gold
	var result := Commands.execute(db, s, s.player.id, "sell_animals", {"animal": "koyun", "batches": 2}, s.last)
	check(result["ok"], str(result))
	check_eq(int(result["gold"]), 8)
	check_approx(s.gold, gold + 8.0)
	check_approx(s.village.herd["koyun"], 5.0)
	check_eq(Livestock.sale_gold(db, "sigir", 1), 12)
	check_eq(Livestock.sale_gold(db, "at", 2), 50)


func test_winning_attacker_drives_off_part_of_the_herd() -> void:
	var db := real_db()
	var s := new_state()
	_herd(s, 100.0, 6.0, 20.0)
	for res_id in db.resource_ids:
		s.resources[res_id] = 0.0
	var outcome := Raids.defend(db, s, s.last, {"eskiya": 30} as Dictionary[String, int], null)
	check(outcome["attacker_won"], "köy savunmasız")
	var loot: Dictionary = outcome["report"]["loot"]
	check_eq(int(loot.get("koyun", 0)), 15, "%15")
	check_eq(int(loot.get("at", 0)), 3)
	check(not loot.has("sigir"), "6 sığırın %15'i 1'den az")
	check_approx(s.village.herd["koyun"], 85.0)
	check_approx(s.village.herd["sigir"], 6.0)
	check_approx(s.village.herd["at"], 17.0)


func test_looted_animals_join_the_herd_up_to_capacity() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["ahir"] = 1   # at kapasitesi 20
	_herd(s, 0.0, 0.0, 18.0)
	var lost := Economy.gain(db, s, {"koyun": 5, "at": 5} as Dictionary[String, int])
	check_approx(s.village.herd["koyun"], 5.0)
	check_approx(s.village.herd["at"], 20.0, 0.0001, "kapasiteye kadar")
	check_approx(s.resources.get("koyun", -1.0), -1.0, 0.0001, "hayvan depoya girmez")
	check_approx(lost, 0.0)


func test_save_round_trip_and_migration() -> void:
	var db := real_db()
	var s := new_state()
	_herd(s, 12.5, 3.0, 7.0)
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, SaveCodec.encode(s), s.last, warnings)
	check_approx(back.village.herd["koyun"], 12.5)
	check_approx(back.village.herd["at"], 7.0)
	check(SaveCodec.CURRENT_VERSION >= 54)
	var old := SaveCodec.encode(s)
	old["version"] = 53
	for pd: Dictionary in old["players"]:
		for vd: Dictionary in pd["villages"]:
			vd.erase("herd")
	var migrated := SaveCodec.decode(db, old, s.last, warnings)
	check_approx(migrated.village.herd["koyun"], 10.0, 0.0001, "eski köy başlangıç sürüsüyle")
	check_approx(migrated.village.herd["sigir"], 4.0)
