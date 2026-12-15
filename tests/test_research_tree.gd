extends TestCase
## Medrese araştırma ağacı: kademeler, gereksinimler, bedel/süre, tek iş, iptal, simülasyon olayı, kayıt v30.


## Konak 4, Kışla 1 ve verilen Medrese seviyesi (hız ×1).
func _state(medrese: int = 1) -> GameStateData:
	var s := new_state(1000.0)
	s.building_levels["konak"] = 4
	s.building_levels["kisla"] = 1
	s.building_levels["medrese"] = medrese
	return s


func test_data_and_building() -> void:
	var db := real_db()
	check_eq(ResearchTree.building(db).id, "medrese")
	check_eq(db.research_tree.node_ids.size(), 19)
	check_eq(db.research_tree.branch_ids, ["economy", "military", "logistics"] as Array[String])
	var total := 0
	for id in db.research_tree.node_ids:
		total += db.research_tree.nodes[id].max_level
	check_eq(total, 170)
	check_eq(ResearchTree.tier_level(db, 1), 1)
	check_eq(ResearchTree.tier_level(db, 2), 4)
	check_eq(ResearchTree.tier_level(db, 3), 7)


func test_tiers_open_with_medrese_level() -> void:
	var db := real_db()
	var s := _state(0)
	check(not ResearchTree.is_tier_open(db, s, 1), "Medrese yokken kapalı")
	check_eq(ResearchTree.check(db, s, "bereket"), ResearchTree.FAIL_TIER)
	s.building_levels["medrese"] = 3
	check(ResearchTree.is_tier_open(db, s, 1))
	check(not ResearchTree.is_tier_open(db, s, 2))
	s.building_levels["medrese"] = 7
	check(ResearchTree.is_tier_open(db, s, 3))


func test_best_medrese_of_all_villages_counts() -> void:
	var db := real_db()
	var s := _state(0)
	var other := Villages.add_village(db, s, 3, 3)
	other.building_levels["medrese"] = 4
	check_eq(ResearchTree.building_level(db, s), 4)
	check(ResearchTree.is_tier_open(db, s, 2), "başka köydeki Medrese de sayılır")


func test_requirements() -> void:
	var db := real_db()
	var s := _state(10)
	check_eq(ResearchTree.check(db, s, "mimarlik"), ResearchTree.FAIL_REQUIREMENTS)
	check_eq(ResearchTree.unmet(db, s, "mimarlik"), {"baltacilik": 3, "kerpiccilik": 3} as Dictionary[String, int])
	s.tree_levels["baltacilik"] = 3
	s.tree_levels["kerpiccilik"] = 2
	check_eq(ResearchTree.unmet(db, s, "mimarlik"), {"kerpiccilik": 3} as Dictionary[String, int])
	s.tree_levels["kerpiccilik"] = 3
	check(ResearchTree.is_unlocked(db, s, "mimarlik"))
	check_eq(ResearchTree.check(db, s, "mimarlik"), ResearchTree.RESULT_OK)


func test_cost_and_time() -> void:
	var db := real_db()
	var s := _state(1)
	check_eq(ResearchTree.cost(db, s, "bereket"), {"wood": 300, "clay": 300, "iron": 300, "crop": 300} as Dictionary[String, int])
	check_approx(ResearchTree.time(db, s, "bereket"), 1200.0 * 0.96, 0.001, "Medrese 1: −%4")
	s.tree_levels["bereket"] = 2
	check_eq(ResearchTree.cost(db, s, "bereket")["wood"], 505, "300 × 1,69 = 507 → 5'e yuvarlanır")
	check_approx(ResearchTree.time(db, s, "bereket"), 1200.0 * 1.5625 * 0.96, 0.001)
	check_eq(ResearchTree.cost_at(db, "akin", 9)["iron"], 15905, "en pahalısı en büyük depoya sığar")
	check(ResearchTree.cost_at(db, "akin", 9)["iron"] <= 16000)
	s.building_levels["medrese"] = 10
	s.speed = 25
	check_approx(ResearchTree.time(db, s, "bereket"), 1200.0 * 1.5625 * 0.6 / 25.0, 0.001, "Medrese 10 ve hız")


func test_checks() -> void:
	var db := real_db()
	var s := _state(1)
	check_eq(ResearchTree.check(db, s, "yok"), ResearchTree.FAIL_INVALID)
	check_eq(ResearchTree.check(db, s, "bereket"), ResearchTree.RESULT_OK)
	check_eq(ResearchTree.check(db, s, "mimarlik"), ResearchTree.FAIL_TIER, "kademe 2 Medrese 4 ister")
	s.tree_levels["erzak"] = 5
	s.building_levels["medrese"] = 4
	check_eq(ResearchTree.check(db, s, "erzak"), ResearchTree.FAIL_MAX_LEVEL)
	s.tree_levels["bereket"] = 6
	check_eq(ResearchTree.check(db, s, "bereket"), ResearchTree.FAIL_CAPACITY, "≈1.450 depo 0 (800) kapasitesine sığmaz")
	s.tree_levels["bereket"] = 0
	s.resources["clay"] = 10.0
	check_eq(ResearchTree.check(db, s, "bereket"), ResearchTree.FAIL_RESOURCES)


func test_single_job_parallel_to_armory_and_cancel_refunds() -> void:
	var db := real_db()
	var s := _state(1)
	s.building_levels["silahhane"] = 1
	check_eq(Research.start(db, s, "mizrakci", 1000.0), Research.RESULT_OK)
	check_eq(ResearchTree.start(db, s, "hucum", 1000.0), ResearchTree.RESULT_OK, "Silahhane'yle paralel")
	check_eq(s.tree_job.to_level, 1)
	check_approx(s.tree_job.end_time, 1000.0 + 1200.0 * 0.96)
	check_eq(ResearchTree.check(db, s, "siper"), ResearchTree.FAIL_BUSY, "aynı anda tek ağaç araştırması")
	var wood := s.resources["wood"]
	check(ResearchTree.cancel(db, s))
	check(s.tree_job == null)
	check_approx(s.resources["wood"], wood + 300.0, 0.0001, "tam iade")
	check(not ResearchTree.cancel(db, s))


func test_completes_in_simulation() -> void:
	var db := real_db()
	var s := _state(1)
	ResearchTree.start(db, s, "bereket", 1000.0)
	var events := Simulation.advance(db, s, 1000.0 + 1200.0)
	var done := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_TREE_FINISHED)
	check_eq(done.size(), 1)
	check_eq(ResearchTree.level(s, "bereket"), 1)
	check(s.tree_job == null)
	check_approx(ResearchTree.bonus(db, s, ResearchTree.PRODUCTION, "crop"), 0.02)
	check_approx(ResearchTree.bonus(db, s, ResearchTree.PRODUCTION, "wood"), 0.0)


func test_bonus_sums_levels() -> void:
	var db := real_db()
	var s := _state()
	s.tree_levels["hekimlik"] = 3
	check_approx(ResearchTree.bonus(db, s, ResearchTree.REVIVE_TIME), 0.15)
	check_approx(ResearchTree.bonus(db, s, ResearchTree.HERO_REGEN), 0.3)
	check_approx(ResearchTree.reduction(db, s, ResearchTree.REVIVE_TIME), 0.85)
	s.tree_levels["hucum"] = 4
	s.tree_levels["akin"] = 2
	s.tree_levels["siper"] = 3
	s.tree_levels["kale_muhafizi"] = 5
	check_approx(ResearchTree.unit_factors(db, s, "akinci").x, 1.08, 0.0001, "atlı: hücum + akın")
	check_approx(ResearchTree.unit_factors(db, s, "akinci").y, 1.03, 0.0001, "atlı: yalnızca siper")
	check_approx(ResearchTree.unit_factors(db, s, "mizrakci").x, 1.04)
	check_approx(ResearchTree.unit_factors(db, s, "mizrakci").y, 1.13, 0.0001, "piyade: siper + kale muhafızı")
	check_eq(ResearchTree.unit_factors(db, s, "eskiya"), Vector2.ONE, "NPC etkilenmez")


func test_tree_belongs_to_player() -> void:
	var db := real_db()
	var s := _state()
	s.tree_levels["bereket"] = 2
	var other := GameStateData.add_player(db, s, 5, 5, 1000.0)
	var previous := s.use_player(other)
	check_approx(ResearchTree.bonus(db, s, ResearchTree.PRODUCTION, "crop"), 0.0, 0.0001, "başka oyuncunun ağacı")
	s.use_player(previous)
	check_approx(ResearchTree.bonus(db, s, ResearchTree.PRODUCTION, "crop"), 0.04)


func test_commands() -> void:
	var db := real_db()
	var s := _state()
	var result := Commands.execute(db, s, s.player.id, "research_tree", {"node_id": "talimhane"}, 1000.0, false)
	check(result["ok"], str(result))
	check_eq(result["to_level"], 1)
	result = Commands.execute(db, s, s.player.id, "research_tree", {"node_id": "siper"}, 1000.0, false)
	check_eq(result["code"], ResearchTree.FAIL_BUSY)
	result = Commands.execute(db, s, s.player.id, "cancel_tree_research", {}, 1000.0, false)
	check(result["ok"])


func test_save_round_trip_and_migration() -> void:
	var db := real_db()
	var s := _state(1)
	s.tree_levels["bereket"] = 2
	ResearchTree.start(db, s, "madencilik", 1000.0)
	var text := JSON.stringify(SaveCodec.encode(s), "", false, true)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1500.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check(SaveCodec.CURRENT_VERSION >= 30)
	check_eq(ResearchTree.level(loaded, "bereket"), 2)
	check(loaded.tree_job != null, "süren araştırma korunur")
	check_eq(loaded.tree_job.node_id, "madencilik")
	check_approx(loaded.tree_job.end_time, s.tree_job.end_time)

	var old := SaveCodec.encode(new_state())
	old["version"] = 29
	old["players"][0].erase("tree")
	warnings.clear()
	var migrated := SaveCodec.decode(db, old, 2000.0, warnings)
	check(warnings.is_empty(), "göç uyarısız olmalı: %s" % warnings)
	check(migrated.tree_levels.is_empty())
	check(migrated.tree_job == null)


func test_invalid_job_is_refunded_and_levels_clamped() -> void:
	var db := real_db()
	var s := _state(1)
	ResearchTree.start(db, s, "bereket", 1000.0)
	var d := SaveCodec.encode(s)
	d["players"][0]["tree"]["job"]["to_level"] = 4
	d["players"][0]["tree"]["levels"] = {"bereket": 0, "erzak": 99, "bilinmeyen": 3}
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1500.0, warnings)
	check(loaded.tree_job == null)
	check_approx(loaded.resources["wood"], 750.0, 0.0001, "bedel iade edilir")
	check_eq(loaded.tree_levels, {"erzak": 5} as Dictionary[String, int], "sınırlanır, bilinmeyen atılır")
	check(not warnings.is_empty())


func test_tree_data_is_validated() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	var nodes: Dictionary = files["research_tree"]["nodes"]
	nodes["bereket"]["requires"] = {"mimarlik": 1}
	nodes["hucum"]["effects"][0]["type"] = "saldiri"
	nodes["siper"]["branch"] = "yok"
	nodes["talimhane"]["requires"] = {"talimhane": 1}
	files["buildings"]["buildings"]["medrese"]["effects"]["research_tree"]["tier_levels"] = [1, 4]
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["nodes.bereket.requires.mimarlik", "daha düşük bir kademe"])
	check_error_contains(db.errors, ["nodes.hucum.effects[0].type", "saldiri"])
	check_error_contains(db.errors, ["nodes.siper.branch", "yok"])
	check_error_contains(db.errors, ["nodes.talimhane.requires", "kendisini"])
	check_error_contains(db.errors, ["tiers", "medrese"])


# --- Etkiler ---

func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


func test_production_and_storage() -> void:
	var db := real_db()
	var s := _state()
	s.field_levels[1] = 1   # tarla
	var base := Economy.field_production_per_hour(db, s, 1)
	s.tree_levels["bereket"] = 5
	check_approx(Economy.field_production_per_hour(db, s, 1), base * 1.1, 0.0001, "tahıl +%10")
	check_approx(Economy.field_production_per_hour(db, s, 0), 4.0, 0.0001, "kereste değişmez")
	check_eq(Economy.capacity(db, s, "wood"), 800)
	s.tree_levels["ambarcilik"] = 10
	check_eq(Economy.capacity(db, s, "wood"), 1040, "depo +%30")
	check_eq(Economy.capacity(db, s, "crop"), 1040, "ambar da")


func test_construction_and_training_time() -> void:
	var db := real_db()
	var s := _state()
	var build := Construction.building_time(db, s, "depo")
	var train := Training.unit_time(db, s, "mizrakci")
	s.tree_levels["mimarlik"] = 10
	s.tree_levels["talimhane"] = 5
	check_approx(Construction.building_time(db, s, "depo"), build * 0.85, 0.001, "inşaat −%15")
	check_approx(Construction.field_time(db, s, 0), Construction.field_time_at(db, s, 0), 0.001)
	check_approx(Training.unit_time(db, s, "mizrakci"), train * 0.9, 0.001, "eğitim −%10")


func test_upkeep_reduction() -> void:
	var db := real_db()
	var s := _state()
	s.troops["mizrakci"] = 100
	var before := Economy.army_upkeep(db, s)
	s.tree_levels["erzak"] = 5
	check_approx(Economy.army_upkeep(db, s), before * 0.9, 0.0001, "ordu tüketimi −%10")


func test_combat_factors_add_to_equipment() -> void:
	var db := real_db()
	var s := _state()
	s.unit_levels["mizrakci"] = 5   # donanım +%10
	s.tree_levels["hucum"] = 3      # +%3
	s.tree_levels["siper"] = 2      # +%2
	s.tree_levels["kale_muhafizi"] = 1   # piyade +%2
	var t := _troops({"mizrakci": 10})
	check_approx(Research.factors(db, s, t, true)["mizrakci"], 1.13, 0.0001, "donanım + hücum")
	check_approx(Research.factors(db, s, t, false)["mizrakci"], 1.14, 0.0001, "donanım + siper + kale muhafızı")


func test_carry_and_march_speed() -> void:
	var db := real_db()
	var s := _state()
	var t := _troops({"mizrakci": 10})
	check_eq(Combat.carry_capacity(db, t, Combat.carry_factor(db, s)), 400)
	var travel := Expeditions.travel_time(db, s, t, 3, 0)
	s.tree_levels["heybe"] = 5
	s.tree_levels["yol_bilgisi"] = 10
	check_eq(Combat.carry_capacity(db, t, Combat.carry_factor(db, s)), 480, "taşıma +%20")
	check_approx(Expeditions.travel_time(db, s, t, 3, 0), travel / 1.2, 0.001, "yürüyüş +%20")


func test_loot_uses_carry_factor() -> void:
	var db := real_db()
	var s := _state()
	var camp := MapSite.new()
	camp.kind = MapSite.KIND_CAMP
	camp.level = 1
	camp.x = 2
	camp.y = 0
	camp.base_troops = {"eskiya": 1}
	camp.troops = {"eskiya": 1}
	camp.stash = {"wood": 5000.0, "clay": 5000.0, "iron": 5000.0, "crop": 5000.0}
	camp.last = 1000.0
	s.sites = {camp.key(): camp}
	s.building_levels["kisla"] = 3
	s.troops["kilic"] = 20
	s.tree_levels["heybe"] = 10   # +%40
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 2, 0, _troops({"kilic": 20}), 1000.0)
	Simulation.advance(db, s, s.moves[0].end_time + 0.001)
	var report := s.reports[0]
	var survivors := 20 - int(report["lost"].get("kilic", 0))
	var loot := 0
	for res_id: String in report["loot"]:
		loot += int(report["loot"][res_id])
	# Obada biriken biraz altın da orantıyla alınır; her kalemin aşağı yuvarlanması birkaç birim eksik bırakabilir.
	var expected := floori(survivors * 50 * 1.4 + 0.0001)
	check(loot <= expected and loot >= expected - 5, "ganimet taşıma +%%40 ile: %d / %d" % [loot, expected])
	check_approx(float(report["carry_factor"]), 1.4)


func test_hide_and_village_defense() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["siginak"] = 2   # 200
	s.building_levels["sur"] = 2
	var bonus: float = Raids.village_defense(db, s)["bonus"]
	s.tree_levels["gizli_mahzen"] = 10
	s.tree_levels["nobet"] = 4
	check_eq(Raids.hidden_per_resource(db, s), 300, "Sığınak +%50")
	check_approx(Raids.village_defense(db, s)["bonus"], bonus + 0.04, 0.0001, "Sur bonusuna eklenir")


func test_hero_revive_and_regen() -> void:
	var db := real_db()
	var s := with_hero(_state())
	var revive := Hero.revive_time(db, s)
	s.tree_levels["hekimlik"] = 5
	check_approx(Hero.revive_time(db, s), revive * 0.75, 0.001, "diriltme −%25")
	s.hero_health = 10.0
	Hero.regenerate(db, s, 3600.0)
	check_approx(s.hero_health, 10.0 + db.hero.regen_per_hour * 1.5, 0.0001, "iyileşme +%50")


func test_caravan_capacity_and_speed() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["pazar"] = 2
	var a := s.capital()
	var b := Villages.add_village(db, s, 4, 0)
	var cap := Caravans.capacity(db, s, a)
	var travel := Caravans.travel_time(db, s, a, b)
	s.tree_levels["kervan_yollari"] = 5
	s.tree_levels["ulak"] = 5
	s.tree_levels["yol_bilgisi"] = 5
	check_eq(Caravans.capacity(db, s, a), roundi(cap * 1.5), "kervan yükü +%50")
	check_approx(Caravans.travel_time(db, s, a, b), travel / 1.6, 0.001, "Ulak +%50, Yol bilgisi +%10")


func test_first_research_quest() -> void:
	var db := real_db()
	var s := _state()
	var quest: QuestDef = null
	for q in db.quests:
		if q.id == "q178":
			quest = q
	check(quest != null)
	check(not Quests.is_complete(db, s, quest))
	s.tree_levels["bereket"] = 1
	check(Quests.is_complete(db, s, quest), "bir düğüm araştırıldı")
