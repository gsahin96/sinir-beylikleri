extends TestCase
## Takımlar (Elçilik ve ittifakların yerine, Görkem'in isteği 2026-12-12): kurulumda seçilen takım modu, takımların
## açılması, katılma, takım arkadaşlarının yan yana doğması, saldırı yasağı, kayıt ve görüntü.


## Üç oyunculu, herkes tek çok oyunculu dünya (hız ×1, baskın/macera/beylik/tur kapalı, kahramanlar ölü, koruma
## yok). Takım kuralları make_team ile sınanır. Bağlam oyuncusu 1.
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
	s.use_player(s.players[0])
	for k: String in s.sites.keys():
		if s.sites[k].is_rival():
			s.sites.erase(k)
	s.regions.clear()
	s.round_over = true
	return s


## `mode` takım modlu dünya; her takım dolana kadar oyuncu eklenir (ilk oyuncu `first_team`. takımda).
func _team_world(mode: String, size: int = 25, map_seed: int = 42, first_team: int = 0) -> GameStateData:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, map_seed, GameStateData.MODE_MULTIPLAYER, 1, size, "", mode,
			first_team)
	for index in s.alliances.size():
		while Alliances.has_room(db, s, s.alliances[index]):
			var tile := World.spawn_tile(db, s, index)
			check(tile != World.NO_TILE, "takım %d için yer var" % index)
			var p := GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
			check_eq(Alliances.join(db, s, p.id, index), Alliances.RESULT_OK)
	return s


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	result.assign(d)
	return result


func test_free_for_all_has_no_teams() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	check_eq(s.team_mode, TeamsDef.FFA)
	check(s.alliances.is_empty())
	check_eq(Alliances.join(db, s, 1, 0), Alliances.FAIL_NO_TEAMS)
	var single := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_SINGLE, 0, 0, "", "2v2")
	check_eq(single.team_mode, TeamsDef.FFA, "tek oyunculuda takım yok")
	check(single.alliances.is_empty())


func test_team_world_opens_teams_and_seats_first_player() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER, 1, 25, "", "2v2", 1)
	check_eq(s.team_mode, "2v2")
	check_eq(s.alliances.size(), 2)
	check_eq(s.alliances[0].name, db.teams.team_names[0])
	check_eq(s.alliances[1].tag, db.teams.team_tags[1])
	check(s.alliances[0].members.is_empty())
	check_eq(s.alliances[1].members, [1] as Array[int], "kurucu seçtiği takımda")
	var home := s.players[0].villages[0]
	var slots := World.team_slots(db, s.map_seed, World.size_rules(db, s), 2, 2)
	check(Vector2i(home.x, home.y) in (slots[1] as Array), "kurucu kendi takımının yerinde")


func test_join_rules() -> void:
	var db := real_db()
	var s := _team_world("2v2")
	check_eq(s.players.size(), 4)
	check_eq(Alliances.check_join_index(db, s, 0), Alliances.FAIL_FULL)
	check_eq(Alliances.check_join_index(db, s, 2), Alliances.FAIL_UNKNOWN_TEAM)
	check_eq(Alliances.first_open_index(db, s), -1)
	check_eq(World.spawn_tile(db, s, 0), World.NO_TILE, "takımın yerleri doldu")
	check_eq(World.spawn_tile(db, s, 5), World.NO_TILE, "olmayan takım")
	var one := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER, 1, 25, "", "3v3")
	check_eq(Alliances.join(db, one, 1, 1), Alliances.FAIL_IN_TEAM, "bir oyuncu tek takımda")
	check_eq(Alliances.first_open_index(db, one), 0)
	var choices := Alliances.choices(db, one)
	check_eq(choices.size(), 2)
	check_eq(int(choices[0]["size"]), 3)
	check_eq((choices[0]["members"] as Array).size(), 1)
	check(Alliances.are_allied(s, s.alliances[0].members[0], s.alliances[0].members[1]))
	check(not Alliances.are_allied(s, s.alliances[0].members[0], s.alliances[1].members[0]))


## Takım arkadaşları yan yana, rakip takım uzakta başlar (her harita boyutunda ve modda, birkaç tohumla).
func test_teammates_spawn_near_each_other() -> void:
	for mode in ["2v2", "3v3"]:
		for size in [25, 51]:
			for map_seed in [1, 42, 777]:
				var s := _team_world(mode, size, map_seed)
				var worst_mate := 0.0
				var closest_enemy := INF
				for a in s.players:
					for b in s.players:
						if a == b:
							continue
						var d := World.distance_between(a.villages[0].x, a.villages[0].y, b.villages[0].x, b.villages[0].y)
						if Alliances.are_allied(s, a.id, b.id):
							worst_mate = maxf(worst_mate, d)
						else:
							closest_enemy = minf(closest_enemy, d)
				var label := "%s %d×%d tohum %d" % [mode, size, size, map_seed]
				check(worst_mate <= 11.0, "%s: takım arkadaşları yakın (%.1f)" % [label, worst_mate])
				check(closest_enemy > worst_mate, "%s: rakip takım daha uzakta (%.1f > %.1f)" % [label,
						closest_enemy, worst_mate])


## Obalar, vahalar ve rakipler takımların doğma yerlerinden uzak kurulur (site_centers takım yerlerini kullanır).
func test_sites_avoid_team_spawns() -> void:
	var db := real_db()
	var s := _team_world("3v3")
	for slot in World.player_slots(db, s):
		check(s.site_at(slot.x, slot.y) == null, "doğma yerinde yer yok")
		check(not Rivers.is_river(s, slot.x, slot.y), "doğma yerinde nehir yok")
	var centers := World.site_centers(db, s.map_seed, s.mode, World.size_rules(db, s), s.team_mode)
	check_eq(centers.size(), 6)


func test_allies_cannot_attack_or_scout_each_other() -> void:
	var db := real_db()
	var s := _world()
	make_team(s, [1, 2])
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



func test_attack_arriving_after_alliance_bounces() -> void:
	var db := real_db()
	var s := _world()
	var target := s.players[1].villages[0]
	s.troops["mizrakci"] = 10
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"mizrakci": 10}), s.last)
	var move := s.moves[0]
	# Takım sefer listesine dokunmadan kurulur (ör. kayıttan): varışta savaşmadan döner.
	make_team(s, [1, 2])
	var events := Simulation.advance(db, s, move.end_time + 0.5)
	var bounced := false
	for event in events:
		if event.get("result", {}).get("kind", "") == "bounced":
			bounced = true
	check(bounced or (s.moves.size() == 1 and s.moves[0].is_return()), "sefer döndü")
	check(s.reports.is_empty())
	check_eq(target.troops.get("mizrakci", 0), 0)




func test_save_round_trip_keeps_teams() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER, 1, 25, "", "3v3", 1)
	var warnings := PackedStringArray()
	var restored := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(restored.team_mode, "3v3")
	check_eq(restored.alliances.size(), 2, "boş takım da kalır")
	check(restored.alliances[0].members.is_empty())
	check_eq(restored.alliances[1].members, [1] as Array[int])
	check(restored.next_id > restored.alliances[1].id, "kimlik sayacı takımların üstünde")
	# İstemci görüntüsü de takımları ve modu taşır.
	var view := ViewBuilder.build(s, 1)
	var client := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(view)), s.last, PackedStringArray())
	check_eq(client.team_mode, "3v3")
	check_eq(client.alliances.size(), 2)


func test_decode_fixes_bad_teams() -> void:
	var db := real_db()
	var s := _world()
	var d := SaveCodec.encode(s)
	d["alliances"] = [
		{"id": 900, "name": "Kayılar", "tag": "KAY", "members": [1, 2, 99]},
		{"id": 901, "name": "Çift", "tag": "ÇFT", "members": [2]},
		{"id": 900, "name": "Aynı kimlik", "tag": "AYN", "members": [3]},
		{"id": 902, "name": "", "tag": "BOŞ", "members": [3]},
	]
	var warnings := PackedStringArray()
	var restored := SaveCodec.decode(db, d, s.last, warnings)
	check_eq(restored.alliances.size(), 1, "yinelenen üye ile kalan, aynı kimlikli ve adsız takımlar atıldı")
	check_eq(restored.alliances[0].members, [1, 2] as Array[int], "bilinmeyen oyuncu atıldı")
	check(not warnings.is_empty())
	# Takımlı modda fazla üye kırpılır, eksik takım açılır.
	var team := _team_world("2v2")
	var td := SaveCodec.encode(team)
	(td["alliances"] as Array).resize(1)
	td["alliances"][0]["members"] = [1, 2, 3]
	var fixed := SaveCodec.decode(db, td, team.last, PackedStringArray())
	check_eq(fixed.alliances.size(), 2, "eksik takım açıldı")
	check_eq(fixed.alliances[0].members.size(), 2, "takım sınırı")
	# Tek oyunculu dünyada takım olmaz.
	var single := SaveCodec.encode(new_state())
	single["alliances"] = [{"id": 5, "name": "A", "tag": "A", "members": [1]}]
	check(SaveCodec.decode(db, single, 0.0, PackedStringArray()).alliances.is_empty())


## v41 kaydı: Elçilik binası okumada atılır, eski ittifak (kurucu, davetler) takım gibi kalır, mod herkes tek.
func test_v41_save_keeps_alliances_as_teams() -> void:
	var db := real_db()
	var s := _world()
	var d := SaveCodec.encode(s)
	d["version"] = 41
	d.erase("team_mode")
	d["alliances"] = [{"id": 900, "name": "Kayılar", "tag": "KAY", "founder": 1, "members": [1, 2], "invites": [3],
			"created": 1.0}]
	d["players"][0]["villages"][0]["building_levels"]["elcilik"] = 4
	d["players"][0]["alliance_cooldown_until"] = 50.0
	var warnings := PackedStringArray()
	var restored := SaveCodec.decode(db, d, s.last, warnings)
	check_eq(restored.team_mode, TeamsDef.FFA)
	check_eq(restored.alliances.size(), 1)
	check(Alliances.are_allied(restored, 1, 2))
	check(not restored.players[0].villages[0].building_levels.has("elcilik"))
	check(SaveCodec.CURRENT_VERSION >= 42)
