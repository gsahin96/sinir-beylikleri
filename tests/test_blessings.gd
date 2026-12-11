extends TestCase
## İbadethane güçlendirmeleri Silahhane gibi araştırılır (Görkem'in kararları, 2026-12-11; Blessings, CLAUDE.md §4.38):
## köy başına seviye, en fazla ibadethanenin seviyesi, bedel = taban × 2 × 1,3^seviye, köyde tek araştırma.


func _state(db: GameDb, civ: String, temple: int) -> GameStateData:
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_SINGLE, 1, 0, civ)
	s.raid_enabled = false
	s.round_over = true
	s.building_levels["cami"] = temple
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in db.resource_ids:
		s.resources[res_id] = 15000.0
	return s


func test_ids_group_paired_effects() -> void:
	var db := real_db()
	check_eq(Blessings.ids(db, "osmanli"), ["attack", "population_upkeep", "infantry_training_time", "sadakat"] as Array[String])
	check_eq(Blessings.ids(db, "roma"), ["village_defense", "heal", "lutuf", "production"] as Array[String])
	check_eq(Blessings.entries_of(db, "osmanli", "sadakat").size(), 2, "toparlanma + düşüş birlikte")
	check_eq(Blessings.entries_of(db, "roma", "lutuf").size(), 2, "diriltme + iyileşme birlikte")
	check_eq(Blessings.ids(db, "viking").size(), 4)


func test_research_cost_cap_and_effect() -> void:
	var db := real_db()
	var s := _state(db, "osmanli", 2)
	var plain := _state(db, "osmanli", 2)
	check_approx(CivEffects.village(db, s, CivEffects.ATTACK), 0.0, 0.0001, "bina tek başına etki vermez")
	var cost := Blessings.cost(db, s, "attack")
	check_eq(cost["wood"], Construction.round_cost(300 * 2.0, db.balance.cost_rounding), "taban × 2")
	check_approx(Blessings.time(db, s, "attack"), 500.0 * 2.0 / s.speed, 0.001)
	check_eq(Blessings.start(db, s, "attack", 1000.0), Blessings.RESULT_OK)
	check_approx(s.resources["wood"], 15000.0 - cost["wood"], 0.001, "bedel köyden")
	check_eq(Blessings.check(db, s, "population_upkeep"), Blessings.FAIL_BUSY, "köyde tek araştırma")
	var events := Simulation.advance(db, s, 1000.0 + Blessings.time(db, s, "attack") + 1.0)
	check(events.any(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_BLESSING_FINISHED), "olay")
	check_eq(Blessings.level(db, s, "attack"), 1)
	check_approx(CivEffects.village(db, s, CivEffects.ATTACK), 0.01, 0.0001, "seviye 1: +%1")
	check_approx(Research.battle_factor(db, s, "mizrakci", true) - Research.battle_factor(db, plain, "mizrakci", true), 0.01)
	# İkinci seviye bedeli × 1,3.
	check_eq(Blessings.cost(db, s, "attack")["wood"], Construction.round_cost(300 * 2.0 * 1.3, db.balance.cost_rounding))
	Blessings.start(db, s, "attack", s.last)
	Simulation.advance(db, s, s.last + Blessings.time(db, s, "attack") + 1.0)
	check_eq(Blessings.level(db, s, "attack"), 2)
	check_eq(Blessings.check(db, s, "attack"), Blessings.FAIL_BUILDING_LEVEL, "ibadethanenin seviyesini geçemez")
	s.building_levels["cami"] = 10
	check_eq(Blessings.check(db, s, "attack"), Blessings.RESULT_OK)
	check_eq(Blessings.check(db, s, "lutuf"), Blessings.FAIL_INVALID, "başka medeniyetin güçlendirmesi")


func test_levels_are_per_village_and_cancel_refunds() -> void:
	var db := real_db()
	var s := _state(db, "roma", 5)
	var other := Villages.add_village(db, s, 2, 2)
	other.building_levels["cami"] = 5
	s.village.blessing_levels["production"] = 3
	check_approx(CivEffects.village(db, s, CivEffects.PRODUCTION), 0.015, 0.0001)
	check_approx(CivEffects.in_village(db, "roma", other, CivEffects.PRODUCTION), 0.0, 0.0001, "öbür köyde yok")
	var before := s.resources["iron"]
	check_eq(Blessings.start(db, s, "heal", 1000.0), Blessings.RESULT_OK)
	check(Blessings.cancel(db, s))
	check_approx(s.resources["iron"], before, 0.001, "iptalde tam iade")
	check(s.village.blessing_job == null)


func test_save_round_trip_and_migration() -> void:
	var db := real_db()
	var s := _state(db, "viking", 6)
	s.village.blessing_levels["attack"] = 4
	Blessings.start(db, s, "heal", 1000.0)
	var d := SaveCodec.encode(s)
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(back.village.blessing_levels.get("attack", 0), 4)
	check(back.village.blessing_job != null and back.village.blessing_job.blessing == "heal")
	# v40 kaydı: güçlendirmeler binanın seviyesinden geliyordu → hepsi o seviyede başlar.
	d = SaveCodec.encode(_state(db, "osmanli", 7))
	d["version"] = 40
	d["players"][0]["villages"][0].erase("blessings")
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	for id in Blessings.ids(db, "osmanli"):
		check_eq(back.village.blessing_levels.get(id, 0), 7, id)
	check_approx(CivEffects.village(db, back, CivEffects.ATTACK), 0.07, 0.0001, "eski etkisi korunur")
