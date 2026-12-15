extends TestCase
## Oyun planı adım 4: sıralama (ZP, nüfus, saldırı, savunma), savaş puanları, kayıt v18.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


func _rival(s: GameStateData, x: int, y: int, level: int, rival_name: String) -> MapSite:
	var db := real_db()
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = rival_name
	site.color = "#7A3E9D"
	site.x = x
	site.y = y
	site.level = level
	site.base_troops = Rivals.base_troops(db, level)
	site.troops = site.base_troops.duplicate()
	for res_id in db.resource_ids:
		site.stash[res_id] = 0.0
	site.last = s.last
	site.next_level_at = 0.0
	site.loyalty = db.rivals.loyalty_max
	s.sites[site.key()] = site
	return site


func test_battle_points_formula() -> void:
	var db := real_db()
	# Eşkıya 25 + 20 = 45, Mızrakçı 10 + 35 = 45; ÷ 10.
	check_approx(Victory.battle_points(db, _troops({"eskiya": 2, "mizrakci": 1})), 13.5)
	check_approx(Victory.battle_points(db, {} as Dictionary[String, int]), 0.0)


func test_rival_population_is_template() -> void:
	var db := real_db()
	check_eq(Rivals.template_population(db, 3), 18 * 3 + 4 * 3 + 2, "araziler 3, Konak/Sur/Depo/Ambar 3, Kışla 2")
	check_eq(Rivals.template_population(db, 10), 18 * 22 + 4 * 22 + 7, "seviye 10'un nüfusu 22, Kışla 5'in 7")


func test_standings_have_all_categories() -> void:
	var db := real_db()
	var s := new_state()
	_rival(s, 5, 0, 1, "Doğu Beyliği")
	_rival(s, -5, 0, 3, "Batı Beyliği")
	Victory.ensure_regions(db, s)
	Victory.region_with_center(s, -5, 0).vp = 9.0
	s.sites["5,0"].attack_points = 4.0
	s.attack_points = 7.0
	s.defense_points = 2.0
	var rows := Victory.standings(db, s)
	check_eq(rows.size(), 3)
	check_eq(rows[0]["name"], "Batı Beyliği", "ZP'ye göre")
	check_eq(int(rows[0]["population"]), Rivals.template_population(db, 3))
	var player: Dictionary = rows.filter(func(r: Dictionary) -> bool: return r["kind"] == Victory.HOLDER_PLAYER)[0]
	check_eq(int(player["population"]), Titles.total_population(db, s))
	check_approx(float(player["attack"]), 7.0)
	check_eq(Victory.player_rank(rows, "vp"), 2, "iki beylik de 0 değil: Batı 9, oyuncu 0 = Doğu 0 → oyuncu önde")
	check_eq(Victory.player_rank(rows, "attack"), 1)
	check_eq(Victory.player_rank(rows, "population"), 3, "yeni oyuncu nüfusu 1")
	var by_pop := Victory.standings(db, s, "population")
	check_eq(by_pop[0]["name"], "Batı Beyliği")


func test_raid_kills_give_player_defense_points() -> void:
	var db := real_db()
	var s := new_state()
	s.troops["mizrakci"] = 30
	var result := Raids.defend(db, s, 1000.0, _troops({"eskiya": 4}), null)
	check(result["report"]["win"])
	check_approx(s.defense_points, 4 * 45 / 10.0, 0.0001)
	check_approx(float(result["report"]["points"]["defense"]), 18.0)
	check_approx(s.attack_points, 0.0)


func test_rival_attack_gives_rival_attack_points() -> void:
	var db := real_db()
	var s := new_state()
	var site := _rival(s, 5, 0, 3, "Doğu Beyliği")
	s.troops["mizrakci"] = 2
	var result := Raids.defend(db, s, 1000.0, _troops({"kilic": 30}), site)
	check(not result["report"]["win"])
	check_approx(site.attack_points, 2 * 45 / 10.0, 0.0001, "öldürdüğü 2 Mızrakçı")


func test_player_attack_points_and_rival_defense_points() -> void:
	var db := real_db()
	var s := new_state()
	var site := _rival(s, 5, 0, 1, "Doğu Beyliği")   # 16 Mızrakçı, 4 Gözcü
	s.troops["akinci"] = 60
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 5, 0, _troops({"akinci": 60}), 1000.0),
			Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves[0].end_time)
	var report: Dictionary = s.reports[0]
	check(report["win"])
	var killed: Dictionary = report["defender_losses"]
	check_approx(s.attack_points, (int(killed.get("mizrakci", 0)) * 45 + int(killed.get("gozcu", 0)) * 10) / 10.0, 0.0001)
	check_approx(float(report["points"]["attack"]), s.attack_points)
	var lost: Dictionary = report["lost"]
	check_approx(site.defense_points, int(lost.get("akinci", 0)) * (90 + 25) / 10.0, 0.0001)


func test_camp_attack_counts_for_player() -> void:
	var db := real_db()
	var s := new_state()
	var camp: MapSite = null
	for k: String in s.sites:
		if s.sites[k].is_camp():
			camp = s.sites[k]
			break
	s.troops["akinci"] = 200
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, camp.x, camp.y, _troops({"akinci": 200}), 1000.0),
			Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves[0].end_time)
	check(s.attack_points > 0.0, "eşkıya obası saldırı puanı verir")


func test_save_round_trip_and_old_save() -> void:
	var db := real_db()
	var s := new_state()
	var site := _rival(s, 5, 0, 2, "Doğu Beyliği")
	s.attack_points = 12.5
	s.defense_points = 3.0
	site.defense_points = 6.0
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check_approx(loaded.attack_points, 12.5)
	check_approx(loaded.defense_points, 3.0)
	check_approx(loaded.sites["5,0"].defense_points, 6.0)
	check(SaveCodec.CURRENT_VERSION >= 18, "v18 veya sonrası")
	var old := flatten_players(SaveCodec.encode(s))
	old["version"] = 17
	old.erase("battle_points")
	old["sites"]["5,0"].erase("defense_points")
	loaded = SaveCodec.decode(db, old, 1000.0, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	check_approx(loaded.attack_points, 0.0)
	check_approx(loaded.sites["5,0"].defense_points, 0.0)
