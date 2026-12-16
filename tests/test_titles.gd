extends TestCase
## Oyun planı adım 3: unvanlar (nüfus + bölge şartları, düşmeme), köy hakkı, kilitler, terfi olayı, kayıt v17.


## Toplam nüfusu tam `population` olacak şekilde araziler (gerekirse binalar; Konak hariç) seviye seviye yükseltilir:
## her adımda kalan ihtiyacı aşmayan en büyük kazançlı seviye (nüfus seviyeyle artar, balance.population_per_level).
func _set_population(db: GameDb, s: GameStateData, population: int) -> void:
	for i in s.field_levels.size():
		s.field_levels[i] = 0
	for id in db.building_ids:
		if id != "konak":
			s.building_levels[id] = 0
	var need := population - Titles.total_population(db, s)
	while need > 0:
		var best_field := -1
		var best_gain := 0
		for i in s.field_levels.size():
			var gain := db.balance.population_gain(s.field_levels[i] + 1)
			if s.field_levels[i] < db.fields.max_level and gain <= need and gain > best_gain:
				best_gain = gain
				best_field = i
		if best_field >= 0:
			s.field_levels[best_field] += 1
			need -= best_gain
			continue
		var best_id := ""
		for id in db.building_ids:
			var gain := db.balance.population_gain(s.building_level(id) + 1)
			if id != "konak" and s.building_level(id) < db.buildings[id].max_level and gain <= need and gain > best_gain:
				best_gain = gain
				best_id = id
		assert(not best_id.is_empty())
		s.building_levels[best_id] = s.building_level(best_id) + 1
		need -= best_gain
	assert(Titles.total_population(db, s) == population)


func test_titles_data() -> void:
	var db := real_db()
	check_eq(db.titles.ids, ["sipahi", "zaim", "alaybeyi", "sancakbeyi", "beylerbeyi"] as Array[String])
	check_eq(int(db.titles.titles[1]["min_population"]), 135)
	check_eq(int(db.titles.titles[3]["min_regions"]), 1)
	check_eq(db.units["subasi"].requires_title, "alaybeyi")
	check(not db.buildings["konak"].has_effect("village_slots"), "köy hakkı artık Konak'tan gelmez")


func test_bad_title_reference_is_reported() -> void:
	var files := GameDb.read_files("res://data", PackedStringArray())
	files["units"]["player_units"]["subasi"]["requires_title"] = "padisah"
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["units.json", "requires_title", "padisah"])
	files = GameDb.read_files("res://data", PackedStringArray())
	files["titles"]["titles"][2]["min_population"] = 50
	db = GameDb.from_dicts(files)
	check_error_contains(db.errors, ["titles.json", "min_population", "küçük olamaz"])


func test_new_game_starts_as_sipahi_with_one_slot() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(s.title_rank, 0)
	check_eq(Titles.current(db, s)["name"], "Sipahi")
	check_eq(Titles.next(db, s)["id"], "zaim")
	check_eq(Villages.slots(db, s), 1)


func test_population_thresholds() -> void:
	var db := real_db()
	var s := new_state()
	_set_population(db, s, 134)
	check_eq(Titles.earned_rank(db, s), 0)
	_set_population(db, s, 135)
	check_eq(Titles.earned_rank(db, s), 1)
	_set_population(db, s, 330)
	check_eq(Titles.earned_rank(db, s), 2)
	check_eq(Titles.update(db, s), 2)
	check_eq(Villages.slots(db, s), 3)
	check_eq(Titles.update(db, s), -1, "yeniden terfi yok")


func test_population_counts_all_villages() -> void:
	var db := real_db()
	var s := new_state()
	var second := VillageState.create(db, 2, 4, 4, false)
	second.field_levels[0] = 10
	s.villages.append(second)
	check_eq(Titles.total_population(db, s), Economy.population(db, s) + 23, "ikinci köyün Konak 1 + arazi 10 (22)")
	check(s.village == s.capital(), "bağlam geri konur")


func test_high_titles_need_regions() -> void:
	var db := real_db()
	var s := new_state()
	s.round_over = false
	_set_population(db, s, 480)
	var second := VillageState.create(db, 2, -4, 4, false)
	for i in second.field_levels.size():
		second.field_levels[i] = 5
	s.villages.append(second)
	check(Titles.total_population(db, s) >= 600, "iki köy")
	check_eq(Titles.earned_rank(db, s), 2, "bölge yoksa Alaybeyi'de kalır")
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	site.x = 5
	site.y = 0
	site.level = 1
	s.sites[site.key()] = site
	Victory.ensure_regions(db, s)
	Rivals.conquer(db, s, site)
	Victory.refresh(db, s)
	check_eq(Titles.regions_held(s), 1)
	check_eq(Titles.earned_rank(db, s), 3, "Sancakbeyi")


func test_title_never_drops() -> void:
	var db := real_db()
	var s := new_state()
	_set_population(db, s, 200)
	Titles.update(db, s)
	_set_population(db, s, 10)
	check_eq(Titles.update(db, s), -1)
	check_eq(s.title_rank, 1)


func test_promotion_is_a_simulation_event() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	_set_population(db, s, 134)
	Construction.start_building_upgrade(db, s, "depo", 1000.0)
	var events := Simulation.advance(db, s, 1000.0 + 3600.0)
	var titles := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_TITLE)
	check_eq(titles.size(), 1, "Depo 1 → nüfus 135 → Zaim")
	check_eq(int(titles[0]["rank"]), 1)
	check_eq(s.title_rank, 1)


func test_locked_building_by_title() -> void:
	var files := GameDb.read_files("res://data", PackedStringArray())
	files["buildings"]["buildings"]["hamam"]["requires_title"] = "zaim"
	var db := GameDb.from_dicts(files)
	check(db.is_valid(), str(db.errors))
	var s := GameStateData.create_new(db, 1000.0, 42)
	s.building_levels["konak"] = 4
	s.building_levels["kisla"] = 1
	check_eq(Construction.missing_title(db, s, "hamam"), "zaim")
	check_eq(Construction.check_building_upgrade(db, s, "hamam"), Construction.FAIL_REQUIREMENTS)
	s.title_rank = 1
	check_eq(Construction.missing_title(db, s, "hamam"), "")


func test_save_keeps_title_and_migrates_from_state() -> void:
	var db := real_db()
	var s := new_state()
	s.title_rank = 3   # kazanılmış; nüfus artık düşük olsa da korunur
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check_eq(loaded.title_rank, 3)
	check(SaveCodec.CURRENT_VERSION >= 17, "v17 veya sonrası")
	var t := new_state()
	_set_population(db, t, 150)
	var old := flatten_players(SaveCodec.encode(t))
	old["version"] = 16
	old.erase("title_rank")
	loaded = SaveCodec.decode(db, old, 1000.0, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	check_eq(loaded.title_rank, 1, "eski kayıtta unvan o anki nüfustan (Zaim)")
