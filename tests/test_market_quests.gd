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
	check_eq(db.quests.size(), 58, "prototipin 10 görevi + oyun planı görevleri + ara görevler + bina görevleri")
	check_eq(db.quests[0].id, "q1")
	check_eq(Quests.find(db, "q10").reward_each, 800)
	check_eq(db.quests[db.quests.size() - 1].id, "q42")
	var ids := {}
	for quest in db.quests:
		check(not ids.has(quest.id), "kimlik tekil: %s" % quest.id)
		ids[quest.id] = true


func test_late_game_quest_conditions() -> void:
	var db := real_db()
	var s := new_state()
	var zaim := Quests.find(db, "q11")
	var second := Quests.find(db, "q13")
	var region := Quests.find(db, "q16")
	check(not Quests.is_complete(db, s, zaim))
	s.title_rank = db.titles.rank_of("zaim")
	check(Quests.is_complete(db, s, zaim), "unvan koşulu")
	check(not Quests.is_complete(db, s, second))
	s.villages.append(VillageState.create(db, 2, 4, 4, false))
	check(Quests.is_complete(db, s, second), "köy sayısı koşulu")
	check(not Quests.is_complete(db, s, region))
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	site.x = -5
	site.y = 0
	site.level = 1
	s.sites[site.key()] = site
	Victory.ensure_regions(db, s)
	Rivals.conquer(db, s, site)
	check(Quests.is_complete(db, s, region), "bölge koşulu")


func test_current_quest_is_first_unclaimed() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Quests.current(db, s).id, "q1")
	check_eq(Quests.number(db, Quests.current(db, s)), 1)
	s.quests_claimed["q1"] = true
	check_eq(Quests.current(db, s).id, "q2")
	for quest in db.quests:
		s.quests_claimed[quest.id] = true
	check(Quests.current(db, s) == null, "hepsi alındıysa rehber yok")


func test_guide_hidden_is_saved() -> void:
	var db := real_db()
	var s := new_state()
	s.guide_hidden = true
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check(loaded.guide_hidden)
	var old := flatten_players(SaveCodec.encode(s))
	old["version"] = 18
	old.erase("guide")
	loaded = SaveCodec.decode(db, old, 1000.0, warnings)
	check(not loaded.guide_hidden, "eski kayıtta rehber görünür")
	check(SaveCodec.CURRENT_VERSION >= 19, "v19 veya sonrası")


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


func test_help_seen_new_game_and_old_saves() -> void:
	var db := real_db()
	var s := new_state()
	check(not s.help_seen, "yeni oyunda yardım henüz görülmedi")
	s.help_seen = true
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check(loaded.help_seen)
	var old := flatten_players(SaveCodec.encode(new_state()))
	old["version"] = 18
	old.erase("guide")
	loaded = SaveCodec.decode(db, old, 1000.0, warnings)
	check(loaded.help_seen, "rehberden önceki kayıtta yardım kendiliğinden açılmaz")


func test_new_condition_types() -> void:
	var db := real_db()
	var s := new_state()
	var governor := Quests.find(db, "q20")
	check(not Quests.is_complete(db, s, governor))
	s.village.governor = true
	check(Quests.is_complete(db, s, governor), "vali atandı")
	var hero := Quests.find(db, "q31")
	check(not Quests.is_complete(db, s, hero))
	s.hero_xp = 100 + 200 + 300 + 400
	check_eq(Hero.level(db, s), 5)
	check(Quests.is_complete(db, s, hero), "kahraman seviye 5")
	var research := Quests.find(db, "q36")
	check(not Quests.is_complete(db, s, research))
	s.unit_levels["kilic"] = 1
	check(Quests.is_complete(db, s, research), "donanım 1")
	var vassal := Quests.find(db, "q37")
	check(not Quests.is_complete(db, s, vassal))
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	site.x = 4
	site.y = 4
	site.vassal = true
	site.owner_village = s.village.id
	s.sites = {site.key(): site}
	check(Quests.is_complete(db, s, vassal), "tabi beylik")
	site.owner_village = s.village.id + 100
	check(not Quests.is_complete(db, s, vassal), "başkasının tabi beyliği sayılmaz")


func test_trade_sets_quest_flag() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["pazar"] = 1
	var quest := Quests.find(db, "q28")
	check(not Quests.is_complete(db, s, quest))
	check_eq(Market.trade(db, s, "wood", "clay", 100)["result"], Market.RESULT_OK)
	check(Quests.is_complete(db, s, quest), "takas işareti")



## Görkem'in kuralı: her bina ilk kurulduğunda ve 3. seviyede bir görev ödülü verir.
func test_every_building_has_build_and_level3_quests() -> void:
	var db := real_db()
	var s := new_state()
	for building_id in db.building_ids:
		var levels := {}
		for quest in db.quests:
			var c := quest.condition
			if c.get("type") == "building_level" and c.get("building") == building_id:
				levels[int(c["level"])] = true
		if s.building_level(building_id) < 1:
			check(levels.has(1), "%s: ilk kurulum görevi" % building_id)
		if db.buildings[building_id].max_level >= 3:
			check(levels.has(3), "%s: seviye 3 görevi" % building_id)
