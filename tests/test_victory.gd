extends TestCase
## Oyun planı adım 2: bölgeler, Zafer Puanı birikimi, fetihte devir, tur sonu, kayıt v16; bölgeyi nüfus tutar, ZP köyde
## birikir, mancınık Konak'ı yıkınca silinir (Görkem, 2026-12-16).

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


## Karedeki köyün ya da beylik yerinin biriken ZP'si.
func _vp(s: GameStateData, x: int, y: int) -> float:
	var v := s.any_village_at(x, y)
	if v != null:
		return v.vp
	var site := s.site_at(x, y)
	return site.vp if site != null else 0.0


## İki beylik (5,0) seviye 1 ve (-5,0) seviye 3, bölgeleri kurulu, tur açık. Başkent (0,0) iki merkeze eşit uzaklıkta:
## Doğu bölgesinde (ilk bölge); nüfusu beylikten az.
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
	check_approx(_vp(s, 5, 0), 10.0, 0.001)
	check_approx(_vp(s, -5, 0), 30.0, 0.001)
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
	check_approx(_vp(s, 5, 0), 1.0, 0.001)
	check_approx(Victory.player_vp(s), 0.0, 0.0001, "tabi beylik ZP vermez")


func test_conquest_takes_accumulated_vp() -> void:
	var db := real_db()
	var s := _state()
	Simulation.advance(db, s, 1000.0 + 5.0 * DAY)
	var region := Victory.region_with_center(s, 5, 0)
	check_approx(_vp(s, 5, 0), 5.0, 0.001)
	s.building_levels["konak"] = 10
	var village := Rivals.conquer(db, s, s.sites["5,0"])
	check_approx(Victory.player_vp(s), 5.0, 0.001, "birikmiş ZP fethedene geçer")
	check_approx(Victory.village_vp(s, village), 5.0, 0.001)
	Victory.refresh(db, s)
	check(Victory.is_player_held(s, region), "bölgede artık en kalabalık oyuncu")
	Simulation.advance(db, s, 1000.0 + 7.0 * DAY)
	check_approx(Victory.player_vp(s), 7.0, 0.001, "sonra köylerinde birikir")
	check_approx(Victory.player_vp_per_day(s), 1.0)
	# Başkent de aynı bölgede: 2 günün ZP'si nüfuslara göre paylaşılır.
	var capital_pop := Economy.village_population(db, s.capital())
	var village_pop := Economy.village_population(db, village)
	check_approx(Victory.village_vp(s, s.capital()), 2.0 * capital_pop / (capital_pop + village_pop), 0.001,
			"başkent de nüfusu oranında pay alır")


func test_population_decides_holder() -> void:
	var db := real_db()
	var s := _state()
	var region := Victory.region_at(s, 0, 0)
	Victory.refresh(db, s)
	check_eq(region.holder, Victory.side_of_site(s, s.sites["5,0"]), "beylik daha kalabalık")
	check(not Victory.is_player_held(s, region))
	for i in s.field_levels.size():
		s.field_levels[i] = 5
	Simulation.advance(db, s, 1000.0 + DAY)
	check(Victory.is_player_held(s, region), "köyü daha kalabalık olan bölgeyi alır")
	check_eq(region.population, Economy.village_population(db, s.capital()))
	check_approx(_vp(s, 0, 0), 1.0, 0.01, "Doğu'nun günlük ZP'si köyde birikir")
	check_approx(_vp(s, 5, 0), 0.0, 0.01, "bölgeyi tutmayan beylik biriktirmez")


func test_tie_keeps_holder() -> void:
	var db := real_db()
	var s := _state()
	var region := Victory.region_at(s, 0, 0)
	var target := Rivals.template_population(db, 1)
	var i := 0
	while Economy.village_population(db, s.capital()) < target:
		s.field_levels[i] += 1
		i = (i + 1) % s.field_levels.size()
	check_eq(Economy.village_population(db, s.capital()), target, "nüfuslar eşit")
	region.holder = Victory.side_of_site(s, s.sites["5,0"])
	Victory.refresh(db, s)
	check_eq(region.holder, Victory.side_of_site(s, s.sites["5,0"]), "eşitlikte beylik bırakmaz")
	region.holder = Victory.side_of_player(s, s.player)
	Victory.refresh(db, s)
	check(Victory.is_player_held(s, region), "eşitlikte oyuncu da bırakmaz")


func test_vp_split_by_population_between_villages() -> void:
	var db := real_db()
	var s := _state()
	s.sites.erase("5,0")   # Doğu bölgesinde yalnızca oyuncu
	var second := Villages.add_village(db, s, 3, 0)
	second.field_levels[0] = 3   # nüfus 3 (+ başlangıç binaları)
	Simulation.advance(db, s, 1000.0 + DAY)
	var a := float(Economy.village_population(db, s.capital()))
	var b := float(Economy.village_population(db, second))
	check_approx(s.capital().vp, a / (a + b), 0.001)
	check_approx(second.vp, b / (a + b), 0.001)
	check_approx(Victory.member_vp_per_day(s, second), b / (a + b), 0.001)


func test_team_population_is_summed() -> void:
	var db := real_db()
	var s := _state()
	s.speed = 1
	var other := GameStateData.add_player(db, s, 3, 1, 1000.0)
	other.raid_enabled = false
	other.adventure_next = 0.0
	other.hero_dead = true
	var region := Victory.region_at(s, 0, 0)
	check(Victory.region_at(s, 3, 1) == region, "iki başkent de Doğu bölgesinde")
	var rival_pop := Rivals.template_population(db, 1)
	# İkisi tek başına beylikten az, birlikte çok.
	for j in 6:
		other.villages[0].field_levels[j] = 1
	var i := 0
	while Economy.village_population(db, s.capital()) + Economy.village_population(db, other.villages[0]) <= rival_pop:
		s.field_levels[i] += 1
		i = (i + 1) % s.field_levels.size()
	check(Economy.village_population(db, s.capital()) < rival_pop)
	Victory.refresh(db, s)
	check_eq(region.holder, Victory.side_of_site(s, s.sites["5,0"]), "takımsız: beylik tutar")
	var team := make_team(s, [s.players[0].id, other.id] as Array[int])
	Victory.refresh(db, s)
	check_eq(region.holder, "%s%d" % [Victory.SIDE_ALLIANCE, team.id], "takımın nüfusu toplanır")
	check(Victory.is_player_held(s, region))
	Simulation.advance(db, s, 1000.0 + DAY)
	check_approx(s.capital().vp + other.villages[0].vp, 1.0, 0.001, "ZP üyelerin köylerine paylaşılır")
	check(other.villages[0].vp > 0.0)


## Görkem (2026-12-21): "Demirtaş beyliğinin 1 köyü var yazıyor ama 3 köyü var": sıralamada beyliğin köy sayısı ailesi
## (merkez, kurduğu köyler, aldığı beylikler).
func test_standings_count_rival_family_villages() -> void:
	var db := real_db()
	var s := _state()
	var child := _rival(s, 6, 1, 1, "Yeniköy")
	child.parent = "5,0"
	for row in Victory.standings(db, s):
		if row["kind"] == Victory.HOLDER_RIVAL and row["name"] == "Doğu Beyliği":
			check_eq(int(row["villages"]), 2)
		elif row["kind"] == Victory.HOLDER_PLAYER:
			check_eq(int(row["villages"]), s.villages.size())


func test_catapults_razing_konak_erase_vp() -> void:
	var db := real_db()
	var s := _state()
	var second := Villages.add_village(db, s, 3, 0)
	second.vp = 12.0
	second.building_levels["konak"] = 1
	var previous := s.use_village(second)
	var hit := Siege.building_strike(db, s, Siege.units_for_level(db, 1), "konak")
	s.use_village(previous)
	check_eq(int(hit["after"]), 0)
	check(bool(hit.get("razed", false)), "Konak 0: köy yıkıldı")
	check_approx(float(hit["vp_lost"]), 12.0)
	check_approx(second.vp, 0.0, 0.0001, "ZP silindi")
	# Başkentin Konak'ı 1'in altına inmez, ZP'si kalır.
	s.capital().vp = 7.0
	for building_id: String in s.building_levels:
		if building_id != "konak":
			s.building_levels[building_id] = 0
	s.building_levels["konak"] = 1
	var capital_hit := Siege.building_strike(db, s, 50, "konak")
	check(capital_hit.is_empty(), "başkentte vurulacak bina yok")
	check_eq(int(s.building_levels["konak"]), 1)
	check_approx(s.capital().vp, 7.0)


func test_old_save_moves_region_vp_to_center() -> void:
	var db := real_db()
	var s := _state()
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveCodec.encode(s)))
	d["version"] = 55
	for entry: Dictionary in d["regions"]:
		entry.erase("holder")
		entry["vp"] = 4.0 if int(entry["x"]) == 5 else 9.0
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, s.last, warnings)
	check_approx(loaded.sites["5,0"].vp, 4.0, 0.001)
	check_approx(loaded.sites["-5,0"].vp, 9.0, 0.001)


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
	check_approx(_vp(s, -5, 0), 3.0 * db.victory.round_days, 0.01, "tur sonunda donar")
	check_eq(s.round_result[0]["name"], "Batı Beyliği")
	check(not Victory.player_won(s))
	check_eq(Victory.end_time(db, s), INF)
	Simulation.advance(db, s, end_at + 50000.0)
	check_approx(_vp(s, -5, 0), 3.0 * db.victory.round_days, 0.01)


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
	check_approx(_vp(loaded, -5, 0), 6.0, 0.001)
	check_eq(loaded.regions[1].holder, s.regions[1].holder, "tutan kayıtta")
	check(not loaded.regions[1].shares.is_empty(), "paylar okununca hesaplanır")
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
