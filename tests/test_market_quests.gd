extends TestCase
## Pazar takası ve görevler (koşullar, ödül, rozet sayısı, veri doğrulaması).


func test_trade_rate_follows_market_level() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Market.rate(db, s), 0.0, "Pazar yokken takas yok")
	check_eq(Market.check_trade(db, s, "wood", "clay", 100), Market.FAIL_NO_MARKET)
	s.building_levels["pazar"] = 5
	check_approx(Market.rate(db, s), 0.8, 0.0001, "0.6 + 0.04 × 5")
	check_eq(Market.received(db, s, 101), 80, "taban(101 × 0.8)")


func test_trade_moves_resources_and_caps() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["pazar"] = 5
	var outcome := Market.trade(db, s, "wood", "clay", 100)
	check_eq(outcome["result"], Market.RESULT_OK)
	check_eq(s.resources["wood"], 650.0)
	# kil 750 + 80 = 830 > 800 kapasite → 30 kaybolur
	check_eq(s.resources["clay"], 800.0)
	check_eq(outcome["received"], 50)
	check_approx(outcome["lost"], 30.0)


func test_trade_checks() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["pazar"] = 1
	check_eq(Market.check_trade(db, s, "wood", "wood", 10), Market.FAIL_SAME_RESOURCE)
	check_eq(Market.check_trade(db, s, "wood", "clay", 0), Market.FAIL_AMOUNT)
	check_eq(Market.check_trade(db, s, "wood", "clay", 751), Market.FAIL_NOT_ENOUGH)
	check_eq(Market.check_trade(db, s, "wood", "clay", 750), Market.RESULT_OK)


func test_quests_loaded_in_order() -> void:
	var db := real_db()
	check_eq(db.quests.size(), 10)
	check_eq(db.quests[0].id, "q1")
	check_eq(db.quests[9].reward_each, 800)


func test_field_quests_any_and_all() -> void:
	var db := real_db()
	var s := new_state()
	var q1 := Quests.find(db, "q1")
	var q2 := Quests.find(db, "q2")
	check(not Quests.is_complete(db, s, q1))
	s.field_levels[0] = 1  # ilk alan Ormanlık
	check(Quests.is_complete(db, s, q1), "bir Ormanlık yeter")
	var crops: Array[int] = []
	for i in s.field_levels.size():
		if db.fields.layout[i] == "crop":
			crops.append(i)
	for i in crops.size() - 1:
		s.field_levels[crops[i]] = 1
	check(not Quests.is_complete(db, s, q2), "altı tarladan biri eksik")
	s.field_levels[crops.back()] = 1
	check(Quests.is_complete(db, s, q2))


func test_claim_gives_reward_once() -> void:
	var db := real_db()
	var s := new_state()
	s.resources = {"wood": 100.0, "clay": 100.0, "iron": 100.0, "crop": 780.0}
	check_eq(Quests.claim(db, s, "q3")["result"], Quests.FAIL_INCOMPLETE)
	s.building_levels["depo"] = 1
	check_eq(Quests.claimable_count(db, s), 1)
	var outcome := Quests.claim(db, s, "q3")
	check_eq(outcome["result"], Quests.RESULT_OK)
	check_eq(s.resources["wood"], 250.0)
	check_eq(s.resources["crop"], 800.0, "kapasiteyle sınırlı")
	check_approx(outcome["lost"], 130.0)
	check_eq(Quests.claim(db, s, "q3")["result"], Quests.FAIL_ALREADY_CLAIMED)
	check_eq(Quests.claimable_count(db, s), 0)
	check_eq(Quests.claim(db, s, "q99")["result"], Quests.FAIL_UNKNOWN)


func test_unit_flag_and_annex_quests() -> void:
	var db := real_db()
	var s := new_state()
	s.troops["mizrakci"] = 3
	var move := Expedition.new()
	move.troops = {"mizrakci": 2}
	s.moves.append(move)
	check(Quests.is_complete(db, s, Quests.find(db, "q6")), "seferdekiler de sayılır (3 + 2)")
	check(not Quests.is_complete(db, s, Quests.find(db, "q7")))
	s.flags["scouted"] = true
	check(Quests.is_complete(db, s, Quests.find(db, "q7")))
	var oasis := MapSite.new()
	oasis.kind = MapSite.KIND_OASIS
	oasis.annexed = true
	s.sites = {"1,1": oasis}
	check(Quests.is_complete(db, s, Quests.find(db, "q10")))


func test_quest_data_is_validated() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	files["quests"]["quests"][2]["condition"]["building"] = "kale"
	files["quests"]["quests"][3]["condition"]["type"] = "gizem"
	files["quests"]["quests"][4]["id"] = "q1"
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["quests.json", "quests[2].condition.building", "'kale'"])
	check_error_contains(db.errors, ["quests[3].condition.type", "bilinmeyen koşul türü"])
	check_error_contains(db.errors, ["quests[4].id", "iki kez"])
