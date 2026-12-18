extends TestCase
## Takımlar: destek birlikleri (gönderme, varış, savunma, tüketim, geri çağırma/yollama,
## ittifaktan ayrılma, fetih, kayıt, görüntü, açlık).


## Üç oyunculu çok oyunculu dünya; 1 ile 2 müttefik (Kayılar), 3 yabancı. Bağlam oyuncusu 1.
func _world() -> GameStateData:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	s.speed = 1
	for i in 2:
		var tile := World.spawn_tile(db, s)
		GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	for p in s.players:
		s.use_player(p)
		p.raid_enabled = false
		p.adventure_next = 0.0
		p.protected_until = 0.0
		Hero.die(s)
		for v in p.villages:
			for animal: String in v.herd:
				v.herd[animal] = 0.0   # sürü yok: açlık önce hayvanları öldürür (Livestock)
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


func _host(s: GameStateData) -> VillageState:
	return s.players[1].villages[0]


## Oyuncu 1 başkentinden müttefikin köyüne `troops` destek gönderir ve varana kadar ilerletir.
func _support(s: GameStateData, troops: Dictionary) -> void:
	var db := real_db()
	var host := _host(s)
	for unit_id: String in troops:
		s.troops[unit_id] = s.troops.get(unit_id, 0) + int(troops[unit_id])
	check_eq(Expeditions.send(db, s, Expedition.TYPE_SUPPORT, host.x, host.y, _troops(troops), s.last),
			Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves.back().end_time + 0.5)


func test_send_checks() -> void:
	var db := real_db()
	var s := _world()
	var host := _host(s)
	var stranger := s.players[2].villages[0]
	s.troops["kilic"] = 10
	s.troops["gocer"] = 1
	s.troops["subasi"] = 1
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SUPPORT, host.x, host.y, _troops({"kilic": 5})),
			Expeditions.RESULT_OK)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SUPPORT, stranger.x, stranger.y, _troops({"kilic": 5})),
			Support.FAIL_NOT_ALLY)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SUPPORT, host.x, host.y, _troops({"gocer": 1})),
			Support.FAIL_UNIT, "Göçmen destek olamaz")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SUPPORT, host.x, host.y, _troops({"subasi": 1})),
			Support.FAIL_UNIT, "Reis destek olamaz")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SUPPORT, host.x, host.y, _troops({"kilic": 5}), true),
			Support.FAIL_UNIT, "kahraman destek olamaz")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SUPPORT, host.x, host.y, _troops({"kilic": 11})),
			Expeditions.FAIL_NOT_ENOUGH)
	var own := s.village
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SUPPORT, own.x, own.y, _troops({"kilic": 5})),
			Expeditions.FAIL_INVALID_TARGET, "kendi köyüne destek yok (takviye var)")


func test_arrival_merges_and_upkeep_is_paid_by_sender() -> void:
	var db := real_db()
	var s := _world()
	var host := _host(s)
	var base_upkeep := Economy.army_upkeep(db, s)
	_support(s, {"kilic": 10})
	_support(s, {"kilic": 5, "mizrakci": 3})
	check_eq(host.support.size(), 1, "aynı köyden gelenler birleşir")
	var group := host.support[0]
	check_eq(group.owner, 1)
	check_eq(group.from_village, s.village.id)
	check_eq(group.troops, _troops({"kilic": 15, "mizrakci": 3}))
	check_eq(s.troops.get("kilic", 0), 0, "köyden düştü")
	check_approx(Economy.army_upkeep(db, s) - base_upkeep, 15.0 * db.units["kilic"].upkeep + 3.0 * db.units["mizrakci"].upkeep,
			0.001, "tahılı gönderen öder")
	var previous := s.use_player(s.players[1])
	s.use_village(host)
	check_approx(Economy.army_upkeep(db, s), 0.0, 0.001, "ev sahibi ödemez")
	s.use_player(previous)


func test_support_defends_and_shares_report() -> void:
	var db := real_db()
	var s := _world()
	var host := _host(s)
	_support(s, {"kilic": 40})
	var host_player := s.players[1]
	host.troops["mizrakci"] = 10
	s.players[0].unit_levels["kilic"] = 10   # destek sahibinin donanımı kendi birliklerine
	var previous := s.use_player(host_player)
	var previous_village := s.use_village(host)
	var factors := Support.defender_factors(db, s, host.troops, host.support)
	check_approx(factors["kilic"], Research.stat_factor(db, s, "kilic") + 10 * Research.rules(db)["per_level"], 0.0001,
			"destek sahibinin donanımı")
	var outcome := Raids.defend(db, s, s.last, _troops({"eskiya": 30}), null)
	var report: Dictionary = outcome["report"]
	check(report["win"], "destekle savunma tuttu")
	check(report.has("support"))
	var entry: Dictionary = report["support"][0]
	check_eq(int(entry["owner"]), 1)
	check_eq(entry["troops"], _troops({"kilic": 40}))
	var fight: Dictionary = outcome["fight"]
	var expected_losses := Support.part_losses(_troops({"kilic": 40}), fight)
	check_eq(entry["losses"], expected_losses)
	check_eq(host.support[0].troops["kilic"], 40 - expected_losses["kilic"], "destek kayıpları uygulandı")
	# Puan birlik sayısı payına göre: 10 mızrakçı / 40 kılıç.
	var gained := Victory.battle_points(db, fight["attacker_losses"])
	check_approx(host_player.defense_points, gained * 10.0 / 50.0, 0.001)
	check_approx(s.players[0].defense_points, gained * 40.0 / 50.0, 0.001)
	Support.share_report(db, s, report)
	s.use_village(previous_village)
	s.use_player(previous)
	check_eq(s.players[0].reports.size(), 1, "destek sahibine kopya")
	var copy: Dictionary = s.players[0].reports[0]
	check(copy.get("support_copy", false))
	check_eq(copy["host_name"], Pvp.display_name(host_player))
	check(int(copy["id"]) != int(report["id"]), "ayrı kimlik")


func test_wiped_support_is_removed() -> void:
	var db := real_db()
	var s := _world()
	var host := _host(s)
	_support(s, {"mizrakci": 2})
	var previous := s.use_player(s.players[1])
	s.use_village(host)
	var outcome := Raids.defend(db, s, s.last, _troops({"eskiya": 200}), null)
	s.use_player(previous)
	check(not outcome["report"]["win"])
	check(host.support.is_empty(), "hepsi düşen destek listeden çıkar")


func test_recall_and_send_back() -> void:
	var db := real_db()
	var s := _world()
	var host := _host(s)
	_support(s, {"kilic": 10})
	check_eq(Support.recall(db, s, host.id, s.last), Support.RESULT_OK)
	check(host.support.is_empty())
	var back: Expedition = s.moves.back()
	check(back.is_return())
	check_approx(back.end_time - back.start_time, March.army_seconds(db, s, _troops({"kilic": 10}), host.x, host.y))
	Simulation.advance(db, s, back.end_time + 0.5)
	check_eq(s.troops["kilic"], 10, "eve döndü")
	check_eq(Support.recall(db, s, host.id, s.last), Support.FAIL_NO_GROUP)
	# Ev sahibi geri yollar (bağlam ev sahibi); dönüş seferi sahibinin listesinde.
	_support(s, {"kilic": 10})
	var result := Commands.execute(db, s, 2, "send_back_support", {"from_village": s.village.id}, s.last)
	check(result["ok"], str(result))
	check(host.support.is_empty())
	check(s.players[0].moves.back().is_return(), "dönüş sahibinin seferi")
	var recall := Commands.execute(db, s, 1, "recall_support", {"host_village": host.id}, s.last)
	check_eq(recall["code"], Support.FAIL_NO_GROUP)


func test_support_arriving_after_alliance_ends_bounces() -> void:
	var db := real_db()
	var s := _world()
	var host := _host(s)
	s.troops["kilic"] = 10
	Expeditions.send(db, s, Expedition.TYPE_SUPPORT, host.x, host.y, _troops({"kilic": 10}), s.last)
	var arrival := s.moves[0].end_time
	s.alliances.clear()   # eski kayıttaki ittifak dağıldıysa
	Simulation.advance(db, s, arrival + 0.5)
	check(host.support.is_empty())
	check(s.moves.size() == 1 and s.moves[0].is_return(), "geri döner")


func test_conquered_host_sends_support_home() -> void:
	var db := real_db()
	var s := _world()
	var host_player := s.players[1]
	var tile := World.spawn_tile(db, s)
	var second := VillageState.create(db, s.next_village_id(), tile.x + 1, tile.y, false)
	host_player.villages.append(second)
	var previous := s.use_player(s.players[0])
	s.troops["kilic"] = 5
	check_eq(Expeditions.send(db, s, Expedition.TYPE_SUPPORT, second.x, second.y, _troops({"kilic": 5}), s.last),
			Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves.back().end_time + 0.5)
	check_eq(second.support.size(), 1)
	s.use_player(s.players[2])
	Pvp.conquer(db, s, second, host_player, s.last)
	s.use_player(previous)
	check(second.support.is_empty(), "fethedilen köydeki destek evine döner")
	check(s.players[0].moves.back().is_return())


func test_save_round_trip_and_view() -> void:
	var db := real_db()
	var s := _world()
	var host := _host(s)
	_support(s, {"kilic": 7})
	var warnings := PackedStringArray()
	var restored := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check(warnings.is_empty(), str(warnings))
	var restored_host := restored.players[1].villages[0]
	check_eq(restored_host.support.size(), 1)
	check_eq(restored_host.support[0].troops, _troops({"kilic": 7}))
	check_eq(restored_host.support[0].from_village, s.village.id)
	# Oyuncu 3 de 2'ye destek göndermiş gibi (müttefik değil): okumada çıkış köyüne geri konur.
	var d := SaveCodec.encode(s)
	var stranger_village: int = d["players"][2]["villages"][0]["id"]
	d["players"][1]["villages"][0]["support"].append({"owner": 3, "from": stranger_village, "troops": {"mizrakci": 4}})
	warnings.clear()
	var fixed := SaveCodec.decode(db, d, s.last, warnings)
	check_eq(fixed.players[1].villages[0].support.size(), 1, "müttefik olmayanın desteği kaldırıldı")
	check_eq(fixed.players[2].villages[0].troops.get("mizrakci", 0), 4, "evine döndü")
	check(not warnings.is_empty())
	# Görüntü: başka oyuncunun köyünde yalnızca bakan oyuncunun destekleri.
	var view := ViewBuilder.build(s, 1)
	var other: Dictionary = view["players"][1]
	check_eq(int(other["id"]), 2)
	check_eq(other["villages"][0]["support"].size(), 1, "kendi desteği görünür")
	var view3 := ViewBuilder.build(s, 3)
	for pd: Dictionary in view3["players"]:
		if int(pd["id"]) == 2:
			check(pd["villages"][0]["support"].is_empty(), "başkasının desteği gizli")
	var client := SaveCodec.decode(db, view, s.last, PackedStringArray())
	check_eq(Support.abroad(client, 1).size(), 1, "istemci kendi desteğini bilir")
	check_approx(Economy.army_upkeep(db, client), Economy.army_upkeep(db, s), 0.001, "tüketim istemcide de aynı")


func test_v24_save_migrates() -> void:
	var db := real_db()
	var s := _world()
	var d := SaveCodec.encode(s)
	d["version"] = 24
	for pd: Dictionary in d["players"]:
		for vd: Dictionary in pd["villages"]:
			vd.erase("support")
	var restored := SaveCodec.decode(db, d, s.last, PackedStringArray())
	check(restored.players[1].villages[0].support.is_empty())
	check(SaveCodec.CURRENT_VERSION >= 25)


func test_starving_village_loses_support_when_home_is_empty() -> void:
	var db := real_db()
	var s := _world()
	var host := _host(s)
	_support(s, {"mizrakci": 3})
	for animal: String in s.village.herd:
		s.village.herd[animal] = 0.0   # yolda köy otlağında kuzu doğdu; açlık önce hayvanları öldürür
	s.resources["crop"] = 0.0
	s.starvation = db.balance.starvation_deficit_per_desertion * 2.0 - 1.0
	var deserted := Economy.accumulate(db, s, 1.0)
	check(deserted.size() >= 1, "destekten terk")
	check_eq(host.support[0].troops["mizrakci"] if not host.support.is_empty() else 0, 3 - deserted.size())


## Fethedilen köyün atölye işleri iadesiz silinir (2026-12-18; önceden fetheden iptal edip kaybedenin altınını alıyordu).
func test_conquest_clears_workshop_jobs() -> void:
	var db := real_db()
	var s := _world()
	var loser := s.players[1]
	var tile := World.spawn_tile(db, s)
	var second := VillageState.create(db, s.next_village_id(), tile.x + 1, tile.y, false)
	loser.villages.append(second)
	for kind in ["craft_job", "cook_job", "scribe_job"]:
		var job := WorkshopJob.new()
		job.cost = {Gold.ID: 5}
		job.end_time = s.last + 3600.0
		second.set(kind, job)
	s.use_player(s.players[2])
	var gold := s.gold
	Pvp.conquer(db, s, second, loser, s.last)
	check(second.craft_job == null and second.cook_job == null and second.scribe_job == null, "işler silindi")
	s.use_village(second)
	check(not Workshop.cancel(db, s, WorkshopJob.KIND_CRAFT), "iptal edilecek iş yok")
	check_approx(s.gold, gold, 0.001, "fetheden altın almaz")
