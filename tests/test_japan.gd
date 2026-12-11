extends TestCase
## Feodal Japonya: dördüncü medeniyet (Görkem'in isteği, 2026-12-11; CLAUDE.md §4.43). Birlikler, Buşido bonusları,
## Jinja, hükümdarlar, adlar, rakip klanlar.


func _state(db: GameDb, civ: String = "japon") -> GameStateData:
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_SINGLE, 1, 0, civ)
	s.raid_enabled = false
	s.round_over = true
	return s


func test_data_units_for_every_role() -> void:
	var db := real_db()
	check_eq(db.units_of("japon"), ["ashigaru", "shinobi", "samuray", "kiba_musha", "kaitakusha", "daikan", "hatamoto"] as Array[String])
	var expected := {"mizrakci": "ashigaru", "gozcu": "shinobi", "kilic": "samuray", "akinci": "kiba_musha",
			"gocer": "kaitakusha", "subasi": "daikan", "yeniceri": "hatamoto"}
	for role: String in expected:
		check_eq(db.unit_for_role("japon", role), expected[role], role)
		check_eq(db.units[expected[role]].civ, "japon")
	check(db.units["kiba_musha"].cavalry, "Kiba Musha atlı")
	check(db.units["shinobi"].scout)
	check_eq(db.units["shinobi"].scout_power, 12.0, "Shinobi'nin gözleme gücü yüksek")
	check(db.units["kaitakusha"].settler)
	check(db.units["daikan"].conqueror)
	check_eq(Training.units_trained_at(db, "kisla", "japon"), ["ashigaru", "shinobi", "samuray"] as Array[String])
	check_eq(Training.units_trained_at(db, "saray", "japon"), ["hatamoto"] as Array[String])
	check_eq(db.civilizations.names["japon"], "Feodal Japonya")
	for unit_id in db.units_of("japon"):
		check(db.visuals.icons.has("unit_" + unit_id), "simge: " + unit_id)
		check(db.visuals.portraits.has(unit_id), "portre: " + unit_id)
		check(db.visuals.figures.has(unit_id), "çizim: " + unit_id)
	check(db.visuals.icons.has("civ_japon"), "amblem")
	check(db.visuals.portraits.has("hero_japon"), "Bushō'nun portresi")
	check(db.civilizations.flags.has("japon"), "bayrak")


func test_player_trains_only_own_units() -> void:
	var db := real_db()
	var s := _state(db)
	s.building_levels["kisla"] = 1
	for res_id in db.resource_ids:
		s.resources[res_id] = 5000.0
	check_eq(Training.check_train(db, s, "ashigaru", 1), Training.RESULT_OK)
	check_eq(Training.check_train(db, s, "mizrakci", 1), Training.FAIL_INVALID)
	check_eq(Training.check_train(db, s, "karl", 1), Training.FAIL_INVALID)
	s.village.troops["ashigaru"] = 5
	check_eq(Quests.unit_total(db, s, "mizrakci"), 5, "Ashigaru Mızrakçı görevini sayar")


func test_bushido_bonuses() -> void:
	var on := civ_db()
	var off := real_db()   # medeniyet bonusları kapalı
	var j := _state(on)
	var plain := _state(off)
	for s: GameStateData in [j, plain]:
		s.building_levels["kisla"] = 3
		s.building_levels["ahir"] = 1
		s.building_levels["konak"] = 8
	check_approx(Training.unit_time(on, j, "samuray"), Training.unit_time(off, plain, "samuray") * 0.85, 0.01, "piyade −%15")
	check_approx(Training.unit_time(on, j, "ashigaru"), Training.unit_time(off, plain, "ashigaru") * 0.85, 0.01)
	check_approx(Training.unit_time(on, j, "kiba_musha"), Training.unit_time(off, plain, "kiba_musha"), 0.01, "atlıya yok")
	check_approx(Training.unit_time(on, j, "kaitakusha"), Training.unit_time(off, plain, "kaitakusha"), 0.01, "göçere yok")
	check_approx(Combat.heal_ratio(on, j), 0.1, 0.0001, "iyileşme +%10")
	check_approx(Combat.heal_ratio(off, plain), 0.0, 0.0001)
	var o := _state(on, "osmanli")
	o.building_levels["kisla"] = 3
	check_approx(Combat.heal_ratio(on, o), 0.0, 0.0001, "Osmanlı'da yok")
	check_approx(Research.battle_factor(on, j, "samuray", true), 1.0, 0.0001, "saldırı bonusu yok")
	check_eq(UiText.civ_bonuses_text(on, "japon"), "piyade %15 daha kısa sürede eğitilir, kazanılan savaşta iyileşme +%10")


func test_jinja_effects() -> void:
	var db := real_db()
	var plain := _state(db)
	var s := _state(db)
	bless(db, s, 10)
	check_eq(CivEffects.entries(db, db.buildings["cami"], "japon").size(), 4)
	check_approx(Research.battle_factor(db, s, "samuray", true) - Research.battle_factor(db, plain, "samuray", true),
			0.1, 0.0001, "Hachiman'ın kudreti: saldırı +%10")
	var with_jinja := Economy.production_bonus(db, s)
	var without := Economy.production_bonus(db, plain)
	for res_id in db.resource_ids:
		check_approx(with_jinja[res_id] - without[res_id], 0.05, 0.0001, "Inari'nin bereketi " + res_id)
	check_approx(CivEffects.best(db, s, CivEffects.HERO_REVIVE), 0.3, 0.0001, "Susanoo: diriltme −%30")
	check_approx(CivEffects.village(db, s, CivEffects.HEAL), 0.1, 0.0001, "Yakushi'nin şifası")
	check_eq(UiText.blessing_effects_text(db, "japon", "attack", 10), "Hachiman'ın kudreti: bu köyden çıkan seferlerde saldırı +%10")


func test_rulers() -> void:
	var db := real_db()
	check_eq(db.rulers.ids_of("japon"), ["takeda", "nobunaga", "hideyoshi", "ieyasu"] as Array[String])
	var s := _state(db)
	s.building_levels["saray"] = 5
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in db.resource_ids:
		s.resources[res_id] = 10000.0
	check_eq(Rulers.check(db, s, "ragnar"), Rulers.FAIL_INVALID, "başka medeniyetin hükümdarı")
	check_eq(Rulers.start(db, s, "ieyasu", 1000.0), Rulers.RESULT_OK)
	Simulation.advance(db, s, 1000.0 + Rulers.time(db, s) + 1.0)
	check_eq(s.rulers, ["ieyasu"] as Array[String])
	check_approx(Rulers.bonus(db, s, RulersDef.DEFENSE), 0.12)


func test_names() -> void:
	var db := civ_db()
	check_eq(db.building_name_for("japon", "konak"), "Tenshu")
	check_eq(db.building_name_for("japon", "cami"), "Jinja")
	check_eq(db.building_name_for("japon", "saray"), "Gosho")
	check_eq(db.title_name_for("japon", 4), "Shōgun")
	check_eq(Civilizations.text(db, "japon", "Kışla inşa et, Kışlayı yükselt."), "Dōjō inşa et, Dōjō'yu yükselt.")
	check_eq(Civilizations.text(db, "japon", "Toplam 5 Mızrakçı"), "Toplam 5 Ashigaru")
	check_eq(Civilizations.text(db, "japon", "Merkez Konak'ı 3'e çıkar"), "Tenshu'yu 3'e çıkar")
	check_eq(Civilizations.text(db, "japon", "Zaim unvanını al"), "Jitō unvanını al")
	var s := _state(db)
	check_eq(s.hero_name, "Bushō")
	check(s.capital().name in db.civilizations.village_names["japon"], "ilk köy Japon adıyla: " + s.capital().name)
	check_eq(Civilizations.rival_kind(db, "japon"), "Japon klanı")
	for town: String in db.civilizations.village_names["japon"]:
		Villages.add_village(db, s, 0, 0).name = town
	check_eq(Civilizations.new_village_name(db, s, "japon", 77), "Shinden 77")


func test_rival_japanese_clans() -> void:
	var db := real_db()
	var s := with_rivals(new_state())
	var clans: Array = []
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and site.civ == "japon":
			clans.append(site)
	check(not clans.is_empty(), "Japon klanları var")
	for site: MapSite in clans:
		check(site.name in db.rivals.civ_names["japon"], "gerçek ad: " + site.name)
		for unit_id: String in site.troops:
			check_eq(db.units[unit_id].civ, "japon", "kendi birlikleriyle savunur: " + unit_id)


func test_civilization_is_saved() -> void:
	var db := real_db()
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(_state(db)))), 1000.0, warnings)
	check_eq(warnings.size(), 0, ", ".join(warnings))
	check_eq(back.civilization, "japon")
