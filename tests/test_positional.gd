extends TestCase
## Birden çok köy, adım 2 (konumlu seferler): yol süresi çıkış köyünden, dönüş çıkış köyüne, tüketim çıkış
## köyünden, Takviye, kahramanın köyü, baskın hedefi, rakip ordusunun hedefi, vaha/tabi beylik bağlantısı,
## görevler, Silahhane sınırı, kayıt v13.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


func _add_village(s: GameStateData, x: int, y: int) -> VillageState:
	var v := VillageState.create(real_db(), s.villages.size() + 1, x, y, false)
	v.name = "Yeni Köy"
	s.villages.append(v)
	return v


## (3,0)'da 10 eşkıyalı oba; (5,5)'te ikinci köy.
func _state() -> Array:
	var s := new_state(1000.0)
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
	var second := _add_village(s, 5, 5)
	return [s, second]


func test_travel_time_is_from_context_village() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var second: VillageState = pair[1]
	var from_capital := March.army_seconds(db, s, _troops({"gozcu": 1}), 3, 0)
	s.use_village(second)
	var from_second := March.army_seconds(db, s, _troops({"gozcu": 1}), 3, 0)
	s.use_village(s.capital())
	check_approx(from_capital, 3.0 / 18.0 * 3600.0, 0.01)
	check_approx(from_second, Vector2(-2, -5).length() / 18.0 * 3600.0, 0.01, "ikinci köyden uzaklık")


func test_expedition_returns_to_origin_and_upkeep_is_charged_there() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var second: VillageState = pair[1]
	second.troops["kilic"] = 20
	s.use_village(second)
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"kilic": 20}), 1000.0), Expeditions.RESULT_OK)
	var move: Expedition = s.moves[0]
	check_eq(move.from_village, second.id)
	check_approx(Economy.army_upkeep(db, s), 20.0, 0.001, "seferdeki birlikler çıkış köyünden beslenir")
	s.use_village(s.capital())
	check_approx(Economy.army_upkeep(db, s), 0.0, 0.001, "başkent beslemez")
	Simulation.advance(db, s, move.end_time)
	var back: Expedition = s.moves[0]
	check(back.is_return() and back.from_village == second.id)
	Simulation.advance(db, s, back.end_time)
	check(second.troops["kilic"] > 0, "birlikler ikinci köye döner")
	check_eq(s.capital().troops["kilic"], 0)
	check(second.resources["wood"] > 750.0, "ganimet ikinci köye")


func test_reinforce_moves_troops_and_hero() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = with_hero(pair[0])
	var second: VillageState = pair[1]
	s.troops["mizrakci"] = 12
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_REINFORCE, 3, 0, _troops({"mizrakci": 1})),
			Expeditions.FAIL_NOT_OWN_VILLAGE, "takviye yalnızca kendi köyüne")
	check_eq(Expeditions.send(db, s, Expedition.TYPE_REINFORCE, 5, 5, _troops({"mizrakci": 12}), 1000.0, true),
			Expeditions.RESULT_OK)
	var move: Expedition = s.moves[0]
	var events := Simulation.advance(db, s, move.end_time)
	check(s.moves.is_empty(), "takviye geri dönmez")
	check_eq(second.troops["mizrakci"], 12)
	check_eq(s.capital().troops["mizrakci"], 0)
	check_eq(s.hero_village, second.id, "kahraman yeni köyünde")
	s.use_village(second)
	check(Hero.is_home(s), "ikinci köyde köyde sayılır")
	s.use_village(s.capital())
	check(not Hero.is_home(s), "başkentte değil")
	var kinds := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_EXPEDITION)
	check_eq(kinds[0]["result"]["kind"], "reinforced")


func test_hero_upkeep_and_bonus_follow_hero_village() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = with_hero(pair[0])
	var second: VillageState = pair[1]
	s.hero_village = second.id
	check_approx(Economy.army_upkeep(db, s), 0.0, 0.001, "başkent kahramanı beslemez")
	s.use_village(second)
	check_approx(Economy.army_upkeep(db, s), db.hero.upkeep, 0.001, "kahramanın köyü besler")


func test_raid_hits_target_village_and_picks_next() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var second: VillageState = pair[1]
	s.raid_enabled = true
	s.raid_target = second.id
	s.raid_next = 1100.0
	second.resources["wood"] = 700.0
	var events := Simulation.advance(db, s, raid_arrival(db, s))
	var raid := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID)
	check_eq(raid.size(), 1)
	check_eq(raid[0]["report"]["village"], second.id, "raporda hedef köy")
	check(second.resources["wood"] < 700.0, "hedef köy yağmalanır")
	check(s.village_by_id(s.raid_target) != null, "sonraki hedef bir köy")


func test_raid_target_is_weighted_by_population() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var second: VillageState = pair[1]
	for i in second.field_levels.size():
		second.field_levels[i] = 10   # nüfusun büyük kısmı ikinci köyde
	var hits := 0
	for i in 200:
		if Raids._pick_target(db, s, (i + 0.5) / 200.0) == second.id:
			hits += 1
	check(hits > 150, "kalabalık köy daha sık hedef (%d / 200)" % hits)


func test_rival_marches_to_nearest_village() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var second: VillageState = pair[1]
	s.sites.clear()
	var rival := MapSite.new()
	rival.kind = MapSite.KIND_RIVAL
	rival.name = "Deneme"
	rival.x = 6
	rival.y = 6
	rival.level = 3
	rival.base_troops = Rivals.base_troops(db, 3)
	rival.troops = rival.base_troops.duplicate()
	rival.last = 1000.0
	rival.next_attack_at = 1100.0
	s.sites[rival.key()] = rival
	s.rival_attacks_enabled = true
	rival_knows(s, rival, second, 1000.0)
	Simulation.advance(db, s, 1100.0)
	var army: Expedition = s.rival_attacks[0]
	check_eq(army.target_id, second.id, "en yakın köy")
	check_approx(army.end_time - army.start_time, maxf(Vector2(1, 1).length() / 6.0 * 3600.0,
			db.rivals.attack_min_warning_seconds), 0.01, "yürüyüş hedef köye")
	second.resources["iron"] = 700.0
	Simulation.advance(db, s, army.end_time)
	check_eq(s.reports[0]["kind"], Expeditions.REPORT_DEFENSE)
	check(second.resources["iron"] < 700.0, "hedef köy savunur ve yağmalanır")


func test_annexed_oasis_bonus_goes_to_its_village() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var second: VillageState = pair[1]
	var oasis := MapSite.new()
	oasis.kind = MapSite.KIND_OASIS
	oasis.resource = "wood"
	oasis.x = 4
	oasis.y = 4
	oasis.level = 1
	oasis.last = 1000.0
	s.sites[oasis.key()] = oasis
	s.use_village(second)
	second.building_levels["konak"] = 3
	check_eq(World.annex(db, s, oasis.key(), 1000.0), World.RESULT_OK)
	check_eq(oasis.owner_village, second.id)
	check_approx(World.production_bonus(db, s)["wood"], db.world.oases.production_bonus, 0.0001)
	s.use_village(s.capital())
	check_approx(World.production_bonus(db, s)["wood"], 0.0, 0.0001, "başkente bonus yok")
	check_eq(World.annexed_count(s), 1, "haklar ortak havuz: hangi köyde olursa olsun sayılır")
	check_eq(World.annex_slots(db, s), 1, "ikinci köyün Konak 3'ü bütün köylerin hakkı")


func test_quests_count_any_village() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var second: VillageState = pair[1]
	second.building_levels["depo"] = 1
	second.troops["mizrakci"] = 5
	for quest in db.quests:
		var c: Dictionary = quest.condition
		if c.get("type") == "building_level" and c.get("building") == "depo" and int(c.get("level")) <= 1:
			check(Quests.is_complete(db, s, quest), "başka köydeki Depo sayılır")
		if c.get("type") == "unit_total" and c.get("unit") == "mizrakci" and int(c.get("count")) <= 5:
			check(Quests.is_complete(db, s, quest), "tüm köylerin birlikleri sayılır")
	check(s.village == s.capital(), "bağlam geri konur")


func test_research_cap_uses_best_village() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var second: VillageState = pair[1]
	var b := Research.building(db)
	second.building_levels[b.id] = 4
	check_eq(Research.level_cap(db, s), mini(4, Research.max_level(db)))


func test_v12_save_links_everything_to_capital() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	s.troops["gozcu"] = 1
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, 3, 0, _troops({"gozcu": 1}), 1000.0)
	var d := flatten_players(SaveCodec.encode(s))
	d["version"] = 12
	for m: Dictionary in d["moves"]:
		m.erase("from")
	d["hero"].erase("village")
	d["raid"].erase("target")
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(loaded.moves[0].from_village, loaded.capital().id)
	check_eq(loaded.hero_village, loaded.capital().id)
	check_eq(loaded.raid_target, loaded.capital().id)


func test_save_round_trip_keeps_links() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var second: VillageState = pair[1]
	second.troops["gozcu"] = 1
	s.use_village(second)
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, 3, 0, _troops({"gozcu": 1}), 1000.0)
	s.use_village(s.capital())
	s.hero_village = second.id
	s.raid_target = second.id
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(loaded.moves[0].from_village, second.id)
	check_eq(loaded.hero_village, second.id)
	check_eq(loaded.raid_target, second.id)
