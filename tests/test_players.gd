extends TestCase
## Çok oyunculu adım 1 (durum ayrımı): PlayerState, bağlam oyuncu, Simulation tüm oyuncular, dünya sorguları,
## kayıt v20 (v19 → tek oyuncu).


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## Boş bir kare (köy kurulabilir).
func _free_tile(s: GameStateData, min_d: float) -> Vector2i:
	var db := real_db()
	for d in range(int(min_d), db.world.size_def(db.world.default_single_size).radius() + 1):
		for x in range(-d, d + 1):
			for y in range(-d, d + 1):
				if Vector2(x, y).length() >= min_d and Villages.is_free_tile(db, s, x, y):
					return Vector2i(x, y)
	return Vector2i(99, 99)


## İki oyunculu dünya: oyuncu 1 başkenti (0,0), oyuncu 2 başkenti boş bir karede.
func _two_players() -> GameStateData:
	var db := real_db()
	var s := new_state(1000.0)
	var tile := _free_tile(s, 4.0)
	var second := GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	second.raid_enabled = false
	second.adventure_next = 0.0
	second.hero_dead = true
	return s


func test_add_player_has_unique_ids_and_own_state() -> void:
	var s := _two_players()
	check_eq(s.players.size(), 2)
	var p2 := s.players[1]
	check_eq(p2.id, 2)
	check_eq(p2.villages[0].id, 2, "köy kimliği dünyada tekil")
	check(p2.villages[0].capital)
	check(s.player == s.players[0], "bağlam değişmez")
	check_eq(s.villages.size(), 1, "s.villages bağlam oyuncusunun köyleri")
	check_eq(s.all_villages().size(), 2)
	check(s.owner_of(p2.villages[0]) == p2)
	check(s.any_village_at(p2.villages[0].x, p2.villages[0].y) == p2.villages[0])
	check(s.village_at(p2.villages[0].x, p2.villages[0].y) == null, "village_at yalnızca kendi köyleri")
	check(not Villages.is_free_tile(real_db(), s, p2.villages[0].x, p2.villages[0].y), "başka oyuncunun köyü dolu kare")


func test_use_player_switches_proxies() -> void:
	var s := _two_players()
	var p2 := s.players[1]
	var previous := s.use_player(p2)
	check(previous == s.players[0])
	check(s.village == p2.villages[0], "bağlam köyü oyuncunun kendi köyü")
	s.resources["wood"] = 123.0
	s.use_player(previous)
	check_approx(p2.villages[0].resources["wood"], 123.0)
	check(s.resources["wood"] != 123.0, "oyuncu 1'in kaynakları ayrı")


func test_simulation_completes_both_players_jobs_and_restores_context() -> void:
	var db := real_db()
	var s := _two_players()
	var p2 := s.players[1]
	Construction.start_building_upgrade(db, s, "depo", 1000.0)
	var previous := s.use_player(p2)
	Construction.start_building_upgrade(db, s, "ambar", 1000.0)
	s.use_player(previous)
	var events := Simulation.advance(db, s, 1000.0 + 3600.0)
	var done := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_CONSTRUCTION_FINISHED)
	check_eq(done.size(), 2)
	var players_done := done.map(func(e: Dictionary) -> int: return int(e["player"]))
	check(players_done.has(1) and players_done.has(2), "olaylarda oyuncu kimliği")
	check_eq(s.players[0].villages[0].building_levels["depo"], 1)
	check_eq(p2.villages[0].building_levels["ambar"], 1)
	check(s.player == s.players[0] and s.village == s.players[0].villages[0], "bağlam geri konur")


func test_each_player_accumulates_resources() -> void:
	var db := real_db()
	var s := _two_players()
	Simulation.advance(db, s, 1000.0 + 1800.0)
	var p0 := float(db.fields.production_per_hour[0])
	check_approx(s.players[0].villages[0].resources["wood"], 750.0 + 2.0 * p0, 0.01)
	check_approx(s.players[1].villages[0].resources["wood"], 750.0 + 2.0 * p0, 0.01)


func test_moves_and_reports_belong_to_their_player() -> void:
	var db := real_db()
	var s := _two_players()
	var p2 := s.players[1]
	var camp: MapSite = null
	for k: String in s.sites:
		if s.sites[k].is_camp():
			camp = s.sites[k]
			break
	var previous := s.use_player(p2)
	s.troops["gozcu"] = 1
	check_eq(Expeditions.send(db, s, Expedition.TYPE_SCOUT, camp.x, camp.y, _troops({"gozcu": 1}), 1000.0),
			Expeditions.RESULT_OK)
	var end := s.moves[0].end_time
	s.use_player(previous)
	check(s.moves.is_empty(), "oyuncu 1'in seferi yok")
	var events := Simulation.advance(db, s, end + 1.0)
	var arrivals := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_EXPEDITION)
	check_eq(int(arrivals[0]["player"]), 2)
	check(s.reports.is_empty(), "rapor oyuncu 1'e gelmez")
	check_eq(p2.reports.size(), 1)
	check(p2.flags.get("scouted", false))
	check(not s.flags.get("scouted", false))


func test_rival_attacks_nearest_village_of_any_player() -> void:
	var db := real_db()
	var s := _two_players()
	s.rival_attacks_enabled = true
	var p2_village := s.players[1].villages[0]
	# Oyuncu 2'nin köyünün hemen yanında bir beylik.
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	site.color = "#7A3E9D"
	site.level = 3
	site.base_troops = Rivals.base_troops(db, 3)
	site.troops = site.base_troops.duplicate()
	for res_id in db.resource_ids:
		site.stash[res_id] = 0.0
	site.last = 1000.0
	site.loyalty = db.rivals.loyalty_max
	for dx in [1, -1, 2, -2]:
		var x: int = p2_village.x + dx
		if s.site_at(x, p2_village.y) == null and s.any_village_at(x, p2_village.y) == null and World.in_bounds(db, s, x, p2_village.y):
			site.x = x
			site.y = p2_village.y
			break
	site.next_attack_at = 1100.0
	s.sites[site.key()] = site
	rival_knows(s, site, p2_village, 1000.0)
	Simulation.advance(db, s, 1100.0)
	check_eq(s.rival_attacks.size(), 1)
	var army := s.rival_attacks[0]
	check_eq(army.target_id, p2_village.id, "en yakın köy oyuncu 2'nin")
	var events := Simulation.advance(db, s, army.end_time + 1.0)
	var arrived := events.filter(func(e: Dictionary) -> bool:
		return e["type"] == Simulation.EVENT_RIVAL_ATTACK and e["result"]["kind"] == "arrived")
	check_eq(int(arrived[0]["player"]), 2)
	check_eq(s.players[1].reports[0]["kind"], Expeditions.REPORT_DEFENSE, "savunma raporu oyuncu 2'ye")
	check(s.players[0].reports.is_empty())
	check(s.player == s.players[0])


func test_regions_and_standings_per_player() -> void:
	var db := real_db()
	var s := _two_players()
	var p2 := s.players[1]
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	var tile := _free_tile(s, 3.0)
	site.x = tile.x
	site.y = tile.y
	site.level = 2
	s.sites[site.key()] = site
	Victory.ensure_regions(db, s)
	var region := Victory.region_with_center(s, tile.x, tile.y)
	site.vp = 12.0
	var previous := s.use_player(p2)
	Rivals.conquer(db, s, site)
	Victory.refresh(db, s)
	check(Victory.is_player_held(s, region), "oyuncu 2 için tutuluyor")
	check_approx(Victory.player_vp(s), 12.0)
	s.use_player(previous)
	check(not Victory.is_player_held(s, region), "oyuncu 1 için değil")
	check_approx(Victory.player_vp(s), 0.0)
	var rows := Victory.standings(db, s)
	var player_rows := rows.filter(func(r: Dictionary) -> bool: return r["kind"] == Victory.HOLDER_PLAYER)
	check_eq(player_rows.size(), 2)
	check_eq(int(rows[0]["player_id"]), 2, "ZP'de oyuncu 2 önde")
	check_eq(Victory.player_rank(rows, "vp", 1), 2)


func test_raid_hits_its_own_player() -> void:
	var db := real_db()
	var s := _two_players()
	var p2 := s.players[1]
	p2.raid_enabled = true
	p2.raid_next = 1100.0
	var previous := s.use_player(p2)
	var arrival := raid_arrival(db, s)
	s.use_player(previous)
	var events := Simulation.advance(db, s, arrival + 1.0)
	var raids := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID)
	check_eq(raids.size(), 1)
	check_eq(int(raids[0]["player"]), 2)
	check_eq(p2.raid_count, 1)
	check_eq(s.players[0].raid_count, 0)
	check_eq(p2.reports[0]["village"], p2.villages[0].id)


func test_save_round_trip_with_two_players() -> void:
	var db := real_db()
	var s := _two_players()
	s.players[1].name = "Ahmet"
	s.players[1].villages[0].resources["clay"] = 321.0
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	check_eq(loaded.players.size(), 2)
	check_eq(loaded.players[1].id, 2)
	check_eq(loaded.players[1].name, "Ahmet")
	check_eq(loaded.players[1].villages[0].id, 2)
	check_approx(loaded.players[1].villages[0].resources["clay"], 321.0)
	check(loaded.player == loaded.players[0], "bağlam ilk oyuncu")


func test_v19_save_becomes_single_player() -> void:
	var db := real_db()
	var s := new_state()
	s.reports.append({"id": 5, "kind": "scout"})
	var d := flatten_players(SaveCodec.encode(s))
	d["version"] = 19
	check(not d.has("players") and d.has("villages"), "gerçek v19 biçimi")
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	check_eq(loaded.players.size(), 1)
	check_eq(loaded.player.id, 1)
	check_eq(loaded.reports.size(), 1)
	check(SaveCodec.CURRENT_VERSION >= 20, "v20 veya sonrası")


func test_duplicate_village_ids_across_players_are_dropped() -> void:
	var db := real_db()
	var s := _two_players()
	var d := SaveCodec.encode(s)
	d["players"][1]["villages"][0]["id"] = 1   # oyuncu 1'in köyüyle aynı kimlik
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1000.0, warnings)
	check(not warnings.is_empty())
	check_eq(loaded.players[1].villages.size(), 1, "yerine başlangıç köyü kuruldu")
	check(loaded.players[1].villages[0].id != 1)
