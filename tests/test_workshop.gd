extends TestCase
## Tabakhane ve Aşhane (hayvancılık 2. sürüm, Görkem 2026-12-16 gece; core/Workshop): derece kilidi, bedel, süre,
## çanta, teslim, bekleyen iş, iptal, yemek ve can.


func _shop_state() -> GameStateData:
	var s := new_state()
	for res_id in s.resources:
		s.resources[res_id] = 5000.0
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	s.building_levels["agil"] = 10   # ürün kapasitesi 1200
	s.village.products["deri"] = 500.0
	s.village.products["et"] = 500.0
	s.gold = 500.0
	return s


func test_data() -> void:
	var db := real_db()
	check_eq(Workshop.building(db, WorkshopJob.KIND_CRAFT).id, "tabakhane")
	check_eq(Workshop.building(db, WorkshopJob.KIND_COOK).id, "ashane")
	check_eq(Workshop.craft_item(db, "armor", 0), "deri_zirh")
	check_eq(Workshop.craft_item(db, "shield", 3), "tunc_kalkan")
	check_eq(Workshop.tier_level(db, 2), 7)
	check_eq(Workshop.craft_cost(db, 1)["deri"], 10)
	check_eq(Workshop.craft_cost(db, 1)[Gold.ID], 5)
	check(not Workshop.craft_cost(db, 0).has(Gold.ID), "Genel derece altın istemez")
	check_eq(Workshop.cook_cost(db, "kebap"), {"crop": 100, "et": 5} as Dictionary[String, int])


func test_crafting_unlocks_tiers_with_building_level() -> void:
	var db := real_db()
	var s := _shop_state()
	check_eq(Workshop.check_craft(db, s, "armor", 0), Workshop.FAIL_LOCKED, "Tabakhane yok")
	s.building_levels["tabakhane"] = 4
	check_eq(Workshop.check_craft(db, s, "helmet", 2), Workshop.FAIL_LOCKED, "Nadir 7'de")
	check_eq(Workshop.check_craft(db, s, "weapon", 0), Workshop.FAIL_INVALID, "silah yapılmaz")
	check_eq(Workshop.check_craft(db, s, "helmet", 1), Workshop.RESULT_OK)
	s.village.products["deri"] = 9.0
	check_eq(Workshop.check_craft(db, s, "helmet", 1), Workshop.FAIL_PRODUCTS)
	s.village.products["deri"] = 500.0
	s.gold = 4.0
	check_eq(Workshop.check_craft(db, s, "helmet", 1), Workshop.FAIL_GOLD)


func test_craft_pays_waits_and_delivers_to_bag() -> void:
	var db := real_db()
	var s := _shop_state()
	s.building_levels["tabakhane"] = 1
	var wood := s.resources["wood"]
	check_eq(Workshop.start_craft(db, s, "armor", 0, s.last), Workshop.RESULT_OK)
	check_approx(s.resources["wood"], wood - 100.0)
	check_approx(s.village.products["deri"], 496.0)
	check_eq(Workshop.check_craft(db, s, "shield", 0), Workshop.FAIL_BUSY)
	var duration := 3600.0 * (1.0 - 0.03)   # 1 oyun saati, Tabakhane 1 −%3
	check_approx(s.village.craft_job.duration(), duration, 0.01)
	var events := Simulation.advance(db, s, s.last + duration + 1.0)
	check(events.any(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_WORKSHOP), "olay")
	check(s.village.craft_job == null)
	check("deri_zirh" in s.hero_items, "eşya çantada")


func test_full_bag_keeps_finished_job_until_collected() -> void:
	var db := real_db()
	var s := _shop_state()
	s.building_levels["tabakhane"] = 1
	check_eq(Workshop.start_craft(db, s, "shield", 0, s.last), Workshop.RESULT_OK)
	while not HeroItems.bag_full(db, s):
		s.hero_items.append("kama")
	Simulation.advance(db, s, s.village.craft_job.end_time + 1.0)
	check(s.village.craft_job != null and s.village.craft_job.done, "çanta dolu: iş bekler")
	check(not Workshop.cancel(db, s, WorkshopJob.KIND_CRAFT), "biten iş iptal edilmez")
	check_eq(Workshop.collect(db, s, WorkshopJob.KIND_CRAFT), Workshop.FAIL_BAG_FULL)
	s.hero_items.pop_back()
	check_eq(Workshop.collect(db, s, WorkshopJob.KIND_CRAFT), Workshop.RESULT_OK)
	check("hasir_kalkan" in s.hero_items)
	check(s.village.craft_job == null)


func test_cancel_refunds_everything() -> void:
	var db := real_db()
	var s := _shop_state()
	s.building_levels["tabakhane"] = 4
	var gold := s.gold
	check_eq(Workshop.start_craft(db, s, "armor", 1, s.last), Workshop.RESULT_OK)
	check(Workshop.cancel(db, s, WorkshopJob.KIND_CRAFT))
	check_approx(s.gold, gold)
	check_approx(s.village.products["deri"], 500.0)
	check_approx(s.resources["iron"], 5000.0)


func test_cooking_and_eating_heal_the_hero() -> void:
	var db := real_db()
	var s := with_hero(_shop_state())
	check_eq(Workshop.check_cook(db, s, "corba"), Workshop.FAIL_LOCKED)
	s.building_levels["ashane"] = 5
	check_eq(Workshop.check_cook(db, s, "ziyafet"), Workshop.FAIL_LOCKED, "Ziyafet 10'da")
	check_eq(Workshop.start_cook(db, s, "kebap", s.last), Workshop.RESULT_OK)
	check_approx(s.village.products["et"], 495.0)
	Simulation.advance(db, s, s.village.cook_job.end_time + 1.0)
	check_eq(Workshop.food_count(s, "kebap"), 1)
	check_eq(HeroItems.bag_used(s), s.hero_items.size() + HeroItems.scroll_stacks(s) + 1, "yemek çantada yer tutar")
	check_eq(Workshop.check_eat(db, s, "kebap"), Workshop.FAIL_FULL_HEALTH)
	s.hero_health = 30.0
	var result := Commands.execute(db, s, s.player.id, "eat_food", {"food": "kebap"}, s.last)
	check(result["ok"], str(result))
	check_approx(s.hero_health, 80.0)
	check_eq(Workshop.food_count(s, "kebap"), 0)
	check_eq(Workshop.check_eat(db, s, "kebap"), Workshop.FAIL_NO_FOOD)
	Workshop.add_food(s, "corba", 1)
	Hero.die(s)
	check_eq(Workshop.check_eat(db, s, "corba"), Workshop.FAIL_HERO_DEAD)
