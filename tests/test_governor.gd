extends TestCase
## Vali: atama, sıra uzunluğu, sıraya ekleme (öngörülen seviyeler ve gereksinimler), en ucuz yapılabilen,
## kaynak yetince otomatik başlama (çevrimdışı dahil), sıradan düşme ve kayıt v6.


## Vali atanmış, hız ×1 durum.
func _state() -> GameStateData:
	var s := new_state(1000.0)
	Governor.appoint(real_db(), s)
	return s


func test_appoint_dismiss_and_limit() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	check_eq(Governor.building(db).id, "konak", "vali Merkez Konak'tan atanır")
	check_eq(Governor.check_add(db, s, PlanItem.for_building("depo")), Governor.FAIL_NOT_APPOINTED)
	check(Governor.appoint(db, s), "atandı")
	check(not Governor.appoint(db, s), "zaten atanmış")
	check_eq(Governor.plan_limit(db, s), 2, "Konak 1: 2 + taban(1/2)")
	s.building_levels["konak"] = 4
	check_eq(Governor.plan_limit(db, s), 4, "Konak 4: 2 + 2")
	s.building_levels["konak"] = 10
	check_eq(Governor.plan_limit(db, s), 7)
	Governor.add(db, s, PlanItem.for_building("depo"))
	check(Governor.dismiss(s), "görevden alındı")
	check(s.plan.is_empty(), "sıra temizlenir")
	check(not Governor.is_appointed(s))


func test_target_levels_follow_queue_and_plan() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["konak"] = 4  # sıra 4
	Construction.start_building_upgrade(db, s, "depo", 1000.0)  # → 1
	var first := PlanItem.for_building("depo")
	var second := PlanItem.for_building("depo")
	var other := PlanItem.for_building("siginak")
	check_eq(Governor.add(db, s, first), Governor.RESULT_OK)
	check_eq(Governor.add(db, s, other), Governor.RESULT_OK)
	check_eq(Governor.add(db, s, second), Governor.RESULT_OK)
	check_eq(Governor.target_level(s, first), 2, "süren inşaat 1'e, ilk sıra 2'ye")
	check_eq(Governor.target_level(s, second), 3)
	check_eq(Governor.target_level(s, other), 1)
	check(Governor.remove(s, GameStateData.SLOT_VILLAGE, 0), "ilk depoyu çıkar")
	check_eq(Governor.target_level(s, second), 2, "hedef seviye sıradaki konumdan hesaplanır")


func test_requirements_use_projected_levels() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["konak"] = 2  # sıra 3; Kışla Konak 3 ister
	check_eq(Governor.check_add(db, s, PlanItem.for_building("kisla")), Governor.FAIL_REQUIREMENTS)
	Governor.add(db, s, PlanItem.for_building("konak"))
	check_eq(Governor.check_add(db, s, PlanItem.for_building("kisla")), Governor.RESULT_OK,
			"sıradaki Konak 3 gereksinimi karşılar")
	# Arazi gereksinimi: Değirmen bir Tarla 5 + Konak 5 ister.
	s.building_levels["konak"] = 5
	s.field_levels[1] = 4
	check_eq(Governor.check_add(db, s, PlanItem.for_building("degirmen")), Governor.FAIL_REQUIREMENTS)
	Governor.add(db, s, PlanItem.for_field(1))
	check_eq(Governor.check_add(db, s, PlanItem.for_building("degirmen")), Governor.RESULT_OK,
			"arazi sırasındaki Tarla 5 de sayılır")


func test_plan_full_and_max_level() -> void:
	var db := real_db()
	var s := _state()
	Governor.add(db, s, PlanItem.for_building("depo"))
	Governor.add(db, s, PlanItem.for_building("ambar"))
	check_eq(Governor.check_add(db, s, PlanItem.for_building("siginak")), Governor.FAIL_PLAN_FULL, "Konak 1: 2 iş")
	check_eq(Governor.check_add(db, s, PlanItem.for_field(0)), Governor.RESULT_OK, "arazi sırası ayrı")
	s.field_levels[3] = 9
	check_eq(Governor.add(db, s, PlanItem.for_field(3)), Governor.RESULT_OK, "→ 10")
	check_eq(Governor.check_add(db, s, PlanItem.for_field(3)), Governor.FAIL_MAX_LEVEL, "sıradakiyle 10'a ulaşıyor")
	check_eq(Governor.add(db, s, PlanItem.for_field(0)), Governor.RESULT_OK)
	check_eq(Governor.check_add(db, s, PlanItem.for_field(5)), Governor.FAIL_PLAN_FULL, "arazi sırası da 2 iş")


func test_next_item_starts_when_slot_frees() -> void:
	var db := real_db()
	var s := _state()
	Construction.start_building_upgrade(db, s, "depo", 1000.0)
	var depo_end: float = s.job_in(GameStateData.SLOT_VILLAGE).end_time
	Governor.add(db, s, PlanItem.for_building("ambar"))
	Simulation.advance(db, s, depo_end + 1.0)
	var job := s.job_in(GameStateData.SLOT_VILLAGE)
	check(job != null and job.building_id == "ambar", "Ambar sıradan başladı")
	check_approx(job.start_time, depo_end, 0.001, "tam Depo bittiği anda")
	check(s.plan.is_empty())
	check_eq(s.building_level("depo"), 1)


func test_waits_for_resources_and_starts_exactly_when_affordable() -> void:
	var db := real_db()
	var s := _state()
	for res_id in db.resource_ids:
		s.resources[res_id] = 0.0
	Governor.add(db, s, PlanItem.for_building("depo"))  # 130/160/90/40
	# Hız ×1: 4 alan × seviye 0 üretimi (4) = 16/sa kereste, kil, demir. En uzun: kil 160 / 16 = 10 sa.
	var expected := 1000.0 + 160.0 / (4.0 * float(db.fields.production_per_hour[0])) * 3600.0
	var events := Simulation.advance(db, s, expected - 60.0)
	check(s.job_in(GameStateData.SLOT_VILLAGE) == null, "kaynak yetmeden başlamaz")
	events = Simulation.advance(db, s, expected + 10.0)  # Depo ~200 sn sürer; bitmeden bak
	var job := s.job_in(GameStateData.SLOT_VILLAGE)
	check(job != null and job.building_id == "depo", "kaynak yetince başladı")
	check_approx(job.start_time, expected, 1.0, "kaynağın yettiği anda (çevrimdışı da)")
	check(events.any(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_GOVERNOR), "vali olayı")
	check(s.resources["clay"] >= 0.0 and s.resources["clay"] < 10.0, "bedel ödendi: %f" % s.resources["clay"])


## Görkem'in kararı (2026-12-11): katı sıra yerine en ucuz yapılabilen; bekleyen iş arkasındakini durdurmaz.
func test_waiting_item_does_not_block_others() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["konak"] = 9  # Konak 9→10 maliyeti depo kapasitesini (800) aşar
	Governor.add(db, s, PlanItem.for_building("konak"))
	Governor.add(db, s, PlanItem.for_building("siginak"))
	Simulation.advance(db, s, 1000.0 + 3600.0)
	check_eq(s.building_level("siginak"), 1, "bekleyen Konak'ın arkasındaki Sığınak yapıldı")
	check_eq(s.plan.size(), 1)
	check_eq(Governor.head_status(db, s, s.plan[0]), Construction.FAIL_CAPACITY, "Konak kapasite bekliyor")


func test_cheapest_startable_goes_first_and_same_target_keeps_order() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["konak"] = 4
	s.building_levels["depo"] = 5
	s.building_levels["ambar"] = 5
	for res_id in s.resources:
		s.resources[res_id] = 2000.0
	Governor.add(db, s, PlanItem.for_building("depo"))      # pahalı
	Governor.add(db, s, PlanItem.for_building("siginak"))   # ucuz
	Governor.add(db, s, PlanItem.for_building("siginak"))   # aynı hedef: öncekinden sonra
	check_eq(Governor.candidates(db, s, GameStateData.SLOT_VILLAGE).size(), 2, "aynı hedefin yalnızca ilki aday")
	check_eq(Governor.head(db, s, GameStateData.SLOT_VILLAGE).building_id, "siginak", "en ucuz")
	Governor.act(db, s, s.last)
	check_eq(s.job_in(GameStateData.SLOT_VILLAGE).building_id, "siginak")
	check_eq(Governor.target_level(s, s.plan[1]), 2, "ikinci Sığınak seviye 2'ye")


func test_item_at_max_level_is_dropped() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["siginak"] = 9
	Construction.start_building_upgrade(db, s, "depo", 1000.0)
	Governor.add(db, s, PlanItem.for_building("siginak"))
	s.building_levels["siginak"] = 10  # ör. başka bir yoldan en yüksek seviyeye ulaştı
	var events := Simulation.advance(db, s, s.job_in(GameStateData.SLOT_VILLAGE).end_time + 1.0)
	var dropped := events.filter(func(e: Dictionary) -> bool:
		return e["type"] == Simulation.EVENT_GOVERNOR and e["result"]["kind"] == "dropped")
	check_eq(dropped.size(), 1)
	check(s.plan.is_empty())


func test_both_slots_are_governed() -> void:
	var db := real_db()
	var s := with_oxen(_state())
	Construction.start_field_upgrade(db, s, 0, 1000.0)
	var field_end: float = s.job_in(GameStateData.SLOT_FIELD).end_time
	Governor.add(db, s, PlanItem.for_field(1))
	Governor.add(db, s, PlanItem.for_building("siginak"))
	Simulation.advance(db, s, 1000.0 + 1.0)
	check_eq(s.job_in(GameStateData.SLOT_VILLAGE).building_id, "siginak", "köy yuvası boştu, hemen başladı")
	Simulation.advance(db, s, field_end + 1.0)
	check_eq(s.job_in(GameStateData.SLOT_FIELD).field_index, 1, "arazi sırası da işler")


func test_no_governor_no_action() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	s.plan.append(PlanItem.for_building("depo"))  # atanmamışken sıra işlenmez
	check_eq(Governor.next_action_time(db, s), INF)
	Simulation.advance(db, s, 5000.0)
	check(s.job_in(GameStateData.SLOT_VILLAGE) == null)


func test_save_v6_round_trip_and_v5_migration() -> void:
	var db := real_db()
	var s := _state()
	Construction.start_building_upgrade(db, s, "depo", 1000.0)
	Governor.add(db, s, PlanItem.for_building("ambar"))
	Governor.add(db, s, PlanItem.for_field(4))
	var text := JSON.stringify(SaveCodec.encode(s), "", false, true)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1500.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check(loaded.governor, "vali korunur")
	check_eq(loaded.plan.size(), 2)
	check_eq(loaded.plan[0].building_id, "ambar")
	check_eq(loaded.plan[1].field_index, 4)

	var old := SaveCodec.encode(new_state())
	old = flatten_villages(old)
	old["version"] = 5
	old.erase("governor")
	warnings.clear()
	var migrated := SaveCodec.decode(db, old, 2000.0, warnings)
	check(warnings.is_empty(), "göç uyarısız olmalı: %s" % warnings)
	check(not migrated.governor)
	check(migrated.plan.is_empty())


func test_invalid_plan_item_is_dropped_on_load() -> void:
	var db := real_db()
	var s := _state()
	Governor.add(db, s, PlanItem.for_building("depo"))
	var d := SaveCodec.encode(s)
	d["players"][0]["villages"][0]["governor"]["plan"].append({"slot": "village", "building_id": "kale", "field_index": -1})
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1500.0, warnings)
	check_eq(loaded.plan.size(), 1)
	check(not warnings.is_empty())


func test_governor_data_is_validated() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	files["buildings"]["buildings"]["depo"]["effects"]["governor_plan"] = {"base": 2, "levels_per_slot": 2}
	files["buildings"]["buildings"]["konak"]["effects"]["governor_plan"]["levels_per_slot"] = 0
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["governor_plan", "en fazla bir binada"])
	check_error_contains(db.errors, ["konak.effects.governor_plan.levels_per_slot"])
