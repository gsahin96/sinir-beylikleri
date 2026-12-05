extends TestCase
## Çok oyunculu adım 4c: oyuncu köyüne keşif ve yağma, iki tarafa rapor, başlangıç koruması.


## İki oyunculu çok oyunculu dünya (hız ×1, baskın/macera/beylik/tur kapalı, kahramanlar ölü, koruma yok).
## Bağlam oyuncusu 1 (saldıran).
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


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	result.assign(d)
	return result


func _target(s: GameStateData) -> VillageState:
	return s.players[1].villages[0]


func _arrive(s: GameStateData, move: Expedition) -> Array[Dictionary]:
	return Simulation.advance(real_db(), s, move.end_time + 0.5)


func test_protection_on_join_only_in_multiplayer() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	check_eq(s.player.protected_until, 1000.0 + Pvp.protection_seconds(db, s))
	check_eq(Pvp.protection_seconds(db, s), db.world.mp_protection_days * 86400.0 / s.speed)
	check_eq(new_state().player.protected_until, 0.0, "tek oyunculuda koruma yok")


func test_cannot_plunder_protected_player_but_can_scout() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	s.players[1].protected_until = s.last + 3600.0
	s.troops["mizrakci"] = 10
	s.troops["gozcu"] = 2
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"mizrakci": 5})),
			Pvp.FAIL_PROTECTED)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SCOUT, target.x, target.y, _troops({"gozcu": 1})),
			Expeditions.RESULT_OK)
	s.players[1].protected_until = s.last - 1.0
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"mizrakci": 5})),
			Expeditions.RESULT_OK, "koruma bitince")
	var own := s.village
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, own.x, own.y, _troops({"mizrakci": 5})),
			Expeditions.FAIL_INVALID_TARGET, "kendi köyüne yağma yok")


func test_attacking_ends_own_protection_scouting_does_not() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	s.player.protected_until = s.last + 3600.0
	s.troops["mizrakci"] = 10
	s.troops["gozcu"] = 2
	check_eq(Expeditions.send(db, s, Expedition.TYPE_SCOUT, target.x, target.y, _troops({"gozcu": 1}), s.last),
			Expeditions.RESULT_OK)
	check(Pvp.is_protected(s.player, s.last), "keşif korumayı bozmaz")
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"mizrakci": 5}), s.last),
			Expeditions.RESULT_OK)
	check(not Pvp.is_protected(s.player, s.last), "yağma gönderince koruma biter")


func test_scout_reports_village_without_telling_defender() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	target.troops["kilic"] = 7
	target.building_levels["siginak"] = 1
	target.building_levels["sur"] = 2
	s.troops["gozcu"] = 3
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, target.x, target.y, _troops({"gozcu": 2}), s.last)
	var move: Expedition = s.moves[0]
	_arrive(s, move)
	var report: Dictionary = s.reports[0]
	check_eq(report["kind"], Expeditions.REPORT_SCOUT)
	check_eq(report["site_kind"], Pvp.SITE_KIND_PLAYER)
	check_eq(report["defenders"], {"kilic": 7})
	check_eq(report["buildings"]["sur"], 2)
	var hidden := int(report["hidden"])
	check(hidden > 0, "Sığınak gizler")
	for res_id in db.resource_ids:
		check_eq(int(report["stash"][res_id]), maxi(0, floori(target.resources[res_id] - hidden)), res_id)
	check(s.flags.get("scouted", false))
	check_eq(s.players[1].reports.size(), 0, "savunana keşif raporu gitmez")
	check_eq(s.moves.size(), 1, "gözcüler dönüyor")
	check(s.moves[0].is_return())


func test_plunder_win_reports_both_sides_and_moves_loot() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	s.troops["kilic"] = 20
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"kilic": 20}), s.last)
	var move: Expedition = s.moves[0]
	var events := _arrive(s, move)
	var defended := events.filter(func(e: Dictionary) -> bool:
		return e["type"] == Simulation.EVENT_EXPEDITION and e["result"]["kind"] == "defended")
	check_eq(defended.size(), 1, "savunma olayı")
	check_eq(int(defended[0]["player"]), s.players[1].id, "olay savunanın")
	var report: Dictionary = s.reports[0]
	check(report["win"], "saldıran kazandı")
	var loot_total := Combat.total(report["loot"])
	check_eq(loot_total, mini(Combat.carry_capacity(db, _troops({"kilic": 20})), loot_total), "taşıma sınırı")
	check(loot_total > 0)
	var defense_report: Dictionary = s.players[1].reports[0]
	check_eq(defense_report["kind"], Expeditions.REPORT_DEFENSE)
	check(not defense_report["win"])
	check_eq(defense_report["site_name"], Pvp.display_name(s.players[0]))
	check_eq(defense_report["loot"], report["loot"], "çalınan = ganimet")
	var back: Expedition = s.moves[0]
	check(back.is_return())
	check_eq(back.loot, report["loot"])
	check_eq(back.troops, _troops({"kilic": 20}), "savunmasız köy: kayıp yok")


func test_plunder_loss_gives_defender_points() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	target.troops["mizrakci"] = 60
	s.troops["kilic"] = 5
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"kilic": 5}), s.last)
	_arrive(s, s.moves[0])
	check(not s.reports[0]["win"])
	check_eq(s.moves.size(), 0, "tamamı düştü, dönen yok")
	check(s.players[1].defense_points > 0.0, "savunan savunma puanı aldı")
	check_eq(s.players[1].reports[0]["defender_losses"].get("mizrakci", 0) <= 60, true)


func test_remote_copy_does_not_resolve_player_battles() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	s.remote = true
	s.troops["kilic"] = 5
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"kilic": 5}), s.last)
	var events := _arrive(s, s.moves[0])
	check_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_EXPEDITION).size(), 0)
	check_eq(s.moves.size(), 0, "sonucu sunucu getirir")
	check_eq(s.reports.size(), 0)


func test_rivals_skip_protected_players() -> void:
	var s := _world()
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	var near := _target(s)
	site.x = near.x
	site.y = near.y + 1
	check_eq(Rivals.target_village(s, site, s.last), near)
	s.players[1].protected_until = s.last + 100.0
	check_eq(Rivals.target_village(s, site, s.last), s.players[0].villages[0], "korumalı oyuncu atlanır")
	s.players[0].protected_until = s.last + 100.0
	check(Rivals.target_village(s, site, s.last) == null, "herkes korumada")


func test_protection_saved_and_public_in_view() -> void:
	var db := real_db()
	var s := _world()
	s.players[1].protected_until = 5000.0
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check_eq(back.players[1].protected_until, 5000.0)
	var view := ViewBuilder.build(s, s.players[0].id)
	check_eq(float(view["players"][1]["protected_until"]), 5000.0, "korumanın bitişi herkese açık")
	check(SaveCodec.CURRENT_VERSION >= 22)
