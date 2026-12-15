extends TestCase
## Vikingler: üçüncü medeniyet (Görkem'in isteği, 2026-12-11; CLAUDE.md §4.40). Birlikler, bonuslar, Hof, hükümdarlar,
## adlar, rakip yurtları.


func _state(db: GameDb, civ: String = "viking") -> GameStateData:
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_SINGLE, 1, 0, civ)
	s.raid_enabled = false
	s.round_over = true
	s.gold = 10000.0   # hükümdarın ve seçkin birliğin altın bedeli (Gold)
	return s


func test_data_units_for_every_role() -> void:
	var db := real_db()
	check_eq(db.units_of("viking"), ["karl", "njosnari", "berserker", "hirdman", "bondi", "godi", "varang", "hrutr", "valslongva"] as Array[String])
	var expected := {"mizrakci": "karl", "gozcu": "njosnari", "kilic": "berserker", "akinci": "hirdman",
			"gocer": "bondi", "subasi": "godi", "yeniceri": "varang", "kocbasi": "hrutr", "mancinik": "valslongva"}
	for role: String in expected:
		check_eq(db.unit_for_role("viking", role), expected[role], role)
		check_eq(db.units[expected[role]].civ, "viking")
	check(db.units["hirdman"].cavalry, "Hirdman atlı")
	check(db.units["njosnari"].scout)
	check(db.units["bondi"].settler)
	check(db.units["godi"].conqueror)
	check_eq(Training.units_trained_at(db, "kisla", "viking"), ["karl", "njosnari", "berserker"] as Array[String])
	check_eq(Training.units_trained_at(db, "saray", "viking"), ["varang"] as Array[String])
	check_eq(db.civilizations.names["viking"], "Vikingler")
	for unit_id in db.units_of("viking"):
		check(db.visuals.icons.has("unit_" + unit_id), "simge: " + unit_id)
		check(db.visuals.portraits.has(unit_id), "portre: " + unit_id)
		check(db.visuals.figures.has(unit_id), "çizim: " + unit_id)
	check(db.visuals.icons.has("civ_viking"), "amblem")


func test_player_trains_only_own_units() -> void:
	var db := real_db()
	var s := _state(db)
	s.building_levels["kisla"] = 1
	for res_id in db.resource_ids:
		s.resources[res_id] = 5000.0
	check_eq(Training.check_train(db, s, "karl", 1), Training.RESULT_OK)
	check_eq(Training.check_train(db, s, "mizrakci", 1), Training.FAIL_INVALID)
	check_eq(Training.check_train(db, s, "triarius", 1), Training.FAIL_INVALID)
	s.village.troops["karl"] = 5
	check_eq(Quests.unit_total(db, s, "mizrakci"), 5, "Karl Mızrakçı görevini sayar")


func test_bonuses_march_speed_and_attack() -> void:
	var db := civ_db()
	var v := _state(db)
	var o := _state(db, "osmanli")
	var troops: Dictionary[String, int] = {"karl": 10}
	var ottoman: Dictionary[String, int] = {"mizrakci": 10}
	# Karl ve Mızrakçı aynı hızda (7): Viking ordusu %15 hızlı yürür.
	check_approx(Expeditions.travel_time(db, v, troops, 3, 4), Expeditions.travel_time(db, o, ottoman, 3, 4) / 1.15, 0.01)
	check_approx(Expeditions.march_bonus(db, v), 0.15)
	check_approx(Research.battle_factor(db, v, "karl", true), 1.05, 0.0001, "saldırı +%5")
	check_approx(Research.battle_factor(db, v, "karl", false), 1.0, 0.0001, "savunmada yok")
	check_approx(Research.battle_factor(db, o, "mizrakci", true), 1.0)
	check_approx(Combat.carry_factor(db, v), 1.0, 0.0001, "ganimet bonusu Osmanlı'nın")


func test_hof_effects() -> void:
	var db := real_db()
	var plain := _state(db)
	var s := _state(db)
	bless(db, s, 10)
	check_eq(CivEffects.entries(db, db.buildings["cami"], "viking").size(), 4)
	check_approx(Research.battle_factor(db, s, "berserker", true) - Research.battle_factor(db, plain, "berserker", true),
			0.1, 0.0001, "Odin'in öfkesi: saldırı +%10")
	var with_hof := Economy.production_bonus(db, s)
	var without := Economy.production_bonus(db, plain)
	for res_id in db.resource_ids:
		check_approx(with_hof[res_id] - without[res_id], 0.05, 0.0001, "Freyr'in bereketi " + res_id)
	check_approx(CivEffects.best(db, s, CivEffects.HERO_REVIVE), 0.3, 0.0001, "Valhalla: diriltme −%30")
	check_approx(CivEffects.village(db, s, CivEffects.HEAL), 0.1, 0.0001, "Eir'in şifası")
	check_approx(CivEffects.village(db, s, CivEffects.VILLAGE_DEFENSE), 0.0, 0.0001, "Roma'nın etkisi yok")
	check_eq(UiText.blessing_effects_text(db, "viking", "attack", 10), "Odin'in öfkesi: bu köyden çıkan seferlerde saldırı +%10")
	check_eq(UiText.blessing_effects_text(db, "viking", "production", 10), "Freyr'in bereketi: tüm kaynak üretimi +%5")


func test_rulers() -> void:
	var db := real_db()
	check_eq(db.rulers.ids_of("viking"), ["ragnar", "harald", "erik", "knut"] as Array[String])
	var s := _state(db)
	s.building_levels["saray"] = 5
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in db.resource_ids:
		s.resources[res_id] = 10000.0
	check_eq(Rulers.check(db, s, "fatih"), Rulers.FAIL_INVALID, "başka medeniyetin hükümdarı")
	check_eq(Rulers.start(db, s, "ragnar", 1000.0), Rulers.RESULT_OK)
	Simulation.advance(db, s, 1000.0 + Rulers.time(db, s) + 1.0)
	check_eq(s.rulers, ["ragnar"] as Array[String])
	var army := Rulers.begin_army(s, s.rulers)   # savaş etkileri yalnızca katıldığı orduda
	check_approx(Rulers.bonus(db, s, RulersDef.ATTACK), 0.12)
	check_approx(Expeditions.march_bonus(db, s), 0.15, 0.0001, "real_db: medeniyet bonusu kapalı, yalnızca Ragnar")
	Rulers.end_army(s, army)


func test_names() -> void:
	var db := civ_db()
	check_eq(db.building_special_name("viking", "konak"), "Langhus")
	check_eq(db.building_special_name("viking", "cami"), "Hof")
	check_eq(db.building_special_name("viking", "saray"), "Konungshöll")
	check_eq(db.title_name_for("viking", 4), "Konung")
	check_eq(Civilizations.text(db, "viking", "Toplam 5 Mızrakçı"), "Toplam 5 Karl")
	check_eq(Civilizations.text(db, "viking", "Zaim unvanını al"), "Hersir unvanını al")
	var s := _state(db)
	check_eq(s.hero_name, "Hövding")
	check(s.capital().name in db.civilizations.village_names["viking"], "ilk köy İskandinav adıyla: " + s.capital().name)
	check_eq(Civilizations.rival_kind(db, "viking"), "Viking yurdu")
	check_eq(Civilizations.rival_kind(db, "roma"), "Roma şehri")
	check_eq(Civilizations.rival_kind(db, "osmanli"), "beylik")
	check_eq(Civilizations.rival_kinds_text(db), "beylik, Roma şehri, Viking yurdu veya Japon klanı")
	# Ad listesi bitince "Landnam N".
	for town: String in db.civilizations.village_names["viking"]:
		Villages.add_village(db, s, 0, 0).name = town
	check_eq(Civilizations.new_village_name(db, s, "viking", 77), "Landnam 77")
	check_eq(Civilizations.new_village_name(db, s, "osmanli", 77), "Yeni Köy 77")


func test_rival_viking_towns() -> void:
	var db := real_db()
	var s := with_rivals(new_state())
	var vikings: Array = []
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and site.civ == "viking":
			vikings.append(site)
	check(not vikings.is_empty(), "Viking yurtları var")
	for site: MapSite in vikings:
		check(site.name in db.rivals.civ_names["viking"], "gerçek ad: " + site.name)
		for unit_id: String in site.troops:
			check_eq(db.units[unit_id].civ, "viking", "kendi birlikleriyle savunur: " + unit_id)
	check_eq(Rivals.base_troops(db, 5, "viking"), {"karl": 60, "berserker": 30, "hirdman": 15, "njosnari": 12} as Dictionary[String, int])


func test_civilization_is_saved() -> void:
	var db := real_db()
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(_state(db)))), 1000.0, warnings)
	check_eq(warnings.size(), 0, ", ".join(warnings))
	check_eq(back.civilization, "viking")
