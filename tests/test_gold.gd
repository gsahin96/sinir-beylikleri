extends TestCase
## Altın (Görkem'in isteği, 2026-12-15; data/gold.json, core/Gold): hazine, damarlar, ganimet, haraç, macera kesesi,
## seçkin birlik ve hükümdar bedeli, kayıt v48.


func _vein(s: GameStateData) -> MapSite:
	for k: String in s.sites:
		if Gold.is_vein(s.sites[k]):
			return s.sites[k]
	return null


func _vein_keys(s: GameStateData) -> Array[String]:
	var keys: Array[String] = []
	for k: String in s.sites:
		if Gold.is_vein(s.sites[k]):
			keys.append(k)
	keys.sort()
	return keys


func test_data() -> void:
	var db := real_db()
	check_eq(db.gold.name, "Altın")
	check_eq(db.gold.vein_count(15), 2)
	check_eq(db.gold.vein_count(25), 4)
	check_eq(db.gold.vein_count(51), 12)
	check_approx(db.gold.vein_income_per_hour, 4.0)
	check_eq(db.units["yeniceri"].gold, 5)
	check_eq(db.units["praetorianus"].gold, 5)
	check_eq(db.units["varang"].gold, 5)
	check_eq(db.units["hatamoto"].gold, 5)
	check_eq(db.units["mizrakci"].gold, 0)
	check_eq(db.rulers.gold_cost, 300)


func test_new_world_has_guarded_veins_far_from_home() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(s.gold, 0.0, "yeni oyuncunun hazinesi boş")
	var veins := 0
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if not Gold.is_vein(site):
			continue
		veins += 1
		check(World.distance(site.x, site.y) >= db.gold.vein_min_distance, "damar köye çok yakın: %s" % k)
		check(site.troop_count() > 0, "damarı hayvanlar korur")
		check_eq(site.level, db.gold.vein_level)
		check_approx(site.stash.get(Gold.ID, 0.0), db.gold.vein_stash_start)
		check(not Rivers.is_river(s, site.x, site.y))
	check_eq(veins, 2)
	var again := new_state()
	check_eq(_vein_keys(again), _vein_keys(s), "aynı tohum aynı damarlar")


func test_vein_stash_grows_and_is_looted_into_treasury() -> void:
	var db := real_db()
	var s := new_state()
	var vein := _vein(s)
	World.update_site(db, s, vein, 1000.0 + 3600.0 * 10.0 / s.speed)   # 10 oyun saati
	check_approx(vein.stash[Gold.ID], minf(db.gold.vein_stash_cap, db.gold.vein_stash_start
			+ 10.0 * db.gold.vein_stash_growth_hour), 0.01)
	var stash: Dictionary[String, float] = {Gold.ID: 100.0}
	var loot := Combat.take_loot(db, stash, 500)
	check_eq(loot[Gold.ID], 100, "yalnızca altın varsa hepsi taşınır")
	check_approx(stash[Gold.ID], 0.0)
	var lost := Economy.gain(db, s, loot)
	check_eq(lost, 0.0)
	check_approx(s.gold, 100.0, 0.001, "ganimetteki altın hazineye")
	check_approx(s.resources["wood"], 750.0, 0.001, "köy deposuna girmez")


func test_camps_carry_gold() -> void:
	var db := real_db()
	var s := new_state()
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_camp():
			check_approx(site.stash.get(Gold.ID, 0.0), db.gold.camp_start_per_level * site.level, 0.001)
	var stash: Dictionary[String, float] = {"wood": 100.0, "clay": 100.0, "iron": 100.0, "crop": 100.0, Gold.ID: 20.0}
	var loot := Combat.take_loot(db, stash, 210)
	check_eq(loot[Gold.ID], 10, "altın da ganimetle orantılı")
	check(not Combat.take_loot(db, {"wood": 10.0} as Dictionary[String, float], 50).has(Gold.ID),
			"altın yoksa ganimette anahtarı da yok")


func test_annexed_vein_and_vassal_pay_gold() -> void:
	var db := real_db()
	var s := new_state()
	var vein := _vein(s)
	vein.troops.clear()
	s.building_levels["konak"] = 3
	check_eq(World.annex(db, s, vein.key(), 1000.0), World.RESULT_OK)
	var rival := MapSite.new()
	rival.kind = MapSite.KIND_RIVAL
	rival.x = 6
	rival.y = 6
	rival.level = 4
	rival.vassal = true
	rival.owner_village = s.village.id
	s.sites[rival.key()] = rival
	var expected := (db.gold.vein_income_per_hour + db.gold.rival_tribute_per_level_hour * 4) * s.speed
	check_approx(Gold.income_per_hour(db, s), expected, 0.001)
	Gold.accumulate(db, s, 1800.0)
	check_approx(s.gold, expected / 2.0, 0.001)
	rival.vassal = false   # isyan etti: haraç kesildi
	check_approx(Gold.income_per_hour(db, s), db.gold.vein_income_per_hour * s.speed, 0.001)
	# Simülasyonla birikir ve vaha üretim bonusu vermez.
	var before := s.gold
	Simulation.advance(db, s, s.last + 3600.0)
	check_approx(s.gold - before, db.gold.vein_income_per_hour * s.speed, 0.01)
	check_approx(World.production_bonus(db, s)["wood"], 0.0)


func test_elite_units_cost_gold() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["saray"] = 1
	s.building_levels["silahhane"] = 5
	s.building_levels["kisla"] = 5
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in db.resource_ids:
		s.resources[res_id] = 10000.0
	check_eq(Training.check_train(db, s, "yeniceri", 1), Training.FAIL_GOLD, "altınsız Yeniçeri yok")
	check_eq(Training.max_affordable(db, s, "yeniceri"), 0)
	s.gold = 12.0
	check_eq(Training.max_affordable(db, s, "yeniceri"), 2)
	check_eq(Training.check_train(db, s, "yeniceri", 3), Training.FAIL_GOLD)
	check_eq(Training.start(db, s, "yeniceri", 2, 1000.0), Training.RESULT_OK)
	check_approx(s.gold, 2.0)
	check_eq(Training.check_train(db, s, "mizrakci", 1), Training.RESULT_OK, "sıradan birlik altın istemez")


func test_ruler_costs_gold_and_cancel_refunds_it() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_SINGLE, 1, 0, "osmanli")
	s.raid_enabled = false
	s.round_over = true
	s.building_levels["saray"] = 5
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in db.resource_ids:
		s.resources[res_id] = 16000.0
	var ruler := Rulers.ids(db, s)[0]
	check_eq(Rulers.check(db, s, ruler), Rulers.FAIL_GOLD)
	s.gold = 350.0
	check_eq(Rulers.start(db, s, ruler, 1000.0), Rulers.RESULT_OK)
	check_approx(s.gold, 50.0)
	check(Rulers.cancel(db, s))
	check_approx(s.gold, 350.0, 0.001, "iptalde altın iade")


func test_adventure_purse() -> void:
	var db := real_db()
	var s := with_hero(new_state())
	var purses := 0
	for i in 200:
		var a := Adventure.new()
		a.id = s.take_id()
		a.x = 2
		a.y = 0
		a.expires_at = 1.0e12
		s.adventures.append(a)
		s.hero_health = db.hero.max_health
		var report := Adventures.resolve(db, s, a, 1000.0)
		if report["loot"].has(Gold.ID):
			purses += 1
			check_eq(report["loot"][Gold.ID], floori(db.gold.adventure_base + db.gold.adventure_per_distance * 2.0))
	check(purses > 20 and purses < 65, "200 macerada %d kese (%%20)" % purses)


func test_save_round_trip_and_old_world_gets_veins() -> void:
	var db := real_db()
	var s := new_state()
	s.gold = 123.5
	var d := SaveCodec.encode(s)
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(d)), 1000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_approx(back.gold, 123.5)
	check_eq(_vein_keys(back), _vein_keys(s), "damarlar kayıtta")
	# v47 kaydı: damarsız dünya, hazine yok → damarlar yerleşir, hazine 0.
	for k: String in s.sites.keys():
		if Gold.is_vein(s.sites[k]):
			s.sites.erase(k)
	d = SaveCodec.encode(s)
	d["version"] = 47
	d["players"][0].erase("gold")
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(back.gold, 0.0)
	var veins := 0
	for k: String in back.sites:
		if Gold.is_vein(back.sites[k]):
			veins += 1
	check_eq(veins, 2, "eski dünyaya damarlar eklenir")
