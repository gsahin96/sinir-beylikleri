extends TestCase
## İnşaat maliyeti, süresi, gereksinimleri ve kuyruk kuralları (prototiple aynı sonuçlar).


func _cost(wood: int, clay: int, iron: int, crop: int) -> Dictionary[String, int]:
	return {"wood": wood, "clay": clay, "iron": iron, "crop": crop}


func test_field_cost_by_level() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Construction.field_cost(db, s, 0), _cost(40, 100, 50, 60), "Ormanlık 0→1")
	s.field_levels[0] = 1
	# 40×1.62=64.8→65, 100×1.62=162→160, 50×1.62=81→80, 60×1.62=97.2→95
	check_eq(Construction.field_cost(db, s, 0), _cost(65, 160, 80, 95), "Ormanlık 1→2")


func test_field_time() -> void:
	var db := real_db()
	var s := new_state()
	s.speed = 25
	# 180 × 1.55^0 × 0.92^1 / 25
	check_approx(Construction.field_time(db, s, 0), 6.624)
	s.field_levels[0] = 2
	s.building_levels["konak"] = 3
	check_approx(Construction.field_time(db, s, 0), 180.0 * pow(1.55, 2) * pow(0.92, 3) / 25.0)


func test_building_cost_and_time() -> void:
	var db := real_db()
	var s := new_state()
	s.speed = 25
	check_eq(Construction.building_cost(db, s, "konak"), _cost(105, 60, 90, 30), "Konak 1→2")
	check_eq(Construction.building_cost(db, s, "depo"), _cost(130, 160, 90, 40), "Depo 0→1")
	# 260 × 1.45^1 × 0.92^1 / 25
	check_approx(Construction.building_time(db, s, "konak"), 13.8736)


func test_requirements() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Construction.unmet_requirements(db, s, "kisla"), {"konak": 3} as Dictionary[String, int])
	check_eq(Construction.check_building_upgrade(db, s, "kisla"), Construction.FAIL_REQUIREMENTS)
	check_eq(Construction.unmet_requirements(db, s, "pazar"), {"konak": 3, "depo": 1} as Dictionary[String, int])
	s.building_levels["konak"] = 3
	check_eq(Construction.unmet_requirements(db, s, "pazar"), {"depo": 1} as Dictionary[String, int])
	check_eq(Construction.check_building_upgrade(db, s, "kisla"), Construction.RESULT_OK)


func test_start_field_pays_and_queues() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Construction.start_field_upgrade(db, s, 0, 1000.0), Construction.RESULT_OK)
	check_eq(s.resources["wood"], 710.0)
	check_eq(s.resources["clay"], 650.0)
	var job := s.job_in(GameStateData.SLOT_FIELD)
	check(job != null, "arazi kuyruğunda iş olmalı")
	check_eq(job.field_index, 0)
	check_eq(job.to_level, 1)
	check_approx(job.end_time, 1000.0 + 180.0 * 0.92)
	check_eq(s.field_levels[0], 0, "seviye iş bitene kadar değişmez")


func test_queues_are_parallel_but_single() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Construction.start_field_upgrade(db, s, 0, 1000.0), Construction.RESULT_OK)
	check_eq(Construction.start_field_upgrade(db, s, 1, 1000.0), Construction.FAIL_QUEUE_BUSY, "ikinci arazi")
	check_eq(Construction.start_building_upgrade(db, s, "depo", 1000.0), Construction.RESULT_OK, "köy paralel")
	check_eq(Construction.start_building_upgrade(db, s, "ambar", 1000.0), Construction.FAIL_QUEUE_BUSY, "ikinci köy")


func test_cancel_refunds_everything() -> void:
	var db := real_db()
	var s := new_state()
	Construction.start_building_upgrade(db, s, "depo", 1000.0)
	check_eq(s.resources["clay"], 590.0)
	check(Construction.cancel(db, s, GameStateData.SLOT_VILLAGE), "iptal başarılı olmalı")
	check_eq(s.resources["clay"], 750.0)
	check(s.queue.is_empty())
	check(not Construction.cancel(db, s, GameStateData.SLOT_VILLAGE), "boş yuva iptal edilemez")


func test_not_enough_resources() -> void:
	var db := real_db()
	var s := new_state()
	s.resources["wood"] = 30.0
	check_eq(Construction.start_field_upgrade(db, s, 0, 1000.0), Construction.FAIL_RESOURCES)
	check(s.queue.is_empty())
	check_eq(s.resources["wood"], 30.0, "başarısız komut kaynak harcamaz")


func test_cost_above_capacity() -> void:
	var db := real_db()
	var s := new_state()
	s.field_levels[0] = 9  # kil maliyeti ~7685 > 800
	check_eq(Construction.check_field_upgrade(db, s, 0), Construction.FAIL_CAPACITY)


func test_max_level() -> void:
	var db := real_db()
	var s := new_state()
	s.field_levels[0] = 10
	check_eq(Construction.check_field_upgrade(db, s, 0), Construction.FAIL_MAX_LEVEL)
	s.building_levels["depo"] = 10
	check_eq(Construction.check_building_upgrade(db, s, "depo"), Construction.FAIL_MAX_LEVEL)


func test_invalid_targets() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Construction.check_field_upgrade(db, s, 18), Construction.FAIL_INVALID)
	check_eq(Construction.check_field_upgrade(db, s, -1), Construction.FAIL_INVALID)
	check_eq(Construction.check_building_upgrade(db, s, "kale"), Construction.FAIL_INVALID)


func test_field_requirements() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["konak"] = 5
	check_eq(Construction.unmet_field_requirements(db, s, "degirmen"), {"crop": 5} as Dictionary[String, int])
	check_eq(Construction.check_building_upgrade(db, s, "degirmen"), Construction.FAIL_REQUIREMENTS)
	s.field_levels[1] = 4  # tarla
	s.field_levels[0] = 7  # ormanlık: başka türün seviyesi sayılmaz
	check_eq(Construction.highest_field_level(db, s, "crop"), 4)
	check_eq(Construction.check_building_upgrade(db, s, "degirmen"), Construction.FAIL_REQUIREMENTS)
	s.field_levels[3] = 5  # başka bir tarla: en az biri yeter
	check(Construction.unmet_field_requirements(db, s, "degirmen").is_empty(), "bir tarla 5 yeterli")
	check_eq(Construction.check_building_upgrade(db, s, "degirmen"), Construction.RESULT_OK)
	s.building_levels["konak"] = 4
	check_eq(Construction.check_building_upgrade(db, s, "degirmen"), Construction.FAIL_REQUIREMENTS,
			"bina gereksinimi de aranır")
	check(Construction.unmet_field_requirements(db, s, "depo").is_empty(), "arazi gereksinimi olmayan bina")
