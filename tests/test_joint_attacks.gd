extends TestCase
## Ortak saldırı (docs/TASARIM_ORTAK_SALDIRI.md): açma, önerilen kamp, katılma, birleşik savaş ve bölüşüm, geç
## kalanlar, dağılma, iptal ve geri çağırma, tüketim, kahraman, kampa saldırı, fetih, kayıt.


## Üç oyunculu çok oyunculu dünya; 1 ile 2 takım (Kayılar), 3 rakip. Bağlam oyuncusu 1.
func _world() -> GameStateData:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	s.speed = 50
	for i in 2:
		var tile := World.spawn_tile(db, s)
		GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	for p in s.players:
		s.use_player(p)
		p.raid_enabled = false
		p.adventure_next = 0.0
		p.protected_until = 0.0
		Hero.die(s)
		for res_id in db.resource_ids:
			s.resources[res_id] = 5000.0
	s.use_player(s.players[0])
	for k: String in s.sites.keys():
		if s.sites[k].is_rival():
			s.sites.erase(k)
	s.regions.clear()
	s.round_over = true
	make_team(s, [1, 2])
	return s


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	result.assign(d)
	return result


func _target(s: GameStateData) -> VillageState:
	return s.players[2].villages[0]


## Oyuncu 1 hedefe ortak saldırı açar (önerilen kampta); ortak saldırıyı döndürür.
func _open(s: GameStateData) -> JointAttack:
	var db := real_db()
	var target := _target(s)
	var camp := JointAttacks.suggest_camp(db, s, target.x, target.y)
	check_eq(JointAttacks.open(db, s, target.x, target.y, camp.x, camp.y, s.last), JointAttacks.RESULT_OK)
	return JointAttacks.opened_by(s, s.player.id)


## `player_index` oyuncusu başkentinden kampa `troops` yollar (birlikler köye eklenir).
func _join(s: GameStateData, player_index: int, joint: JointAttack, troops: Dictionary, with_hero: bool = false) -> Expedition:
	var db := real_db()
	var previous := s.use_player(s.players[player_index])
	s.use_village(s.capital())
	for unit_id: String in troops:
		s.troops[unit_id] = s.troops.get(unit_id, 0) + int(troops[unit_id])
	check_eq(Expeditions.send(db, s, Expedition.TYPE_JOIN, joint.x, joint.y, _troops(troops), s.last, with_hero),
			Expeditions.RESULT_OK)
	var move: Expedition = s.moves.back()
	s.use_player(previous)
	return move


## `t` anına ilerler; insan oyuncunun köyüne varan ordunun turlu savaşı (Battles) varsa sonuna kadar.
func _advance_to(s: GameStateData, t: float) -> Array[Dictionary]:
	var events := Simulation.advance(real_db(), s, t)
	events.append_array(finish_battles(s))
	return events


func test_open_checks() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	var ally := s.players[1].villages[0]
	var camp := JointAttacks.suggest_camp(db, s, target.x, target.y)
	check(JointAttacks.is_camp_free(db, s, camp.x, camp.y), "önerilen kamp boş olmalı")
	check(World.distance_between(camp.x, camp.y, target.x, target.y) >= db.teams.joint_min_distance)
	check_eq(JointAttacks.check_open(db, s, ally.x, ally.y, camp.x, camp.y), JointAttacks.FAIL_TARGET)
	check_eq(JointAttacks.check_open(db, s, target.x, target.y, ally.x, ally.y), JointAttacks.FAIL_CAMP)
	check_eq(JointAttacks.check_open(db, s, target.x, target.y, target.x + 1, target.y), JointAttacks.FAIL_CAMP,
			"hedefe bitişik kamp kurulamaz")
	s.players[2].protected_until = s.last + 1000.0
	check_eq(JointAttacks.check_open(db, s, target.x, target.y, camp.x, camp.y), Pvp.FAIL_PROTECTED)
	s.players[2].protected_until = 0.0
	check_eq(JointAttacks.open(db, s, target.x, target.y, camp.x, camp.y, s.last), JointAttacks.RESULT_OK)
	check_eq(JointAttacks.check_open(db, s, target.x, target.y, camp.x, camp.y), JointAttacks.FAIL_ALREADY_OPEN)
	# Takımsız oyuncu açamaz.
	s.use_player(s.players[2])
	var other := s.players[0].villages[0]
	check_eq(JointAttacks.check_open(db, s, other.x, other.y, camp.x, camp.y), JointAttacks.FAIL_NO_TEAM)
	s.use_player(s.players[0])


func test_join_checks() -> void:
	var db := real_db()
	var s := _world()
	var joint := _open(s)
	s.troops["kilic"] = 5
	s.troops["gocer"] = 1
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_JOIN, joint.x, joint.y, _troops({"gocer": 1})),
			JointAttacks.FAIL_UNIT, "Göçmen katılamaz")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_JOIN, joint.x, joint.y, _troops({"kilic": 6})),
			Expeditions.FAIL_NOT_ENOUGH)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_JOIN, joint.x + 1, joint.y, _troops({"kilic": 5})),
			JointAttacks.FAIL_NOT_FOUND)
	# Rakip katılamaz, ama kampa saldırabilir.
	s.use_player(s.players[2])
	s.troops["kilic"] = 5
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_JOIN, joint.x, joint.y, _troops({"kilic": 5})),
			JointAttacks.FAIL_NO_TEAM)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, joint.x, joint.y, _troops({"kilic": 5})),
			Expeditions.RESULT_OK, "rakip kampa saldırabilir")
	s.use_player(s.players[0])
	# Takım arkadaşı kampa saldıramaz.
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, joint.x, joint.y, _troops({"kilic": 5})),
			Pvp.FAIL_ALLIED)


func test_capital_target_rejects_conquerors() -> void:
	var db := real_db()
	var s := _world()
	var joint := _open(s)
	check(_target(s).capital)
	s.troops["subasi"] = 1
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_JOIN, joint.x, joint.y, _troops({"subasi": 1})),
			Pvp.FAIL_CAPITAL)


## Savunan yapay zekâ: savaş anlık (iki insan arasında turlu olurdu; bkz. test_battles). Yapay zekâ kendiliğinden
## hareket etmesin.
func _ai_defender(s: GameStateData) -> void:
	s.players[2].ai = true
	s.players[2].bot_check_at = 1.0e12


func test_joined_groups_attack_as_one_army() -> void:
	var db := real_db()
	var s := _world()
	_ai_defender(s)
	var target := _target(s)
	target.troops["mizrakci"] = 5
	var joint := _open(s)
	var m1 := _join(s, 0, joint, {"kilic": 20})
	var m2 := _join(s, 1, joint, {"kilic": 10, "mizrakci": 10})
	_advance_to(s, maxf(m1.end_time, m2.end_time) + 1.0)
	check_eq(joint.groups.size(), 2, "iki grup kampta")
	check_eq(joint.troops(), _troops({"kilic": 30, "mizrakci": 10}))
	check(Combat.total(s.players[0].villages[0].troops) == 0 or s.players[0].villages[0].troops.get("kilic", 0) == 0)
	# Yalnızca açan yürütür.
	s.use_player(s.players[1])
	check_eq(JointAttacks.launch(db, s, joint.id, s.last), JointAttacks.FAIL_NOT_OWNER)
	s.use_player(s.players[0])
	check_eq(JointAttacks.launch(db, s, joint.id, s.last), JointAttacks.RESULT_OK)
	check(joint.is_marching())
	check(JointAttacks.camp_at(s, joint.x, joint.y) == null, "yürüyen ordunun kampı yok")
	# Savunan, ortak saldırıyı yaklaşan ordu olarak görür.
	s.use_player(s.players[2])
	var incoming := Pvp.incoming(s)
	check_eq(incoming.size(), 1)
	check(bool(incoming[0].get("joint", false)))
	s.use_player(s.players[0])
	var events := _advance_to(s, joint.march_end + 0.5)
	check(JointAttacks.by_id(s, joint.id) == null, "savaştan sonra ortak saldırı biter")
	var joint_events := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_JOINT_ATTACK)
	check_eq(joint_events.size(), 3, "iki saldırı raporu + bir savunma")
	check_eq(target.troops.get("mizrakci", 0), 0, "savunanlar düştü")
	# Tek savaş: güç iki grubun toplamı.
	var r1: Dictionary = s.players[0].reports[0]
	var r2: Dictionary = s.players[1].reports[0]
	check(r1["win"] and r2["win"])
	check_eq(int(r1["attack"]), 45 * 30 + 10 * 10)
	# Güç dökümü: grupların satırları birleşir, toplam savaşın gücü.
	var power: Dictionary = r1["power"]
	check_approx(float(power["attack"]["total"]), 45 * 30 + 10 * 10, 0.01)
	check(not (power["attack"]["lines"] as Array).any(func(l: Dictionary) -> bool: return l["key"] == BattlePower.OTHER))
	check_eq(r2["power"], power)
	check_eq(r1["sent"], _troops({"kilic": 20}))
	check_eq((r1["joint"]["groups"] as Array).size(), 2)
	# Ganimet taşıma payına göre (kılıç 50, mızrakçı 40): 1000 / (1000 + 900).
	var loot1 := Combat.total(r1["loot"])
	var loot2 := Combat.total(r2["loot"])
	check(loot1 > 0 and loot2 > 0)
	var survivors1 := Combat.minus(_troops({"kilic": 20}), r1["lost"])
	var survivors2 := Combat.minus(_troops({"kilic": 10, "mizrakci": 10}), r2["lost"])
	var c1 := Combat.carry_capacity(db, survivors1)
	var c2 := Combat.carry_capacity(db, survivors2)
	check(absf(float(loot1) / (loot1 + loot2) - float(c1) / (c1 + c2)) < 0.01, "ganimet taşıma payına göre")
	# Herkes kendi köyüne döner.
	for i in 2:
		var p := s.players[i]
		check_eq(p.moves.size(), 1)
		check_eq(p.moves[0].type, Expedition.TYPE_RETURN)
		check_eq(p.moves[0].from_village, p.villages[0].id)
	var defense: Dictionary = s.players[2].reports[0]
	check_eq(defense["kind"], Expeditions.REPORT_DEFENSE)
	check(defense.has("joint"))


func test_late_joiner_turns_back_on_launch() -> void:
	var db := real_db()
	var s := _world()
	var joint := _open(s)
	var m1 := _join(s, 0, joint, {"kilic": 5})
	_advance_to(s, m1.end_time + 1.0)
	var late := _join(s, 1, joint, {"kilic": 5})
	check(late.end_time > s.last)
	check_eq(JointAttacks.launch(db, s, joint.id, s.last), JointAttacks.RESULT_OK)
	check_eq(s.players[1].moves.size(), 1)
	check_eq(s.players[1].moves[0].type, Expedition.TYPE_RETURN, "kampa varmamış grup geri döner")
	check_eq(joint.groups.size(), 1)


func test_camp_expires_and_everyone_goes_home() -> void:
	var s := _world()
	var joint := _open(s)
	var m1 := _join(s, 0, joint, {"kilic": 5})
	_advance_to(s, m1.end_time + 1.0)
	var events := _advance_to(s, joint.expires_time + 1.0)
	check(JointAttacks.by_id(s, joint.id) == null)
	check(events.any(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_JOINT_ATTACK \
			and e["result"]["kind"] == "joint_expired"))
	check_eq(s.players[0].moves.size(), 1)
	check_eq(s.players[0].moves[0].type, Expedition.TYPE_RETURN)


func test_cancel_and_recall() -> void:
	var db := real_db()
	var s := _world()
	var joint := _open(s)
	var m1 := _join(s, 0, joint, {"kilic": 5})
	var m2 := _join(s, 1, joint, {"kilic": 5})
	_advance_to(s, maxf(m1.end_time, m2.end_time) + 1.0)
	s.use_player(s.players[1])
	check_eq(JointAttacks.cancel(db, s, joint.id, s.last), JointAttacks.FAIL_NOT_OWNER)
	check_eq(JointAttacks.recall(db, s, joint.id, s.last), JointAttacks.RESULT_OK)
	check_eq(JointAttacks.recall(db, s, joint.id, s.last), JointAttacks.FAIL_NO_GROUP)
	check_eq(s.moves.back().type, Expedition.TYPE_RETURN)
	s.use_player(s.players[0])
	check_eq(joint.groups.size(), 1)
	check_eq(JointAttacks.cancel(db, s, joint.id, s.last), JointAttacks.RESULT_OK)
	check(JointAttacks.by_id(s, joint.id) == null)
	check_eq(s.moves.back().type, Expedition.TYPE_RETURN)


func test_upkeep_and_hero_in_camp() -> void:
	var db := real_db()
	var s := with_hero(_world())
	var joint := _open(s)
	var before := Economy.army_upkeep(db, s)
	var m1 := _join(s, 0, joint, {"kilic": 10}, true)
	_advance_to(s, m1.end_time + 1.0)
	check(joint.groups[0].hero, "kahraman kampta")
	check(Hero.is_away(s), "kampta kahraman köyde sayılmaz")
	check_approx(Economy.army_upkeep(db, s) - before, 10.0 * Economy.unit_upkeep(db, s, "kilic"), 0.001,
			"kamptaki birliklerin tahılını çıktığı köy öder")


func test_enemy_attack_scatters_camp() -> void:
	var db := real_db()
	var s := _world()
	var joint := _open(s)
	var m1 := _join(s, 0, joint, {"mizrakci": 5})
	var m2 := _join(s, 1, joint, {"mizrakci": 5})
	_advance_to(s, maxf(m1.end_time, m2.end_time) + 1.0)
	s.use_player(s.players[2])
	s.troops["kilic"] = 60
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, joint.x, joint.y, _troops({"kilic": 60}), s.last),
			Expeditions.RESULT_OK)
	var attack: Expedition = s.moves.back()
	s.use_player(s.players[0])
	_advance_to(s, attack.end_time + 0.5)
	check(JointAttacks.by_id(s, joint.id) == null, "askersiz kalan kamp dağılır")
	var report: Dictionary = s.players[2].reports[0]
	check_eq(report["site_kind"], JointAttacks.SITE_KIND_CAMP)
	check(report["win"])
	check((report["loot"] as Dictionary).values().all(func(n: Variant) -> bool: return int(n) == 0), "kamptan ganimet yok")
	var camp_report: Dictionary = s.players[0].reports[0]
	check_eq(camp_report["kind"], Expeditions.REPORT_DEFENSE)
	check(not camp_report["win"])
	check_eq(s.players[1].reports[0]["kind"], Expeditions.REPORT_DEFENSE)


func test_scout_sees_camp() -> void:
	var db := real_db()
	var s := _world()
	var joint := _open(s)
	var m1 := _join(s, 0, joint, {"kilic": 7})
	_advance_to(s, m1.end_time + 1.0)
	s.use_player(s.players[2])
	s.troops["gozcu"] = 3
	check_eq(Expeditions.send(db, s, Expedition.TYPE_SCOUT, joint.x, joint.y, _troops({"gozcu": 3}), s.last),
			Expeditions.RESULT_OK)
	var scout: Expedition = s.moves.back()
	s.use_player(s.players[0])
	_advance_to(s, scout.end_time + 0.5)
	var report: Dictionary = s.players[2].reports[0]
	check_eq(report["kind"], Expeditions.REPORT_SCOUT)
	check_eq(report["defenders"], _troops({"kilic": 7}))
	check(JointAttacks.by_id(s, joint.id) != null, "keşif kampı dağıtmaz")


func test_save_round_trip() -> void:
	var db := real_db()
	var s := _world()
	var joint := _open(s)
	var m1 := _join(s, 0, joint, {"kilic": 4})
	_advance_to(s, m1.end_time + 1.0)
	_join(s, 1, joint, {"kilic": 3})   # kampa yürüyor
	var warnings := PackedStringArray()
	var restored := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check(restored != null)
	check_eq(restored.joint_attacks.size(), 1)
	var copy := restored.joint_attacks[0]
	check_eq(copy.id, joint.id)
	check_eq(copy.x, joint.x)
	check_eq(copy.target_village, joint.target_village)
	check_eq(copy.groups.size(), joint.groups.size())
	check_eq(copy.troops(), joint.troops())
	check_approx(copy.expires_time, joint.expires_time)
	var join_moves := restored.players[1].moves.filter(func(m: Expedition) -> bool: return m.type == Expedition.TYPE_JOIN)
	check_eq(join_moves.size(), 1, "kampa yürüyen katılma seferi kayıtta kalır")
	check_eq(join_moves[0].target_id, joint.id)


func test_split_loot_by_capacity() -> void:
	var db := real_db()
	var parts: Array[Dictionary] = [{"capacity": 300}, {"capacity": 100}]
	var stolen: Dictionary[String, int] = {"wood": 401, "clay": 0, "iron": 4, "crop": 1}
	var shares := JointAttacks._split_loot(db, stolen, parts, 400)
	check_eq(int(shares[0]["wood"]) + int(shares[1]["wood"]), 401, "hiçbir şey kaybolmaz")
	check_eq(int(shares[1]["wood"]), 100)
	check_eq(int(shares[0]["iron"]), 3)
	check_eq(int(shares[0]["crop"]) + int(shares[1]["crop"]), 1)


func test_conquest_goes_to_player_with_conqueror() -> void:
	var db := real_db()
	var s := _world()
	_ai_defender(s)
	# Oyuncu 3'ün başkent olmayan ikinci köyü, sadakati dibe yakın.
	s.use_player(s.players[2])
	var capital := s.capital()
	var spot := Vector2i(capital.x, capital.y)
	for d in range(2, 6):
		if Villages.is_free_tile(db, s, capital.x + d, capital.y):
			spot = Vector2i(capital.x + d, capital.y)
			break
	var second := Villages.add_village(db, s, spot.x, spot.y)
	second.loyalty = 1.0
	second.loyalty_time = 1.0e12
	s.use_player(s.players[0])
	var camp := JointAttacks.suggest_camp(db, s, second.x, second.y)
	check_eq(JointAttacks.open(db, s, second.x, second.y, camp.x, camp.y, s.last), JointAttacks.RESULT_OK)
	var joint := JointAttacks.opened_by(s, s.player.id)
	var m1 := _join(s, 0, joint, {"kilic": 40})
	var m2 := _join(s, 1, joint, {"kilic": 2, "subasi": 1})
	_advance_to(s, maxf(m1.end_time, m2.end_time) + 1.0)
	check_eq(JointAttacks.launch(db, s, joint.id, s.last), JointAttacks.RESULT_OK)
	_advance_to(s, joint.march_end + 0.5)
	check(s.players[1].villages.has(second), "köy Reisi olan oyuncuya geçer")
	check(not s.players[2].villages.has(second))
	check_eq(s.players[0].reports[0]["conquest"]["result"], "conquered")
	check(not s.players[1].moves.any(func(m: Expedition) -> bool: return m.troops.get("subasi", 0) > 0),
			"Reis köyde kalır")


func test_commands_and_views() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	var camp := JointAttacks.suggest_camp(db, s, target.x, target.y)
	var opened := Commands.execute(db, s, 1, "open_joint_attack", {"target_x": target.x, "target_y": target.y,
			"camp_x": camp.x, "camp_y": camp.y}, s.last)
	check(opened["ok"], str(opened))
	var joint_id := int(opened["joint_id"])
	s.use_player(s.players[1])
	s.troops["kilic"] = 6
	s.use_player(s.players[0])
	var joined := Commands.execute(db, s, 2, "send", {"type": Expedition.TYPE_JOIN, "x": camp.x, "y": camp.y,
			"troops": {"kilic": 6}, "with_hero": false}, s.last)
	check(joined["ok"], str(joined))
	check_eq(joined["move_type"], Expedition.TYPE_JOIN)
	_advance_to(s, s.players[1].moves[0].end_time + 1.0)
	# Takım arkadaşı tam görür; rakip yalnızca kampı (hedef ve birlikler gizli).
	var team_view := ViewBuilder.build(s, 2)
	check_eq((team_view["joint_attacks"] as Array).size(), 1)
	check_eq(int(team_view["joint_attacks"][0]["target"]), target.id)
	var enemy_view := ViewBuilder.build(s, 3)
	var hidden: Dictionary = enemy_view["joint_attacks"][0]
	check_eq(int(hidden["target"]), 0)
	check(bool(hidden["hidden"]))
	check((hidden["groups"][0]["troops"] as Dictionary).is_empty())
	var client := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(enemy_view)), s.last, PackedStringArray())
	check_eq(client.joint_attacks.size(), 1, "rakip kampı istemcide görünür")
	check(client.joint_attacks[0].hidden)
	# Komutlar: yalnızca açan yürütür; açan yürütünce ordu yola çıkar.
	check_eq(Commands.execute(db, s, 2, "launch_joint_attack", {"joint_id": joint_id}, s.last)["code"],
			JointAttacks.FAIL_NOT_OWNER)
	check(Commands.execute(db, s, 1, "launch_joint_attack", {"joint_id": joint_id}, s.last)["ok"])
	check(JointAttacks.by_id(s, joint_id).is_marching())
	check_eq(ViewBuilder.build(s, 3)["joint_attacks"].size(), 0, "rakip yürüyen orduyu kamp olarak görmez")
	check_eq((ViewBuilder.build(s, 3)["incoming"] as Array).size(), 1, "ama yaklaşan ordu olarak görür")


## Görkem (2026-12-15): iki insan oyuncu arasında ortak ordunun savaşı da turlu; her grup ayrı saldıran.
func test_joint_army_fights_round_battle_against_human() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	target.troops["mizrakci"] = 40
	var joint := _open(s)
	var m1 := _join(s, 0, joint, {"kilic": 60})
	var m2 := _join(s, 1, joint, {"kilic": 40})
	Simulation.advance(db, s, maxf(m1.end_time, m2.end_time) + 1.0)
	check_eq(JointAttacks.launch(db, s, joint.id, s.last), JointAttacks.RESULT_OK)
	Simulation.advance(db, s, joint.march_end + 0.5)
	check_eq(s.battles.size(), 1, "ortak ordu turlu savaşa girdi")
	var b: Battle = s.battles[0]
	check_eq(b.groups.size(), 2, "her oyuncunun grubu ayrı")
	check_eq(b.done, 1)
	finish_battles(s)
	check(s.players[0].reports[0]["win"] and s.players[1].reports[0]["win"])
	check(s.players[0].reports[0].has("rounds"))
	check_eq(target.troops.get("mizrakci", 0), 0)
	for i in 2:
		check_eq(s.players[i].moves.size(), 1, "herkes evine döner")
