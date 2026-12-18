extends TestCase
## Puan sıfırlama parşömeni (Görkem'in isteği, 2026-12-18; canlandırma parşömeninin kalıbı): puanları geri verir,
## maceradan bulunur, Çarşı'da alınıp satılır, Medrese'de yazılır, kayıtta kalır.


func _rich_state() -> GameStateData:
	var s := new_state()
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in s.resources:
		s.resources[res_id] = 10000.0
	s.gold = 500.0
	return s


func test_data_defines_reset_scroll() -> void:
	var db := real_db()
	check(HeroItems.reset_enabled(db))
	check_approx(db.hero.items.reset_find_chance, 0.03)
	check_approx(db.bazaar.reset_value, 80.0)
	check_approx(db.bazaar.merchant_reset_share, 0.1)


func test_scroll_reset_returns_all_points() -> void:
	var db := real_db()
	var s := _rich_state()
	Hero.gain_xp(db, s, 1000.0)
	var total := Hero.total_points(db, s)
	check(total > 2)
	check_eq(Hero.assign_point(db, s, "strength"), Hero.RESULT_OK)
	check_eq(Hero.assign_point(db, s, "production"), Hero.RESULT_OK)
	check_eq(Hero.check_scroll_reset(db, s), Hero.FAIL_NO_RESET_SCROLL)
	HeroItems.add_resets(s, 2)
	check_eq(HeroItems.bag_used(s), 1, "yığın tek yer")
	HeroItems.add_revives(s, 1)
	check_eq(HeroItems.bag_used(s), 2, "canlandırmadan ayrı yığın")
	var level := Hero.level(db, s)
	var result := Commands.execute(db, s, s.player.id, "scroll_reset_hero", {}, s.last)
	check(result["ok"], str(result))
	check_eq(Hero.spent_points(s), 0)
	check_eq(Hero.free_points(db, s), total, "bütün puanlar geri")
	check_eq(Hero.level(db, s), level, "seviye aynı")
	check_eq(s.hero_resets, 1)
	check_eq(Hero.check_scroll_reset(db, s), Hero.FAIL_NOTHING_TO_RESET, "dağıtılmış puan yokken harcanmaz")


func test_adventure_can_find_reset_scroll() -> void:
	var db := civ_db()
	db.hero.items.reset_find_chance = 1.0
	var s := new_state()
	check_eq(HeroItems.roll_reset(db, s), {"kept": true})
	check_eq(s.hero_resets, 1)
	db.hero.items.reset_find_chance = 0.0
	check(HeroItems.roll_reset(db, s).is_empty())


func test_bazaar_trades_reset_scroll() -> void:
	var db := real_db()
	var s := _rich_state()
	s.building_levels["pazar"] = 1
	check(Bazaar.valid_good(db, Bazaar.GOOD_RESET))
	check_approx(Bazaar.value(db, Bazaar.GOOD_RESET), 80.0)
	check_eq(Bazaar.list_good(db, s, Bazaar.RESET_INDEX, 90, s.last)["code"], Bazaar.FAIL_INVALID, "parşömen yok")
	HeroItems.add_resets(s, 1)
	var listed := Bazaar.list_good(db, s, Bazaar.RESET_INDEX, 90, s.last)
	check_eq(listed["code"], Bazaar.RESULT_OK)
	check_eq(s.hero_resets, 0)
	check_eq(str(listed["listing"]["good"]), Bazaar.GOOD_RESET)
	check_eq(Bazaar.cancel(db, s, int(listed["listing"]["id"])), Bazaar.RESULT_OK)
	check_eq(s.hero_resets, 1, "geri çekince çantaya döner")


func test_medrese_scribes_reset_scroll() -> void:
	var db := real_db()
	var s := _rich_state()
	s.building_levels["medrese"] = 5
	var result := Commands.execute(db, s, s.player.id, "scribe_reset", {}, s.last)
	check(result["ok"], str(result))
	check_eq(s.village.scribe_job.target, Workshop.SCRIBE_RESET)
	check_eq(Workshop.check_scribe(db, s), Workshop.FAIL_BUSY, "aynı anda tek yazım")
	Simulation.advance(db, s, s.last + s.village.scribe_job.duration() + 1.0)
	check(s.village.scribe_job == null)
	check_eq(s.hero_resets, 1)
	check_eq(s.hero_revives, 0)


func test_save_keeps_resets() -> void:
	var db := real_db()
	var s := _rich_state()
	HeroItems.add_resets(s, 2)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	check_eq(loaded.hero_resets, 2)
