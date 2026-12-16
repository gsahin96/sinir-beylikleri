extends TestCase
## Simülasyonun ilerletilmesi: inşaat tamamlama, olay adımlı üretim, çevrimdışı ilerleme.


func test_advance_does_nothing_backwards() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	var events := Simulation.advance(db, s, 900.0)
	check(events.is_empty())
	check_eq(s.last, 1000.0)
	check_eq(s.resources["wood"], 750.0)


func test_construction_finishes_on_time() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	Construction.start_building_upgrade(db, s, "depo", 1000.0)
	var end_time := s.job_in(GameStateData.SLOT_VILLAGE).end_time
	check(Simulation.advance(db, s, end_time - 0.01).is_empty(), "bitmeden önce olay yok")
	check_eq(s.building_level("depo"), 0)
	var events := Simulation.advance(db, s, end_time + 0.01)
	check_eq(events.size(), 1)
	check_eq(events[0]["type"], Simulation.EVENT_CONSTRUCTION_FINISHED)
	check_eq(s.building_level("depo"), 1)
	check(s.queue.is_empty(), "kuyruk boşalmalı")
	check_eq(Economy.capacity(db, s, "wood"), 1200)


func test_production_changes_at_completion_moment() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	Construction.start_field_upgrade(db, s, 0, 1000.0)  # Ormanlık 0→1, 165.6 sn
	var build := 180.0 * 0.92
	Simulation.advance(db, s, 1000.0 + 3600.0)
	# İnşaat bitene kadar 4 × seviye 0, sonra seviye 1 + 3 × seviye 0.
	var table := db.fields.production_per_hour
	var before := 4.0 * float(table[0])
	var after := float(table[1]) + 3.0 * float(table[0])
	var expected := 710.0 + before * build / 3600.0 + after * (3600.0 - build) / 3600.0
	check_approx(s.resources["wood"], expected, 0.0001)
	check_eq(s.field_levels[0], 1)
	check_eq(s.last, 4600.0)


func test_offline_capacity_uses_new_storage_after_completion() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	s.speed = 100
	Construction.start_building_upgrade(db, s, "depo", 1000.0)
	# 10 saat çevrimdışı: depo çabuk biter, kereste 800 yerine yeni kapasite 1200'de durmalı.
	var events := Simulation.advance(db, s, 1000.0 + 36000.0)
	check_eq(events.size(), 1)
	check_eq(s.resources["wood"], 1200.0)


func test_two_jobs_complete_in_order() -> void:
	var db := real_db()
	var s := with_oxen(new_state(1000.0))
	Construction.start_building_upgrade(db, s, "depo", 1000.0)   # 220 × 0.92 = 202.4 sn
	Construction.start_field_upgrade(db, s, 1, 1000.0)           # 180 × 0.92 = 165.6 sn
	var events := Simulation.advance(db, s, 5000.0)
	check_eq(events.size(), 2)
	var first: ConstructionJob = events[0]["job"]
	var second: ConstructionJob = events[1]["job"]
	check(first.is_field(), "önce kısa olan arazi işi bitmeli")
	check_eq(second.building_id, "depo")
	check(float(events[0]["time"]) < float(events[1]["time"]), "olaylar zaman sırasında")


func test_many_small_steps_equal_one_big_step() -> void:
	var db := real_db()
	var a := new_state(1000.0)
	var b := new_state(1000.0)
	a.speed = 25
	b.speed = 25
	for x: GameStateData in [a, b]:   # köy otlağı dolu: doğum yok, koyunların tahılı sabit (adım boyundan bağımsız)
		x.village.herd["koyun"] = 20.0
		x.village.herd["sigir"] = 8.0
	Construction.start_field_upgrade(db, a, 0, 1000.0)
	Construction.start_field_upgrade(db, b, 0, 1000.0)
	var t := 1000.0
	while t < 1600.0:
		t += 0.25
		Simulation.advance(db, a, t)
	Simulation.advance(db, b, t)
	for res_id in db.resource_ids:
		check_approx(a.resources[res_id], b.resources[res_id], 0.001, "kaynak %s" % res_id)
	check_eq(a.field_levels, b.field_levels)
