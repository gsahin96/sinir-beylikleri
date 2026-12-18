extends TestCase
## Çarpışma (Görkem'in onayı, 2026-12-18; core/Engagement): saldıran tarafın kurulması ve savaş sonrası tek yerde;
## kamp saldırısını kazananın Hamam'ı da iyileştirir.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	result.assign(d)
	return result


func test_attacker_side_adds_hero_and_walled_bonus_only_when_they_apply() -> void:
	var db := real_db()
	var s := with_hero(new_state())
	var troops := _troops({"kilic": 10})
	var plain := Engagement.attacker_side(db, s, troops, false, false)
	check_approx(float(plain["multiplier"]), 1.0)
	check_approx(float(plain["hero_attack"]), 0.0)
	check_eq(int(plain["hero_carry"]), 0)
	s.hero_points["attack_bonus"] = 4
	var with_hero_side := Engagement.attacker_side(db, s, troops, true, false)
	check_approx(float(with_hero_side["multiplier"]), 1.0 + Hero.attack_bonus(db, s))
	check_approx(float(with_hero_side["hero_attack"]), Hero.attack(db, s))
	check_eq(int(with_hero_side["hero_carry"]), Hero.carry(db, s))
	check_approx(float((with_hero_side["power"] as Dictionary)["total"]),
			10.0 * db.units["kilic"].attack * (1.0 + Hero.attack_bonus(db, s)) + Hero.attack(db, s), 0.01,
			"güç dökümü savaşın gücüyle aynı")


func test_settle_heals_only_winners_and_fills_report() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["hamam"] = 10   # %30
	var lost := _troops({"kilic": 10})
	var base := {"sent": _troops({"kilic": 20}), "lost": lost, "survivors": _troops({"kilic": 10}),
			"defenders": _troops({"eskiya": 5}), "defender_losses": _troops({"eskiya": 5}),
			"attack": 900, "defense": 100, "points": {"attack": 12.0}}
	var won_report := {}
	var o := base.duplicate()
	o["won"] = true
	var won := Engagement.settle(db, s, won_report, o)
	check_eq(won["healed"], _troops({"kilic": 3}), "kazanınca %30 iyileşir")
	check_eq(won_report["healed"], _troops({"kilic": 3}))
	check(won_report["win"])
	check_eq(won_report["attack"], 900)
	check(not won_report.has("loot"), "ganimet verilmediyse rapora yazılmaz")
	check(not won_report.has("carry_factor"), "taşıma çarpanı 1 ise yazılmaz")
	var lost_report := {}
	o = base.duplicate()
	o["won"] = false
	check(Engagement.settle(db, s, lost_report, o)["healed"].is_empty(), "kaybedince iyileşme yok")
	check(not lost_report["win"])


func test_returning_keeps_conquerors_in_conquered_village() -> void:
	var db := real_db()
	var conqueror: String = Rivals.conqueror_units(db)[0]
	var survivors := _troops({"kilic": 5, conqueror: 1})
	var healed := _troops({"kilic": 2})
	check_eq(Engagement.returning(db, survivors, healed, false), _troops({"kilic": 7, conqueror: 1}))
	check_eq(Engagement.returning(db, survivors, healed, true), _troops({"kilic": 7}), "Reis köyde kalır")


## Görkem'in onayıyla düzeltilen tutarsızlık (2026-12-18): kamp saldırısını kazananın Hamam'ı iyileştirmiyordu.
func test_camp_attack_winner_heals_with_hamam() -> void:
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
	var target := s.players[2].villages[0]
	var camp := JointAttacks.suggest_camp(db, s, target.x, target.y)
	check_eq(JointAttacks.open(db, s, target.x, target.y, camp.x, camp.y, s.last), JointAttacks.RESULT_OK)
	var joint := JointAttacks.opened_by(s, s.player.id)
	s.troops["mizrakci"] = 12
	Expeditions.send(db, s, Expedition.TYPE_JOIN, joint.x, joint.y, _troops({"mizrakci": 12}), s.last)
	Simulation.advance(db, s, s.moves.back().end_time + 1.0)
	s.use_player(s.players[2])
	s.building_levels["hamam"] = 10
	s.troops["kilic"] = 40
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, joint.x, joint.y, _troops({"kilic": 40}), s.last),
			Expeditions.RESULT_OK)
	var attack: Expedition = s.moves.back()
	s.use_player(s.players[0])
	Simulation.advance(db, s, attack.end_time + 0.5)
	var report: Dictionary = s.players[2].reports[0]
	check(report["win"], "kamp düştü")
	var lost: Dictionary[String, int] = _troops(report["lost"])
	check(Combat.total(lost) > 0, "saldıran kayıp verdi")
	check_eq(_troops(report["healed"]), Combat.healed(lost, 0.3), "Hamam 10: düşenlerin %30'u iyileşir")
	var camp_copy: Dictionary = s.players[0].reports[0]
	check_eq(camp_copy["kind"], Expeditions.REPORT_DEFENSE)
	check(not camp_copy.has("healed"), "saldıranın iyileşenleri kamptakilerin raporuna geçmez")
	var back: Expedition = s.players[2].moves.back()
	check_eq(back.troops, Combat.plus(Combat.minus(_troops({"kilic": 40}), lost), Combat.healed(lost, 0.3)),
			"iyileşenler eve döner")
