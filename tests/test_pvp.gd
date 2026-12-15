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


## Varış ve (iki insan oyuncu arasında turlu) savaşın sonu.
func _arrive(s: GameStateData, move: Expedition) -> Array[Dictionary]:
	var events := Simulation.advance(real_db(), s, move.end_time + 0.5)
	events.append_array(finish_battles(s))
	return events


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
	check_eq(defense_report["attacker_village_name"], s.players[0].villages[0].name, "saldıranın köyü")
	check_eq(report["own_village_name"], s.players[0].villages[0].name, "saldıranın raporunda kendi köyü")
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


# --- Fetih (adım 4d) ---

## Savunanın başkent dışı ikinci köyü (saldıranın başkentine yakın, boş bir karede).
func _second_village(s: GameStateData) -> VillageState:
	var db := real_db()
	var home := s.players[0].villages[0]
	var best := Vector2i(999, 999)
	for d in range(2, 8):
		for dx in [d, -d]:
			if Villages.is_free_tile(db, s, home.x + dx, home.y):
				best = Vector2i(home.x + dx, home.y)
				break
		if best.x != 999:
			break
	var v := VillageState.create(db, s.next_village_id(), best.x, best.y, false)
	v.name = "Sınır"
	s.players[1].villages.append(v)
	return v


func _conquest_ready(s: GameStateData) -> void:
	s.title_rank = 1   # 2 köy hakkı
	s.troops["kilic"] = 30
	s.troops["subasi"] = 5


func test_conqueror_rules_for_player_targets() -> void:
	var db := real_db()
	var s := _world()
	_conquest_ready(s)
	var capital := _target(s)
	var other := _second_village(s)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, capital.x, capital.y,
			_troops({"kilic": 5, "subasi": 1})), Pvp.FAIL_CAPITAL)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, capital.x, capital.y, _troops({"kilic": 5})),
			Expeditions.RESULT_OK, "başkente Reissiz yağma serbest")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, other.x, other.y,
			_troops({"kilic": 5, "subasi": 1})), Expeditions.RESULT_OK)
	s.title_rank = 0
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, other.x, other.y,
			_troops({"kilic": 5, "subasi": 1})), Expeditions.RESULT_OK, "fetih köy hakkı istemez")


func test_loyalty_drops_and_regenerates() -> void:
	var db := real_db()
	var s := _world()
	_conquest_ready(s)
	var other := _second_village(s)
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, other.x, other.y, _troops({"kilic": 10, "subasi": 1}), s.last)
	var move: Expedition = s.moves[0]
	_arrive(s, move)
	var c: Dictionary = s.reports[0]["conquest"]
	check_eq(c["result"], "dropped")
	var drop: int = int(c["before"]) - int(c["after"])
	check(drop >= db.rivals.loyalty_drop_min and drop <= db.rivals.loyalty_drop_max, "düşüş %d" % drop)
	check_eq(s.players[1].reports[0]["conquest"]["after"], c["after"], "savunana da yazıldı")
	check(s.players[1].villages.has(other), "köy hâlâ onun")
	var later := move.end_time + 3600.0 * 5
	check_eq(Pvp.loyalty_at(db, s, other, later), minf(db.rivals.loyalty_max,
			float(c["after"]) + 5 * db.rivals.loyalty_regen_per_hour * s.speed), "saatte toparlanır")


func test_conquest_moves_village_and_cleans_up() -> void:
	var db := real_db()
	var s := _world()
	_conquest_ready(s)
	var defender := s.players[1]
	var other := _second_village(s)
	other.loyalty = 10.0
	other.loyalty_time = s.last
	other.building_levels["konak"] = 4
	other.building_levels["sur"] = 2
	var batch := TrainingBatch.new()
	batch.unit_id = "mizrakci"
	batch.count = 5
	batch.remaining = 5
	batch.each_sec = 1.0e6
	batch.start_time = s.last
	other.training_queue.append(batch)
	other.governor = true
	other.plan.append(PlanItem.for_building("depo"))
	defender.hero_village = other.id
	defender.active_village = other.id
	defender.raid_target = other.id
	# Savunanın bu köyden çıkmış bir seferi: başkente dönmeli.
	var away := Expedition.new()
	away.id = s.take_id()
	away.type = Expedition.TYPE_RETURN
	away.from_village = other.id
	away.troops = _troops({"mizrakci": 3})
	away.start_time = s.last
	away.end_time = s.last + 1.0e7
	defender.moves.append(away)
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, other.x, other.y, _troops({"kilic": 10, "subasi": 2}), s.last)
	var events := _arrive(s, s.moves[0])
	check_eq(s.reports[0]["conquest"]["result"], "conquered")
	check_eq(s.reports[0]["conquest"]["after"], 0, "raporda sadakat 0")
	check(s.players[0].villages.has(other), "köy saldıranın")
	check(not defender.villages.has(other), "savunandan çıktı")
	check(not other.capital)
	check_eq(other.building_levels["konak"], 3, "Konak 1 düştü")
	check_eq(other.building_levels["sur"], 1, "Sur 1 düştü")
	check_eq(other.training_queue.size(), 0)
	check_eq(other.plan.size(), 0)
	check(not other.governor)
	check_eq(other.loyalty, db.rivals.loyalty_max)
	var capital := defender.villages[0]
	check_eq(defender.hero_village, capital.id)
	check_eq(defender.active_village, capital.id)
	check_eq(defender.raid_target, capital.id)
	check_eq(away.from_village, capital.id, "seferi başkente bağlandı")
	var kinds := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_EXPEDITION) \
			.map(func(e: Dictionary) -> String: return str(e["result"]["kind"]))
	check(kinds.has("conquered") and kinds.has("village_lost"), str(kinds))
	var back: Expedition = s.moves.filter(func(m: Expedition) -> bool: return m.is_return())[0]
	check_eq(back.troops.get("subasi", 0), 0, "Reisler köyde kaldı")
	check_eq(back.troops.get("kilic", 0), 10)
	var warnings := PackedStringArray()
	var reloaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check_eq(reloaded.players[0].villages.size(), 2, "kayıtta da saldıranın")
	check_eq(warnings.size(), 0, ", ".join(warnings))


func test_conquest_without_slot_still_conquers() -> void:
	var db := real_db()
	var s := _world()
	_conquest_ready(s)
	var other := _second_village(s)
	other.loyalty = 5.0
	other.loyalty_time = s.last
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, other.x, other.y, _troops({"kilic": 10, "subasi": 1}), s.last)
	s.title_rank = 0   # haklar dolu: fetih yine olur, köy hak kullanmaz
	_arrive(s, s.moves[0])
	check_eq(s.reports[0]["conquest"]["result"], "conquered")
	check(s.players[0].villages.has(other))
	check(other.conquered)


func test_loyalty_saved() -> void:
	var db := real_db()
	var s := _world()
	var v := s.players[1].villages[0]
	v.loyalty = 42.0
	v.loyalty_time = 900.0
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check_eq(back.players[1].villages[0].loyalty, 42.0)
	check_eq(back.players[1].villages[0].loyalty_time, 900.0)
	check(SaveCodec.CURRENT_VERSION >= 23)


# --- Yaklaşan saldırı uyarısı ---

func test_incoming_attacks_for_defender_only_attacks() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	s.troops["kilic"] = 5
	s.troops["gozcu"] = 2
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, target.x, target.y, _troops({"gozcu": 1}), s.last)
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"kilic": 5}), s.last)
	check_eq(Pvp.incoming(s).size(), 0, "saldıranın kendisine uyarı yok")
	s.use_player(s.players[1])
	var list := Pvp.incoming(s)
	check_eq(list.size(), 1, "keşif gizli, yalnızca yağma")
	check_eq(list[0]["attacker"], Pvp.display_name(s.players[0]))
	check_eq(list[0]["village_name"], target.name)
	check_eq(float(list[0]["end_time"]), s.players[0].moves[1].end_time)
	check(not list[0].has("troops"), "birlikler gizli")


func test_incoming_travels_in_view() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	s.troops["kilic"] = 5
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"kilic": 5}), s.last)
	var view := ViewBuilder.build(s, s.players[1].id)
	check_eq((view["incoming"] as Array).size(), 1)
	check_eq((ViewBuilder.build(s, s.players[0].id)["incoming"] as Array).size(), 0)
	check(s.player == s.players[0], "bağlam geri kondu")
	var warnings := PackedStringArray()
	var client := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(view)), s.last, warnings)
	client.remote = true
	check_eq(Pvp.incoming(client).size(), 1, "istemci görüntüden okur")
	check(not SaveCodec.encode(s).has("incoming"), "dünya kaydına yazılmaz")


func test_armies_against_only_own_villages() -> void:
	var s := _world()
	var mine := Expedition.new()
	mine.target_id = s.players[0].villages[0].id
	var theirs := Expedition.new()
	theirs.target_id = s.players[1].villages[0].id
	s.rival_attacks.append(mine)
	s.rival_attacks.append(theirs)
	check_eq(Rivals.armies_against(s), [mine] as Array[Expedition])


## Gözcüler karşılaşır (Görkem'in isteği, 2026-12-11): savaş formülü, gözleme gücü (scout_power).
func test_scouts_duel_like_battle() -> void:
	var db := real_db()
	var power := db.units["gozcu"].scout_power
	var duel := Scouting.duel(db, {"gozcu": 1}, {"gozcu": 9})
	check(not duel["success"], "1 gözcü 9 gözcülü köyü göremez")
	check_eq(duel["attacker_losses"], {"gozcu": 1} as Dictionary[String, int], "saldıranların hepsi düşer")
	check_approx(duel["defender_ratio"], 0.0, 0.0001, "savunan gözcüler ölmez")
	duel = Scouting.duel(db, {"gozcu": 9}, {"gozcu": 4})
	check(duel["success"])
	check_eq(duel["attacker_losses"], {"gozcu": roundi(9 * pow(4.0 / 9.0, 1.5))} as Dictionary[String, int], "(D/A)^1,5")
	check_approx(duel["defender_ratio"], 0.0, 0.0001, "başarılı keşifte de savunan gözcüler ölmez")
	check_approx(Scouting.power(db, {"gozcu": 3, "mizrakci": 50}), 3 * power, 0.001, "yalnızca keşif birimleri")
	check(Scouting.duel(db, {"gozcu": 1}, {"mizrakci": 50})["success"], "gözcüsüz hedef her zaman görülür")


func test_scout_fails_against_stronger_watch() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	target.troops["gozcu"] = 9
	target.troops["kilic"] = 7
	s.troops["gozcu"] = 1
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, target.x, target.y, _troops({"gozcu": 1}), s.last)
	_arrive(s, s.moves[0])
	var report: Dictionary = s.reports[0]
	check_eq(report["kind"], Expeditions.REPORT_SCOUT)
	check(not report["win"], "keşif başarısız")
	check((report["stash"] as Dictionary).is_empty(), "bilgi gelmez")
	check(s.moves.is_empty(), "gözcü düştü, dönen yok")
	check_eq(target.troops["gozcu"], 9, "savunan gözcüler ölmez")
	var watch: Dictionary = s.players[1].reports[0]
	check(watch.get("scout", false) and watch["win"], "savunana rapor: keşif püskürtüldü")
	# Güçlü keşif: başarılı, saldıranlardan (D/A)^1,5 oranında düşer, savunan gözcüler yine ölmez.
	s.troops["gozcu"] = 20
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, target.x, target.y, _troops({"gozcu": 20}), s.last)
	_arrive(s, s.moves[0])
	check(s.reports[0]["win"])
	check_eq(s.reports[0]["lost"], {"gozcu": roundi(20 * pow(9.0 / 20.0, 1.5))} as Dictionary[String, int], "(D/A)^1,5")
	check_eq(target.troops["gozcu"], 9, "savunan gözcüler ölmez")
	check_eq(s.reports[0]["defenders"].get("kilic", 0), 7)


## Hükümdar oyuncu köyüne saldıran orduya katılır (Görkem'in kararları, 2026-12-13): ordu yok olursa düşer, savunanın
## hesabına saldıranın hükümdar etkisi geçmez.
func test_ruler_falls_attacking_a_player_village() -> void:
	var db := real_db()
	var s := _world()
	var target := _target(s)
	target.troops["mizrakci"] = 200
	s.rulers = ["yavuz", "kanuni"] as Array[String]
	s.troops["mizrakci"] = 5
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"mizrakci": 5}), s.last,
			false, ["yavuz"] as Array[String]), Expeditions.RESULT_OK)
	_arrive(s, s.moves[0])
	var report: Dictionary = s.reports[0]
	check(not report["win"])
	check_eq(report["rulers"]["fallen"], ["yavuz"])
	check_eq(s.rulers, ["kanuni"] as Array[String])
	check(s.army_rulers.is_empty() and s.army_player == null, "bağlam temizlendi")
