extends TestCase
## Eşkıya baskınları (saldıranlar, savunma, sığınak, zamanlama, çevrimdışı) ve açlık.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## Baskınlar açık, ilk baskın 1000 + 720 sn'de.
func _raid_state() -> GameStateData:
	var s := new_state(1000.0)
	s.raid_enabled = true
	return s


func test_new_game_schedules_first_raid() -> void:
	var s := GameStateData.create_new(real_db(), 1000.0, 42)
	check(s.raid_enabled, "baskınlar varsayılan açık")
	check_approx(s.raid_next, 1000.0 + 12 * 60.0, 0.001, "ilk baskın 12 dk sonra")
	check_eq(s.raid_count, 0)


func test_attackers_scale_with_raids_and_population() -> void:
	var db := real_db()
	var s := _raid_state()
	check_eq(Raids.attackers(db, s), _troops({"eskiya": 3}), "ilk baskın: 3 + 0 + taban(1/12)")
	s.raid_count = 2
	for i in 18:
		s.field_levels[i] = 1
	s.building_levels["depo"] = 5  # nüfus 1 + 18 + 5 = 24
	check_eq(Raids.attackers(db, s), _troops({"eskiya": 3 + 6 + 2, "okcu": 3}), "baskın 2: okçular da gelir")


func test_village_defense_uses_wall() -> void:
	var db := real_db()
	var s := _raid_state()
	var d := Raids.village_defense(db, s)
	check_approx(d["flat"], 10.0)
	check_approx(d["bonus"], 1.0)
	s.building_levels["sur"] = 3
	d = Raids.village_defense(db, s)
	check_approx(d["flat"], 10.0 + 36.0, 0.0001, "sabit 10 + 12 × seviye")
	check_approx(d["bonus"], 1.15, 0.0001, "bonus 1 + 0.05 × seviye")
	s.building_levels["siginak"] = 4
	check_eq(Raids.hidden_per_resource(db, s), 420)


func test_raid_repelled() -> void:
	var db := real_db()
	var s := _raid_state()
	s.troops["mizrakci"] = 10
	var events := Simulation.advance(db, s, 1000.0 + 720.0 + 1.0)
	var raids := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID)
	check_eq(raids.size(), 1)
	var report: Dictionary = raids[0]["report"]
	check(report["win"], "köy savunmayı tuttu")
	check(s.flags.get("raid_repelled", false), "görev işareti: baskın püskürtüldü")
	check_eq(report["kind"], Expeditions.REPORT_DEFENSE)
	# A = 3 × 25 = 75; D = 10 + 10 × 35 = 360 → kayıp round(10 × (75/360)^1.5) = 1
	check_eq(int(report["defender_losses"]["mizrakci"]), roundi(10 * pow(75.0 / 360.0, 1.5)))
	check_eq(s.troops["mizrakci"], 10 - roundi(10 * pow(75.0 / 360.0, 1.5)))
	check_eq(Combat.total(report["loot"]), 0, "hiçbir şey çalınmadı")
	check_eq(s.raid_count, 1)
	check(s.raid_next >= 1000.0 + 720.0 + Raids.interval(db, s, 0.0) - 1.0, "sonraki baskın en az interval_hours sonra")
	check(s.raid_next <= 1000.0 + 720.0 + Raids.interval(db, s, 1.0) + 1.0, "en fazla + interval_random_hours")
	check_eq(s.reports[0]["kind"], Expeditions.REPORT_DEFENSE)


func test_raid_steals_above_hidden_amount() -> void:
	var db := real_db()
	var s := _raid_state()
	s.resources = {"wood": 750.0, "clay": 750.0, "iron": 100.0, "crop": 750.0}
	s.building_levels["siginak"] = 2  # 200 gizli
	var report := Raids.resolve(db, s, 1720.0, 1720.0)
	check(not report["win"], "eşkıyalar kazandı")
	check(not s.flags.get("raid_repelled", false), "kaybedilen baskın işaret koymaz")
	# 3 eşkıya, kayıp round(3 × (10/75)^1.5) = 0 → taşıma 150; çalınabilir 550/550/0/550
	var stolen: Dictionary = report["loot"]
	check_eq(int(stolen["iron"]), 0, "gizlenen demir çalınamaz")
	check_eq(int(stolen["wood"]), 50)
	check_eq(Combat.total(stolen), 150)
	check_approx(s.resources["wood"], 700.0)


func test_only_one_raid_after_long_absence() -> void:
	var db := real_db()
	var s := _raid_state()
	var now := 1000.0 + 10 * 3600.0
	var events := Simulation.advance(db, s, now)
	check_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID).size(), 1)
	check(s.raid_next >= now + 3 * 60.0, "sonraki baskın dönüşten en az 3 dk sonra")


func test_disabled_raids_do_not_happen() -> void:
	var db := real_db()
	var s := _raid_state()
	Raids.set_enabled(db, s, false, 1000.0)
	var events := Simulation.advance(db, s, 1000.0 + 3600.0)
	check(events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID).is_empty())
	check(s.raid_next > 1000.0 + 3600.0, "kapalıyken zamanlayıcı ileri kayar")
	Raids.set_enabled(db, s, true, 5000.0)
	check(s.raid_next >= 5000.0 + 5 * 60.0, "yeniden açılınca en erken 5 dk sonra")


func test_warning_window() -> void:
	var db := real_db()
	var s := _raid_state()
	check(not Raids.warning_active(db, s, 1000.0))
	check(Raids.warning_active(db, s, 1000.0 + 720.0 - 60.0), "90 sn içinde uyarı")
	s.raid_enabled = false
	check(not Raids.warning_active(db, s, 1000.0 + 720.0 - 60.0), "kapalıyken uyarı yok")


func test_starvation_deserts_hungriest_first() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	s.resources["crop"] = 0.0
	s.troops["mizrakci"] = 200
	s.troops["akinci"] = 2
	# tüketim (1 + 200 + 4) = 205/sa, üretim 6 × 4 = 24/sa → 1 saatte 181 açık → 3 birlik terk eder
	var events := Simulation.advance(db, s, 1000.0 + 3600.0)
	var deserted := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_DESERTION)
	check_eq(deserted.size(), 3)
	check_eq(deserted[0]["unit_id"], "akinci", "önce birim başına en çok tüketen")
	check_eq(s.troops["akinci"], 0)
	check_eq(s.troops["mizrakci"], 199)
	check_approx(s.starvation, 205.0 - 6.0 * float(db.fields.production_per_hour[0]) - 180.0, 0.001)
	check_eq(s.resources["crop"], 0.0)


func test_starvation_without_troops_resets() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	s.resources["crop"] = 0.0
	s.building_levels["sur"] = 10
	s.building_levels["depo"] = 10
	s.building_levels["pazar"] = 10  # nüfus 31, üretim 24 → açık
	Simulation.advance(db, s, 1000.0 + 36000.0)
	check_eq(s.starvation, 0.0, "terk edecek birlik yoksa sayaç sıfırlanır")


func test_save_v4_round_trip_and_v3_migration() -> void:
	var db := real_db()
	var s := _raid_state()
	s.raid_count = 3
	s.starvation = 12.5
	s.quests_claimed["q1"] = true
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s), "", false, true)),
			1000.0, PackedStringArray())
	check(loaded.raid_enabled)
	check_eq(loaded.raid_count, 3)
	check_approx(loaded.raid_next, s.raid_next, 0.001)
	check_eq(loaded.raid_rng, s.raid_rng)
	check_approx(loaded.starvation, 12.5)
	check(loaded.quests_claimed.get("q1", false))

	var old := SaveCodec.encode(new_state())
	old = flatten_villages(old)
	old["version"] = 3
	for key: String in ["raid", "starvation", "quests_claimed"]:
		old.erase(key)
	var warnings := PackedStringArray()
	var migrated := SaveCodec.decode(db, old, 5000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check(migrated.raid_enabled, "eski kayıtta baskınlar açık başlar")
	check_approx(migrated.raid_next, 5000.0 + Raids.first_delay(db, migrated), 0.001, "ilk baskın şimdiden (kayıttaki hızla)")


func test_hamam_heals_defenders_after_repelled_raid() -> void:
	var db := real_db()
	var s := _raid_state()
	s.building_levels["hamam"] = 10  # %30
	s.troops["mizrakci"] = 2
	# A = 3 × 25 = 75; D = 10 + 2 × 35 = 80 → köy kazanır, kayıp round(2 × (75/80)^1.5) = 2
	var events := Simulation.advance(db, s, 1000.0 + 720.0 + 1.0)
	var raids := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID)
	var report: Dictionary = raids[0]["report"]
	check(report["win"], "köy savunmayı tuttu")
	check_eq(int(report["defender_losses"]["mizrakci"]), 2)
	check_eq(report["healed"], _troops({"mizrakci": 1}), "round(2 × 0,3) = 1")
	check_eq(s.troops["mizrakci"], 1, "iyileşen köyde kalır")


func test_hamam_does_not_heal_when_raid_succeeds() -> void:
	var db := real_db()
	var s := _raid_state()
	s.building_levels["hamam"] = 10
	s.troops["mizrakci"] = 1
	# A = 75; D = 10 + 35 = 45 → eşkıyalar kazanır
	var events := Simulation.advance(db, s, 1000.0 + 720.0 + 1.0)
	var raids := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID)
	var report: Dictionary = raids[0]["report"]
	check(not report["win"], "baskın başarılı")
	check(report["healed"].is_empty(), "yenilgide iyileşen yok")
	check_eq(s.troops["mizrakci"], 0)


func test_raid_growth_is_capped_and_timing_is_game_hours() -> void:
	var db := real_db()
	var s := _raid_state()
	s.raid_count = 50
	var cap := db.raids.max_raid_count
	check_eq(Raids.attackers(db, s), _troops({"eskiya": 3 + 3 * cap, "okcu": floori(1.5 * cap)}),
			"baskın sayısı en fazla max_raid_count sayılır")
	s.speed = 25
	check_approx(Raids.first_delay(db, s), 5.0 * 3600.0 / 25.0, 0.001, "×25'te ilk baskın 12 dk")
	s.speed = 1
	check_approx(Raids.interval(db, s, 0.0), db.raids.interval_hours * 3600.0, 0.001, "×1'de aralık oyun saati")


func test_raid_comes_from_nearest_camp_and_stops_when_cleared() -> void:
	var db := real_db()
	var s := _raid_state()
	var home := Raids.target(s)
	var camps: Array[MapSite] = []
	for k: String in s.sites:
		if s.sites[k].is_camp():
			camps.append(s.sites[k])
	camps.sort_custom(func(a: MapSite, b: MapSite) -> bool:
		return Vector2(a.x - home.x, a.y - home.y).length() < Vector2(b.x - home.x, b.y - home.y).length())
	check(camps.size() >= 2)
	check_eq(Raids.source(db, s, s.last), camps[0], "en yakın oba")
	# En yakın oba temizlendi (yeniden dolmayı bekliyor): sıradaki en yakın.
	camps[0].troops.clear()
	camps[0].respawn_at = s.last + 1.0e6
	check_eq(Raids.source(db, s, s.last), camps[1])
	check_eq(Raids.source(db, s, s.last + 2.0e6), camps[0], "yeniden dolunca yine o")
	# Baskın raporu obanın konumunu taşır.
	var t := s.raid_next
	var report := Raids.resolve(db, s, t, t)
	check_eq(report["site_kind"], MapSite.KIND_CAMP)
	check_eq(Vector2i(int(report["x"]), int(report["y"])), Vector2i(camps[1].x, camps[1].y))
	check(UiText.report_title(db, report).contains(UiText.coord(camps[1].x, camps[1].y)))


func test_no_camp_postpones_raid() -> void:
	var db := real_db()
	var s := _raid_state()
	for k: String in s.sites.keys():
		if s.sites[k].is_camp():
			s.sites.erase(k)
	check(not Raids.warning_active(db, s, s.raid_next - 10.0), "oba yokken uyarı yok")
	var t := s.raid_next
	var count := s.raid_count
	var report := Raids.resolve(db, s, t, t)
	check(report.is_empty(), "baskın olmadı")
	check_eq(s.raid_count, count, "sayı artmaz")
	check(s.raid_next > t, "ertelendi")
	check(s.reports.is_empty())
