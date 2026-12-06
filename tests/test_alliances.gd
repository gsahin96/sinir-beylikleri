extends TestCase
## Elçilik ve ittifaklar, adım 2: kurma, davet, katılma, ayrılma, çıkarma, saldırı yasağı, kayıt ve görüntü.


## Üç oyunculu çok oyunculu dünya (hız ×1, baskın/macera/beylik/tur kapalı, kahramanlar ölü, koruma yok).
## Oyuncu 1'in başkentinde Elçilik 3, diğerlerinde Elçilik 1. Bağlam oyuncusu 1.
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
		p.villages[0].building_levels["elcilik"] = 3 if p.id == 1 else 1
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


## Oyuncu 1 "Kayılar [KAY]" kurar, oyuncu 2'yi davet eder ve 2 kabul eder.
func _allied(s: GameStateData) -> Alliance:
	var db := real_db()
	check_eq(Alliances.found(db, s, 1, "Kayılar", "KAY", s.last), Alliances.RESULT_OK)
	var alliance := Alliances.of(s, 1)
	check_eq(Alliances.invite(db, s, 1, 2), Alliances.RESULT_OK)
	check_eq(Alliances.accept(db, s, 2, alliance.id, s.last), Alliances.RESULT_OK)
	return alliance


func test_found_requires_multiplayer_embassy_and_unique_name() -> void:
	var db := real_db()
	var single := new_state()
	single.building_levels["elcilik"] = 10
	check_eq(Alliances.found(db, single, 1, "A", "A", 0.0), Alliances.FAIL_SINGLE_PLAYER)
	var s := _world()
	check_eq(Alliances.found(db, s, 2, "Oğuzlar", "OĞZ", s.last), Alliances.FAIL_EMBASSY, "Elçilik 1 kuramaz")
	check_eq(Alliances.found(db, s, 1, "  ", "KAY", s.last), Alliances.FAIL_BAD_NAME)
	check_eq(Alliances.found(db, s, 1, "Kayılar", "KAYIX", s.last), Alliances.FAIL_BAD_NAME, "kısaltma en fazla 4")
	check_eq(Alliances.found(db, s, 1, " Kayılar ", " KAY ", s.last), Alliances.RESULT_OK)
	var alliance := Alliances.of(s, 1)
	check_eq(alliance.name, "Kayılar")
	check_eq(alliance.tag, "KAY")
	check_eq(alliance.founder, 1)
	check_eq(Alliances.found(db, s, 1, "Başka", "BŞK", s.last), Alliances.FAIL_IN_ALLIANCE)
	s.players[2].villages[0].building_levels["elcilik"] = 3
	check_eq(Alliances.found(db, s, 3, "kayılar", "XYZ", s.last), Alliances.FAIL_NAME_TAKEN, "büyük/küçük harf")
	check_eq(Alliances.found(db, s, 3, "Çepniler", "kay", s.last), Alliances.FAIL_NAME_TAKEN)


func test_invite_accept_and_member_limit() -> void:
	var db := real_db()
	var s := _world()
	check_eq(Alliances.invite(db, s, 1, 2), Alliances.FAIL_NOT_IN_ALLIANCE)
	var alliance := _allied(s)
	check(Alliances.are_allied(s, 1, 2) and Alliances.are_allied(s, 2, 1))
	check(not Alliances.are_allied(s, 1, 1), "kendisiyle müttefik değil")
	check(not Alliances.are_allied(s, 1, 3))
	check_eq(Alliances.invite(db, s, 2, 3), Alliances.FAIL_NOT_FOUNDER, "yalnızca kurucu davet eder")
	check_eq(Alliances.invite(db, s, 1, 2), Alliances.FAIL_SELF, "zaten üye")
	check_eq(Alliances.accept(db, s, 3, alliance.id, s.last), Alliances.FAIL_NOT_INVITED)
	check_eq(Alliances.invite(db, s, 1, 3), Alliances.RESULT_OK)
	check_eq(Alliances.invite(db, s, 1, 3), Alliances.FAIL_ALREADY_INVITED)
	check_eq(Alliances.invitations_for(s, 3).size(), 1)
	s.players[2].villages[0].building_levels["elcilik"] = 0
	check_eq(Alliances.accept(db, s, 3, alliance.id, s.last), Alliances.FAIL_EMBASSY, "Elçilik 1 gerekir")
	s.players[2].villages[0].building_levels["elcilik"] = 1
	check_eq(Alliances.accept(db, s, 3, alliance.id, s.last), Alliances.RESULT_OK)
	check_eq(alliance.members, [1, 2, 3] as Array[int], "katılma sırasıyla")
	check(alliance.invites.is_empty())
	check_eq(alliance.members.size(), db.alliances.max_members)
	# Dördüncü oyuncu: yer yok.
	var tile := World.spawn_tile(db, s)
	var fourth := GameStateData.add_player(db, s, tile.x, tile.y, s.last)
	fourth.villages[0].building_levels["elcilik"] = 1
	check_eq(Alliances.invite(db, s, 1, fourth.id), Alliances.RESULT_OK)
	check_eq(Alliances.accept(db, s, fourth.id, alliance.id, s.last), Alliances.FAIL_FULL)
	check_eq(Alliances.decline(s, fourth.id, alliance.id), Alliances.RESULT_OK)
	check(alliance.invites.is_empty())


func test_leave_kick_cooldown_and_founder_succession() -> void:
	var db := real_db()
	var s := _world()
	var alliance := _allied(s)
	check_eq(Alliances.invite(db, s, 1, 3), Alliances.RESULT_OK)
	check_eq(Alliances.accept(db, s, 3, alliance.id, s.last), Alliances.RESULT_OK)
	check_eq(Alliances.kick(db, s, 2, 3, s.last), Alliances.FAIL_NOT_FOUNDER)
	check_eq(Alliances.kick(db, s, 1, 1, s.last), Alliances.FAIL_SELF)
	check_eq(Alliances.kick(db, s, 1, 3, s.last), Alliances.RESULT_OK)
	check(Alliances.of(s, 3) == null)
	var cooldown := Alliances.cooldown_seconds(db, s)
	check_eq(cooldown, db.alliances.leave_cooldown_days * 86400.0 / s.speed)
	check_eq(s.players[2].alliance_cooldown_until, s.last + cooldown)
	check_eq(Alliances.invite(db, s, 1, 3), Alliances.RESULT_OK)
	check_eq(Alliances.accept(db, s, 3, alliance.id, s.last + cooldown - 1.0), Alliances.FAIL_COOLDOWN)
	check_eq(Alliances.accept(db, s, 3, alliance.id, s.last + cooldown + 1.0), Alliances.RESULT_OK, "bekleme bitti")
	# Kurucu ayrılınca kuruculuk en eski üyeye (2) geçer; herkes ayrılınca ittifak dağılır.
	check_eq(Alliances.leave(db, s, 1, s.last), Alliances.RESULT_OK)
	check_eq(alliance.founder, 2)
	check_eq(alliance.members, [2, 3] as Array[int])
	check_eq(Alliances.leave(db, s, 2, s.last), Alliances.RESULT_OK)
	check_eq(alliance.founder, 3)
	check_eq(Alliances.leave(db, s, 3, s.last), Alliances.RESULT_OK)
	check(s.alliances.is_empty(), "son üye ayrılınca dağılır")
	check_eq(Alliances.leave(db, s, 3, s.last), Alliances.FAIL_NOT_IN_ALLIANCE)


func test_founding_clears_pending_invites() -> void:
	var db := real_db()
	var s := _world()
	check_eq(Alliances.found(db, s, 1, "Kayılar", "KAY", s.last), Alliances.RESULT_OK)
	check_eq(Alliances.invite(db, s, 1, 3), Alliances.RESULT_OK)
	s.players[2].villages[0].building_levels["elcilik"] = 3
	check_eq(Alliances.found(db, s, 3, "Çepniler", "ÇEP", s.last), Alliances.RESULT_OK)
	check(Alliances.of(s, 1).invites.is_empty(), "kendi ittifakını kuranın davetleri silinir")


func test_allies_cannot_attack_or_scout_each_other() -> void:
	var db := real_db()
	var s := _world()
	_allied(s)
	var ally := s.players[1].villages[0]
	var stranger := s.players[2].villages[0]
	s.troops["mizrakci"] = 10
	s.troops["gozcu"] = 2
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, ally.x, ally.y, _troops({"mizrakci": 5})),
			Pvp.FAIL_ALLIED)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SCOUT, ally.x, ally.y, _troops({"gozcu": 1})),
			Pvp.FAIL_ALLIED, "keşif de yasak")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, stranger.x, stranger.y, _troops({"mizrakci": 5})),
			Expeditions.RESULT_OK, "müttefik olmayana serbest")


func test_joining_turns_back_attacks_between_new_allies() -> void:
	var db := real_db()
	var s := _world()
	var p2 := s.players[1]
	var target := p2.villages[0]
	s.troops["mizrakci"] = 10
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"mizrakci": 10}), s.last),
			Expeditions.RESULT_OK)
	var move := s.moves[0]
	var halfway := (move.start_time + move.end_time) / 2.0
	Simulation.advance(db, s, halfway)
	check_eq(Alliances.found(db, s, 1, "Kayılar", "KAY", halfway), Alliances.RESULT_OK)
	check_eq(Alliances.invite(db, s, 1, 2), Alliances.RESULT_OK)
	check_eq(Alliances.accept(db, s, 2, Alliances.of(s, 1).id, halfway), Alliances.RESULT_OK)
	check_eq(s.moves.size(), 1)
	var back := s.moves[0]
	check(back.is_return(), "saldırı geri döner")
	check_approx(back.end_time, halfway + (halfway - move.start_time))
	Simulation.advance(db, s, back.end_time + 1.0)
	check_eq(s.troops.get("mizrakci", 0), 10, "birlikler kayıpsız döner")
	check(s.reports.is_empty(), "savaş yok")


func test_attack_arriving_after_alliance_bounces() -> void:
	var db := real_db()
	var s := _world()
	var target := s.players[1].villages[0]
	s.troops["mizrakci"] = 10
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"mizrakci": 10}), s.last)
	var move := s.moves[0]
	# İttifak sefer listesine dokunmadan kurulur (ör. kayıttan): varışta savaşmadan döner.
	var alliance := Alliance.new()
	alliance.id = s.take_id()
	alliance.name = "Kayılar"
	alliance.tag = "KAY"
	alliance.founder = 1
	alliance.members = [1, 2]
	s.alliances.append(alliance)
	var events := Simulation.advance(db, s, move.end_time + 0.5)
	var bounced := false
	for event in events:
		if event.get("result", {}).get("kind", "") == "bounced":
			bounced = true
	check(bounced or (s.moves.size() == 1 and s.moves[0].is_return()), "sefer döndü")
	check(s.reports.is_empty())
	check_eq(target.troops.get("mizrakci", 0), 0)


func test_commands_and_save_round_trip() -> void:
	var db := real_db()
	var s := _world()
	var founded := Commands.execute(db, s, 1, "found_alliance", {"name": "Kayılar", "tag": "KAY"}, s.last)
	check(founded["ok"], str(founded))
	check_eq(int(founded["alliance_id"]), Alliances.of(s, 1).id)
	check(Commands.execute(db, s, 1, "invite_to_alliance", {"player_id": 2.0}, s.last)["ok"], "JSON ondalığı")
	check(Commands.execute(db, s, 1, "invite_to_alliance", {"player_id": 3}, s.last)["ok"])
	check(Commands.execute(db, s, 1, "cancel_alliance_invite", {"player_id": 3}, s.last)["ok"])
	check_eq(Commands.execute(db, s, 2, "found_alliance", {"name": "X", "tag": "X"}, s.last)["code"],
			Alliances.FAIL_EMBASSY)
	check(Commands.execute(db, s, 2, "accept_alliance", {"alliance_id": Alliances.of(s, 1).id}, s.last)["ok"])
	check(Commands.execute(db, s, 1, "invite_to_alliance", {"player_id": 3}, s.last)["ok"])
	check(Commands.execute(db, s, 3, "decline_alliance", {"alliance_id": Alliances.of(s, 1).id}, s.last)["ok"])
	check(Commands.execute(db, s, 1, "invite_to_alliance", {"player_id": 3}, s.last)["ok"])
	s.players[1].alliance_cooldown_until = 5000.0
	var text := JSON.stringify(SaveCodec.encode(s))
	var warnings := PackedStringArray()
	var restored := SaveCodec.decode(db, JSON.parse_string(text), s.last, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(restored.alliances.size(), 1)
	var a := restored.alliances[0]
	check_eq(a.name, "Kayılar")
	check_eq(a.members, [1, 2] as Array[int])
	check_eq(a.invites, [3] as Array[int])
	check_eq(a.founder, 1)
	check_eq(restored.player_by_id(2).alliance_cooldown_until, 5000.0)
	check(restored.next_id > a.id, "kimlik sayacı ittifakın üstünde")
	check(Commands.execute(db, s, 1, "kick_from_alliance", {"player_id": 2}, s.last)["ok"])
	check(Commands.execute(db, s, 1, "leave_alliance", {}, s.last)["ok"])
	check(s.alliances.is_empty())


func test_decode_fixes_bad_alliances() -> void:
	var db := real_db()
	var s := _world()
	var d := SaveCodec.encode(s)
	d["alliances"] = [
		{"id": 900, "name": "Kayılar", "tag": "KAY", "founder": 7, "members": [1, 2, 99], "invites": [2, 3, 3]},
		{"id": 901, "name": "Çift", "tag": "ÇFT", "founder": 2, "members": [2], "invites": []},
		{"id": 900, "name": "Aynı kimlik", "tag": "AYN", "founder": 3, "members": [3], "invites": []},
		{"id": 902, "name": "", "tag": "BOŞ", "founder": 3, "members": [3], "invites": []},
	]
	var warnings := PackedStringArray()
	var restored := SaveCodec.decode(db, d, s.last, warnings)
	check_eq(restored.alliances.size(), 1, "yinelenen üye ile kalan, aynı kimlikli ve adsız ittifaklar atıldı")
	var a := restored.alliances[0]
	check_eq(a.members, [1, 2] as Array[int], "bilinmeyen oyuncu atıldı")
	check_eq(a.founder, 1, "üye olmayan kurucu yerine en eski üye")
	check_eq(a.invites, [3] as Array[int], "üye ve yinelenen davetler atıldı")
	check(not warnings.is_empty())
	# Tek oyunculu dünyada ittifak olmaz.
	var single := SaveCodec.encode(new_state())
	single["alliances"] = [{"id": 5, "name": "A", "tag": "A", "founder": 1, "members": [1], "invites": []}]
	check(SaveCodec.decode(db, single, 0.0, PackedStringArray()).alliances.is_empty())


func test_v23_save_migrates_without_alliances() -> void:
	var db := real_db()
	var s := _world()
	var d := SaveCodec.encode(s)
	d["version"] = 23
	d.erase("alliances")
	for pd: Dictionary in d["players"]:
		pd.erase("alliance_cooldown_until")
	var warnings := PackedStringArray()
	var restored := SaveCodec.decode(db, d, s.last, warnings)
	check(restored.alliances.is_empty())
	check_eq(restored.players[1].alliance_cooldown_until, 0.0)
	check(SaveCodec.CURRENT_VERSION >= 24)


func test_view_hides_other_alliances_invites() -> void:
	var db := real_db()
	var s := _world()
	_allied(s)
	check_eq(Alliances.invite(db, s, 1, 3), Alliances.RESULT_OK)
	s.players[2].villages[0].building_levels["elcilik"] = 3
	check_eq(Alliances.found(db, s, 3, "Çepniler", "ÇEP", s.last), Alliances.RESULT_OK)
	var cep := Alliances.of(s, 3)
	# 3 kendi ittifakını kurunca Kayılar'ın daveti silindi; Çepniler 1'i davet etsin.
	check_eq(Alliances.invite(db, s, 3, 1), Alliances.RESULT_OK)
	check_eq(Alliances.invite(db, s, 3, 2), Alliances.RESULT_OK)
	var view := ViewBuilder.build(s, 1)
	var by_id := {}
	for ad: Dictionary in view["alliances"]:
		by_id[int(ad["id"])] = ad
	check_eq(by_id[cep.id]["invites"], [1], "başka ittifakın davetlerinden yalnızca kendisininki")
	var view3 := ViewBuilder.build(s, 3)
	for ad: Dictionary in view3["alliances"]:
		if int(ad["id"]) == cep.id:
			check_eq(ad["invites"].size(), 2, "üye tüm davetleri görür")
	var restored := SaveCodec.decode(db, view, s.last, PackedStringArray())
	check(Alliances.are_allied(restored, 1, 2), "istemci görüntüsünde ittifak")
