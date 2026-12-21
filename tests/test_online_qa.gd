extends TestCase
## Çevrimiçi 3'e 3 + YZ QA denemesinde (tools/qa_sim.gd, 2026-12-22) bulunan hataların testleri.


## İki oyunculu çok oyunculu dünya (test_pvp gibi): koruma, baskın, macera, beylik ve tur kapalı, kahramanlar ölü.
func _world() -> GameStateData:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	s.speed = 1
	var tile := World.spawn_tile(db, s)
	GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	for p in s.players:
		s.use_player(p)
		p.raid_enabled = false
		p.adventure_next = 0.0
		p.protected_until = 0.0
		Hero.die(s)
	s.use_player(s.players[0])
	for k: String in s.sites.keys():
		if s.sites[k].is_rival():
			s.sites.erase(k)
	s.regions.clear()
	s.round_over = true
	return s


func _reload(db: GameDb, s: GameStateData) -> GameStateData:
	var warnings := PackedStringArray()
	return SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)


func test_rival_grown_army_survives_reload() -> void:
	var db := real_db()
	var s := with_rivals(new_state())
	var site: MapSite = null
	for k: String in s.sites:
		if s.sites[k].is_rival():
			site = s.sites[k]
			break
	site.pace = 3.0
	site.defense_boost = 2.0
	site.troops = Rivals.full_troops(db, site)
	var loaded := _reload(db, s)
	check_eq(loaded.sites[site.key()].troops, site.troops, "ayak uydurma ve savunma artışı kırpılmaz")


func test_reset_scribe_job_survives_reload() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["medrese"] = 5
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in s.resources:
		s.resources[res_id] = 5000.0
	s.gold = 100.0
	check_eq(Workshop.start_scribe(db, s, s.last, Workshop.SCRIBE_RESET), Workshop.RESULT_OK)
	var loaded := _reload(db, s)
	check(loaded.village.scribe_job != null and loaded.village.scribe_job.target == Workshop.SCRIBE_RESET)
	check_approx(loaded.gold, 75.0)


func test_refund_during_load_keeps_gold() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["medrese"] = 5
	s.gold = 100.0
	s.village.scribe_job = WorkshopJob.from_dict({"kind": WorkshopJob.KIND_SCRIBE, "target": "bilinmeyen",
			"start_time": s.last, "end_time": s.last + 100.0, "cost": {"gold": 25}})
	check(s.village.scribe_job != null)
	var loaded := _reload(db, s)
	check(loaded.village.scribe_job == null, "geçersiz iş kaldırılır")
	check_approx(loaded.gold, 125.0, 0.001, "bedeldeki altın iade edilir (üzerine yazılmaz)")


func test_new_player_active_village_is_its_capital() -> void:
	var s := _world()
	for p in s.players:
		check_eq(p.active_village, p.villages[0].id)


func test_herd_not_driven_when_no_attacker_survives() -> void:
	var db := real_db()
	var s := new_state()
	s.troops["mizrakci"] = 2
	var herd_before := s.village.herd.duplicate()
	check(not herd_before.is_empty())
	var attacking: Dictionary[String, int] = {"kilic": 2}
	var outcome := Raids.defend(db, s, s.last, attacking, null)
	var fight: Dictionary = outcome["fight"]
	check(fight["attacker_won"] and Combat.total(outcome["survivors"]) == 0,
			"kurgu: saldıran kazanır ama hepsi düşer (%s)" % str(fight))
	check_eq(s.village.herd, herd_before, "süren kalmadı, sürü yerinde")
	for animal in db.livestock.ids:
		check(not (outcome["stolen"] as Dictionary).has(animal))


func test_scout_watch_report_names_attacker_village() -> void:
	var db := real_db()
	var s := _world()
	var target: VillageState = s.players[1].villages[0]
	target.troops["gozcu"] = 1
	s.troops["gozcu"] = 6
	var home_name := s.village.name
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, target.x, target.y, {"gozcu": 6} as Dictionary[String, int], s.last)
	Simulation.advance(db, s, s.moves[0].end_time + 0.5)
	var watch: Dictionary = s.players[1].reports[0]
	check(watch.get("scout", false))
	check_eq(watch["attacker_village_name"], home_name, "saldıranın köyü (savunanınki değil)")


func test_annex_quest_counts_only_own_oases() -> void:
	var db := real_db()
	var s := _world()
	var other: VillageState = s.players[1].villages[0]
	var oasis := MapSite.new()
	oasis.kind = MapSite.KIND_OASIS
	oasis.resource = "wood"
	oasis.x = 30
	oasis.y = 30
	oasis.level = 1
	oasis.annexed = true
	oasis.owner_village = other.id
	s.sites[oasis.key()] = oasis
	var quest: QuestDef = null
	for q in db.quests:
		if str(q.condition.get("type", "")) == "annexed" and int(q.condition["count"]) == 1:
			quest = q
	check(quest != null)
	check(not Quests.is_complete(db, s, quest), "başka oyuncunun ilhakı sayılmaz")
	s.use_player(s.players[1])
	check(Quests.is_complete(db, s, quest), "ilhak edenin görevi tamam")


func test_team_regions_counted_once() -> void:
	var db := real_db()
	var s := _world()
	var team := make_team(s, [s.players[0].id, s.players[1].id] as Array[int])
	with_rivals(s)
	check(not s.regions.is_empty())
	var individual := Victory.standings(db, s)   # tutanları yeniden hesaplar; elle tutan aşağıda
	for region in s.regions:
		region.holder = ""
	s.regions[0].holder = "%s%d" % [Victory.SIDE_ALLIANCE, team.id]
	var rows := Victory.team_standings(db, s, "vp", individual)
	for row in rows:
		if row["kind"] == Victory.HOLDER_ALLIANCE:
			check_eq(int(row["regions"]), 1, "aynı bölge üye başına ayrı sayılmaz")


func test_raid_estimate_counts_animal_growth_and_skips_rival_oases() -> void:
	var db := real_db()
	var s := with_rivals(new_state())
	var oasis: MapSite = null
	for k: String in s.sites:
		if s.sites[k].is_oasis() and not s.sites[k].annexed:
			oasis = s.sites[k]
			break
	check(oasis != null)
	oasis.troop_growth = 1.0
	var base := AutoRaid.worst_defense(db, oasis)
	oasis.troop_growth = 3.0
	var grown := AutoRaid.worst_defense(db, oasis)
	check_approx(grown.x, base.x * 3.0, 0.01, "hayvan artışı sayılır")


func test_bot_army_must_leave_survivors() -> void:
	var db := real_db()
	var s := new_state()
	var pool: Dictionary[String, int] = {"kilic": 10}
	# D = 40: 1 Kılıç (45) oranı geçer ama (40/45)^1,5 ≈ %84 kayıpla düşer; sağ kalanlı en küçük ordu daha büyük.
	var plain := AutoRaid.army_for(db, s, pool, Vector2(40, 40), 1.0)
	var safe := AutoRaid.army_for(db, s, pool, Vector2(40, 40), 1.0, true)
	check_eq(plain.get("kilic", 0), 1)
	check(safe.get("kilic", 0) > 1, "sağ kalan çıkaran ordu: %s" % str(safe))


func test_bot_does_not_send_second_support_while_one_marches() -> void:
	var db := real_db()
	var s := _world()
	var host: VillageState = s.players[1].villages[0]
	var marching := Expedition.new()
	marching.type = Expedition.TYPE_SUPPORT
	marching.x = host.x
	marching.y = host.y
	marching.end_time = s.last + 100.0
	s.moves.append(marching)
	s.troops["mizrakci"] = 50
	check(Bots._send_support(db, s, host, s.last + 1e9, s.last).is_empty(), "yolda desteği varken yenisi gitmez")
