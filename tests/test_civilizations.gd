extends TestCase
## Medeniyetler (docs/TASARIM_MEDENIYET.md): veri, oyuncunun medeniyeti, birimlerin rolleri, bonuslar, kayıt.


func _state(db: GameDb, civ: String) -> GameStateData:
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_SINGLE, 1, 0, civ)
	s.raid_enabled = false
	s.round_over = true
	return s


func test_data_has_four_civilizations_with_matching_roles() -> void:
	var db := real_db()
	check_eq(db.civilizations.ids, ["osmanli", "roma", "viking", "japon"] as Array[String])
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
	check_approx(Training.unit_time(db, o, "gocer"), db.units["gocer"].train_time_sec * 0.75, 0.01, "Göçmen %25 kısa")
	check_approx(Training.unit_time(db, r, "colonus"), db.units["colonus"].train_time_sec, 0.01)
	check_approx(Training.unit_time(db, o, "mizrakci"), db.units["mizrakci"].train_time_sec, 0.01, "yalnızca göçmen")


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


## Bina adları her medeniyette ortak, özel ad parantezde (Görkem'in kararı, 2026-12-11).
func test_building_names_are_shared() -> void:
	var db := civ_db()
	db.set_display_civ("roma")
	check_eq(db.buildings["kisla"].name, "Kışla", "görüntü medeniyeti bina adını değiştirmez")
	check_eq(db.building_name_for("roma", "medrese"), "Medrese")
	check_eq(db.building_special_name("roma", "kisla"), "Castra")
	check_eq(db.building_title_for("roma", "kisla"), "Kışla (Castra)")
	check_eq(db.building_title_for("osmanli", "kisla"), "Kışla", "özel adı olmayan bina")
	check_eq(db.building_title_for("osmanli", "saray"), "Saray (Topkapı Sarayı)")
	check_eq(db.building_title_for("osmanli", "cami"), "İbadethane (Cami)")
	check_eq(db.building_title_for("japon", "cami"), "İbadethane (Jinja)")
	db.set_display_civ("osmanli")


func test_texts_use_civilization_names() -> void:
	var db := real_db()
	check_eq(Civilizations.text(db, "roma", "Kışla inşa et, Kışlayı yükselt."), "Kışla inşa et, Kışlayı yükselt.",
			"bina adları değişmez")
	check_eq(Civilizations.text(db, "roma", "Toplam 5 Mızrakçı"), "Toplam 5 Triarius")
	check_eq(Civilizations.text(db, "roma", "Pazartesi Surlar"), "Pazartesi Surlar", "yalnızca tam sözcük")
	check_eq(Civilizations.text(db, "osmanli", "Kışla inşa et"), "Kışla inşa et")


func test_roman_hero_name() -> void:
	var db := real_db()
	check_eq(_state(db, "roma").hero_name, "Tribunus")
	check_eq(_state(db, "osmanli").hero_name, db.hero.name)


func test_server_registers_player_with_civilization() -> void:
	var accounts := ServerAccounts.new()
	var codes := accounts.create_invites(2)
	var core := ServerCore.new(real_db(), accounts, null, 2)
	var hello := {"t": "hello", "protocol": ServerCore.PROTOCOL, "data": core.db.fingerprint,
			"save_version": SaveCodec.CURRENT_VERSION, "name": "Onur", "password": "sifre1", "invite": codes[0], "civ": "roma"}
	core.handle_message(1, JSON.stringify(hello), 1000.0)
	hello["name"] = "Ali"
	hello["invite"] = codes[1]
	hello["civ"] = ""
	core.handle_message(2, JSON.stringify(hello), 1000.0)
	check_eq(core.world.players[0].civilization, "roma", "kurucu Roma")
	check_eq(core.world.players[1].civilization, "osmanli", "seçmeyen varsayılan")
	var view := ViewBuilder.build(core.world, core.world.players[1].id)
	var other: Dictionary = view["players"][1]
	check_eq(other["civilization"], "roma", "başkalarının medeniyeti görünür")


func test_unknown_building_name_is_a_data_error() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors)
	files["civilizations"]["civilizations"]["roma"]["building_names"]["kale"] = "Castellum"
	check_error_contains(GameDb.from_dicts(files).errors, ["kale"] as Array[String])


## Roma köyü, vali atanmış ve otomatik geliştirme açık (verilen odakla).
func _roman_governed(mode: String) -> GameStateData:
	var db := real_db()
	var s := new_state(1000.0)
	s.civilization = "roma"
	Governor.appoint(db, s)
	s.village.auto_develop = true
	s.village.auto_focus = mode
	return s


func test_roman_governor_trains_roman_units() -> void:
	var db := real_db()
	var s := _roman_governed("defense")
	s.building_levels["kisla"] = 1
	for i in s.field_levels.size():
		s.field_levels[i] = 3
	for res_id in db.resource_ids:
		s.resources[res_id] = 700.0
	check_eq(AutoTrain.orders(db, s), ["triarius"] as Array[String], "Savunma odağı Roma'da Triarius")
	Simulation.advance(db, s, s.last + 6.0 * 3600.0)
	check(int(s.troops.get("triarius", 0)) > 0, "Triarius eğitildi")
	check_eq(int(s.troops.get("mizrakci", 0)), 0, "Osmanlı birimi eğitilmedi")
	s.village.auto_focus = "attack"
	s.building_levels["kisla"] = 5
	s.building_levels["ahir"] = 1
	check_eq(AutoTrain.orders(db, s), ["legionarius", "eques"] as Array[String], "Saldırı odağı Roma birlikleri")


func test_roman_governor_raids_with_legionaries() -> void:
	var db := real_db()
	var s := _roman_governed("attack")
	s.building_levels["konak"] = 3
	s.building_levels["kisla"] = 3
	s.troops["legionarius"] = 20
	s.troops["triarius"] = 10
	s.sites = {}
	var camp := MapSite.new()
	camp.kind = MapSite.KIND_CAMP
	camp.level = 1
	camp.x = 2
	camp.base_troops = {"eskiya": 10}
	camp.troops = {"eskiya": 10}
	camp.stash = {"wood": 500.0, "clay": 500.0, "iron": 500.0, "crop": 500.0}
	camp.last = s.last
	s.sites[camp.key()] = camp
	var events := Simulation.advance(db, s, s.last + 1.0)
	var raids := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_AUTO_RAID)
	check_eq(raids.size(), 1, "vali Roma ordusuyla yağmaya çıktı")
	var move: Expedition = raids[0]["move"]
	check(int(move.troops.get("legionarius", 0)) > 0, "Legionarius gitti")
	check_eq(int(move.troops.get("triarius", 0)), 0, "savunmacı Triarius köyde kaldı")
	Simulation.advance(db, s, move.end_time + 0.01)
	check(s.reports[0]["win"], "yağma kazanıldı")


func test_roman_titles_and_village_names() -> void:
	var db := civ_db()
	var r := _state(db, "roma")
	check(r.capital().name in db.civilizations.village_names["roma"], "Roma'nın ilk köyü Roma şehir adıyla: " + r.capital().name)
	check_eq(_state(db, "osmanli").capital().name, db.balance.start_village_name, "Osmanlı'nınki değişmedi")
	check_eq(db.title_name_for("roma", 1), "Centurio")
	check_eq(db.title_name_for("osmanli", 1), "Zaim")
	db.set_display_civ("roma")
	check_eq(Titles.current(db, r)["name"], "Decurio", "Roma oyuncusu unvanları Roma adlarıyla görür")
	check_eq(Titles.title_name(db, "alaybeyi"), "Primus Pilus")
	db.set_display_civ("osmanli")
	check_eq(Titles.title_name(db, "alaybeyi"), "Alaybeyi", "geri döner")
	check_eq(Civilizations.text(db, "roma", "Zaim unvanını al"), "Centurio unvanını al")
	var village := Villages.found(db, r, 3, 3)
	check(village.name in db.civilizations.village_names["roma"] and village.name != r.capital().name,
			"yeni Roma köyü kullanılmamış bir Roma adıyla")
	var o := _state(db, "osmanli")
	check_eq(Villages.found(db, o, 3, 3).name.begins_with("Yeni Köy"), true, "Osmanlı yeni köyü eskisi gibi")
