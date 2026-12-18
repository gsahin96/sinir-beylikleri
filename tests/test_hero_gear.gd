extends TestCase
## Çanta, ayakkabı ve canlandırma parşömeni (Görkem'in isteği ve sayıları, 2026-12-16): ordunun taşıması ve hızı,
## parşömenle anında diriltme, maceradan bulma, Çarşı, Medrese'de yazım, kayıt.


func _rich_state() -> GameStateData:
	var s := new_state()
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in s.resources:
		s.resources[res_id] = 10000.0
	s.gold = 500.0
	return s


func test_data_has_new_slots_and_items() -> void:
	var db := real_db()
	check("bag" in db.hero.items.slot_ids)
	check("boots" in db.hero.items.slot_ids)
	check_approx(float(HeroItems.effects(db, "ganimet_heybesi")["army_carry_pct"]), 0.3)
	check_approx(float(HeroItems.effects(db, "akinci_cizmesi")["army_speed_pct"]), 0.25)
	check_eq(db.hero.items.items_for("boots", 1), ["mest"] as Array[String])
	check(HeroItems.revive_enabled(db))
	check_approx(db.hero.items.revive_find_chance, 0.03)
	check_approx(db.bazaar.revive_value, 80.0)
	check_approx(db.bazaar.merchant_revive_share, 0.1)


func test_bag_raises_army_carry_only_with_hero() -> void:
	var db := real_db()
	var s := new_state()
	s.hero_dead = false
	var base := Combat.carry_factor(db, s, true)
	s.hero_equipped["bag"] = "sirma_heybe"
	check_approx(Combat.carry_factor(db, s, true), base + 0.2, 0.0001, "kahraman ordudaysa +%20")
	check_approx(Combat.carry_factor(db, s, false), base, 0.0001, "kahramansız ordu etkilenmez")
	s.hero_dead = true
	check_approx(Combat.carry_factor(db, s, true), base, 0.0001, "ölü kahramanın çantası işlemez")


func test_bag_raises_hero_own_carry() -> void:
	var db := real_db()
	var s := new_state()
	var base := Hero.carry(db, s)
	s.hero_equipped["bag"] = "sirma_heybe"
	check_eq(Hero.carry(db, s), base + 100, "çanta kahramanın kendi taşımasını da artırır (Görkem, 2026-12-18)")


func test_boots_speed_up_army_with_hero() -> void:
	var db := real_db()
	var s := new_state()
	s.hero_dead = false
	var troops := {"mizrakci": 10} as Dictionary[String, int]
	var plain := March.army_seconds(db, s, troops, 4, 0, true)
	s.hero_equipped["boots"] = "cizme"
	var fast := March.army_seconds(db, s, troops, 4, 0, true)
	var march := March.march_bonus(db, s)
	check_approx(fast, plain * (1.0 + march) / (1.0 + march + 0.15), 0.01, "+%15 hız")
	check_approx(March.army_seconds(db, s, troops, 4, 0, false), plain, 0.01, "kahramansız ordu aynı")


func test_scroll_revive_is_instant_and_free() -> void:
	var db := real_db()
	var s := _rich_state()
	Hero.die(s)
	check_eq(Hero.check_scroll_revive(db, s), Hero.FAIL_NO_REVIVE_SCROLL)
	HeroItems.add_revives(s, 2)
	check_eq(HeroItems.bag_used(s), 1, "parşömen yığını tek yer")
	var wood := s.resources["wood"]
	var gold := s.gold
	check_eq(Hero.scroll_revive(db, s), Hero.RESULT_OK)
	check(not s.hero_dead)
	check_approx(s.hero_health, db.hero.max_health)
	check_eq(s.hero_revives, 1)
	check_approx(s.resources["wood"], wood, 0.001, "kaynak harcanmaz")
	check_approx(s.gold, gold, 0.001, "altın harcanmaz")
	check_eq(Hero.check_scroll_revive(db, s), Hero.FAIL_NOT_DEAD)
	Hero.die(s)
	check_eq(Hero.start_revive(db, s, s.last), Hero.RESULT_OK)
	check_eq(Hero.check_scroll_revive(db, s), Hero.FAIL_BUSY, "bedelli diriltme sürerken kullanılmaz")


func test_scroll_revive_command() -> void:
	var db := real_db()
	var s := _rich_state()
	Hero.die(s)
	HeroItems.add_revives(s, 1)
	var result := Commands.execute(db, s, s.player.id, "scroll_revive_hero", {}, s.last)
	check(result["ok"], str(result))
	check(not s.hero_dead)


func test_adventure_can_find_revive_scroll() -> void:
	var db := civ_db()
	db.hero.items.revive_find_chance = 1.0
	var s := new_state()
	check_eq(HeroItems.roll_revive(db, s), {"kept": true})
	check_eq(s.hero_revives, 1)
	db.hero.items.revive_find_chance = 0.0
	check(HeroItems.roll_revive(db, s).is_empty())


func test_bazaar_trades_revive_scroll() -> void:
	var db := real_db()
	var s := _rich_state()
	s.building_levels["pazar"] = 1
	check(Bazaar.valid_good(db, Bazaar.GOOD_REVIVE))
	check_approx(Bazaar.value(db, Bazaar.GOOD_REVIVE), 80.0)
	check_eq(Bazaar.list_good(db, s, Bazaar.REVIVE_INDEX, 90, s.last)["code"], Bazaar.FAIL_INVALID, "parşömen yok")
	HeroItems.add_revives(s, 1)
	var listed := Bazaar.list_good(db, s, Bazaar.REVIVE_INDEX, 90, s.last)
	check_eq(listed["code"], Bazaar.RESULT_OK)
	check_eq(s.hero_revives, 0)
	check_eq(str(listed["listing"]["good"]), Bazaar.GOOD_REVIVE)
	check_eq(Bazaar.cancel(db, s, int(listed["listing"]["id"])), Bazaar.RESULT_OK)
	check_eq(s.hero_revives, 1, "geri çekince çantaya döner")


func test_medrese_scribes_revive_scroll() -> void:
	var db := real_db()
	var s := _rich_state()
	s.building_levels["medrese"] = 4
	check_eq(Workshop.check_scribe(db, s), Workshop.FAIL_LOCKED, "Medrese 5 gerekir")
	s.building_levels["medrese"] = 5
	check_eq(Workshop.scribe_cost(db), {"wood": 1500, "clay": 1500, "iron": 1500, "crop": 1500, "gold": 25} as Dictionary[String, int])
	var wood := s.resources["wood"]
	check_eq(Workshop.start_scribe(db, s, s.last), Workshop.RESULT_OK)
	check_approx(s.resources["wood"], wood - 1500.0)
	check_approx(s.gold, 475.0)
	check_eq(Workshop.check_scribe(db, s), Workshop.FAIL_BUSY)
	var duration := 8.0 * 3600.0 * (1.0 - 0.04 * 5)   # 8 oyun saati, Medrese 5 −%20
	check_approx(s.village.scribe_job.duration(), duration, 0.01)
	Simulation.advance(db, s, s.last + duration + 1.0)
	check(s.village.scribe_job == null)
	check_eq(s.hero_revives, 1)


func test_save_keeps_revives_and_scribe_job() -> void:
	var db := real_db()
	var s := _rich_state()
	s.building_levels["medrese"] = 5
	HeroItems.add_revives(s, 3)
	Workshop.start_scribe(db, s, s.last)
	s.hero_equipped["boots"] = "mest"
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	check_eq(loaded.hero_revives, 3)
	check(loaded.village.scribe_job != null and loaded.village.scribe_job.target == Workshop.SCRIBE_TARGET)
	check_eq(HeroItems.equipped(loaded, "boots"), "mest")
