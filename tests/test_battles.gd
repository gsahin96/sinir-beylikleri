extends TestCase
## Turlu savaş (Görkem'in isteği, 2026-12-15; docs/TASARIM_TURLU_SAVAS.md, core/Battles): çevrimiçinde iki insan
## oyuncu arasındaki köy savaşları turlu; yapay zekâ ve tek oyunculu anlık.


## Üç oyunculu çevrimiçi dünya (hız ×1, baskın/macera/beylik/tur kapalı, kahramanlar ölü, koruma yok).
func _world(players: int = 2) -> GameStateData:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	s.speed = 1
	for i in players - 1:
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
	s.bazaar_next = 0.0
	return s


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	result.assign(d)
	return result


func _send(s: GameStateData, target: VillageState, troops: Dictionary) -> Expedition:
	for unit_id: String in troops:
		s.troops[unit_id] = s.troops.get(unit_id, 0) + int(troops[unit_id])
	check_eq(Expeditions.send(real_db(), s, Expedition.TYPE_ATTACK, target.x, target.y, _troops(troops), s.last),
			Expeditions.RESULT_OK)
	return s.moves.back()


func test_plan_duration_and_rounds() -> void:
	var db := real_db()
	var s := _world()
	var p := Battles.plan(db, s, 400, false)
	check_approx(float(p["duration"]), (8.0 + 1.5 * 20.0) * 60.0, 0.01, "8 + 1,5 × √400 dakika")
	check_eq(int(p["rounds"]), 4)
	check_eq(int(Battles.plan(db, s, 40, false)["rounds"]), 3)
	check_eq(int(Battles.plan(db, s, 1500, false)["rounds"]), 5)
	check_eq(int(Battles.plan(db, s, 5000, false)["rounds"]), 6)
	check_approx(float(Battles.plan(db, s, 400, true)["duration"]), (8.0 + 30.0) * 60.0 * 1.5, 0.01, "kuşatma × 1,5")
	check_approx(float(Battles.plan(db, s, 10000000, false)["duration"]), 3.0 * 3600.0, 0.01, "en çok 3 saat")
	s.speed = 25
	check_approx(float(Battles.plan(db, s, 400, false)["duration"]), 38.0 * 60.0 / 25.0, 0.01, "oyun hızıyla kısalır")


func test_battle_lasts_and_ends_like_instant_battle() -> void:
	var db := real_db()
	var s := _world()
	var target: VillageState = s.players[1].villages[0]
	target.troops["mizrakci"] = 300
	# Anlık savaşın sonucu (aynı Sur ve köy savunmasıyla).
	var previous_player := s.use_player(s.players[1])
	var previous_village := s.use_village(target)
	var defense := Raids.village_defense(db, s)
	s.use_village(previous_village)
	s.use_player(previous_player)
	var instant := Combat.fight(db, _troops({"kilic": 400}), _troops({"mizrakci": 300}), float(defense["bonus"]),
			float(defense["flat"]))
	var move := _send(s, target, {"kilic": 400})
	Simulation.advance(db, s, move.end_time + 0.5)
	check_eq(s.battles.size(), 1, "savaş sürüyor")
	var b: Battle = s.battles[0]
	check_eq(b.done, 1, "ilk tur varışta")
	check_eq(b.rounds, 5, "700 asker: 5 tur")
	check(s.reports.is_empty(), "rapor savaş bitince")
	check(b.next_at > move.end_time, "sıradaki tur ileride")
	check(target.troops["mizrakci"] < 300 and target.troops["mizrakci"] > 0, "ilk turda kayıp, hepsi değil")
	finish_battles(s)
	check(s.battles.is_empty())
	var report: Dictionary = s.reports[0]
	check_eq(report["win"], instant["attacker_won"], "aynı taraf kazanır")
	check_eq((report["rounds"] as Array).size(), 5, "turların özeti")
	check(s.players[1].reports[0].has("rounds"), "savunanda da")
	check(absi(int(report["lost"].get("kilic", 0)) - int(instant["attacker_losses"]["kilic"])) <= 4,
			"saldıranın kaybı ~anlık savaştaki: %s / %s" % [report["lost"], instant["attacker_losses"]])
	# Savunanlar yenildi: köyde asker kalmadı (turlar arasında birkaç asker açlıktan kaçmış olabilir).
	check_eq(target.troops.get("mizrakci", 0), 0)


func test_ai_defender_fights_instantly() -> void:
	var db := real_db()
	var s := _world()
	var target: VillageState = s.players[1].villages[0]
	s.players[1].ai = true
	target.troops["mizrakci"] = 30
	var move := _send(s, target, {"kilic": 100})
	Simulation.advance(db, s, move.end_time + 0.5)
	check(s.battles.is_empty(), "yapay zekâyla anlık")
	check(s.reports.any(func(r: Dictionary) -> bool:
		return r["kind"] == Expeditions.REPORT_ATTACK and int(r["x"]) == target.x and int(r["y"]) == target.y),
			"saldırı raporu hemen")
	check(not Battles.applies(s, s.players[0], s.players[1]))
	s.players[1].ai = false
	check(Battles.applies(s, s.players[0], s.players[1]))
	check(not Battles.applies(new_state(), new_state().player, new_state().player), "tek oyunculuda yok")


func test_support_arriving_mid_battle_turns_it() -> void:
	var db := real_db()
	var s := _world(3)
	var target: VillageState = s.players[1].villages[0]
	target.troops["mizrakci"] = 100
	var move := _send(s, target, {"kilic": 220})
	Simulation.advance(db, s, move.end_time + 0.5)
	check_eq(s.battles.size(), 1)
	# Takım arkadaşının (3. oyuncu) desteği savaşın ortasında varır.
	Support.add(target, s.players[2].id, s.players[2].villages[0].id, _troops({"mizrakci": 400}))
	finish_battles(s)
	check(not s.reports[0]["win"], "destek savaşı çevirdi")
	check(not s.players[1].reports[0].get("support", []).is_empty(), "savunma raporunda destek")


func test_attack_support_joins_and_shares_loot() -> void:
	var db := real_db()
	var s := _world(3)
	var target: VillageState = s.players[1].villages[0]
	target.troops["mizrakci"] = 60
	target.resources["wood"] = 800.0
	var first := _send(s, target, {"kilic": 80})
	Simulation.advance(db, s, first.end_time + 0.5)
	var b: Battle = s.battles[0]
	# Üçüncü oyuncu savaş sürerken aynı köye saldırır: yeni savaş açılmaz, saldırana katılır.
	s.use_player(s.players[2])
	var second := _send(s, target, {"kilic": 80})
	# Yolu kısaltılır: ilk ve ikinci tur arasında varsın (haritada uzaklık ne olursa olsun).
	var travel := second.end_time - second.start_time
	second.end_time = b.start + b.interval * 0.5
	second.start_time = second.end_time - travel
	s.use_player(s.players[0])
	Simulation.advance(db, s, second.end_time + 0.5)
	check_eq(s.battles.size(), 1, "tek savaş")
	check_eq(b.groups.size(), 2, "ikinci saldıran katıldı")
	check_eq(int(b.groups[1]["joined"]), 1, "ikinci turdan itibaren")
	finish_battles(s)
	check(s.players[0].reports[0]["win"])
	check(s.players[2].reports[0]["win"], "ikinci saldırana da rapor")
	check(Combat.total(s.players[2].reports[0]["loot"]) > 0, "ganimetten pay")
	check_eq((s.players[1].reports[0]["attackers"] as Array).size(), 2, "savunan iki saldıranı görür")


func test_retreat_costs_troops_and_ends_battle() -> void:
	var db := real_db()
	var s := _world()
	var target: VillageState = s.players[1].villages[0]
	target.troops["mizrakci"] = 400
	var move := _send(s, target, {"kilic": 300})
	Simulation.advance(db, s, move.end_time + 0.5)
	var b: Battle = s.battles[0]
	var left := Combat.total(b.groups[0]["troops"])
	check(left > 0)
	var r := Commands.execute(db, s, s.player.id, "retreat_battle", {"battle_id": b.id}, move.end_time + 1.0, false)
	check(r["ok"])
	check(s.battles.is_empty(), "tek saldıran çekilince savaş biter")
	var back: Expedition = s.moves.back()
	check(back.is_return())
	check_eq(Combat.total(back.troops), left - roundi(left * db.balance.battle_retreat_loss), "%20 daha kayıp")
	check(back.loot.is_empty() or Combat.total(back.loot) == 0, "ganimet yok")
	check(s.reports[0].get("retreated", false))
	check(s.players[1].reports[0]["win"], "savunan kazandı")
	check_eq(Commands.execute(db, s, s.player.id, "retreat_battle", {"battle_id": b.id}, move.end_time + 2.0,
			false)["code"], Battles.FAIL_INVALID)


func test_battle_survives_save() -> void:
	var db := real_db()
	var s := _world()
	var target: VillageState = s.players[1].villages[0]
	target.troops["mizrakci"] = 300
	var move := _send(s, target, {"kilic": 400})
	Simulation.advance(db, s, move.end_time + 0.5)
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), move.end_time + 0.5, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(back.battles.size(), 1)
	var b: Battle = back.battles[0]
	check_eq(b.done, 1)
	check_eq(b.groups.size(), 1)
	check_eq(Combat.total(b.groups[0]["troops"]), Combat.total(s.battles[0].groups[0]["troops"]))
	check(back.next_id > b.id)
	finish_battles(back)
	check(back.battles.is_empty())
	check_eq(back.reports.size(), 1)


func test_remote_copy_plays_no_rounds() -> void:
	var s := _world()
	var target: VillageState = s.players[1].villages[0]
	target.troops["mizrakci"] = 300
	var move := _send(s, target, {"kilic": 400})
	Simulation.advance(real_db(), s, move.end_time + 0.5)
	check(Battles.next_time(s) < INF)
	s.remote = true
	check_eq(Battles.next_time(s), INF, "istemcide tur oynanmaz")


## Görkem (2026-12-15): Raporlar › Takım: takım arkadaşlarının saldırı ve savunma raporları (kopyalar hariç).
func test_team_reports_show_teammates_attacks_and_defenses() -> void:
	var db := real_db()
	var s := _world(3)
	make_team(s, [1, 2])
	var target: VillageState = s.players[2].villages[0]
	target.troops["mizrakci"] = 5
	s.use_player(s.players[1])
	var move := _send(s, target, {"kilic": 50})
	s.use_player(s.players[0])
	Simulation.advance(db, s, move.end_time + 0.5)
	finish_battles(s)
	var team := TeamReports.collect(s, s.players[0].id)
	check(team.size() >= 1, "takım arkadaşının saldırı raporu")
	check_eq(int(team[0]["team_owner"]), s.players[1].id)
	check_eq(team[0]["kind"], Expeditions.REPORT_ATTACK)
	check(TeamReports.collect(s, s.players[2].id).is_empty(), "rakip takımın raporları görünmez")
	check(TeamReports.has_team(s))
	check(not TeamReports.has_team(new_state()), "tek oyunculuda sekme yok")
	var view := ViewBuilder.build(s, s.players[0].id)
	check(not (view["team_reports"] as Array).is_empty(), "sunucu görüntüsünde")


## Takım raporu takım arkadaşının adıyla yazılır ("köyün" değil; Görkem 2026-12-15: "takım raporları yanlış").
func test_team_report_titles_name_the_teammate() -> void:
	var db := real_db()
	var report := {"kind": Expeditions.REPORT_DEFENSE, "site_name": "Ayşe", "village_name": "Söğüt",
			"team_owner": 2, "team_owner_name": "Ali", "win": true,
			"conquest": {"result": "conquered", "before": 20, "after": 0}}
	check_eq(UiText.report_title(db, report), "Ayşe saldırısı: Ali, Söğüt köyü")
	check(UiText.conquest_note(report).contains("Ali"), UiText.conquest_note(report))
	check(not UiText.conquest_note(report).contains("köyün fethedildi"))


## İyileşen savunanlar (Hamam) köye döner ama ölüler sayımına girmez: sonraki turlarda iki kez sayılmazlar (QA raporu
## K-4, 2026-12-18; önceden 200 Triarius'un etkili sayısı turlar boyunca 227'ye çıkıyordu).
func test_healed_defenders_are_not_counted_twice() -> void:
	var db := real_db()
	var s := _world()
	var target: VillageState = s.players[1].villages[0]
	target.troops["mizrakci"] = 200
	target.building_levels["hamam"] = 10
	var move := _send(s, target, {"kilic": 120})
	Simulation.advance(db, s, move.end_time + 0.5)
	check_eq(s.battles.size(), 1, "savaş sürüyor")
	var b: Battle = s.battles[0]
	var alive: int = target.troops.get("mizrakci", 0)
	var dead: int = b.defender_dead.get("mizrakci", 0)
	check(alive < 200, "ilk turda kayıp var")
	check(alive + dead <= 200, "canlı + ölü başlangıcı geçmez: %d + %d" % [alive, dead])
	var healed := int(b.last_report.get("healed", {}).get("mizrakci", 0))
	check(healed > 0, "Hamam bu turda iyileştirdi")
	check_eq(alive + dead, 200, "iyileşenler canlı, kalan kayıplar ölü")


## Süre ve turlar küçük taraftan (Görkem, 2026-12-18; QA raporu Y-5): kalabalık köye gönderilen tek asker köyü saatlerce
## savaşa kilitlemez; denk ordularda toplamla aynı.
func test_battle_length_follows_smaller_side() -> void:
	var db := real_db()
	check_eq(Battles.battle_units(1, 10000), 2, "tek asker: 2")
	check_eq(Battles.battle_units(400, 300), 600, "küçük taraf 300")
	check_eq(Battles.battle_units(300, 300), 600, "denk: toplam")
	check_eq(Battles.battle_units(500, 0), 0, "savunansız köy: en kısa")
	var s := _world()
	var target: VillageState = s.players[1].villages[0]
	target.troops["mizrakci"] = 10000
	var move := _send(s, target, {"mizrakci": 1})
	Simulation.advance(db, s, move.end_time + 0.5)
	var lasted := 0.0
	if s.battles.size() == 1:
		var b: Battle = s.battles[0]
		check_eq(b.rounds, 3, "küçük savaş: 3 tur")
		lasted = b.interval * (b.rounds - 1)
	check(lasted <= float(Battles.plan(db, s, 2, true)["duration"]) + 0.01,
			"en çok ~10 dakika × kuşatma: %.0f sn" % lasted)
	finish_battles(s)
	check(s.battles.is_empty(), "savaş bitti")
	check_eq(s.players[0].reports[0]["lost"].get("mizrakci", 0), 1, "tek asker düştü")
