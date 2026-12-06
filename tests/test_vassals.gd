extends TestCase
## Tabi etme (Adım 3): hak sayısı, zaferde tabi olma / hak yok, donan büyüme ve saldırılar, haraç,
## hedef olamama, isyan (uyarı, güç kuralı), serbest bırakma, kayıt v11.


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
		site.stash[res_id] = 0.0
	site.last = s.last
	site.next_level_at = s.last + Rivals.level_up_seconds(db, level, s.speed)
	site.next_attack_at = s.last + 1.0e7
	s.sites[site.key()] = site
	return site


## Elçilik 3 (1 hak), (5,0)'da S3 rakip, köyde 200 Kılıç Ustası.
func _state() -> Array:
	var s := new_state(1000.0)
	s.sites.clear()
	s.building_levels["elcilik"] = 3
	s.troops["kilic"] = 200
	var site := _rival(s, 5, 0, 3)
	return [s, site]


func _conquer(s: GameStateData) -> Dictionary:
	var db := real_db()
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 5, 0, _troops({"kilic": 200}), s.last)
	Simulation.advance(db, s, s.moves[0].end_time)
	return s.reports[0]


func test_slots_from_embassy() -> void:
	var db := real_db()
	var s := new_state()
	for pair: Array in [[1, 0], [3, 1], [6, 2], [9, 3], [10, 3]]:
		s.building_levels["elcilik"] = pair[0]
		check_eq(Rivals.vassal_slots(db, s), pair[1], "Elçilik %d" % pair[0])
	s.building_levels["elcilik"] = 0
	s.building_levels["konak"] = 10
	check_eq(Rivals.vassal_slots(db, s), 0, "Konak artık tabiiyet hakkı vermez")


func test_victory_subjugates_with_free_slot() -> void:
	var pair := _state()
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	var report := _conquer(s)
	check(report["win"])
	check_eq(report.get("vassal", ""), "vassal", "raporda tabi oldu")
	check(site.vassal)
	check(site.rebellion_check_at > s.last, "isyan kontrolü kurulur")


func test_victory_without_slot_only_plunders() -> void:
	var pair := _state()
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	s.building_levels["elcilik"] = 2
	var report := _conquer(s)
	check(report["win"])
	check_eq(report.get("vassal", ""), "no_slot")
	check(not site.vassal)


func test_vassal_is_frozen_and_peaceful() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	s.rival_attacks_enabled = true
	_conquer(s)
	s.troops["kilic"] = 1000   # isyan etmesin
	var level := site.level
	var events := Simulation.advance(db, s, s.last + 2000.0 * 3600.0)
	check_eq(site.level, level, "seviye donar")
	check(s.rival_attacks.is_empty(), "saldırmaz")
	for e in events:
		check(e["type"] != Simulation.EVENT_RIVAL and e["type"] != Simulation.EVENT_RIVAL_ATTACK, "büyüme/saldırı olayı yok")


func test_tribute_adds_to_production() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var before := Economy.production_per_hour(db, s)
	_conquer(s)
	s.speed = 10
	var after := Economy.production_per_hour(db, s)
	s.speed = 1
	var base := Economy.production_per_hour(db, s)
	for res_id in db.resource_ids:
		check_approx(base[res_id] - before[res_id], 8.0 * 3.0, 0.001, "haraç 8 × seviye (%s)" % res_id)
	check_approx(after["wood"] - before["wood"] * 10.0, 8.0 * 3.0 * 10.0, 0.01, "haraç × hız")


func test_vassal_cannot_be_targeted() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	_conquer(s)
	s.troops["kilic"] = 10
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 5, 0, _troops({"kilic": 5})), Expeditions.FAIL_VASSAL)


func test_subjugation_recalls_marching_army() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	var army := Expedition.new()
	army.type = Expedition.TYPE_RIVAL_ATTACK
	army.x = 5
	army.y = 0
	army.troops = _troops({"mizrakci": 4})
	army.start_time = 1000.0
	army.end_time = 1.0e9
	s.rival_attacks.append(army)
	site.troops = {}
	check(Rivals.subjugate(db, s, site, 1000.0))
	check(s.rival_attacks.is_empty(), "yoldaki ordu geri çekilir")
	check_eq(site.troops, _troops({"mizrakci": 4}))


func test_weak_player_gets_warning_then_rebellion() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	_conquer(s)
	# Ordu dönünce köydeki gücü sıfırla: oyuncu tabi beylikten zayıf.
	Simulation.advance(db, s, s.moves[0].end_time)
	s.troops.clear()
	var check_at := site.rebellion_check_at
	var warn_at := check_at - db.rivals.rebellion_warning_hours * 3600.0
	var events := Simulation.advance(db, s, warn_at + 1.0)
	var kinds: Array[String] = []
	for e in events:
		if e["type"] == Simulation.EVENT_VASSAL:
			kinds.append(e["result"]["kind"])
	check_eq(kinds, ["unrest"] as Array[String], "kontrolden 12 saat önce huzursuz uyarısı")
	events = Simulation.advance(db, s, check_at + 1.0)
	kinds.clear()
	for e in events:
		if e["type"] == Simulation.EVENT_VASSAL:
			kinds.append(e["result"]["kind"])
	check_eq(kinds, ["rebelled"] as Array[String], "isyan")
	check(not site.vassal, "yeniden rakip")
	check(site.next_level_at > check_at and site.next_attack_at > check_at, "büyüme ve saldırılar yeniden kurulur")
	check_eq(s.reports[0]["kind"], Expeditions.REPORT_REBELLION)
	check_approx(Rivals.tribute_per_hour(db, s), 0.0, 0.0001, "haraç kesilir")


func test_strong_player_keeps_vassal() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	_conquer(s)
	var first_check := site.rebellion_check_at
	var events := Simulation.advance(db, s, first_check + 1.0)
	for e in events:
		check(e["type"] != Simulation.EVENT_VASSAL, "güçlü oyuncuya uyarı/isyan yok")
	check(site.vassal)
	check_approx(site.rebellion_check_at, first_check + Rivals.rebellion_check_seconds(db, s), 0.01, "kontrol ileri kayar")


func test_release_makes_rival_again() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	_conquer(s)
	Rivals.release(db, s, site, s.last)
	check(not site.vassal)
	check_eq(Rivals.vassal_count(s), 0, "hak boşalır")
	check(site.next_level_at > s.last)
	check(site.next_attack_at > s.last)


func test_save_roundtrip_keeps_vassal() -> void:
	var db := real_db()
	var pair := _state()
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	_conquer(s)
	site.rebellion_warned = true
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check(warnings.is_empty(), str(warnings))
	var back := loaded.site_at(5, 0)
	check(back.vassal)
	check(back.rebellion_warned)
	check_approx(back.rebellion_check_at, site.rebellion_check_at, 0.01)
