extends TestCase
## Birden çok köy, adım 1 (çekirdek ayrımı): bağlam köyü, köy başına simülasyon (biriktirme, inşaat,
## eğitim, vali, açlık), başkente bağlı tüketim/bonuslar, kayıt v12 ve göç, okumada köy doğrulaması.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## İkinci köy (başkent değil) ekler; bağlam değişmez.
func _add_village(s: GameStateData, x: int, y: int) -> VillageState:
	var v := VillageState.create(real_db(), s.villages.size() + 1, x, y, false)
	v.name = "İkinci Köy"
	for animal: String in v.herd:
		v.herd[animal] = 0.0   # sürü yok (new_state gibi): açlık önce hayvanları öldürür, tahıl sayıları değişir
	s.villages.append(v)
	return v


func test_new_game_has_one_capital_in_context() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(s.villages.size(), 1)
	var v := s.villages[0]
	check(v.capital)
	check_eq(Vector2i(v.x, v.y), Vector2i.ZERO)
	check(s.village == v, "bağlam başkent")
	check_eq(s.village_name, db.balance.start_village_name)
	check_eq(s.resources["wood"], float(db.balance.start_resources["wood"]))


func test_context_redirects_village_fields() -> void:
	var s := new_state()
	var second := _add_village(s, 3, 3)
	s.resources["wood"] = 1.0
	var previous := s.use_village(second)
	check_eq(s.resources["wood"], 750.0, "ikinci köyün kendi kaynakları")
	s.troops["mizrakci"] = 7
	s.use_village(previous)
	check_eq(s.troops["mizrakci"], 0, "başkentin birlikleri ayrı")
	check_eq(second.troops["mizrakci"], 7)
	check_eq(s.capital().resources["wood"], 1.0)


func test_each_village_accumulates_its_own_production() -> void:
	var db := real_db()
	var s := new_state()
	var second := _add_village(s, 3, 3)
	second.field_levels[0] = 5   # bir Ormanlık 5
	var capital_rate: float = Economy.production_per_hour(db, s)["wood"]
	s.use_village(second)
	var second_rate: float = Economy.production_per_hour(db, s)["wood"]
	s.use_village(s.capital())
	check(second_rate > capital_rate)
	Simulation.advance(db, s, 1000.0 + 1800.0)   # yarım saat (depo 800'e dolmasın)
	check_approx(s.capital().resources["wood"], 750.0 + capital_rate / 2.0, 0.01)
	check_approx(second.resources["wood"], 750.0 + second_rate / 2.0, 0.01)
	check(s.village == s.capital(), "bağlam geri konur")


func test_construction_completes_in_its_village() -> void:
	var db := real_db()
	var s := new_state()
	var second := _add_village(s, 3, 3)
	s.use_village(second)
	check_eq(Construction.start_building_upgrade(db, s, "depo", 1000.0), Construction.RESULT_OK)
	s.use_village(s.capital())
	var end_time: float = second.queue[GameStateData.SLOT_VILLAGE].end_time
	var events := Simulation.advance(db, s, end_time + 1.0)
	check_eq(second.building_levels["depo"], 1, "ikinci köyde tamamlanır")
	check_eq(s.capital().building_levels["depo"], 0, "başkent değişmez")
	var finished := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_CONSTRUCTION_FINISHED)
	check_eq(finished.size(), 1)
	check_eq(finished[0]["village"], second.id, "olayda köy kimliği")


func test_training_delivers_to_its_village() -> void:
	var db := real_db()
	var s := new_state()
	var second := _add_village(s, 3, 3)
	second.building_levels["kisla"] = 1
	second.building_levels["konak"] = 3
	s.use_village(second)
	check_eq(Training.start(db, s, "mizrakci", 2, 1000.0), Training.RESULT_OK)
	s.use_village(s.capital())
	Simulation.advance(db, s, 1000.0 + 3.0 * 3600.0)
	check_eq(second.troops["mizrakci"], 2)
	check_eq(s.capital().troops["mizrakci"], 0)


func test_governor_acts_per_village() -> void:
	var db := real_db()
	var s := new_state()
	var second := _add_village(s, 3, 3)
	s.use_village(second)
	Governor.appoint(db, s)
	Governor.add(db, s, PlanItem.for_building("depo"))
	s.use_village(s.capital())
	Simulation.advance(db, s, 1001.0)
	check(second.queue.has(GameStateData.SLOT_VILLAGE), "vali ikinci köyde inşaatı başlatır")
	check(not s.capital().queue.has(GameStateData.SLOT_VILLAGE))


func test_starvation_is_per_village() -> void:
	var db := real_db()
	var s := new_state()
	var second := _add_village(s, 3, 3)
	second.resources["crop"] = 0.0
	second.troops["mizrakci"] = 200
	s.capital().troops["mizrakci"] = 5
	Simulation.advance(db, s, 1000.0 + 3600.0)
	check(second.troops["mizrakci"] < 200, "aç köyden birlik ayrılır")
	check_eq(s.capital().troops["mizrakci"], 5, "başkent etkilenmez")


func test_moves_and_hero_upkeep_belong_to_capital() -> void:
	var db := real_db()
	var s := with_hero(new_state())
	var second := _add_village(s, 3, 3)
	var move := Expedition.new()
	move.type = Expedition.TYPE_ATTACK
	move.troops = _troops({"mizrakci": 10})
	move.end_time = 1.0e9
	s.moves.append(move)
	var capital_upkeep := Economy.army_upkeep(db, s)
	s.use_village(second)
	var second_upkeep := Economy.army_upkeep(db, s)
	s.use_village(s.capital())
	check_approx(capital_upkeep, 10.0 + db.hero.upkeep, 0.001, "başkent: sefer + kahraman")
	check_approx(second_upkeep, 0.0, 0.001, "ikinci köy: yalnız kendi birlikleri")


func test_player_power_counts_all_villages() -> void:
	var db := real_db()
	var s := new_state()
	var second := _add_village(s, 3, 3)
	s.capital().troops["kilic"] = 2
	second.troops["kilic"] = 3
	check_approx(Rivals.player_power(db, s), 5.0 * db.units["kilic"].attack, 0.001)


# --- Kayıt ---

func test_save_round_trip_with_two_villages() -> void:
	var db := real_db()
	var s := new_state()
	var second := _add_village(s, 3, -2)
	second.resources["iron"] = 123.0
	second.building_levels["depo"] = 4
	second.troops["kilic"] = 9
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(loaded.villages.size(), 2)
	var back := loaded.village_by_id(second.id)
	check(back != null and not back.capital)
	check_eq(back.name, "İkinci Köy")
	check_eq(Vector2i(back.x, back.y), Vector2i(3, -2))
	check_approx(back.resources["iron"], 123.0)
	check_eq(back.building_levels["depo"], 4)
	check_eq(back.troops["kilic"], 9)
	check(loaded.village == loaded.capital(), "okumadan sonra bağlam başkent")


func test_v11_save_becomes_single_capital_village() -> void:
	var db := real_db()
	var s := new_state()
	s.village_name = "Kızılöz"
	s.resources["clay"] = 321.0
	s.field_levels[3] = 6
	s.building_levels["sur"] = 2
	s.troops["mizrakci"] = 4
	s.starvation = 12.5
	var d := flatten_villages(SaveCodec.encode(s))
	d["version"] = 11
	check(d.has("resources") and not d.has("villages"), "gerçek v11 biçimi")
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1000.0, warnings)
	check(warnings.is_empty(), "göç uyarısız: %s" % warnings)
	check_eq(loaded.villages.size(), 1)
	var v := loaded.villages[0]
	check(v.capital)
	check_eq(v.name, "Kızılöz")
	check_approx(v.resources["clay"], 321.0)
	check_eq(v.field_levels[3], 6)
	check_eq(v.building_levels["sur"], 2)
	check_eq(v.troops["mizrakci"], 4)
	check_approx(v.starvation, 12.5)
	check_eq(SaveCodec.encode(loaded)["version"], SaveCodec.CURRENT_VERSION)


func test_decode_validates_villages() -> void:
	var db := real_db()
	var s := new_state()
	_add_village(s, 3, 3)
	var d := SaveCodec.encode(s)
	var list: Array = d["players"][0]["villages"]
	var copy: Dictionary = (list[1] as Dictionary).duplicate(true)
	list.append(copy)   # aynı kimlik ve kare: atılır
	for v: Dictionary in list:
		v["capital"] = false   # başkent yok: ilk köy başkent olur
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(loaded.villages.size(), 2, "yinelenen köy atılır")
	check(not warnings.is_empty())
	check(loaded.villages[0].capital and not loaded.villages[1].capital, "tam olarak bir başkent")


func test_missing_villages_fall_back_to_start_village() -> void:
	var db := real_db()
	var d := SaveCodec.encode(new_state())
	d["players"][0]["villages"] = []
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(loaded.villages.size(), 1)
	check(loaded.villages[0].capital)
	check(not warnings.is_empty())
