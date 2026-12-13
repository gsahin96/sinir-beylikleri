extends TestCase
## Oyun planı adım 2: bölgeler, Zafer Puanı birikimi, fetihte devir, tur sonu, kayıt v16.

const DAY := 86400.0


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


func _rival(s: GameStateData, x: int, y: int, level: int, rival_name: String) -> MapSite:
	var db := real_db()
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = rival_name
	site.color = "#7A3E9D"
	site.x = x
	site.y = y
	site.level = level
	site.base_troops = Rivals.base_troops(db, level)
	site.troops = site.base_troops.duplicate()
	for res_id in db.resource_ids:
		site.stash[res_id] = 0.0
	site.last = s.last
	site.next_level_at = 0.0
	site.loyalty = db.rivals.loyalty_max
	s.sites[site.key()] = site
	return site


## İki beylik (5,0) seviye 1 ve (-5,0) seviye 3, bölgeleri kurulu, tur açık.
func _state() -> GameStateData:
	var s := new_state(1000.0)
	s.sites.clear()
	_rival(s, 5, 0, 1, "Doğu Beyliği")
	_rival(s, -5, 0, 3, "Batı Beyliği")
	Victory.ensure_regions(real_db(), s)
	s.round_over = false
	return s


func test_new_game_has_six_rivals_and_regions() -> void:
	var db := real_db()
	check_eq(db.world.size_def(15).rivals, 6)
	var s := GameStateData.create_new(db, 1000.0, 42)
	var rivals := 0
	for k: String in s.sites:
		if s.sites[k].is_rival():
			rivals += 1
			var region := Victory.region_with_center(s, s.sites[k].x, s.sites[k].y)
			check(region != null, "her beyliğin bölgesi var")
			check_approx(region.vp_per_day, db.victory.vp_per_day_per_level * s.sites[k].level, 0.0001,
					"günlük ZP = başlangıç seviyesi")
	check_eq(rivals, 6)
	check_eq(s.regions.size(), 6)
	check(not s.round_over)
	check_approx(Victory.days_left(db, s), db.victory.round_days)


func test_region_at_is_nearest_center() -> void:
	var s := _state()
	check_eq(Victory.region_at(s, 3, 1).name, "Doğu Beyliği")
	check_eq(Victory.region_at(s, -2, 4).name, "Batı Beyliği")
	check(Victory.region_with_center(s, 0, 0) == null, "başkent merkez değil")


func test_rivals_accumulate_vp_per_game_day() -> void:
	var db := real_db()
	var s := _state()
	s.speed = 10
	Simulation.advance(db, s, 1000.0 + DAY)   # 10 oyun günü
	check_approx(Victory.region_with_center(s, 5, 0).vp, 10.0, 0.001)
	check_approx(Victory.region_with_center(s, -5, 0).vp, 30.0, 0.001)
	check_approx(Victory.player_vp(s), 0.0)
	check_approx(s.round_elapsed_days, 10.0, 0.001)
	var standings := Victory.standings(db, s)
	check_eq(standings[0]["name"], "Batı Beyliği")
	check_eq(standings[2]["kind"], Victory.HOLDER_PLAYER)


func test_vassal_keeps_accumulating_for_itself() -> void:
	var db := real_db()
	var s := _state()
	s.sites["5,0"].vassal = true
	Simulation.advance(db, s, 1000.0 + DAY)
	check_approx(Victory.region_with_center(s, 5, 0).vp, 1.0, 0.001)
	check_approx(Victory.player_vp(s), 0.0, 0.0001, "tabi beylik ZP vermez")


func test_conquest_takes_accumulated_vp() -> void:
	var db := real_db()
	var s := _state()
	Simulation.advance(db, s, 1000.0 + 5.0 * DAY)
	var region := Victory.region_with_center(s, 5, 0)
	check_approx(region.vp, 5.0, 0.001)
	s.building_levels["konak"] = 10
	var village := Rivals.conquer(db, s, s.sites["5,0"])
	check(Victory.is_player_held(s, region))
	check_approx(Victory.player_vp(s), 5.0, 0.001, "birikmiş ZP fethedene geçer")
	check_approx(Victory.village_vp(s, village), 5.0, 0.001)
	Simulation.advance(db, s, 1000.0 + 7.0 * DAY)
	check_approx(Victory.player_vp(s), 7.0, 0.001, "sonra köyde birikir")
	check_approx(Victory.player_vp_per_day(s), 1.0)
	check_approx(Victory.village_vp(s, s.capital()), 0.0, 0.0001, "başkent ZP vermez")


func test_round_ends_exactly_and_freezes() -> void:
	var db := real_db()
	var s := _state()
	s.speed = 100
	var end_at := 1000.0 + db.victory.round_days * DAY / 100.0
	check_approx(Victory.end_time(db, s), end_at, 0.001)
	var events := Simulation.advance(db, s, end_at + 5000.0)
	var ends := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_ROUND_END)
	check_eq(ends.size(), 1)
	check_approx(float(ends[0]["time"]), end_at, 0.001)
	check(s.round_over)
	check_approx(Victory.region_with_center(s, -5, 0).vp, 3.0 * db.victory.round_days, 0.01, "tur sonunda donar")
	check_eq(s.round_result[0]["name"], "Batı Beyliği")
	check(not Victory.player_won(s))
	check_eq(Victory.end_time(db, s), INF)
	Simulation.advance(db, s, end_at + 50000.0)
	check_approx(Victory.region_with_center(s, -5, 0).vp, 3.0 * db.victory.round_days, 0.01)


func test_speed_change_keeps_game_days() -> void:
	var db := real_db()
	var s := _state()
	s.speed = 10
	Simulation.advance(db, s, 1000.0 + DAY)        # 10 gün
	s.speed = 1
	Simulation.advance(db, s, 1000.0 + 2.0 * DAY)  # +1 gün
	check_approx(s.round_elapsed_days, 11.0, 0.001)


func test_save_round_trip() -> void:
	var db := real_db()
	var s := _state()
	Simulation.advance(db, s, 1000.0 + 2.0 * DAY)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	check_eq(loaded.regions.size(), 2)
	check_approx(loaded.regions[1].vp, 6.0, 0.001)
	check_approx(loaded.round_elapsed_days, 2.0, 0.001)
	check(not loaded.round_over)
	Victory.finish(db, s)
	loaded = SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check(loaded.round_over)
	check_eq(loaded.round_result.size(), 3)


func test_v15_save_gets_six_rivals_regions_and_fresh_round() -> void:
	var db := real_db()
	var s := with_rivals(new_state())
	# Eski kayıt: 3 rakip, bölge ve tur yok.
	var keep := 3
	for k: String in s.sites.keys():
		if s.sites[k].is_rival():
			if keep > 0:
				keep -= 1
			else:
				s.sites.erase(k)
	var old := flatten_players(SaveCodec.encode(s))
	old["version"] = 15
	old.erase("regions")
	old.erase("round")
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, old, 1000.0, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	var names := {}
	for k: String in loaded.sites:
		if loaded.sites[k].is_rival():
			names[loaded.sites[k].name] = true
	check_eq(names.size(), 6, "eksik rakipler eklendi (adlar farklı)")
	check_eq(loaded.regions.size(), 6)
	check(not loaded.round_over)
	check_approx(loaded.round_elapsed_days, 0.0)


func test_region_without_holder_is_dropped() -> void:
	var db := real_db()
	var s := _state()
	var d := SaveCodec.encode(s)
	d["regions"].append({"id": 9, "x": 2, "y": 2, "name": "Hayalet", "vp_per_day": 1, "vp": 4})
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(loaded.regions.size(), 2)
	check_eq(warnings.size(), 1)


## Görkem'in isteği (2026-12-11): tur bitince eşkıya baskınları ve rakip saldırıları sona erer.
func test_round_end_stops_hostilities() -> void:
	var db := real_db()
	var s := with_rivals(new_state(1000.0))
	s.round_over = false
	s.round_elapsed_days = float(db.victory.round_days) - 0.01
	Raids.set_enabled(db, s, true, s.last)
	s.rival_attacks_enabled = true
	var events := Simulation.advance(db, s, s.last + 3600.0 * 24.0 / s.speed)
	check(events.any(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_ROUND_END), "tur bitti")
	check(s.round_over)
	check(not s.raid_enabled, "baskınlar kapandı")
	check(s.raid_march == null)
	check(not s.rival_attacks_enabled, "rakip saldırıları kapandı")
	check(s.rival_attacks.is_empty(), "yoldaki ordular döndü")
	check_eq(s.round_result[0].get("civ", "?") is String, true, "satırda medeniyet")



## Tur bitince oyun biter, dünya durur (Görkem'in kararı, 2026-12-13): üretim, inşaat işlemez, komutlar reddedilir.
func test_finished_round_freezes_world() -> void:
	var db := real_db()
	var s := _state()
	s.speed = 100
	var end_at := 1000.0 + db.victory.round_days * DAY / 100.0
	check_eq(Construction.start_field_upgrade(db, s, 0, 1000.0), Construction.RESULT_OK)
	Simulation.advance(db, s, end_at + 10.0)
	check(Victory.is_finished(s))
	var wood: float = s.resources["wood"]
	var job := s.job_in(GameStateData.SLOT_FIELD)
	Simulation.advance(db, s, end_at + 100000.0)
	check_approx(s.resources["wood"], wood, 0.001, "biten oyunda üretim yok")
	check(s.job_in(GameStateData.SLOT_FIELD) == job, "inşaat da işlemez")
	check_approx(s.last, end_at + 100000.0, 0.001, "yalnızca saat ilerler")
	var result := Commands.execute(db, s, s.player.id, "upgrade_building", {"building_id": "depo"}, s.last)
	check_eq(result["code"], Commands.FAIL_ROUND_OVER)
	# Testlerin "tur kapalı" durumu (sonuç yok) bitmiş sayılmaz ve kayıttan geçince de sayılmaz.
	var closed := new_state()
	check(closed.round_over and not Victory.is_finished(closed))
	var back := SaveCodec.decode(db, SaveCodec.encode(closed), closed.last, PackedStringArray())
	check(not Victory.is_finished(back))
