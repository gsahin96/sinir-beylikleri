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


func test_sheep_eat_all_year_oxen_and_horses_in_winter() -> void:
	var db := real_db()
	var s := _at_day(new_state(), 10.0)   # yaz
	var base := Economy.upkeep_per_hour(db, s)
	_herd(s, 100.0, 20.0, 10.0)
	check_approx(Livestock.feed_per_hour(db, s), 100 * 0.2, 0.0001, "yazın yalnızca koyunlar yer")
	check_approx(Economy.upkeep_per_hour(db, s), base + 20.0, 0.0001)
	_at_day(s, 25.0)   # kış
	check_approx(Livestock.feed_per_hour(db, s), 100 * 0.2 + 20 * 0.3 + 10 * 0.5)
	s.speed = 10
	check_approx(Livestock.feed_per_hour(db, s), (100 * 0.2 + 20 * 0.3 + 10 * 0.5) * 10)
	check_approx(Livestock.upkeep_reduction(db, s), 0.0, 0.0001, "1. sürümün koyun indirimi kalktı")
	check(Livestock.production_bonus(db, s).is_empty(), "öküzün tahıl bonusu kalktı")


func test_sheep_give_milk_less_in_winter_up_to_capacity() -> void:
	var db := real_db()
	var s := _at_day(new_state(), 10.0)
	_herd(s, 100.0, 0.0, 0.0)
	check_approx(Livestock.product_per_hour(db, s, "sut"), 10.0, 0.0001, "100 koyun × 0,1")
	_at_day(s, 0.0)
	check_approx(Livestock.product_per_hour(db, s, "sut"), 12.0, 0.0001, "ilkbahar ×1,2")
	_at_day(s, 25.0)
	check_approx(Livestock.product_per_hour(db, s, "sut"), 4.0, 0.0001, "kış ×0,4")
	check_eq(Livestock.product_capacity(db, s), 50, "Ağıl yokken")
	s.building_levels["agil"] = 3
	check_eq(Livestock.product_capacity(db, s), 220)
	_at_day(s, 10.0)
	Economy.accumulate(db, s, 3600.0 * 5)
	check_approx(s.village.products["sut"], 50.0, 0.5, "5 saatte 50 süt (koyunlar da doğdu)")
	Economy.accumulate(db, s, 3600.0 * 100)
	check_approx(s.village.products["sut"], 220.0, 0.001, "kapasitede durur")


func test_slaughter_gives_hide_and_meat() -> void:
	var db := real_db()
	var s := new_state()
	_herd(s, 30.0, 0.0, 0.0)
	check_eq(Livestock.check_slaughter(db, s, 5), Livestock.FAIL_LOCKED, "Ağıl gerekir")
	s.building_levels["agil"] = 1   # ürün kapasitesi 100
	check_eq(Livestock.check_slaughter(db, s, 31), Livestock.FAIL_COUNT)
	var result := Commands.execute(db, s, s.player.id, "slaughter", {"count": 10}, s.last)
	check(result["ok"], str(result))
	check_approx(s.village.herd["koyun"], 20.0)
	check_eq(Livestock.product(s, "deri"), 10)
	check_eq(Livestock.product(s, "et"), 20)
	var more := Livestock.slaughter(db, s, 20)   # et 20 + 40 = 60, deri 30: sığar
	check(more["lost"].is_empty())
	s.village.herd["koyun"] = 50.0
	var over := Livestock.slaughter(db, s, 50)   # et 60 + 100 > 100
	check_eq(int(over["lost"]["et"]), 60)
	check_eq(Livestock.product(s, "et"), 100)


func test_milk_sells_for_gold() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["pazar"] = 1
	s.village.products["sut"] = 35.0
	check_eq(Livestock.check_sell(db, s, "deri", 1), Livestock.FAIL_INVALID, "deri satılmaz")
	check_eq(Livestock.check_sell(db, s, "sut", 4), Livestock.FAIL_COUNT)
	var gold := s.gold
	check_eq(Livestock.sell(db, s, "sut", 3), Livestock.RESULT_OK)
	check_approx(s.gold, gold + 3.0)
	check_approx(s.village.products["sut"], 5.0)


func test_crop_field_upgrade_spends_oxen() -> void:
	var db := real_db()
	var s := new_state()
	var crop := db.fields.layout.find("crop")
	var wood := db.fields.layout.find("wood")
	check_eq(Livestock.field_oxen(db, s, crop), {"sigir": 1} as Dictionary[String, int])
	check(Livestock.field_oxen(db, s, wood).is_empty(), "yalnızca tarla")
	check_eq(Construction.check_field_upgrade(db, s, crop), Construction.FAIL_ANIMALS)
	check_eq(Construction.check_field_upgrade(db, s, wood), Construction.RESULT_OK)
	s.field_levels[crop] = 7   # hedef 8: 3 öküz
	check_eq(Livestock.field_oxen(db, s, crop), {"sigir": 3} as Dictionary[String, int])
	s.field_levels[crop] = 0
	_herd(s, 0.0, 2.0, 0.0)
	check_eq(Construction.start_field_upgrade(db, s, crop, s.last), Construction.RESULT_OK)
	check_approx(s.village.herd["sigir"], 1.0, 0.0001, "bir öküz harcandı")
	check(Construction.cancel(db, s, GameStateData.SLOT_FIELD))
	check_approx(s.village.herd["sigir"], 2.0, 0.0001, "iptalde geri geldi")


func test_governor_waits_for_oxen() -> void:
	var db := real_db()
	var s := new_state()
	Governor.appoint(db, s)
	var crop := db.fields.layout.find("crop")
	Governor.add(db, s, PlanItem.for_field(crop))
	_herd(s, 0.0, 0.0, 0.0)
	s.round_elapsed_days = 10.0   # yaz: köy otlağında saatte 0,2 öküz → 5 saat
	var next := Governor.next_action_time(db, s)
	check(next > s.last + 3600.0 * 4.0 and next < s.last + 3600.0 * 6.0, "öküz doğana kadar bekler: %s" % (next - s.last))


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
	check(migrated.village.products.is_empty(), "eski kayıtta ürün yok")


func test_save_keeps_products_jobs_and_foods() -> void:
	var db := real_db()
	var s := new_state()
	s.village.products["sut"] = 12.0
	s.village.products["deri"] = 7.0
	s.building_levels["tabakhane"] = 1
	s.village.products["deri"] = 20.0
	for res_id in db.resource_ids:
		s.resources[res_id] = 500.0
	check_eq(Workshop.start_craft(db, s, "armor", 0, s.last), Workshop.RESULT_OK)
	Workshop.add_food(s, "corba", 3)
	var back := SaveCodec.decode(db, SaveCodec.encode(s), s.last, PackedStringArray())
	check_approx(back.village.products["sut"], 12.0)
	check(back.village.craft_job != null and back.village.craft_job.target == "deri_zirh")
	check_eq(Workshop.food_count(back, "corba"), 3)
	check(SaveCodec.CURRENT_VERSION >= 55)
