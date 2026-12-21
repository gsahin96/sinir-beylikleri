extends TestCase
## Kuşatma (Görkem'in isteği ve kararları, 2026-12-14): Kuşatma Atölyesi, koçbaşı (savaştan önce Sur), mancınık
## (zaferden sonra bina), rakibin geçici yıkık suru, kayıt v45.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## İki oyunculu çok oyunculu dünya (test_pvp.gd'deki gibi); bağlam oyuncusu 1 (saldıran).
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


func _target(s: GameStateData) -> VillageState:
	return s.players[1].villages[0]


func _attack(s: GameStateData, troops: Dictionary, siege_target: String = "") -> Expedition:
	var db := real_db()
	var target := _target(s)
	for unit_id: String in troops:
		s.troops[unit_id] = s.troops.get(unit_id, 0) + int(troops[unit_id])
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops(troops), s.last, false, [],
			siege_target), Expeditions.RESULT_OK)
	var move: Expedition = s.moves.back()
	Simulation.advance(db, s, move.end_time + 0.5)
	finish_battles(s)   # iki insan oyuncu arasında savaş turlu
	return move


## (5,0)'da elle kurulmuş, verilen seviyede bir rakip (test_rivals.gd'deki gibi).
func _state_with_rival(level: int) -> Array:
	var db := real_db()
	var s := new_state(1000.0)
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	site.color = "#7A3E9D"
	site.x = 5
	site.y = 0
	site.level = level
	site.base_troops = Rivals.base_troops(db, level)
	site.troops = site.base_troops.duplicate()
	for res_id in db.resource_ids:
		site.stash[res_id] = db.rivals.loot_start_per_level * level
	site.last = 1000.0
	site.next_level_at = 1000.0 + Rivals.level_up_seconds(db, level, 1)
	s.sites = {site.key(): site}
	return [s, site]


# --- Veri ---

func test_workshop_and_units_data() -> void:
	var db := real_db()
	var b := db.buildings["atolye"]
	check_eq(b.name, "Kuşatma Atölyesi")
	check_eq(b.base_cost, {"wood": 400, "clay": 320, "iron": 410, "crop": 180} as Dictionary[String, int])
	check_eq(b.base_time_sec, 600.0)
	check_eq(b.requires, {"konak": 5, "silahhane": 3} as Dictionary[String, int])
	check_eq(b.max_level, 10)
	check_eq(Training.units_trained_at(db, "atolye", "osmanli"), ["kocbasi", "mancinik"] as Array[String])
	check_eq(Training.units_trained_at(db, "atolye", "roma"), ["aries", "onager"] as Array[String])
	check_eq(Training.units_trained_at(db, "atolye", "viking"), ["hrutr", "valslongva"] as Array[String])
	check_eq(Training.units_trained_at(db, "atolye", "japon"), ["hajotsui", "tosekiki"] as Array[String])
	var ram := db.units["kocbasi"]
	check_eq([ram.attack, ram.defense_infantry, ram.defense_cavalry, ram.speed, ram.carry, ram.upkeep],
			[50, 25, 60, 4.0, 0, 3])
	check_eq(ram.cost, {"wood": 800, "clay": 400, "iron": 350, "crop": 90} as Dictionary[String, int])
	check_eq(ram.train_time_sec, 3600.0)
	check_eq(ram.requires, {"atolye": 1} as Dictionary[String, int])
	check_eq(ram.siege, UnitDef.SIEGE_WALL)
	var cat := db.units["mancinik"]
	check_eq([cat.attack, cat.defense_infantry, cat.defense_cavalry, cat.speed, cat.carry, cat.upkeep],
			[60, 50, 15, 3.0, 0, 5])
	check_eq(cat.cost, {"wood": 750, "clay": 1000, "iron": 600, "crop": 90} as Dictionary[String, int])
	check_eq(cat.train_time_sec, 7200.0)
	check_eq(cat.requires, {"atolye": 5} as Dictionary[String, int])
	check_eq(cat.siege, UnitDef.SIEGE_BUILDING)
	for civ: String in ["roma", "viking", "japon"]:
		check_eq(db.units[db.unit_for_role(civ, "kocbasi")].siege, UnitDef.SIEGE_WALL, civ)
		check_eq(db.units[db.unit_for_role(civ, "mancinik")].siege, UnitDef.SIEGE_BUILDING, civ)
	check_eq(db.building_title_for("roma", "atolye"), "Kuşatma Atölyesi (Ballistarium)")


func test_bad_siege_value_is_reported() -> void:
	var check_ := DataCheck.new()
	var d := {"name": "X", "description": "", "attack": 1, "defense_infantry": 1, "defense_cavalry": 1, "speed": 1,
			"carry": 0, "upkeep": 1, "cost": {"wood": 1, "clay": 1, "iron": 1, "crop": 1}, "train_time_sec": 1,
			"requires": {}, "cavalry": false, "scout": false, "siege": "kale"}
	UnitDef.parse_player("x", d, "player_units.x", check_, ["wood", "clay", "iron", "crop"] as Array[String],
			[] as Array[String])
	check_error_contains(check_.errors, ["player_units.x.siege"])


func test_levels_destroyed() -> void:
	var db := real_db()
	check_eq(Siege.units_for_level(db, 5), 7, "2 + 5")
	check_eq(Siege.levels_destroyed(db, 6, 5), 0)
	check_eq(Siege.levels_destroyed(db, 7, 5), 1)
	check_eq(Siege.levels_destroyed(db, 12, 5), 1, "artan 5, 4→3 için 6 gerekir")
	check_eq(Siege.levels_destroyed(db, 13, 5), 2)
	check_eq(Siege.levels_destroyed(db, 75, 10), 10, "Sur 10'u sıfırlamak 75 koçbaşı")
	check_eq(Siege.levels_destroyed(db, 74, 10), 9)
	check_eq(Siege.levels_destroyed(db, 100, 3, 1), 2, "en düşük seviyenin altına inilmez")
	check_eq(Siege.levels_destroyed(db, 5, 0), 0)


# --- Koçbaşı ---

func test_rams_lower_wall_before_battle() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	target.building_levels["sur"] = 5
	target.troops["mizrakci"] = 30
	_attack(s, {"kocbasi": 13, "kilic": 300})
	check_eq(target.building_levels["sur"], 3, "13 koçbaşı: 5→4 (7) ve 4→3 (6)")
	var report: Dictionary = s.player.reports[0]
	check(report["win"])
	check_eq(report["siege"]["wall"]["before"], 5)
	check_eq(report["siege"]["wall"]["after"], 3)
	check_eq(report["siege"]["wall"]["units"], 13)
	var defense_report: Dictionary = s.players[1].reports[0]
	check_eq(defense_report["siege"]["wall"]["after"], 3, "savunanın raporunda da")
	# Savaş düşmüş Surla yapıldı: savunma = (köy + Sur 3 sabiti + askerler) × Sur 3 bonusu.
	var previous_player := s.use_player(s.players[1])
	var previous_village := s.use_village(target)
	var defense := Raids.village_defense(db, s)
	s.use_village(previous_village)
	s.use_player(previous_player)
	check_approx(float(defense["bonus"]), 1.0 + 0.05 * 3, 0.0001, "Sur 3 bonusu")
	var expected := Combat.fight(db, _troops({"kocbasi": 13, "kilic": 300}), _troops({"mizrakci": 30}),
			float(defense["bonus"]), float(defense["flat"]))
	check_eq(report["defense"], roundi(expected["defense"]))


func test_rams_damage_wall_even_when_attack_fails() -> void:
	var s := _world()
	var target := _target(s)
	target.building_levels["sur"] = 4
	target.troops["mizrakci"] = 500
	_attack(s, {"kocbasi": 6})
	check(not s.player.reports[0]["win"], "koçbaşılar savaşı kaybeder")
	check_eq(target.building_levels["sur"], 3, "yıkım kalır")


func test_rams_hit_town_wall() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	target.building_levels["sur"] = 1
	# Kasabanın Surunu sağlayan bitişik köy (Towns.wall_village).
	var defender := s.players[1]
	var neighbor := VillageState.create(db, s.take_id(), target.x + 1, target.y, false)
	neighbor.name = "Komşu"
	neighbor.building_levels["sur"] = 6
	defender.villages.append(neighbor)
	target.troops["mizrakci"] = 5
	_attack(s, {"kocbasi": 8, "kilic": 100})
	check_eq(neighbor.building_levels["sur"], 5, "kasabanın en yüksek Suru vurulur")
	check_eq(target.building_levels["sur"], 1)
	check_eq(s.player.reports[0]["siege"]["wall"]["village_name"], "Komşu")


# --- Mancınık ---

func test_catapults_hit_chosen_building_after_win() -> void:
	var s := _world()
	var target := _target(s)
	target.building_levels["hamam"] = 4
	_attack(s, {"mancinik": 6, "kilic": 200}, "hamam")
	check_eq(target.building_levels["hamam"], 3, "6 mancınık: 4→3")
	var hit: Dictionary = s.player.reports[0]["siege"]["building"]
	check_eq(hit["id"], "hamam")
	check_eq([hit["before"], hit["after"], hit["units"]], [4, 3, 6])
	check(not hit["random"])
	check_eq(s.players[1].reports[0]["siege"]["building"]["after"], 3)


func test_catapults_need_a_win() -> void:
	var s := _world()
	var target := _target(s)
	target.building_levels["hamam"] = 4
	target.troops["mizrakci"] = 500
	_attack(s, {"mancinik": 10}, "hamam")
	check(not s.player.reports[0]["win"])
	check_eq(target.building_levels["hamam"], 4)
	check(not (s.player.reports[0].get("siege", {}) as Dictionary).has("building"))


func test_catapult_target_missing_falls_back_to_random() -> void:
	var s := _world()
	var target := _target(s)
	target.building_levels["depo"] = 3
	target.building_levels["kisla"] = 2
	var before := target.building_levels.duplicate()
	_attack(s, {"mancinik": 20, "kilic": 200}, "saray")
	var hit: Dictionary = s.player.reports[0]["siege"]["building"]
	check(hit["random"], "Saray kurulu değil: rastgele")
	check_eq(hit["target"], "saray")
	check(hit["id"] != "sur")
	check(int(before[hit["id"]]) > 0, "kurulu bir bina")
	check_eq(target.building_levels[hit["id"]], int(hit["after"]))
	check(int(hit["after"]) < int(hit["before"]))


func test_konak_keeps_level_one() -> void:
	var s := _world()
	var target := _target(s)
	target.building_levels["konak"] = 3
	_attack(s, {"mancinik": 40, "kilic": 200}, "konak")
	check_eq(target.building_levels["konak"], 1, "keep_levels: Merkez Konak 1")


func test_sur_is_not_a_catapult_target() -> void:
	var db := real_db()
	check(not Siege.targetable(db, "sur"))
	check(Siege.targetable(db, "hamam"))
	check("sur" not in Siege.target_ids(db))
	var s := _world()
	s.troops["mancinik"] = 3
	var target := _target(s)
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"mancinik": 3}), s.last, false, [], "sur")
	check_eq(s.moves.back().siege_target, "", "Sur hedef olamaz: rastgele")


func test_construction_continues_from_damaged_level() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	target.building_levels["hamam"] = 4
	var job := ConstructionJob.new()
	job.slot = GameStateData.SLOT_VILLAGE
	job.building_id = "hamam"
	job.to_level = 5
	job.start_time = s.last
	job.end_time = s.last + 1.0e6
	target.queue[GameStateData.SLOT_VILLAGE] = job
	_attack(s, {"mancinik": 11, "kilic": 200}, "hamam")
	check_eq(target.building_levels["hamam"], 2, "6 + 5 mancınık: 4→2")
	check_eq(job.to_level, 3, "inşaat yeni seviyeden devam eder")
	check(db != null)


# --- Rakip beylik ---

func test_rams_break_rival_wall_which_repairs() -> void:
	var db := real_db()
	var pair := _state_with_rival(5)
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	s.troops["kocbasi"] = 13
	s.troops["kilic"] = 30
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 5, 0, _troops({"kocbasi": 13, "kilic": 30}), 1000.0),
			Expeditions.RESULT_OK)
	var move: Expedition = s.moves[0]
	var t := move.end_time
	var defenders := site.troops.duplicate()
	Simulation.advance(db, s, t)
	var report: Dictionary = s.reports[0]
	check_eq(report["siege"]["wall"], {"id": "", "before": 5, "after": 3, "units": 13, "rival": true})
	var expected := Combat.fight(db, _troops({"kocbasi": 13, "kilic": 30}), defenders, 1.0 + 0.04 * 3, 12.0 * 3)
	check_eq(report["defense"], roundi(expected["defense"]), "savaş yıkık surla (3)")
	for line: Dictionary in report["power"]["defense"]["lines"]:
		check(line["key"] != "other", "güç dökümü tutuyor")
	check_eq(Siege.rival_wall_level(db, s, site, t), 3)
	check_eq(Siege.rival_wall_level(db, s, site, t + 6.0 * 3600.0), 4, "6 oyun saatinde bir seviye onarılır")
	check_eq(Siege.rival_wall_level(db, s, site, t + 12.0 * 3600.0), 5)
	check_eq(Siege.rival_wall_level(db, s, site, t + 100.0 * 3600.0), 5, "rakibin seviyesini aşmaz")
	# Kayıt.
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	var back := loaded.site_at(5, 0)
	check_eq(back.wall_damage, 2)
	check_approx(back.wall_damage_time, t, 0.01)


## Görkem (2026-12-21): "mancınık beylikte işe yaramadı"; seçimi seviyesini düşürsün (oyuncu binalarıyla aynı kural).
func test_catapults_lower_rival_level() -> void:
	var db := real_db()
	var pair := _state_with_rival(5)
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	s.troops["mancinik"] = 13
	s.troops["kilic"] = 1000
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 5, 0, _troops({"mancinik": 13, "kilic": 1000}), 1000.0),
			Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves[0].end_time)
	var report: Dictionary = s.reports[0]
	check(report["win"], "zafer")
	check_eq(report["siege"]["building"], {"id": Siege.RIVAL_LEVEL, "before": 5, "after": 3, "units": 13, "rival": true},
			"5 → 4 için 7, 4 → 3 için 6 mancınık")
	check_eq(site.level, 3)
	check_eq(site.base_troops, Rivals.base_troops(db, 3, site.civ), "taban askerler yeni seviyede")
	check(not UiText.siege_lines(db, report).is_empty() and str(UiText.siege_lines(db, report)[0][1]).contains("Beyliğin seviyesi"))


func test_rams_do_nothing_at_camps() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	var camp: MapSite = null
	for k: String in s.sites:
		if s.sites[k].is_camp():
			camp = s.sites[k]
			break
	s.troops["kocbasi"] = 10
	s.troops["kilic"] = 200
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, camp.x, camp.y, _troops({"kocbasi": 10, "kilic": 200}), 1000.0)
	Simulation.advance(db, s, s.moves[0].end_time)
	check(not s.reports[0].has("siege"), "obada sur yok")


# --- Gönderme, kayıt, donanım, vali ---

func test_siege_target_through_command_and_save() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	s.troops["mancinik"] = 2
	var result := Commands.execute(db, s, s.player.id, "send", {"type": Expedition.TYPE_ATTACK, "x": target.x,
			"y": target.y, "troops": {"mancinik": 2}, "with_hero": false, "siege_target": "hamam"}, s.last)
	check(result["ok"], str(result))
	var move: Expedition = s.moves.back()
	check_eq(move.siege_target, "hamam")
	check_eq(Expedition.from_dict(move.to_dict()).siege_target, "hamam")
	var bad := Commands.execute(db, s, s.player.id, "send", {"type": Expedition.TYPE_ATTACK, "x": target.x,
			"y": target.y, "troops": {"kilic": 1}, "with_hero": false, "siege_target": 5}, s.last)
	check(not bad["ok"], "hedef metin olmalı")
	s.troops["kilic"] = 1
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"kilic": 1}), s.last, false, [], "hamam")
	check_eq(s.moves.back().siege_target, "", "mancınıksız seferde hedef tutulmaz")


func test_save_version_45_migrates() -> void:
	check(SaveCodec.CURRENT_VERSION >= 45)
	var db := real_db()
	var s := new_state()
	var d := SaveCodec.encode(s)
	d["version"] = 44
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1000.0, warnings)
	check(loaded != null)


func test_siege_upgrade_cost_uses_its_multiplier() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Research.cost(db, s, "kocbasi"), {"wood": 1200, "clay": 600, "iron": 525, "crop": 135} as Dictionary[String, int],
			"birlik bedeli × 1,5")
	check_eq(Research.cost(db, s, "kilic")["iron"], 420, "diğerleri × 3")


func test_governor_raids_leave_siege_engines_home() -> void:
	var db := real_db()
	var s := new_state()
	s.troops["mancinik"] = 10
	s.troops["kocbasi"] = 10
	s.troops["kilic"] = 10
	var pool := AutoRaid.available(db, s)
	check(not pool.has("mancinik") and not pool.has("kocbasi"))
	check(pool.has("kilic"))


func test_report_lines() -> void:
	var db := real_db()
	var report := {"kind": Expeditions.REPORT_ATTACK, "sent": {"aries": 13, "onager": 6},
			"siege": {"wall": {"id": "sur", "before": 5, "after": 3, "units": 13, "rival": false},
			"building": {"id": "hamam", "before": 4, "after": 3, "units": 6, "target": "saray", "random": true}}}
	var lines := UiText.siege_lines(db, report)
	check_eq(lines.size(), 2)
	check_eq(lines[0][0], "Koçbaşı", "ad dört medeniyette ortak (Görkem, 2026-12-14)")
	check_eq(lines[0][1], "Sur 5 → 3 (13 Koçbaşı)")
	check_eq(lines[1][1], "Hamam vuruldu 4 → 3 · Saray kurulu değildi, rastgele (6 Mancınık)")
	report["kind"] = Expeditions.REPORT_DEFENSE
	lines = UiText.siege_lines(db, report)
	check_eq(lines[0][1], "Koçbaşı yıktı: Sur 5 → 3")
	check_eq(lines[1][1], "Mancınık vurdu: Hamam 4 → 3")
	var rival := {"kind": Expeditions.REPORT_ATTACK, "sent": {"kocbasi": 3},
			"siege": {"wall": {"id": "", "before": 2, "after": 2, "units": 3, "rival": true}}}
	check_eq(UiText.siege_lines(db, rival)[0][1], "Koçbaşı Suru yıkamadı (3 Koçbaşı; 2 → 1 için 4 gerekir).")
	check(not UiText.siege_lines(db, rival)[0][2])
