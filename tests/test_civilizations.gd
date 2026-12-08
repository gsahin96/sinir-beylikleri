extends TestCase
## Medeniyetler (docs/TASARIM_MEDENIYET.md): veri, oyuncunun medeniyeti, birimlerin rolleri, bonuslar, kayıt.


func _state(db: GameDb, civ: String) -> GameStateData:
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_SINGLE, 1, 0, civ)
	s.raid_enabled = false
	s.round_over = true
	return s


func test_data_has_two_civilizations_with_matching_roles() -> void:
	var db := real_db()
	check_eq(db.civilizations.ids, ["osmanli", "roma"] as Array[String])
	check_eq(db.civilizations.default_id, "osmanli")
	check_eq(db.unit_for_role("roma", "mizrakci"), "triarius")
	check_eq(db.unit_for_role("roma", "subasi"), "legatus")
	check_eq(db.unit_for_role("osmanli", "akinci"), "akinci")
	check_eq(db.unit_role("eques"), "akinci")
	check_eq(db.unit_role("eskiya"), "eskiya", "NPC'nin rolü kendi kimliği")
	check_eq(db.units["eques"].civ, "roma")
	check_eq(db.units["mizrakci"].civ, "osmanli", "medeniyeti yazılmayan birim varsayılanın")
	check_eq(db.units_of("bilinmeyen"), db.units_of("osmanli"), "bilinmeyen medeniyet varsayılana düşer")


func test_missing_role_is_a_data_error() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors)
	files["units"]["player_units"].erase("legatus")
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["roma", "subasi"] as Array[String])
	files = GameDb.read_files("res://data", errors)
	files["units"]["player_units"]["eques"]["cavalry"] = false
	db = GameDb.from_dicts(files)
	check_error_contains(db.errors, ["eques", "akinci"] as Array[String])
	files = GameDb.read_files("res://data", errors)
	files["civilizations"]["civilizations"]["roma"]["bonuses"].append({"type": "ucmak", "value": 1})
	db = GameDb.from_dicts(files)
	check_error_contains(db.errors, ["ucmak"] as Array[String])


func test_new_game_civilization() -> void:
	var db := real_db()
	check_eq(_state(db, "roma").civilization, "roma")
	check_eq(_state(db, "").civilization, "osmanli", "seçilmezse varsayılan")
	check_eq(_state(db, "yok").civilization, "osmanli")
	check_eq(new_state().civilization, "osmanli")


func test_player_trains_only_own_units() -> void:
	var db := real_db()
	var s := _state(db, "roma")
	s.building_levels["kisla"] = 1
	for res_id in db.resource_ids:
		s.resources[res_id] = 5000.0
	check_eq(Training.check_train(db, s, "triarius", 1), Training.RESULT_OK)
	check_eq(Training.check_train(db, s, "mizrakci", 1), Training.FAIL_INVALID, "Osmanlı birimi eğitilemez")
	check_eq(Training.units_trained_at(db, "kisla", "roma"), ["triarius", "explorator", "legionarius"] as Array[String])
	check_eq(AutoTrain.set_order(db, s, "mizrakci"), AutoTrain.FAIL_INVALID)
	check_eq(AutoTrain.set_order(db, s, "triarius"), AutoTrain.RESULT_OK)
	var o := _state(db, "osmanli")
	o.building_levels["kisla"] = 1
	check_eq(Training.check_train(db, o, "triarius", 1), Training.FAIL_INVALID, "Roma birimi eğitilemez")
	o.building_levels["silahhane"] = 1
	check_eq(Research.check(db, s, "mizrakci"), Research.FAIL_INVALID, "başka medeniyetin donanımı araştırılmaz")


func test_quests_count_units_by_role() -> void:
	var db := real_db()
	var s := _state(db, "roma")
	s.village.troops["triarius"] = 5
	check_eq(Quests.unit_total(db, s, "mizrakci"), 5, "Triarius Mızrakçı görevini sayar")
	var quest: QuestDef = null
	for q in db.quests:
		if str(q.condition.get("type", "")) == "unit_total" and q.condition["unit"] == "mizrakci" \
				and int(q.condition["count"]) == 5:
			quest = q
	check(quest != null, "5 Mızrakçı görevi var")
	check(Quests.is_complete(db, s, quest), "Roma oyuncusu Triarius'la tamamlar")


func test_ottoman_bonuses() -> void:
	var db := civ_db()
	var o := _state(db, "osmanli")
	var r := _state(db, "roma")
	check_approx(Combat.carry_factor(db, o), 1.15, 0.0001, "yağmada taşıma +%15")
	check_approx(Combat.carry_factor(db, r), 1.0)
	check_approx(Training.unit_time(db, o, "gocer"), db.units["gocer"].train_time_sec * 0.75, 0.01, "Göçer %25 kısa")
	check_approx(Training.unit_time(db, r, "colonus"), db.units["colonus"].train_time_sec, 0.01)
	check_approx(Training.unit_time(db, o, "mizrakci"), db.units["mizrakci"].train_time_sec, 0.01, "yalnızca göçer")


func test_roman_bonuses() -> void:
	var db := civ_db()
	var o := _state(db, "osmanli")
	var r := _state(db, "roma")
	for s: GameStateData in [o, r]:
		s.building_levels["sur"] = 10
	check_approx(float(Raids.village_defense(db, o)["bonus"]), 1.5, 0.0001, "Osmanlı Sur 10: +%50")
	check_approx(float(Raids.village_defense(db, r)["bonus"]), 1.7, 0.0001, "Roma Sur 10: +%70")
	check_eq(Raids.village_defense(db, r)["flat"], Raids.village_defense(db, o)["flat"], "sabit savunma aynı")
	check_approx(Construction.build_time_factor(db, r), Construction.build_time_factor(db, o) * 0.9, 0.0001,
			"inşaat −%10")


func test_civilization_is_saved() -> void:
	var db := real_db()
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(_state(db, "roma")))), 1000.0,
			warnings)
	check_eq(warnings.size(), 0, ", ".join(warnings))
	check_eq(back.civilization, "roma")
	var d := SaveCodec.encode(_state(db, "roma"))
	d["players"][0]["civilization"] = "kartaca"
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(back.civilization, "osmanli", "bilinmeyen medeniyet varsayılana döner")
	check(warnings.size() > 0, "uyarı yazılır")
	d = SaveCodec.encode(new_state())
	d["players"][0].erase("civilization")
	d["version"] = 35
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(back.civilization, "osmanli", "eski kayıtlar Osmanlı")
