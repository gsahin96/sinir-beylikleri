extends TestCase
## Cami (Osmanlı) ve Templum (Roma) güçlendirmeleri: buildings.json › cami.effects.civ_effects, CivEffects
## (Görkem'in kararı, 2026-12-11; CLAUDE.md §4.38).


func _state(db: GameDb, civ: String, cami: int) -> GameStateData:
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_SINGLE, 1, 0, civ)
	s.raid_enabled = false
	s.round_over = true
	bless(db, s, cami)
	for animal: String in s.village.herd:
		s.village.herd[animal] = 0.0   # koyunlar nüfus tüketimini azaltır (Livestock); burada yalnızca ibadethane
	return s


func test_data_has_effects_for_both_civilizations() -> void:
	var db := real_db()
	var cami := db.buildings["cami"]
	check(cami.has_effect("civ_effects"))
	check_eq(CivEffects.entries(db, cami, "osmanli").size(), 5)
	check_eq(CivEffects.entries(db, cami, "roma").size(), 5)
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors)
	files["buildings"]["buildings"]["cami"]["effects"]["civ_effects"]["osmanli"].append({"type": "ucmak", "per_level": 0.1})
	check_error_contains(GameDb.from_dicts(files).errors, ["cami", "ucmak"] as Array[String])
	files = GameDb.read_files("res://data", errors)
	files["buildings"]["buildings"]["cami"]["effects"]["civ_effects"]["pers"] = []
	check_error_contains(GameDb.from_dicts(files).errors, ["cami", "pers"] as Array[String])
	files = GameDb.read_files("res://data", errors)
	files["buildings"]["buildings"]["cami"]["effects"]["civ_effects"]["osmanli"].append(
			{"type": "population_upkeep", "per_level": 0.1})
	check_error_contains(GameDb.from_dicts(files).errors, ["cami", "100"] as Array[String])


func test_ottoman_mosque_attack_upkeep_and_training() -> void:
	var db := real_db()
	var plain := _state(db, "osmanli", 0)
	var s := _state(db, "osmanli", 10)
	check_approx(Research.battle_factor(db, s, "mizrakci", true) - Research.battle_factor(db, plain, "mizrakci", true), 0.1,
			0.0001, "Gazâ ruhu: saldırı +%10")
	check_approx(Research.battle_factor(db, s, "mizrakci", false), Research.battle_factor(db, plain, "mizrakci", false),
			0.0001, "savunmada yok")
	# İmaret: nüfus tüketimi × 0,8; ordunun (kahramanın) tüketimi değişmez.
	check_approx(Economy.upkeep_per_hour(db, s), (Economy.population(db, s) * 0.8 + Economy.army_upkeep(db, s)) * s.speed, 0.0001)
	# Asker toplama: piyade × 0,8, atlı değişmez.
	check_approx(Training.unit_time(db, s, "mizrakci"), Training.unit_time(db, plain, "mizrakci") * 0.8)
	check_approx(Training.unit_time(db, s, "akinci"), Training.unit_time(db, plain, "akinci"))
	check_approx(Training.unit_time(db, s, "gocer"), Training.unit_time(db, plain, "gocer"), 0.0001, "Göçmen piyade sayılmaz")
	# Roma'nın Templum'u bunları vermez.
	var roma := _state(db, "roma", 10)
	check_approx(Research.battle_factor(db, roma, "triarius", true), Research.battle_factor(db, _state(db, "roma", 0), "triarius", true))
	check_approx(Economy.upkeep_per_hour(db, roma), (Economy.population(db, roma) + Economy.army_upkeep(db, roma)) * roma.speed)


func test_ottoman_mosque_loyalty() -> void:
	var db := real_db()
	var s := _state(db, "osmanli", 10)
	var v := s.village
	v.loyalty = 50.0
	v.loyalty_time = 1000.0
	var plain := db.rivals.loyalty_regen_per_hour * s.speed
	check_approx(Pvp.loyalty_at(db, s, v, 1000.0 + 3600.0), 50.0 + plain * 2.0, 0.0001, "sadakat 2 kat hızlı")
	check_approx(CivEffects.in_village(db, "osmanli", v, CivEffects.LOYALTY_DROP), 0.3)
	check_approx(CivEffects.in_village(db, "roma", v, CivEffects.LOYALTY_DROP), 0.0)


func test_roman_temple_defense_heal_production_and_hero() -> void:
	var db := real_db()
	var plain := _state(db, "roma", 0)
	var s := _state(db, "roma", 10)
	check_approx(float(Raids.village_defense(db, s)["bonus"]) - float(Raids.village_defense(db, plain)["bonus"]), 0.1,
			0.0001, "Kutsal koruma +%10")
	check_approx(Combat.heal_ratio(db, s) - Combat.heal_ratio(db, plain), 0.1, 0.0001, "Şifa +%10")
	for res_id in db.resource_ids:
		check_approx(Economy.production_bonus(db, s).get(res_id, 0.0) - Economy.production_bonus(db, plain).get(res_id, 0.0),
				0.05, 0.0001, "Pax Romana %s" % res_id)
	check_approx(Hero.revive_time(db, s), Hero.revive_time(db, plain) * 0.7, 0.001, "diriltme süresi −%30")
	for res_id in db.resource_ids:
		check_eq(Hero.revive_cost(db, s)[res_id], roundi(Hero.revive_cost(db, plain)[res_id] * 0.7))
	check_approx(Hero.regen_per_second(db, s), Hero.regen_per_second(db, plain) * 1.3, 0.000001, "iyileşme +%30")
	# Osmanlı'nın Camisi bunları vermez.
	var osm := _state(db, "osmanli", 10)
	check_approx(float(Raids.village_defense(db, osm)["bonus"]), float(Raids.village_defense(db, _state(db, "osmanli", 0))["bonus"]))
	check_approx(Combat.heal_ratio(db, osm), 0.0)


func test_hero_effects_use_best_village() -> void:
	var db := real_db()
	var s := _state(db, "roma", 4)
	var other := Villages.add_village(db, s, 2, 2)
	bless(db, s, 10, other)
	check_approx(CivEffects.best(db, s, CivEffects.HERO_REVIVE), 0.3, 0.0001, "en yüksek seviyeli köy")
	check_approx(CivEffects.village(db, s, CivEffects.PRODUCTION), 0.02, 0.0001, "üretim yalnızca kendi köyünde")


func test_effect_text() -> void:
	var db := real_db()
	db.set_display_civ("roma")
	var lines := UiText.building_effects(db, db.buildings["cami"], 10)
	check(lines.has("Güçlendirmeler en fazla seviye 10: Kutsal koruma, Şifa, Tanrıların lütfu, Pax Romana"), str(lines))
	check_eq(UiText.blessing_effects_text(db, "roma", "lutuf", 10, " · "),
			"Tanrıların lütfu: kahramanın diriltme süresi ve bedeli −%30 · " + UiText.civ_effect_text("hero_regen", 0.3, "roma"))
	db.set_display_civ("osmanli")
	check_eq(UiText.blessing_effects_text(db, "osmanli", "attack", 10), "Gazâ ruhu: bu köyden çıkan seferlerde saldırı +%10")
	check_eq(UiText.blessing_effects_text(db, "osmanli", "population_upkeep", 10), "İmaret: nüfusun tahıl tüketimi −%20")
