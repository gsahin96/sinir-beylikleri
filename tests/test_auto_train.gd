extends TestCase
## Köy emri: sürekli birlik üretimi (AutoTrain).


func _state() -> GameStateData:
	var s := new_state(1000.0)
	s.building_levels["konak"] = 5
	s.building_levels["kisla"] = 3
	s.building_levels["depo"] = 8
	s.building_levels["ambar"] = 8
	for i in s.field_levels.size():
		s.field_levels[i] = 6
	for res_id in s.resources:
		s.resources[res_id] = 3000.0
	return s


func test_order_validation() -> void:
	var db := real_db()
	var s := _state()
	check_eq(AutoTrain.set_order(db, s, "gocer"), AutoTrain.FAIL_INVALID, "Göçer emirle üretilmez")
	check_eq(AutoTrain.set_order(db, s, "subasi"), AutoTrain.FAIL_INVALID)
	check_eq(AutoTrain.set_order(db, s, "eskiya"), AutoTrain.FAIL_INVALID, "NPC birimi")
	check_eq(AutoTrain.set_order(db, s, "mizrakci"), AutoTrain.RESULT_OK)
	check_eq(Commands.execute(db, s, 1, "set_auto_train", {"unit_id": "mizrakci"}, s.last)["code"],
			Commands.FAIL_NO_CHANGE)
	check(Commands.execute(db, s, 1, "set_auto_train", {"unit_id": ""}, s.last)["ok"], "kapatma")
	check_eq(s.village.auto_train, "")


func test_orders_as_many_as_resources_and_crop_allow() -> void:
	var db := real_db()
	var s := _state()
	AutoTrain.set_order(db, s, "mizrakci")
	var n := AutoTrain.count(db, s)
	var by_resources := floori((3000.0 + Governor.AFFORD_EPSILON) / 95.0)   # kereste 95 en pahalı
	check_eq(n, mini(by_resources, AutoTrain.crop_limit(db, s, "mizrakci")))
	var result := AutoTrain.act(db, s, s.last)
	check_eq(int(result["count"]), n)
	check_eq(AutoTrain.count(db, s), 0, "sıra doluyken yeni sipariş yok")
	check_eq(AutoTrain.next_action_time(db, s), INF)


func test_crop_limit_stops_training() -> void:
	var db := real_db()
	var s := _state()
	AutoTrain.set_order(db, s, "mizrakci")
	s.troops["mizrakci"] = 5000   # net tahıl eksi
	check(Economy.net_per_hour(db, s)["crop"] < 0.0)
	check_eq(AutoTrain.crop_limit(db, s, "mizrakci"), 0)
	check_eq(AutoTrain.count(db, s), 0)
	check_eq(AutoTrain.next_action_time(db, s), INF, "tahıl yokken beklenmez")


func test_governor_reserve_is_kept() -> void:
	var db := real_db()
	var s := _state()
	Governor.appoint(db, s)
	s.queue[GameStateData.SLOT_VILLAGE] = ConstructionJob.new()   # köy kuyruğu dolu: iş sırada bekler
	check_eq(Governor.add(db, s, PlanItem.for_building("pazar")), Governor.RESULT_OK)
	var kept := AutoTrain.reserve(db, s)
	check_eq(kept, Construction.building_cost(db, s, "pazar"), "valinin sıradaki işi için ayrılır")
	AutoTrain.set_order(db, s, "mizrakci")
	var n := AutoTrain.count(db, s)
	var expected := floori((3000.0 - kept["wood"] + Governor.AFFORD_EPSILON) / 95.0)
	check_eq(n, mini(expected, AutoTrain.crop_limit(db, s, "mizrakci")), "ayrılan kaynağa dokunulmaz")


func test_simulation_keeps_training() -> void:
	var db := real_db()
	var s := _state()
	AutoTrain.set_order(db, s, "mizrakci")
	for res_id in s.resources:
		s.resources[res_id] = 200.0
	Simulation.advance(db, s, s.last + 48.0 * 3600.0 / s.speed)
	check(s.troops.get("mizrakci", 0) + Training.queued_count(s, "mizrakci") >= 10,
			"iki oyun gününde sürekli üretim: %d" % s.troops.get("mizrakci", 0))
	check(Economy.net_per_hour(db, s)["crop"] >= -0.001 or s.troops.get("mizrakci", 0) == 0, "net tahıl eksiye inmedi")


func test_save_and_migration() -> void:
	var db := real_db()
	var s := _state()
	AutoTrain.set_order(db, s, "kilic")
	var restored := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last,
			PackedStringArray())
	check_eq(restored.village.auto_train, "kilic")
	var d := SaveCodec.encode(s)
	d["version"] = 27
	d["players"][0]["villages"][0]["auto_train"] = "gocer"
	check_eq(SaveCodec.decode(db, d, s.last, PackedStringArray()).village.auto_train, "", "geçersiz emir atılır")
	check(SaveCodec.CURRENT_VERSION >= 28)
