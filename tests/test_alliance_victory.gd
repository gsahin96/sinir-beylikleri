extends TestCase
## Elçilik ve ittifaklar, adım 4: takım sıralaması, ittifakın birlikte kazanması, müttefiklere rapor kopyası.


## Üç oyunculu çok oyunculu dünya; 2 ile 3 müttefik (Kayılar), 1 yabancı. Bağlam oyuncusu 1.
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
		p.villages[0].building_levels["elcilik"] = 3
		Hero.die(s)
	s.use_player(s.players[0])
	for k: String in s.sites.keys():
		if s.sites[k].is_rival():
			s.sites.erase(k)
	s.regions.clear()
	s.round_over = true
	check_eq(Alliances.found(db, s, 2, "Kayılar", "KAY", s.last), Alliances.RESULT_OK)
	check_eq(Alliances.invite(db, s, 2, 3), Alliances.RESULT_OK)
	check_eq(Alliances.accept(db, s, 3, Alliances.of(s, 2).id, s.last), Alliances.RESULT_OK)
	return s


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	result.assign(d)
	return result


func _row(kind: String, player_id: int, row_name: String, vp: float, population: int = 10) -> Dictionary:
	return {"kind": kind, "player_id": player_id, "name": row_name, "color": "", "vp": vp, "vp_per_day": 1.0,
			"regions": 1, "population": population, "attack": 2.0, "defense": 3.0}


func test_team_standings_sum_alliance_members() -> void:
	var db := real_db()
	var s := _world()
	var rows: Array[Dictionary] = [
		_row(Victory.HOLDER_PLAYER, 1, "Yalnız", 40.0),
		_row(Victory.HOLDER_PLAYER, 2, "Onur", 30.0),
		_row(Victory.HOLDER_PLAYER, 3, "Ali", 25.0),
		_row(Victory.HOLDER_RIVAL, 0, "Aksu Beyliği", 50.0),
	]
	var teams := Victory.team_standings(db, s, "vp", rows)
	check_eq(teams.size(), 3, "ittifak tek satır")
	var team := teams[0]
	check_eq(team["kind"], Victory.HOLDER_ALLIANCE)
	check_eq(team["name"], "Kayılar [KAY]")
	check_approx(float(team["vp"]), 55.0)
	check_eq(int(team["population"]), 20)
	check_eq(int(team["regions"]), 2)
	check_approx(float(team["attack"]), 4.0)
	check_eq(team["members"], [2, 3])
	check_eq(teams[1]["name"], "Aksu Beyliği")
	check_eq(teams[2]["name"], "Yalnız")
	check_eq(rows[1]["vp"], 30.0, "bireysel satırlar değişmez")
	check(not Victory.is_own_team(s, team), "oyuncu 1 üye değil")
	check_eq(Victory.team_rank(s, teams, "vp"), 3)
	s.use_player(s.players[1])
	check(Victory.is_own_team(s, team))
	check_eq(Victory.team_rank(s, teams, "vp"), 1)


func test_alliance_wins_together() -> void:
	var db := real_db()
	var s := _world()
	s.round_over = false
	Victory.finish(db, s)
	check(not s.round_teams.is_empty(), "takım sonucu saklanır")
	var has_team := false
	for row in s.round_teams:
		has_team = has_team or row["kind"] == Victory.HOLDER_ALLIANCE
	check(has_team)
	# Kazanan ittifak: üyelerinin hepsi kazanmış olur.
	s.round_teams = [{"kind": Victory.HOLDER_ALLIANCE, "alliance_id": 1, "player_id": 0, "name": "Kayılar [KAY]",
			"members": [2, 3], "vp": 55.0}, _row(Victory.HOLDER_PLAYER, 1, "Yalnız", 40.0)] as Array[Dictionary]
	check(not Victory.player_won(s), "yabancı kaybetti")
	s.use_player(s.players[1])
	check(Victory.player_won(s), "üye kazandı")
	s.use_player(s.players[2])
	check(Victory.player_won(s), "öbür üye de kazandı")
	check_eq(Victory.winner_row(s)["name"], "Kayılar [KAY]")
	# Takım sonucu olmayan eski kayıtta bireysel sonuç geçerli.
	s.round_teams.clear()
	s.round_result = [_row(Victory.HOLDER_PLAYER, 3, "Ali", 9.0)] as Array[Dictionary]
	check(Victory.player_won(s))


func test_round_teams_saved() -> void:
	var db := real_db()
	var s := _world()
	s.round_over = false
	Victory.finish(db, s)
	var restored := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last,
			PackedStringArray())
	check_eq(restored.round_teams.size(), s.round_teams.size())
	var d := SaveCodec.encode(s)
	d["round"].erase("teams")
	check(SaveCodec.decode(db, d, s.last, PackedStringArray()).round_teams.is_empty(), "eski kayıtta yok")


func test_single_player_teams_equal_individual() -> void:
	var db := real_db()
	var s := new_state()
	var individual := Victory.standings(db, s)
	var teams := Victory.team_standings(db, s)
	check_eq(teams.size(), individual.size())
	for row in teams:
		check(row["kind"] != Victory.HOLDER_ALLIANCE)


func test_attack_on_ally_reports_to_members_once() -> void:
	var db := real_db()
	var s := _world()
	var target := s.players[1].villages[0]
	# Oyuncu 3'ün desteği oyuncu 2'nin köyünde: 3 yalnızca destek kopyasını alır (ikinci kopya yok).
	Support.add(target, 3, s.players[2].villages[0].id, _troops({"mizrakci": 2}))
	s.troops["kilic"] = 30
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"kilic": 30}), s.last),
			Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves[0].end_time + 0.5)
	var p3 := s.players[2]
	check_eq(p3.reports.size(), 1, "tek kopya")
	check(p3.reports[0].get("support_copy", false))
	# Destek yokken müttefik kopyası gelir.
	s.troops["kilic"] = 30
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, _troops({"kilic": 30}), s.last)
	Simulation.advance(db, s, s.moves.back().end_time + 0.5)
	var latest: Dictionary = p3.reports[0]
	check(latest.get("ally_copy", false), "müttefike kopya")
	check_eq(latest["host_name"], Pvp.display_name(s.players[1]))
	check_eq(latest["kind"], Expeditions.REPORT_DEFENSE)
	check(latest.get("points", {}).is_empty(), "müttefike puan yok")
	check(UiText.report_title(db, latest).contains("müttefikin"))
	check_eq(s.players[0].reports.filter(func(r: Dictionary) -> bool: return r.get("ally_copy", false)).size(), 0,
			"saldıran kopya almaz")
