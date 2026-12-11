extends TestCase
## Birden çok köy, adım 4 (fetih): Subaşı, köy hakkı, sadakat düşüşü ve toparlanması, beyliğin köye dönüşmesi,
## kayıt v15.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


func _rival(s: GameStateData, x: int, y: int, level: int) -> MapSite:
	var db := real_db()
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	site.color = "#7A3E9D"
	site.x = x
	site.y = y
	site.level = level
	site.base_troops = Rivals.base_troops(db, level)
	site.troops = site.base_troops.duplicate()
	for res_id in db.resource_ids:
		site.stash[res_id] = 500.0
	site.last = s.last
	site.next_level_at = 0.0   # bu testlerde seviye atlamasın
	site.loyalty = db.rivals.loyalty_max
	s.sites[site.key()] = site
	return site


## Konak 10, Zaim unvanı (iki köy hakkı), güçlü atlı ordu ve Subaşılar.
func _state() -> GameStateData:
	var s := new_state(1000.0)
	s.sites.clear()
	s.building_levels["konak"] = 10
	s.title_rank = real_db().titles.rank_of("zaim")
	s.troops["akinci"] = 60
	s.troops["subasi"] = 3
	return s


func _army(subasi: int) -> Dictionary[String, int]:
	return _troops({"akinci": 50, "subasi": subasi})


## Seferi gönderir ve varışına kadar ilerletir.
func _attack(s: GameStateData, site: MapSite, troops: Dictionary[String, int]) -> Array[Dictionary]:
	var db := real_db()
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, site.x, site.y, troops, s.last), Expeditions.RESULT_OK)
	var move: Expedition = s.moves[s.moves.size() - 1]
	return Simulation.advance(db, s, move.end_time)


## Köyün depo kapasitesi.
func _capacity(s: GameStateData, v: VillageState, res_id: String) -> float:
	var previous := s.use_village(v)
	var cap := float(Economy.capacity(real_db(), s, res_id))
	s.use_village(previous)
	return cap


func _expedition_results(events: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for e in events:
		if e["type"] == Simulation.EVENT_EXPEDITION:
			result.append(e["result"])
	return result


func test_subasi_is_trained_at_konak_10_and_kisla_5() -> void:
	var db := real_db()
	check_eq(Rivals.conqueror_units(db), ["subasi", "legatus", "godi", "daikan"] as Array[String], "her medeniyetin fetih birimi")
	check_eq(Training.training_building(db, "subasi"), "konak", "Konak'ta eğitilir")
	check(not Training.units_trained_at(db, "kisla").has("subasi"), "Kışla yalnızca gereksinim")
	var s := new_state()
	s.building_levels["konak"] = 10
	s.building_levels["kisla"] = 4
	check(not Training.is_unlocked(db, s, "subasi"), "Kışla 4 yetmez")
	s.building_levels["kisla"] = 5
	check(not Training.is_unlocked(db, s, "subasi"), "Alaybeyi unvanı gerekir")
	check_eq(Training.missing_title(db, s, "subasi"), "alaybeyi")
	s.title_rank = db.titles.rank_of("alaybeyi")
	check(Training.is_unlocked(db, s, "subasi"))
	check_eq(Research.check(db, s, "subasi"), Research.FAIL_INVALID, "Subaşı'nın donanımı yok")


## Görkem'in kararı (2026-12-10): fetih köy hakkı istemez, fethedilen köy hakkı kullanmaz (hakkı Göçerle dolduran
## oyuncu bölge alamıyor, bölgesiz unvan/hak da alamıyordu).
func test_sending_subasi_needs_no_village_slot() -> void:
	var db := real_db()
	var s := _state()
	_rival(s, 5, 0, 1)
	s.title_rank = 0   # tek hak, başkent kullanıyor
	check_eq(Villages.used(db, s), Villages.slots(db, s), "haklar dolu")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 5, 0, _army(1)), Expeditions.RESULT_OK,
			"Subaşı'lı saldırı hak istemez")
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 5, 0, _army(1), 1000.0), Expeditions.RESULT_OK)
	check_eq(Villages.used(db, s), 1, "yoldaki fetih hak tutmaz")
	check_eq(Villages.check_found(db, s, 0, 5), Villages.FAIL_NO_SLOT, "Göçer yine hakla sınırlı")


func test_win_with_subasi_drops_loyalty_instead_of_vassal() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 1)
	var events := _attack(s, site, _army(1))
	var report: Dictionary = s.reports[0]
	check(report["win"])
	check(not site.vassal, "Subaşı varken tabi edilmez")
	check(not report.has("vassal"))
	var conquest: Dictionary = report["conquest"]
	check_eq(conquest["result"], "dropped")
	check_eq(conquest["before"], 100)
	check(conquest["after"] >= 70 and conquest["after"] <= 80, "tek Subaşı 20–30 düşürür (%d)" % conquest["after"])
	check_approx(site.loyalty, float(conquest["after"]))
	check(s.sites.has(site.key()), "beylik yerinde")
	check_eq(_expedition_results(events).size(), 1, "fetih olayı yok")
	var back: Expedition = s.moves[0]
	check_eq(back.troops.get("subasi", 0), 1, "Subaşı döner")


func test_more_subasi_drop_more() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 1)
	_attack(s, site, _army(3))
	var after: int = s.reports[0]["conquest"]["after"]
	check(after >= 10 and after <= 40, "üç Subaşı 60–90 düşürür (%d)" % after)


func test_lost_battle_does_not_drop_loyalty() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3)
	_attack(s, site, _troops({"subasi": 1}))
	check(not s.reports[0]["win"])
	check(not s.reports[0].has("conquest"))
	check_approx(site.loyalty, db.rivals.loyalty_max)


func test_loyalty_regenerates_per_game_hour() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 1)
	site.loyalty = 40.0
	s.speed = 10
	World.update_site(db, s, site, s.last + 3600.0)
	check_approx(site.loyalty, 40.0 + db.rivals.loyalty_regen_per_hour * 10.0, 0.001, "×10 hızda gerçek saatte +10")
	World.update_site(db, s, site, s.last + 100.0 * 3600.0)
	check_approx(site.loyalty, db.rivals.loyalty_max, 0.001, "üst sınır")


func test_zero_loyalty_conquers_rival_into_village() -> void:
	var db := real_db()
	var s := _state()
	s.troops["mizrakci"] = 0
	var site := _rival(s, 5, 0, 4)
	site.troops.clear()   # savunmasız (yalnızca sur)
	site.loyalty = 15.0
	var rival_army := Expedition.new()
	rival_army.type = Expedition.TYPE_RIVAL_ATTACK
	rival_army.x = 5
	rival_army.y = 0
	rival_army.troops = _troops({"mizrakci": 5})
	rival_army.end_time = 1.0e9
	s.rival_attacks.append(rival_army)
	var events := _attack(s, site, _army(2))
	var results := _expedition_results(events)
	check_eq(results.size(), 2, "rapor + fetih")
	check_eq(results[1]["kind"], "conquered")
	var report: Dictionary = s.reports[0]
	check_eq(report["conquest"]["result"], "conquered")
	check_eq(report["conquest"]["after"], 0)
	check(not s.sites.has(site.key()), "beylik haritadan kalktı")
	check(s.rival_attacks.is_empty(), "yoldaki ordusu dağıldı")
	var village := s.village_at(5, 0)
	check(village != null and not village.capital)
	check_eq(report["conquest"]["village"], village.id)
	check_eq(village.name, "Deneme Beyliği")
	check_eq(village.field_levels[0], 4, "araziler beylik seviyesi")
	check_eq(village.building_levels["konak"], 3, "Konak 4 − 1")
	check_eq(village.building_levels["sur"], 3, "Sur 4 − 1")
	check_eq(village.building_levels["depo"], 4)
	check_eq(village.building_levels["ambar"], 4)
	check_eq(village.building_levels["kisla"], 2, "tavan(0,5 × 4)")
	check_eq(Combat.total(village.troops), 0, "birlik yok")
	check_approx(village.resources["wood"], minf(_capacity(s, village, "wood"), floorf(site.stash["wood"])), 0.001,
			"kalan ganimet")
	check_eq(s.troops["subasi"], 1, "gönderilen iki Subaşı harcandı")
	var back: Expedition = s.moves[0]
	check_eq(back.troops.get("subasi", 0), 0, "Subaşı dönmez")
	check_eq(back.troops.get("akinci", 0), 50 - int(report["lost"].get("akinci", 0)), "diğerleri döner")
	check_eq(back.from_village, s.capital().id, "çıkış köyüne")


func test_konak_does_not_drop_below_start_level() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 1)
	var village := Rivals.conquer(db, s, site)
	check_eq(village.building_levels["konak"], db.balance.start_building_levels.get("konak", 0))
	check_eq(village.building_levels["sur"], 0)
	check_eq(village.field_levels[17], 1)


func test_conquest_with_full_slots_does_not_use_a_slot() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 1)
	site.loyalty = 10.0
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 5, 0, _army(1), 1000.0), Expeditions.RESULT_OK)
	# Yoldayken haklar dolar (Göçerle kurulmuş bir köy).
	s.villages.append(VillageState.create(db, 2, 0, 5, false))
	s.title_rank = db.titles.rank_of("zaim")
	check_eq(Villages.used(db, s), Villages.slots(db, s), "haklar dolu")
	Simulation.advance(db, s, s.moves[0].end_time)
	check_eq(s.reports[0]["conquest"]["result"], "conquered", "hak dolu olsa da fethedilir")
	check(not s.sites.has(site.key()))
	check_eq(s.villages.size(), 3)
	var won := s.village_at(5, 0)
	check(won.conquered)
	check_eq(Villages.used(db, s), 2, "fethedilen köy hak kullanmaz")


func test_old_save_marks_villages_at_region_centers_as_conquered() -> void:
	var db := real_db()
	var s := with_rivals(new_state(1000.0))
	var site: MapSite = null
	for k: String in s.sites:
		if s.sites[k].is_rival():
			site = s.sites[k]
			break
	var won := Rivals.conquer(db, s, site)
	check(won.conquered)
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveCodec.encode(s)))
	for v: Dictionary in d["players"][0]["villages"]:
		v.erase("conquered")   # işaretten önceki kayıt
	var loaded := SaveCodec.decode(db, d, 1000.0, PackedStringArray())
	check(loaded.village_by_id(won.id).conquered, "bölge merkezindeki köy fethedilmiş sayılır")
	check(not loaded.capital().conquered, "başkent değil")


func test_save_round_trip_keeps_loyalty_and_fills_missing() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 2)
	site.loyalty = 37.5
	check(SaveCodec.CURRENT_VERSION >= 15, "v15 veya sonrası")
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	check_approx(loaded.sites[site.key()].loyalty, 37.5)
	var old := flatten_players(SaveCodec.encode(s))
	old["version"] = 14
	old["sites"][site.key()].erase("loyalty")
	loaded = SaveCodec.decode(db, old, 1000.0, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	check_approx(loaded.sites[site.key()].loyalty, db.rivals.loyalty_max, 0.0001, "eski kayıtta tam sadakat")


func test_generated_rivals_start_loyal() -> void:
	var db := real_db()
	var s := with_rivals(new_state())
	for k: String in s.sites:
		if s.sites[k].is_rival():
			check_approx(s.sites[k].loyalty, db.rivals.loyalty_max)
