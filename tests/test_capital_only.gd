extends TestCase
## Yalnızca başkentte kurulan binalar, başkentin İbadethane'si her köye, kasabada sonraki köyün Suru 10 (Görkem,
## 2026-12-21: "sadece merkez köye inşa edilmesi yeterli olan binalar diğer köylerde inşa edilmesin").


func _state() -> GameStateData:
	var s := new_state(1000.0)
	s.title_rank = 4
	return s


func test_capital_only_buildings() -> void:
	var db := real_db()
	var s := _state()
	var ids: Array[String] = []
	for id in db.building_ids:
		if db.buildings[id].capital_only:
			ids.append(id)
	ids.sort()
	check_eq(ids, ["agil", "ashane", "cami", "medrese", "saray", "tabakhane"] as Array[String])
	var other := Villages.found(db, s, 5, 5)
	s.use_village(other)
	other.building_levels["konak"] = 10
	other.building_levels["kisla"] = 5
	for res_id in db.resource_ids:
		other.resources[res_id] = 50000.0
	for id in ids:
		check_eq(Construction.check_building_upgrade(db, s, id), Construction.FAIL_CAPITAL_ONLY, id)


func test_town_wall_starts_at_max() -> void:
	var db := real_db()
	var s := _state()
	var near := Villages.found(db, s, 1, 0)
	var far := Villages.found(db, s, 5, 5)
	check_eq(int(near.building_levels.get("sur", 0)), db.buildings["sur"].max_level, "bitişik köy: Sur 10")
	check_eq(int(far.building_levels.get("sur", 0)), 0, "uzak köy: Sur yok")


func test_capital_blessings_reach_every_village() -> void:
	var db := real_db()
	var s := _state()
	bless(db, s, 5, s.capital())
	var capital_value := CivEffects.village(db, s, CivEffects.POPULATION_UPKEEP)
	check(capital_value > 0.0, "başkentte İmaret etkili")
	var other := Villages.found(db, s, 5, 5)
	s.use_village(other)
	check_approx(CivEffects.village(db, s, CivEffects.POPULATION_UPKEEP), capital_value, 0.0001, "diğer köyde de")


## v62 göçü: başkent dışındaki kopyalar kalkar, bedelleri ve süren işleri iade edilir; kasabadaki sonraki köyün Suru 10.
func test_old_save_removes_copies_and_refunds() -> void:
	var db := real_db()
	var s := _state()
	var near := Villages.found(db, s, 1, 0)
	near.building_levels["sur"] = 2   # eski kayıtta kasaba köyünün Suru düşük
	var other := Villages.found(db, s, 5, 5)
	other.building_levels["medrese"] = 2
	other.building_levels["agil"] = 1
	for res_id in db.resource_ids:
		other.resources[res_id] = 100.0
	var expected: Dictionary[String, int] = {}
	for level in 2:
		expected = Combat.plus(expected, Construction.building_cost_at(db, "medrese", level))
	expected = Combat.plus(expected, Construction.building_cost_at(db, "agil", 0))
	var d := SaveCodec.encode(s)
	d["version"] = 61
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(d)), 1000.0, warnings)
	var moved := back.village_at(5, 5)
	back.use_village(moved)
	check_eq(int(moved.building_levels.get("medrese", 0)), 0, "Medrese kalktı")
	check_eq(int(moved.building_levels.get("agil", 0)), 0, "Ağıl kalktı")
	for res_id in db.resource_ids:
		check_approx(moved.resources[res_id], minf(100.0 + expected[res_id], float(Economy.capacity(db, back, res_id))),
				1.0, "%s iade" % res_id)
	check(Array(warnings).any(func(w: String) -> bool: return w.contains("iade")), str(warnings))
	check_eq(int(back.village_at(1, 0).building_levels.get("sur", 0)), db.buildings["sur"].max_level, "kasaba Suru 10")
	check_eq(int(back.capital().building_levels.get("sur", 0)), 0, "başkentin Suru değişmez")
