extends TestCase
## Birlik verisi, eğitim kuralları, sıralı kuyruk, teslim, ordu tüketimi ve kayıt v2.


## Kışla seviye 1 olan yeni durum.
func _state_with_barracks(level: int = 1) -> GameStateData:
	var s := new_state()
	s.building_levels["kisla"] = level
	return s


func test_units_match_prototype() -> void:
	var db := real_db()
	check_eq(db.units_of("osmanli"), ["mizrakci", "gozcu", "kilic", "akinci", "gocer", "subasi", "yeniceri", "kocbasi", "mancinik"] as Array[String], "prototipin dört birliği + Göçmen + Reis (birden çok köy) + Yeniçeri (Saray) + kuşatma")
	check_eq(db.units_of("roma"), ["triarius", "explorator", "legionarius", "eques", "colonus", "legatus", "praetorianus", "aries", "onager"] as Array[String], "Roma birlikleri")
	var m := db.units["mizrakci"]
	check_eq([m.attack, m.defense_infantry, m.defense_cavalry, m.carry, m.upkeep], [10, 35, 50, 40, 1])
	check_eq(m.cost, {"wood": 95, "clay": 75, "iron": 40, "crop": 40} as Dictionary[String, int])
	check_eq(m.requires, {"kisla": 1} as Dictionary[String, int])
	check(db.units["akinci"].cavalry, "akıncı atlı")
	check(db.units["gozcu"].scout, "gözcü keşifçi")
	check_eq(db.units["akinci"].requires, {"ahir": 1} as Dictionary[String, int])
	check_eq(db.npc_unit_ids.size(), 5)
	check(not db.units["ayi"].trainable, "NPC eğitilemez")


func test_time_factor_and_unit_time() -> void:
	var db := real_db()
	var s := _state_with_barracks(1)
	check_approx(Training.time_factor(db, s, "mizrakci"), 1.0)
	s.building_levels["kisla"] = 3
	check_approx(Training.time_factor(db, s, "mizrakci"), 0.81)
	s.speed = 25
	check_approx(Training.unit_time(db, s, "mizrakci"), 900.0 * 0.81 / 25.0)


func test_locked_units() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Training.check_train(db, s, "mizrakci", 1), Training.FAIL_LOCKED, "kışla yok")
	s.building_levels["kisla"] = 1
	check_eq(Training.check_train(db, s, "mizrakci", 1), Training.RESULT_OK)
	check_eq(Training.check_train(db, s, "gozcu", 1), Training.FAIL_LOCKED, "gözcü kışla 2 ister")
	check_eq(Training.unmet_requirements(db, s, "akinci"), {"ahir": 1} as Dictionary[String, int])
	check_eq(Training.check_train(db, s, "ayi", 1), Training.FAIL_INVALID, "NPC eğitilemez")


func test_count_and_resources() -> void:
	var db := real_db()
	var s := _state_with_barracks()
	# 750 her kaynak: 95/75/40/40 → kereste en fazla 7
	check_eq(Training.max_affordable(db, s, "mizrakci"), 7)
	check_eq(Training.check_train(db, s, "mizrakci", 0), Training.FAIL_COUNT)
	check_eq(Training.check_train(db, s, "mizrakci", 8), Training.FAIL_RESOURCES)
	check_eq(Training.check_train(db, s, "mizrakci", 7), Training.RESULT_OK)


func test_start_pays_and_queues_sequentially() -> void:
	var db := real_db()
	var s := _state_with_barracks()
	check_eq(Training.start(db, s, "mizrakci", 3, 1000.0), Training.RESULT_OK)
	check_eq(s.resources["wood"], 750.0 - 95 * 3)
	check_eq(s.training_queue.size(), 1)
	var first: TrainingBatch = s.training_queue[0]
	check_approx(first.end_time(), 1000.0 + 3 * 900.0)
	check_eq(Training.start(db, s, "mizrakci", 2, 1100.0), Training.RESULT_OK)
	var second: TrainingBatch = s.training_queue[1]
	check_approx(second.start_time, first.end_time(), 0.001, "ikinci sipariş birincinin bitişinde başlar")
	check_eq(Training.queued_count(s, "mizrakci"), 5)


func test_units_are_delivered_one_by_one() -> void:
	var db := real_db()
	var s := _state_with_barracks()
	Training.start(db, s, "mizrakci", 3, 1000.0)
	var events := Simulation.advance(db, s, 1000.0 + 1800.0 + 1.0)
	check_eq(s.troops["mizrakci"], 2)
	check_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_UNIT_TRAINED).size(), 2)
	check_eq(s.training_queue[0].remaining, 1)
	events = Simulation.advance(db, s, 1000.0 + 2700.0 + 1.0)
	check_eq(s.troops["mizrakci"], 3)
	check(s.training_queue.is_empty(), "sipariş bitince kuyruktan çıkar")
	check(events.any(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_TRAINING_FINISHED),
			"sipariş bitiş olayı")


func test_army_upkeep() -> void:
	var db := real_db()
	var s := _state_with_barracks()
	s.troops["mizrakci"] = 10
	s.troops["akinci"] = 3
	check_eq(Economy.army_upkeep(db, s), 10 + 3 * 2)
	check_eq(Economy.upkeep_per_hour(db, s), float(Economy.population(db, s) + 16))


func test_upkeep_changes_at_each_delivery() -> void:
	var db := real_db()
	var s := _state_with_barracks()   # nüfus 2 (konak 1 + kışla 1)
	Training.start(db, s, "mizrakci", 2, 1000.0)   # 900 sn arayla iki teslim
	s.village.herd["koyun"] = 20.0   # köy otlağı dolu: doğum yok, koyunlar saatte 20 × 0,2 = 4 tahıl yer
	s.village.herd["sigir"] = 8.0
	var crop_after_pay: float = s.resources["crop"]
	Simulation.advance(db, s, 1000.0 + 3600.0)
	# Tahıl: üretim 6 × seviye 0 − nüfus 2 − koyunlar 4; 1. birlik 2700 sn, 2. birlik 1800 sn boyunca +1/sa tüketir.
	var expected := crop_after_pay + 6.0 * float(db.fields.production_per_hour[0]) - 2.0 - 4.0 \
			- (2700.0 + 1800.0) / 3600.0
	check_approx(s.resources["crop"], expected, 0.0001)


func test_save_round_trip_with_army() -> void:
	var db := real_db()
	var s := _state_with_barracks()
	s.troops["mizrakci"] = 4
	Training.start(db, s, "mizrakci", 2, 1000.0)
	var text := JSON.stringify(SaveCodec.encode(s), "", false, true)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1500.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(loaded.troops["mizrakci"], 4)
	check_eq(loaded.training_queue.size(), 1)
	check_eq(loaded.training_queue[0].remaining, 2)
	check_approx(loaded.training_queue[0].each_sec, 900.0)


func test_v1_save_is_migrated() -> void:
	var db := real_db()
	var d := SaveCodec.encode(new_state())
	d = flatten_villages(d)
	d["version"] = 1
	d.erase("troops")
	d.erase("training_queue")
	var warnings := PackedStringArray()
	var s := SaveCodec.decode(db, d, 2000.0, warnings)
	check(s != null, "v1 kayıt açılmalı")
	check(warnings.is_empty(), "göç uyarısız olmalı: %s" % warnings)
	check_eq(s.troops["akinci"], 0)
	check(s.training_queue.is_empty())
	check_eq(SaveCodec.encode(s)["version"], SaveCodec.CURRENT_VERSION)


func test_invalid_batch_is_refunded() -> void:
	var db := real_db()
	var st := _state_with_barracks()
	Training.start(db, st, "mizrakci", 2, 1000.0)
	var d := SaveCodec.encode(st)
	d["players"][0]["villages"][0]["training_queue"][0]["unit_id"] = "bilinmeyen_birlik"
	var warnings := PackedStringArray()
	var s := SaveCodec.decode(db, d, 2000.0, warnings)
	check(s.training_queue.is_empty())
	check_eq(s.resources["wood"], 750.0, "kalan birliklerin bedeli iade edilir")
	check(not warnings.is_empty())


func test_unknown_unit_requirement_is_reported() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	files["units"]["player_units"]["kilic"]["requires"] = {"kale": 1}
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["units.json", "kilic.requires.kale", "tanımlı değil"])


func test_training_building_comes_from_data() -> void:
	var db := real_db()
	check_eq(Training.units_trained_at(db, "kisla"), ["mizrakci", "gozcu", "kilic"] as Array[String])
	check_eq(Training.units_trained_at(db, "ahir"), ["akinci"] as Array[String])
	check(Training.units_trained_at(db, "depo").is_empty(), "depo birlik eğitmez")
	check_eq(Training.training_building(db, "akinci"), "ahir")
	check_eq(Training.training_building(db, "kilic"), "kisla")


func test_time_factor_comes_only_from_the_training_building() -> void:
	var db := real_db()
	var s := _state_with_barracks(10)
	s.building_levels["ahir"] = 1
	check_approx(Training.time_factor(db, s, "akinci"), 1.0, 0.0001, "Kışla Akıncıyı hızlandırmaz")
	s.building_levels["ahir"] = 5
	check_approx(Training.time_factor(db, s, "akinci"), pow(0.9, 4))
	check_approx(Training.time_factor(db, s, "mizrakci"), pow(0.9, 9), 0.0001, "Ahır piyadeyi hızlandırmaz")
	check_approx(Training.unit_time(db, s, "akinci"), 2300.0 * pow(0.9, 4))


func test_barracks_and_stable_train_in_parallel() -> void:
	var db := real_db()
	var s := _state_with_barracks()
	s.building_levels["ahir"] = 1
	s.village.herd["at"] = 5.0   # atlı bir at alır (Livestock)
	Training.start(db, s, "mizrakci", 3, 1000.0)   # 1900, 2800, 3700
	check_eq(Training.start(db, s, "akinci", 1, 1100.0), Training.RESULT_OK)
	var akinci: TrainingBatch = s.training_queue[1]
	check_approx(akinci.start_time, 1100.0, 0.001, "Ahır kendi sırasında hemen başlar")
	Training.start(db, s, "mizrakci", 1, 1200.0)
	var later: TrainingBatch = s.training_queue[2]
	check_approx(later.start_time, 3700.0, 0.001, "Kışla siparişi Kışla sırasını bekler")
	check(Training.is_active(db, s, s.training_queue[0]), "ilk mızrakçı siparişi etkin")
	check(Training.is_active(db, s, akinci), "akıncı siparişi etkin")
	check(not Training.is_active(db, s, later), "ikinci mızrakçı siparişi sırada")
	check_approx(Training.next_delivery_time(db, s), 1900.0)
	Simulation.advance(db, s, 1100.0 + 2300.0 + 1.0)
	check_eq(s.troops["mizrakci"], 2)
	check_eq(s.troops["akinci"], 1)
	check_eq(s.training_queue.size(), 2, "akıncı siparişi bitti")
	Simulation.advance(db, s, 3700.0 + 900.0 + 1.0)
	check_eq(s.troops["mizrakci"], 4)
	check(s.training_queue.is_empty())


func test_stable_reduces_cavalry_upkeep() -> void:
	var db := real_db()
	var s := _state_with_barracks()
	s.troops["mizrakci"] = 10
	s.troops["akinci"] = 3
	s.building_levels["ahir"] = 10  # −%30
	check_approx(Economy.unit_upkeep(db, s, "akinci"), 1.4)
	check_approx(Economy.unit_upkeep(db, s, "mizrakci"), 1.0, 0.0001, "piyade etkilenmez")
	check_approx(Economy.army_upkeep(db, s), 10.0 + 3 * 1.4)
	check_approx(Economy.upkeep_per_hour(db, s), Economy.population(db, s) + 14.2)
