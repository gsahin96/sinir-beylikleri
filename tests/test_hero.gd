extends TestCase
## Kahraman: seviye/deneyim/puanlar, savaş değerleri, sefer (tek başına ve orduyla), ölüm, baskın savunması
## (seçenekli), tüketim ve üretim bonusu, iyileşme, diriltme ve kayıt v7.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## Kahraman köyde, Kışla 3, (3,0)'da seviye 1 oba (10 eşkıya, savunma 200), hız ×1.
func _state() -> GameStateData:
	var s := with_hero(new_state(1000.0))
	s.building_levels["kisla"] = 3
	var camp := MapSite.new()
	camp.kind = MapSite.KIND_CAMP
	camp.level = 1
	camp.x = 3
	camp.y = 0
	camp.base_troops = {"eskiya": 10}
	camp.troops = {"eskiya": 10}
	camp.stash = {"wood": 260.0, "clay": 260.0, "iron": 260.0, "crop": 260.0}
	camp.last = 1000.0
	s.sites = {camp.key(): camp}
	return s


func test_new_game_has_hero_at_home() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 7)
	check_eq(s.hero_name, "Bey")
	check(Hero.is_home(s), "kahraman köyde")
	check_approx(s.hero_health, 100.0)
	check_eq(Hero.level(db, s), 1)
	check_eq(Hero.free_points(db, s), 4, "seviye 1: 4 puan")
	check(not s.hero_defends, "baskın savunması varsayılan kapalı")


func test_levels_from_xp() -> void:
	var db := real_db()
	var s := _state()
	var step := db.hero.xp_per_level
	check_approx(step, 60.0, 0.0001, "tempo: 100'den 60'a (Görkem, 2026-12-06)")
	check_approx(Hero.xp_for_level(db, 2), step)
	check_approx(Hero.xp_for_level(db, 3), 3.0 * step, 0.0001, "60 + 120")
	check_eq(Hero.gain_xp(db, s, step - 1.0), 0)
	check_eq(Hero.gain_xp(db, s, 1.0), 1, "60 deneyim: seviye 2")
	check_eq(Hero.gain_xp(db, s, 5.0 * step), 2, "6 × 60: seviye 4")
	check_eq(Hero.level(db, s), 4)
	check_eq(Hero.total_points(db, s), 16)
	s.hero_xp = 1.0e9
	check_eq(Hero.level(db, s), 30, "en fazla seviye 30")


func test_points_and_values() -> void:
	var db := real_db()
	var s := _state()
	for i in 2:
		check_eq(Hero.assign_point(db, s, HeroDef.POINT_STRENGTH), Hero.RESULT_OK)
	Hero.assign_point(db, s, HeroDef.POINT_ATTACK_BONUS)
	Hero.assign_point(db, s, HeroDef.POINT_PRODUCTION)
	check_eq(Hero.assign_point(db, s, HeroDef.POINT_DEFENSE_BONUS), Hero.FAIL_NO_POINTS, "4 puan bitti")
	check_eq(Hero.assign_point(db, s, "hiz"), Hero.FAIL_INVALID)
	check_approx(Hero.attack(db, s), 90.0, 0.0001, "60 + 2 × 15")
	check_approx(Hero.defense(db, s), 90.0)
	check_approx(Hero.attack_bonus(db, s), 0.01)
	check_approx(Economy.production_per_hour(db, s)["wood"], 4.0 * float(db.fields.production_per_hour[0]) * 1.01, 0.0001,
			"üretim +%1 tüm kaynaklara")
	check_approx(Economy.army_upkeep(db, s), 4.0, 0.0001, "kahraman 4 tahıl tüketir")
	Hero.die(s)
	check_approx(Economy.army_upkeep(db, s), 0.0, 0.0001, "ölü kahraman tüketmez")
	check_approx(Economy.production_per_hour(db, s)["wood"], 4.0 * float(db.fields.production_per_hour[0]), 0.0001,
			"ölüyken üretim bonusu yok")


func test_send_rules() -> void:
	var db := real_db()
	var s := _state()
	s.troops["gozcu"] = 2
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, {} as Dictionary[String, int], true),
			Expeditions.RESULT_OK, "kahraman tek başına gidebilir")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SCOUT, 3, 0, _troops({"gozcu": 2}), true),
			Expeditions.FAIL_SCOUT_ONLY, "kahraman keşfe gidemez")
	check_eq(Expeditions.resolve_type(db, Expedition.TYPE_ATTACK, _troops({"gozcu": 2}), true), Expedition.TYPE_ATTACK,
			"gözcüler + kahraman yağmadır")
	# Yol süresi: kahraman 8 kare/sa; Kılıç Ustası 6 ile en yavaş 6.
	check_approx(Expeditions.travel_time(db, s, {} as Dictionary[String, int], 3, 0, true), 3.0 / 8.0 * 3600.0)
	check_approx(Expeditions.travel_time(db, s, _troops({"kilic": 1}), 3, 0, true), 3.0 / 6.0 * 3600.0)
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, {} as Dictionary[String, int], 1000.0, true)
	check(not Hero.is_home(s), "kahraman seferde")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"gozcu": 1}), true),
			Expeditions.FAIL_HERO_UNAVAILABLE)
	check_approx(Economy.army_upkeep(db, s), 6.0, 0.0001, "seferdeki kahraman da tüketir (4 + 2 gözcü)")


func test_hero_with_army_wins_gains_xp_and_returns() -> void:
	var db := real_db()
	var s := _state()
	s.troops["kilic"] = 10
	for i in 4:
		Hero.assign_point(db, s, HeroDef.POINT_ATTACK_BONUS)  # +%4
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"kilic": 10}), 1000.0, true)
	Simulation.advance(db, s, s.moves[0].end_time + 0.001)
	var report := s.reports[0]
	check(report["win"], "zafer")
	# A = 450 × 1,04 + 60 = 528; D = 200
	check_eq(int(report["attack"]), 528)
	var hero: Dictionary = report["hero"]
	check(hero["present"], "raporda kahraman")
	check_approx(hero["xp"], 10.0 * 45.0 / db.hero.xp_divisor, 0.0001, "10 eşkıya × (25 + 20) / xp_divisor")
	check_approx(hero["health_lost"], pow(200.0 / 528.0, 1.5) * 100.0, 0.001, "ordunun kayıp oranı kadar can")
	check(not hero["died"])
	var back := s.moves[0]
	check(back.is_return() and back.hero, "kahraman orduyla döner")
	Simulation.advance(db, s, back.end_time + 0.001)
	check(Hero.is_home(s), "kahraman köyde")


func test_hero_alone_loses_and_dies() -> void:
	var db := real_db()
	var s := _state()
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, {} as Dictionary[String, int], 1000.0, true)
	Simulation.advance(db, s, s.moves[0].end_time + 0.001)
	var hero: Dictionary = s.reports[0]["hero"]
	check(not s.reports[0]["win"], "60 < 200: yenilgi")
	check(hero["died"], "tarafı tamamen yenilen kahraman ölür")
	check(s.hero_dead)
	check(s.moves.is_empty(), "kimse dönmez")
	# Öldürülen: round(10 × (60/200)^1,5) = 2 eşkıya → 2 × 45 / xp_divisor deneyim
	check_approx(hero["xp"], 2.0 * 45.0 / db.hero.xp_divisor, 0.0001, "yenilgide de öldürülenler sayılır")


func test_raid_defense_is_optional() -> void:
	var db := real_db()
	var s := _state()
	s.raid_enabled = true
	s.troops["mizrakci"] = 10
	Simulation.advance(db, s, raid_arrival(db, s) + 1.0)
	var report := s.reports[0]
	check(report["hero"].is_empty(), "seçenek kapalı: kahraman saklanır")
	check_eq(int(report["defense"]), 10 + 350)
	check_approx(s.hero_health, 100.0)

	var s2 := _state()
	s2.raid_enabled = true
	s2.troops["mizrakci"] = 10
	s2.hero_defends = true
	Simulation.advance(db, s2, raid_arrival(db, s2) + 1.0)
	var report2 := s2.reports[0]
	check_eq(int(report2["defense"]), 10 + 350 + 60, "kahramanın savunması eklenir")
	check(report2["win"])
	check_approx(report2["hero"]["xp"], 3 * 45.0 / db.hero.xp_divisor, 0.0001, "3 eşkıya öldürüldü")
	check_approx(report2["hero"]["health_lost"], pow(75.0 / 420.0, 1.5) * 100.0, 0.001)


func test_hero_dies_when_village_falls() -> void:
	var db := real_db()
	var s := _state()
	s.raid_enabled = true
	s.hero_defends = true  # birlik yok: D = 10 + 60 = 70 < A = 75
	Simulation.advance(db, s, raid_arrival(db, s) + 1.0)
	check(not s.reports[0]["win"], "baskın başarılı")
	check(s.hero_dead, "köy düşünce savunan kahraman ölür")


func test_defense_bonus_adds_to_wall() -> void:
	var db := real_db()
	var s := _state()
	s.raid_enabled = true
	s.hero_defends = true
	s.troops["mizrakci"] = 10
	s.building_levels["sur"] = 2  # bonus 1,10, sabit 10 + 24
	for i in 4:
		Hero.assign_point(db, s, HeroDef.POINT_DEFENSE_BONUS)  # +0,04
	Simulation.advance(db, s, raid_arrival(db, s) + 1.0)
	check_eq(int(s.reports[0]["defense"]), roundi((34.0 + 350.0 + 60.0) * 1.14))


func test_regeneration() -> void:
	var db := real_db()
	var s := _state()
	s.hero_health = 50.0
	Simulation.advance(db, s, 1000.0 + 3600.0)
	check_approx(s.hero_health, 55.0, 0.001, "saatte 5 can (hız ×1)")
	s.speed = 25
	Simulation.advance(db, s, 1000.0 + 7200.0)
	check_approx(s.hero_health, 100.0, 0.001, "tam cana kadar")
	Hero.die(s)
	Simulation.advance(db, s, 1000.0 + 20000.0)
	check_approx(s.hero_health, 0.0, 0.001, "ölü kahraman iyileşmez")


func test_revive() -> void:
	var db := real_db()
	var s := _state()
	check_eq(Hero.check_revive(db, s), Hero.FAIL_NOT_DEAD)
	Hero.die(s)
	check_eq(Hero.revive_cost(db, s), {"wood": 300, "clay": 300, "iron": 300, "crop": 300} as Dictionary[String, int],
			"150 × (1 + 1)")
	check_approx(Hero.revive_time(db, s), 1800.0 * 1.1)
	check_eq(Hero.check_revive(db, s), Gold.FAIL_GOLD, "10 altın gerekir")
	Gold.add(s, 25.0)
	check_eq(Hero.start_revive(db, s, 1000.0), Hero.RESULT_OK)
	check_approx(s.resources["wood"], 450.0)
	check_eq(Gold.amount(s), 15, "1. seviye: 10 altın")
	check_eq(Hero.check_revive(db, s), Hero.FAIL_BUSY)
	var events := Simulation.advance(db, s, 1000.0 + 1980.0 + 1.0)
	check(events.any(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_HERO_REVIVED))
	check(Hero.is_home(s), "dirildi")
	check_approx(s.hero_health, 100.0)


func test_save_v7_round_trip_and_v6_migration() -> void:
	var db := real_db()
	var s := _state()
	s.hero_name = "Osman"
	s.hero_xp = 150.0
	Hero.assign_point(db, s, HeroDef.POINT_STRENGTH)
	s.hero_health = 42.0
	s.hero_defends = true
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, {} as Dictionary[String, int], 1000.0, true)
	var text := JSON.stringify(SaveCodec.encode(s), "", false, true)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1500.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check(SaveCodec.CURRENT_VERSION >= 7, "v7 veya sonrası")
	check_eq(loaded.hero_name, "Osman")
	check_approx(loaded.hero_xp, 150.0)
	check_eq(Hero.points(loaded, HeroDef.POINT_STRENGTH), 1)
	check_approx(loaded.hero_health, 42.0)
	check(loaded.hero_defends)
	check(Hero.is_away(loaded), "seferdeki kahraman korunur")

	var old := SaveCodec.encode(new_state())
	old = flatten_villages(old)
	old["version"] = 6
	old.erase("hero")
	warnings.clear()
	var migrated := SaveCodec.decode(db, old, 2000.0, warnings)
	check(warnings.is_empty(), "göç uyarısız olmalı: %s" % warnings)
	check(Hero.is_home(migrated), "eski kayıtlarda kahraman köyde başlar")
	check_approx(migrated.hero_health, 100.0)


func test_inconsistent_hero_move_is_fixed_on_load() -> void:
	var db := real_db()
	var s := _state()
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, {} as Dictionary[String, int], 1000.0, true)
	var d := SaveCodec.encode(s)
	d["players"][0]["hero"]["dead"] = true
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1500.0, warnings)
	check(not Hero.is_away(loaded), "ölü kahraman seferde olamaz")
	check(not warnings.is_empty())


func test_hero_data_is_validated() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	(files["hero"]["points"] as Dictionary).erase("production")
	files["hero"]["speeed"] = 8
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["hero.json", "points.production", "eksik"])
	check_error_contains(db.errors, ["hero.json", "speeed", "bilinmeyen alan"])


## Görkem (2026-12-15): her ölümde diriltme +%50 (bedel, altın, süre), en çok ×4; bedel depoya sığacak kadar kırpılır.
func test_revive_gets_dearer_with_each_death() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	Hero.die(s)
	check_eq(s.hero_deaths, 1)
	var first := Hero.revive_cost(db, s)["wood"]
	var first_time := Hero.revive_time(db, s)
	check_eq(Hero.revive_gold(db, s), 10)
	Hero.complete_revive(db, s)
	Hero.die(s)
	Hero.die(s)
	check_eq(s.hero_deaths, 2, "ölüyken yeniden ölmek sayılmaz")
	check_eq(Hero.revive_cost(db, s)["wood"], roundi(first * 1.5))
	check_approx(Hero.revive_time(db, s), first_time * 1.5)
	check_eq(Hero.revive_gold(db, s), 15)
	s.hero_deaths = 20
	check_approx(Hero.revive_factor(db, s), 4.0, 0.0001, "en çok ×4")
	s.hero_xp = 1.0e7
	s.building_levels["depo"] = 0
	check_eq(Hero.revive_cost(db, s)["wood"], Economy.capacity(db, s, "wood"), "depoya kırpılır")
	var text := JSON.stringify(SaveCodec.encode(s), "", false, true)
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1.0, PackedStringArray())
	check_eq(loaded.hero_deaths, 20, "kayıtta")
