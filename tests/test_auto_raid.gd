extends TestCase
## Valinin otomatik yağması (Saldırı odağı; AutoRaid).


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


func _camp(s: GameStateData, x: int, y: int, level: int = 1) -> MapSite:
	var camp := MapSite.new()
	camp.kind = MapSite.KIND_CAMP
	camp.level = level
	camp.x = x
	camp.y = y
	camp.base_troops = {"eskiya": 10}
	camp.troops = {"eskiya": 10}
	camp.stash = {"wood": 500.0, "clay": 500.0, "iron": 500.0, "crop": 500.0}
	camp.last = s.last
	s.sites[camp.key()] = camp
	return camp


## Saldırı odağında, Kışla 3, 20 Kılıç + 10 Mızrakçı; haritada yalnız verilen yerler.
func _state(mode: String = "attack") -> GameStateData:
	var db := real_db()
	var s := new_state(1000.0)
	Governor.appoint(db, s)
	s.village.auto_develop = true
	s.village.auto_focus = mode
	s.building_levels["konak"] = 3
	s.building_levels["kisla"] = 3
	s.troops["kilic"] = 20
	s.troops["mizrakci"] = 10
	s.sites = {}
	return s


func test_available_keeps_defenders_and_share() -> void:
	var db := real_db()
	var s := _state()
	s.troops["gozcu"] = 4
	check_eq(AutoRaid.available(db, s), _troops({"kilic": 15}), "Mızrakçı ve Gözcü kalır, Kılıç'ın %25'i kalır")


func test_army_beats_worst_case_twice() -> void:
	var db := real_db()
	var s := _state()
	var camp := _camp(s, 2, 0)
	var defense := AutoRaid.worst_defense(db, camp)
	check(defense.x > 0.0)
	var army := AutoRaid.army_for(db, s, AutoRaid.available(db, s), defense)
	check(not army.is_empty())
	var attack := army["kilic"] * db.units["kilic"].attack * Research.battle_factor(db, s, "kilic", true)
	check(attack >= 2.0 * defense.x, "en kötü savunmanın 2 katı")
	check(army["kilic"] <= 15)
	# Çok güçlü hedef: gönderilmez.
	check(AutoRaid.army_for(db, s, AutoRaid.available(db, s), Vector2(5000, 5000)).is_empty())


func test_raid_in_simulation() -> void:
	var db := real_db()
	var s := _state()
	_camp(s, 2, 0)
	var events := Simulation.advance(db, s, s.last + 1.0)
	var raids := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_AUTO_RAID)
	check_eq(raids.size(), 1)
	var move: Expedition = raids[0]["move"]
	check(move.auto)
	check_eq(move.type, Expedition.TYPE_ATTACK)
	check_eq(int(move.troops.get("mizrakci", 0)), 0, "Mızrakçı köyde")
	Simulation.advance(db, s, move.end_time + 0.01)
	check_eq(s.reports[0]["kind"], Expeditions.REPORT_ATTACK)
	check(s.reports[0]["win"], "vali kazanabileceği yere gider")
	var back := s.moves.filter(func(m: Expedition) -> bool: return m.is_return())
	check(not back.is_empty() and back[0].auto, "dönüş de vali seferi")


func test_limits_and_targets() -> void:
	var db := real_db()
	var s := _state()
	_camp(s, 9, 0)   # 6 kareden uzak
	var rival := _camp(s, 2, 1)
	rival.kind = MapSite.KIND_RIVAL
	check(AutoRaid.best_target(db, s).is_empty(), "uzak oba ve beylik hedef değil")
	s.troops["kilic"] = 80
	_camp(s, 2, 0)
	_camp(s, 0, 2)
	_camp(s, -2, 0)
	Simulation.advance(db, s, s.last + 1.0)
	check_eq(AutoRaid.active_raids(s).size(), 2, "aynı anda en fazla 2 vali yağması")
	var targets := {}
	for m in AutoRaid.active_raids(s):
		targets[Vector2i(m.x, m.y)] = true
	check_eq(targets.size(), 2, "aynı yere iki kez gitmez")


func test_other_focus_does_not_raid() -> void:
	var db := real_db()
	var s := _state("defense")
	_camp(s, 2, 0)
	check(AutoRaid.next_action_time(db, s) == INF)
	s.village.auto_focus = "attack"
	s.village.auto_develop = false
	check(AutoRaid.next_action_time(db, s) == INF, "otomatik geliştirme kapalı")


func test_auto_flag_saved() -> void:
	var db := real_db()
	var s := _state()
	_camp(s, 2, 0)
	Simulation.advance(db, s, s.last + 1.0)
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, PackedStringArray())
	check(loaded.moves[0].auto)


## Görkem'in QA denemesi (2026-12-22): yağma ile başka köydeki eğitim teslimi tam aynı anda düşünce yağma önbelleği
## yanlış köy için siliniyor, yağma aynı ana sonsuza dek yeniden kuruluyordu (sunucu donuyordu). Advance bitmeli.
func test_raid_and_delivery_at_same_moment_do_not_loop() -> void:
	var db := real_db()
	var s := _state()
	_camp(s, 2, 1)
	var other := Villages.add_village(db, s, 3, -3)
	other.building_levels["kisla"] = 1
	var batch := TrainingBatch.new()
	batch.unit_id = "mizrakci"
	batch.count = 2
	batch.remaining = 2
	batch.each_sec = 100.0
	batch.start_time = s.last - 100.0   # ilk teslim tam s.last'ta, yağma da s.last'ta
	batch.unit_cost = db.units["mizrakci"].cost.duplicate()
	other.training_queue.append(batch)
	var events := Simulation.advance(db, s, s.last + 50.0)
	check_approx(s.last, 1050.0, 0.001, "advance bitti")
	check_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_AUTO_RAID).size(), 1,
			"tek yağma")
	check_eq(other.troops.get("mizrakci", 0), 1, "teslim de yapıldı")
