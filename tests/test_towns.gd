extends TestCase
## Kasaba: bitişik kendi köyler tek surla korunur ve birlikte savunur (Towns).


## Başkent (0,0) + (1,0) + (2,1) zinciri + (−3,−3) ayrı köy. Unvan köy hakkını açar.
func _state() -> GameStateData:
	var db := real_db()
	var s := new_state(1000.0)
	s.title_rank = 4
	for d: Vector2i in [Vector2i(1, 0), Vector2i(2, 1), Vector2i(-3, -3)]:
		check(Villages.is_free_tile(db, s, d.x, d.y), "boş kare %s" % d)
		Villages.found(db, s, d.x, d.y).building_levels["sur"] = 0   # bitişik köyün Suru 10 kurulur; burada kasaba kuralı sınanır
	s.use_village(s.capital())
	return s


func test_members_chain_eight_ways() -> void:
	var s := _state()
	var capital := s.capital()
	var town := Towns.members(s, capital)
	check_eq(town.size(), 3, "zincir: (0,0)-(1,0)-(2,1) çapraz dahil")
	var far := s.village_at(-3, -3)
	check_eq(Towns.members(s, far).size(), 1, "uzak köy tek")
	check_eq(Towns.neighbor_directions(s, s.village_at(1, 0)).size(), 2)
	check(Towns.neighbor_directions(s, capital).has(Vector2i(1, 0)))


func test_highest_wall_protects_town() -> void:
	var db := real_db()
	var s := _state()
	s.capital().building_levels["sur"] = 6
	var third := s.village_at(2, 1)
	s.use_village(third)
	var defense := Raids.village_defense(db, s)
	check_approx(defense["flat"], db.raids.village_base_defense + 12.0 * 6, 0.001, "kasabanın Sur'u")
	check_eq(Towns.wall_village(db, s, third), s.capital())
	check_eq(Towns.wall_from_elsewhere(db, s), 6)
	s.use_village(s.village_at(-3, -3))
	check_approx(Raids.village_defense(db, s)["flat"], db.raids.village_base_defense, 0.001, "uzak köy korunmaz")


func test_town_defends_together() -> void:
	var db := real_db()
	var s := _state()
	var capital := s.capital()
	var second := s.village_at(1, 0)
	var third := s.village_at(2, 1)
	second.troops["kilic"] = 40
	third.troops["mizrakci"] = 20
	s.village_at(-3, -3).troops["kilic"] = 99
	s.use_village(capital)
	var outcome := Raids.defend(db, s, s.last, {"eskiya": 30} as Dictionary[String, int], null)
	var report: Dictionary = outcome["report"]
	check(report["win"], "kasaba savunması tuttu (başkentte asker yok)")
	check(report.has("town"))
	check_eq(report["town"].size(), 2, "iki bitişik köy katıldı, uzak köy yok")
	check_eq(report["village_name"], capital.name, "raporda saldırılan köyün adı (Bey ve askerler ayrı köydeyken de)")
	var fight: Dictionary = outcome["fight"]
	check_eq(second.troops["kilic"], 40 - Support.part_losses({"kilic": 40} as Dictionary[String, int], fight)["kilic"])
	check_eq(s.village_at(-3, -3).troops["kilic"], 99, "uzak köy savaşmadı")
	# Ganimet yalnızca saldırılan köyden: yenilgide başka köyün kaynağı azalmaz.
	var before := second.resources["wood"]
	second.troops.clear()
	third.troops.clear()
	s.use_village(capital)
	var lost := Raids.defend(db, s, s.last, {"eskiya": 50} as Dictionary[String, int], null)
	check(not lost["report"]["win"])
	check_eq(second.resources["wood"], before, "komşu köyden çalınmaz")


func test_hero_in_town_defends() -> void:
	var s := with_hero(_state())
	s.hero_defends = true
	s.hero_village = s.village_at(1, 0).id
	s.use_village(s.capital())
	check(Hero.defends_raid(s), "kasabadaki kahraman başkenti savunur")
	s.use_village(s.village_at(-3, -3))
	check(not Hero.defends_raid(s))


func test_auto_build_skips_wall_in_town() -> void:
	var db := real_db()
	var s := _state()
	s.capital().building_levels["sur"] = 4
	var second := s.village_at(1, 0)
	s.use_village(second)
	Governor.appoint(db, s)
	second.auto_develop = true
	second.building_levels["konak"] = 10
	for building_id in db.building_ids:
		if building_id != "sur":
			second.building_levels[building_id] = db.buildings[building_id].max_level
	for res_id in db.resource_ids:
		second.resources[res_id] = 5000.0
	check(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE) == null, "kasabanın Sur'u varken Sur kurulmaz")
	s.capital().building_levels["sur"] = 0
	var item := AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE)
	check(item != null and item.building_id == "sur", "kasabada Sur yoksa kurar")


func test_scout_sees_town() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	s.speed = 1
	var tile := World.spawn_tile(db, s)
	var other := GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	for p in s.players:
		p.protected_until = 0.0
		p.raid_enabled = false
		p.adventure_next = 0.0
	var home := other.villages[0]
	var near := VillageState.create(db, s.next_village_id(), home.x + 1, home.y, false)
	near.troops["kilic"] = 12
	other.villages.append(near)
	s.troops["gozcu"] = 1
	check_eq(Expeditions.send(db, s, Expedition.TYPE_SCOUT, home.x, home.y, {"gozcu": 1} as Dictionary[String, int],
			s.last), Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves[0].end_time + 0.5)
	check_eq(int(s.reports[0]["defenders"].get("kilic", 0)), 12, "keşif kasabanın askerlerini görür")
