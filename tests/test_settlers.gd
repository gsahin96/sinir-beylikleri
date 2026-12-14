extends TestCase
## Birden çok köy, adım 3 (yeni köy): Göçmen, köy hakkı, göç seferi, köy kurma, dolu kare / hak yok, kayıt v14.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## Boş kare arar (köy kurulabilecek).
func _free_tile(s: GameStateData) -> Vector2i:
	var db := real_db()
	for d in range(2, db.world.size_def(db.world.default_single_size).radius() + 1):
		for x in range(-d, d + 1):
			for y in range(-d, d + 1):
				if Villages.is_free_tile(db, s, x, y):
					return Vector2i(x, y)
	return Vector2i(99, 99)


func _state() -> GameStateData:
	var s := new_state(1000.0)
	s.building_levels["konak"] = 10
	s.title_rank = real_db().titles.rank_of("zaim")
	s.troops["gocer"] = 2
	return s


func test_settler_is_trained_at_konak_8() -> void:
	var db := real_db()
	var settlers := Villages.settler_units(db)
	check_eq(settlers.size(), db.civilizations.ids.size(), "her medeniyetin bir göçmeni")
	var unit := db.units[settlers[0]]
	check_eq(Training.training_building(db, unit.id), "konak", "Konak'ta eğitilir")
	var s := new_state()
	s.building_levels["konak"] = 7
	check(not Training.is_unlocked(db, s, unit.id), "Konak 7 yetmez")
	s.building_levels["konak"] = 8
	check(Training.is_unlocked(db, s, unit.id))
	check_eq(Research.check(db, s, unit.id), Research.FAIL_INVALID, "göçmenin donanımı yok")


func test_slots_from_title() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["konak"] = 10
	check_eq(Villages.slots(db, s), 1, "Konak artık hak vermez")
	for rank in db.titles.titles.size():
		s.title_rank = rank
		check_eq(Villages.slots(db, s), int(db.titles.titles[rank]["village_slots"]))


func test_settle_founds_a_new_village() -> void:
	var db := real_db()
	var s := _state()
	var tile := _free_tile(s)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SETTLE, tile.x, tile.y, _troops({"gocer": 2})),
			Expeditions.FAIL_SETTLER_ONLY, "tek göçmen")
	check_eq(Expeditions.send(db, s, Expedition.TYPE_SETTLE, tile.x, tile.y, _troops({"gocer": 1}), 1000.0),
			Expeditions.RESULT_OK)
	check_eq(Villages.check_found(db, s, tile.x, tile.y), Villages.FAIL_NO_SLOT, "yoldaki göç hakkı kullanır")
	var move: Expedition = s.moves[0]
	check_approx(move.end_time - 1000.0, Vector2(tile).length() / 5.0 * 3600.0, 0.01, "Göçmen 5 kare/sa")
	var events := Simulation.advance(db, s, move.end_time)
	check_eq(s.villages.size(), 2)
	var founded := s.village_at(tile.x, tile.y)
	check(founded != null and not founded.capital)
	check_eq(founded.name, "Yeni Köy 2")
	check_eq(founded.building_levels["konak"], db.balance.start_building_levels.get("konak", 0), "yeni oyun gibi")
	check_approx(founded.resources["wood"], float(db.balance.start_resources["wood"]))
	check_eq(s.troops["gocer"], 1, "gönderilen göçmen köye dönüştü")
	check(s.moves.is_empty(), "göçmen dönmez")
	var kinds := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_EXPEDITION)
	check_eq(kinds[0]["result"]["kind"], "founded")


func test_occupied_tile_sends_settler_back() -> void:
	var db := real_db()
	var s := _state()
	var tile := _free_tile(s)
	Expeditions.send(db, s, Expedition.TYPE_SETTLE, tile.x, tile.y, _troops({"gocer": 1}), 1000.0)
	var move: Expedition = s.moves[0]
	var camp := MapSite.new()
	camp.kind = MapSite.KIND_CAMP
	camp.x = tile.x
	camp.y = tile.y
	camp.last = 1000.0
	s.sites[camp.key()] = camp   # kare yolda dolar
	Simulation.advance(db, s, move.end_time)
	check_eq(s.villages.size(), 1, "köy kurulmaz")
	check_eq(s.moves.size(), 1)
	check(s.moves[0].is_return(), "göçmen geri döner")
	Simulation.advance(db, s, s.moves[0].end_time)
	check_eq(s.troops["gocer"], 2)


func test_cannot_settle_on_blocked_or_own_tiles() -> void:
	var db := real_db()
	var s := _state()
	check_eq(Villages.check_found(db, s, 0, 0), Villages.FAIL_TILE_OCCUPIED, "kendi köyü")
	check_eq(Villages.check_found(db, s, 99, 99), Villages.FAIL_TILE_OCCUPIED, "harita dışı")
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		check_eq(Villages.check_found(db, s, site.x, site.y), Villages.FAIL_TILE_OCCUPIED, "yer olan kare")
		break


func test_no_slot_as_sipahi() -> void:
	var db := real_db()
	var s := _state()
	s.title_rank = 0
	var tile := _free_tile(s)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SETTLE, tile.x, tile.y, _troops({"gocer": 1})),
			Villages.FAIL_NO_SLOT)


func test_save_keeps_active_village_and_settle_move() -> void:
	var db := real_db()
	var s := _state()
	var tile := _free_tile(s)
	Expeditions.send(db, s, Expedition.TYPE_SETTLE, tile.x, tile.y, _troops({"gocer": 1}), 1000.0)
	var second := VillageState.create(db, 2, 6, -6, false)
	s.villages.append(second)
	s.active_village = second.id
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(loaded.active_village, second.id)
	check_eq(loaded.moves[0].type, Expedition.TYPE_SETTLE)
