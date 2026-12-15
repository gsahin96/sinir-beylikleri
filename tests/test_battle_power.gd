extends TestCase
## Savaş gücünün dökümü (BattlePower; raporda "power"): satırların toplamı savaşın gücüne eşit, beklenen kalemler var,
## bilinmeyen kalan ("other") yok.


func _sum(side: Dictionary) -> float:
	var total := 0.0
	for line: Dictionary in side["lines"]:
		total += float(line["gain"])
	return total


func _keys(side: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	for line: Dictionary in side["lines"]:
		keys.append(str(line["key"]))
	return keys


func _check_side(side: Dictionary, actual: float, expected_keys: Array[String], label: String) -> void:
	check_approx(float(side["total"]), actual, 0.01, label + ": toplam savaşın gücü")
	check_approx(_sum(side), actual, 0.01, label + ": satırların toplamı")
	var keys := _keys(side)
	check(BattlePower.OTHER not in keys, "%s: açıklanamayan kalan olmamalı: %s" % [label, side["lines"]])
	for key in expected_keys:
		check(key in keys, "%s: '%s' kalemi olmalı (%s)" % [label, key, keys])


func test_village_defense_breakdown() -> void:
	var db := real_db()
	var s := with_hero(new_state())
	s.village.building_levels["sur"] = 3
	s.rulers.append("kanuni")
	s.hero_points[HeroDef.POINT_DEFENSE_BONUS] = 2
	s.hero_defends = true
	s.troops["mizrakci"] = 10
	check(Hero.defends_raid(s))
	var outcome := Raids.defend(db, s, s.last, {"eskiya": 30} as Dictionary[String, int], null)
	var report: Dictionary = outcome["report"]
	var power: Dictionary = report["power"]
	_check_side(power["defense"], float(outcome["fight"]["defense"]),
			[BattlePower.BASE, BattlePower.BUILDING, BattlePower.UNITS, BattlePower.HERO, BattlePower.HERO_BONUS,
			BattlePower.RULER], "köy savunması")
	_check_side(power["attack"], float(outcome["fight"]["attack"]), [BattlePower.UNITS], "eşkıyalar")
	# Sur hem sabit hem oranlı kalem.
	var sur_lines := (power["defense"]["lines"] as Array).filter(func(l: Dictionary) -> bool:
			return l["key"] == BattlePower.BUILDING and l["id"] == "sur")
	check_eq(sur_lines.size(), 2)
	check_eq(int(sur_lines[0]["level"]), 3)


func test_camp_attack_breakdown_with_equipment_and_hero() -> void:
	var db := real_db()
	var s := with_hero(new_state())
	s.troops["kilic"] = 40
	s.unit_levels["kilic"] = 2
	s.hero_points[HeroDef.POINT_ATTACK_BONUS] = 3
	var camp: MapSite = null
	for k: String in s.sites:
		if s.sites[k].is_camp():
			camp = s.sites[k]
			break
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, camp.x, camp.y, {"kilic": 40} as Dictionary[String, int],
			s.last, true), Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves[0].end_time + 0.5)
	var report: Dictionary = {}
	for r in s.reports:
		if r.get("kind") == Expeditions.REPORT_ATTACK:
			report = r
	var power: Dictionary = report["power"]
	_check_side(power["attack"], float(power["attack"]["total"]), [BattlePower.UNITS, BattlePower.EQUIPMENT,
			BattlePower.HERO_BONUS, BattlePower.HERO], "oba yağması")
	check(absf(float(power["attack"]["total"]) - float(report["attack"])) <= 0.5)
	_check_side(power["defense"], float(power["defense"]["total"]), [BattlePower.UNITS], "oba")


func test_player_attack_with_walled_ruler() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	s.speed = 50
	var tile := World.spawn_tile(db, s)
	GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	for p in s.players:
		s.use_player(p)
		p.raid_enabled = false
		p.adventure_next = 0.0
		p.protected_until = 0.0
		Hero.die(s)
	s.round_over = true
	s.regions.clear()
	s.use_player(s.players[0])
	s.rulers.append("fatih")
	s.troops["kilic"] = 30
	var target := s.players[1].villages[0]
	target.building_levels["sur"] = 2
	target.troops["mizrakci"] = 5
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, {"kilic": 30} as Dictionary[String, int],
			s.last, false, ["fatih"] as Array[String]), Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves[0].end_time + 0.5)
	finish_battles(s)
	var report: Dictionary = s.players[0].reports[0]
	var power: Dictionary = report["power"]
	_check_side(power["attack"], float(power["attack"]["total"]), [BattlePower.UNITS, BattlePower.RULER], "saldırı")
	var ruler_line: Dictionary = (power["attack"]["lines"] as Array).filter(func(l: Dictionary) -> bool:
			return l["key"] == BattlePower.RULER)[0]
	check(ruler_line.get("walled", false), "Fatih: surlu hedefe")
	check_eq(ruler_line["ids"], ["fatih"])
	check_approx(float(ruler_line["value"]), 0.15)
	_check_side(power["defense"], float(power["defense"]["total"]), [BattlePower.BUILDING, BattlePower.UNITS], "savunma")
	# Savunanın raporunda aynı döküm.
	var defense: Dictionary = s.players[1].reports[0]
	check_eq(defense["power"], power)
