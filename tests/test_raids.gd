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
	s.building_levels["depo"] = 5  # nüfus 1 + 18 + 7 = 26
	check_eq(Raids.attackers(db, s), _troops({"eskiya": 3 + 6 + 1, "okcu": 3}), "baskın 2: okçular da gelir (26/18)")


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
	var arrival := raid_arrival(db, s)
	var events := Simulation.advance(db, s, arrival + 1.0)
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
	check(s.raid_next >= arrival + Raids.interval(db, s, 0.0) - 1.0, "sonraki baskın en az interval_hours sonra")
	check(s.raid_next <= arrival + Raids.interval(db, s, 1.0) + 1.0, "en fazla + interval_random_hours")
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
	check(s.raid_next >= 5000.0 + Raids.interval(db, s, 0.0) and s.raid_next <= 5000.0 + Raids.interval(db, s, 1.0),
			"yeniden açılınca olağan aralık kadar sonra (oyun saati)")
	# Hızlı oyunda da: kapalıyken itilen zamanlayıcı (gerçek dakika) beklenmez.
	s.speed = 200.0
	Raids.set_enabled(db, s, false, 6000.0)
	Simulation.advance(db, s, 6000.0 + 3600.0)
	Raids.set_enabled(db, s, true, 9600.0)
	check(s.raid_next <= 9600.0 + Raids.interval(db, s, 1.0), "×200'de bir dakika kadar sonra")


func test_warning_window() -> void:
	var db := real_db()
	var s := _raid_state()
	check(not Raids.warning_active(db, s, 1000.0), "ordu yola çıkmadan uyarı yok")
	Simulation.advance(db, s, 1001.0)   # hız ×1: kalkış anı geçmişte, ordu şimdi yola çıkar
	check(s.raid_march != null, "ordu yolda")
	check(Raids.warning_active(db, s, 1001.0), "yürüyüş boyunca uyarı")
	check(not Raids.warning_active(db, s, s.raid_march.end_time + 1.0), "varıştan sonra uyarı yok")
	s.raid_enabled = false
	check(not Raids.warning_active(db, s, 1001.0), "kapalıyken uyarı yok")


func test_starvation_deserts_hungriest_first() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	s.resources["crop"] = 0.0
	s.troops["mizrakci"] = 200
	s.troops["akinci"] = 2
	s.round_elapsed_days = 17.0   # sonbahar: köy otlağında saatte 0,35 kuzu (bütün bir hayvan doğmaz, açlık birliklere), kış yemi yok, tahıl bonusu yok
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
	s.building_levels["hamam"] = 10  # %30; nüfus 1 + 22 = 23 → eşkıya 3 + taban(23/18) = 4
	s.troops["mizrakci"] = 3
	# A = 4 × 25 = 100; D = 10 + 3 × 35 = 115 → köy kazanır, kayıp round(3 × (100/115)^1.5) = 2
	var events := Simulation.advance(db, s, raid_arrival(db, s) + 1.0)
	var raids := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID)
	var report: Dictionary = raids[0]["report"]
	check(report["win"], "köy savunmayı tuttu")
	check_eq(int(report["defender_losses"]["mizrakci"]), 2)
	check_eq(report["healed"], _troops({"mizrakci": 1}), "round(2 × 0,3) = 1")
	check_eq(s.troops["mizrakci"], 2, "iyileşen köyde kalır")


func test_hamam_does_not_heal_when_raid_succeeds() -> void:
	var db := real_db()
	var s := _raid_state()
	s.building_levels["hamam"] = 10
	s.troops["mizrakci"] = 1
	# A = 75; D = 10 + 35 = 45 → eşkıyalar kazanır
	var events := Simulation.advance(db, s, raid_arrival(db, s) + 1.0)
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


# --- Yürüyen baskın ordusu ve yolda karşılaşma (2026-12-10) ---

## ×25, köy (0,0); tek oba (4,0) (5 eşkıya), istenirse ikinci oba (−6,0). Baskın 1600'de varır.
func _march_state(second_camp: bool = false) -> GameStateData:
	var s := _raid_state()
	s.speed = 25
	for k: String in s.sites.keys():
		if s.sites[k].is_camp():
			s.sites.erase(k)
	for spec: Vector2i in ([Vector2i(4, 0), Vector2i(-6, 0)] if second_camp else [Vector2i(4, 0)]):
		var camp := MapSite.new()
		camp.kind = MapSite.KIND_CAMP
		camp.level = 1
		camp.x = spec.x
		camp.y = spec.y
		camp.base_troops = {"eskiya": 5}
		camp.troops = {"eskiya": 5}
		camp.stash = {"wood": 100.0, "clay": 100.0, "iron": 100.0, "crop": 100.0}
		camp.last = 1000.0
		s.sites[camp.key()] = camp
	s.raid_next = 1600.0
	return s


func test_march_time_follows_game_speed() -> void:
	var db := real_db()
	var s := _march_state()
	var camp := s.site_at(4, 0)
	var home := Raids.target(s)
	check_approx(Raids.march_seconds(db, s, camp, home), 4.0 / db.raids.march_speed * 3600.0 / 25.0, 0.001,
			"uzaklık ÷ hız ÷ oyun hızı")
	s.speed = 200
	check_approx(Raids.march_seconds(db, s, camp, home), db.raids.min_warning_seconds, 0.001,
			"×200'de yakın obadan en kısa uyarı")
	check_approx(Raids.departure_time(db, s), 1600.0 - db.raids.min_warning_seconds, 0.001, "varıştan yürüyüş kadar önce")


func test_march_locks_its_camp_even_when_cleared() -> void:
	var db := real_db()
	var s := _march_state(true)
	s.troops["mizrakci"] = 20
	var departure := Raids.departure_time(db, s)
	var events := Simulation.advance(db, s, departure + 1.0)
	check_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID_MARCH).size(), 1,
			"ordu yola çıktı")
	check(s.raid_march != null)
	check_eq(Vector2i(s.raid_march.x, s.raid_march.y), Vector2i(4, 0), "en yakın oba")
	check_approx(s.raid_march.end_time, 1600.0, 0.001, "zamanında çıkan ordu raid_next'te varır")
	check(Raids.warning_active(db, s, departure + 1.0), "yürüyüş boyunca uyarı")
	# Yoldayken oba temizlendi: ordu yine aynı obadan gelir (başka obaya atlamaz).
	var camp := s.site_at(4, 0)
	camp.troops.clear()
	camp.respawn_at = 1.0e9
	events = Simulation.advance(db, s, 1601.0)
	var raids := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID)
	check_eq(raids.size(), 1)
	check_eq(Vector2i(int(raids[0]["report"]["x"]), int(raids[0]["report"]["y"])), Vector2i(4, 0), "raporda kalkış obası")
	check(s.raid_march == null)
	check_eq(s.raid_count, 1)


func test_meeting_time() -> void:
	check_approx(Raids.meeting_time(0.0, 100.0, 50.0, 150.0), 75.0, 0.0001, "ilerlemeler toplamı 1")
	check_approx(Raids.meeting_time(1.0e9, 1.0e9 + 100.0, 1.0e9, 1.0e9 + 100.0), 1.0e9 + 50.0, 0.001, "büyük anlarda da")
	check_eq(Raids.meeting_time(0.0, 10.0, 20.0, 30.0), INF, "yolda aynı anda değiller")
	check_eq(Raids.meeting_time(20.0, 30.0, 0.0, 10.0), INF, "eşkıyalar köye varmış, sefer sonra çıkıyor")
	check_approx(Raids.meeting_time(0.0, 10.0, 5.0, 40.0), 80.0 / 9.0, 0.0001, "ordu sonra çıksa da yolda buluşurlar")


func test_intercept_win_stops_the_raid() -> void:
	var db := real_db()
	var s := _march_state()
	Simulation.advance(db, s, 1550.0)
	check(s.raid_march != null, "ordu yolda")
	var raiders := Combat.total(s.raid_march.troops)
	s.troops["kilic"] = 20
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 4, 0, {"kilic": 20} as Dictionary[String, int], 1550.0),
			Expeditions.RESULT_OK)
	var move: Expedition = s.moves[0]
	var meet := Raids.meeting_time(move.start_time, move.end_time, s.raid_march.start_time, s.raid_march.end_time)
	check(meet > 1550.0 and meet < 1600.0, "yolda karşılaşırlar")
	var events := Simulation.advance(db, s, meet + 0.5)
	var marches := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID_MARCH)
	check_eq(marches.size(), 1)
	check_eq(marches[0]["result"]["kind"], "intercepted")
	check(marches[0]["result"]["over"], "eşkıyalar yok edildi")
	var report: Dictionary = marches[0]["result"]["report"]
	check(report["win"])
	check(report.get("intercept", false))
	check_eq(Combat.total(report["defender_losses"]), raiders)
	check(s.raid_march == null, "baskın bitti")
	check_eq(s.raid_count, 1)
	check(s.flags.get("raid_repelled", false), "püskürtülmüş sayılır")
	check(s.raid_next > 1600.0, "sonraki baskın kuruldu")
	check_eq(s.moves.size(), 1, "sefer obaya devam eder")
	check_eq(s.moves[0].type, Expedition.TYPE_ATTACK)
	# Köye baskın gelmez.
	events = Simulation.advance(db, s, 1601.0)
	check_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID).size(), 0)


func test_intercept_loss_lets_survivors_march_on() -> void:
	var db := real_db()
	var s := _march_state()
	Simulation.advance(db, s, 1550.0)
	var raiders := s.raid_march.troops.duplicate()
	s.troops["mizrakci"] = 1
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 4, 0, {"mizrakci": 1} as Dictionary[String, int], 1550.0),
			Expeditions.RESULT_OK)
	var events := Simulation.advance(db, s, 1601.0)
	var marches := events.filter(func(e: Dictionary) -> bool:
		return e["type"] == Simulation.EVENT_RAID_MARCH and e["result"]["kind"] == "intercepted")
	check_eq(marches.size(), 1)
	check(not marches[0]["result"]["report"]["win"], "1 Mızrakçı eşkıyalara yenilir")
	check(s.moves.is_empty(), "sefer düştü")
	var raids := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RAID)
	check_eq(raids.size(), 1, "eşkıyalar köye ulaşır")
	var killed: Dictionary = marches[0]["result"]["report"]["defender_losses"]
	check_eq(Combat.total(raids[0]["report"]["sent"]), Combat.total(raiders) - Combat.total(killed), "kalanlar saldırır")


func test_march_survives_save() -> void:
	var db := real_db()
	var s := _march_state()
	Simulation.advance(db, s, 1550.0)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1550.0, warnings)
	check_eq(warnings.size(), 0, str(warnings))
	check(loaded.raid_march != null, "yoldaki ordu kayıtta")
	check_eq(Vector2i(loaded.raid_march.x, loaded.raid_march.y), Vector2i(4, 0))
	check_approx(loaded.raid_march.end_time, s.raid_march.end_time, 0.001)
	check_eq(loaded.raid_march.troops, s.raid_march.troops)
	# Baskınlar kapatılınca yoldaki ordu döner.
	Raids.set_enabled(db, loaded, false, 1560.0)
	check(loaded.raid_march == null)


## Baskın ordusu obadakilerle sınırlı (Görkem'in kararı, 2026-12-11): çıkanlar obadan eksilir, sağ kalanlar döner.
func test_raid_army_comes_from_camp_troops() -> void:
	var db := real_db()
	var s := _raid_state()
	s.raid_count = 6
	for i in 18:
		s.field_levels[i] = 5
	var camp := Raids.source(db, s, s.last)
	check(camp != null, "oba var")
	camp.troops = {"eskiya": 15} as Dictionary[String, int]
	camp.base_troops = {"eskiya": 15} as Dictionary[String, int]
	var wanted := Raids.attackers(db, s)
	check(wanted["eskiya"] > 15, "formül obadakinden büyük")
	Simulation.advance(db, s, maxf(Raids.departure_time(db, s), s.last) + 1.0)
	check(s.raid_march != null, "ordu yola çıktı")
	check_eq(s.raid_march.troops, {"eskiya": 15} as Dictionary[String, int], "en fazla obadakiler kadar; okçu yok")
	check_eq(camp.troop_count(), 0, "oba boşaldı")
	# Köyde savunma yok: eşkıyalar kazanır, sağ kalanlar obaya döner.
	Simulation.advance(db, s, s.raid_march.end_time + 1.0)
	check_eq(camp.troops.get("eskiya", 0), 15, "sağ kalanlar obaya döndü")
	# Kapatınca yoldaki ordu obasına katılır.
	var t := s.last
	camp.troops = {"eskiya": 15} as Dictionary[String, int]
	s.raid_next = t + 3600.0
	Simulation.advance(db, s, maxf(Raids.departure_time(db, s), s.last) + 1.0)
	if s.raid_march != null:
		Raids.set_enabled(db, s, false, s.last)
		check_eq(camp.troops.get("eskiya", 0), 15, "geri çekilen ordu obaya katıldı")


## Görkem'in donan sunucusu (2026-12-13): oba temizlenmiş ve varıştan önce ama çıkıştan sonra yeniden doluyordu;
## çıkış anında askersiz obadan ordu kurulamıyor, aynı an sonsuza kadar işleniyordu. Ordu artık oba dolunca çıkar.
func test_raid_departs_when_cleared_camp_refills() -> void:
	var db := real_db()
	var s := _raid_state()
	s.raid_next = s.last + 3600.0
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_camp():
			site.troops = {} as Dictionary[String, int]
			site.respawn_at = s.raid_next - 1.0
	var departure := Raids.departure_time(db, s)
	check_approx(departure, s.raid_next - 1.0, 0.001, "ordu oba dolunca çıkar")
	Simulation.advance(db, s, s.raid_next - 0.5)
	check(s.raid_march != null, "ordu yola çıktı")
	var count := s.raid_count
	Simulation.advance(db, s, s.raid_march.end_time + 1.0)
	check(s.raid_march == null, "baskın sonuçlandı")
	check_eq(s.raid_count, count + 1, "baskın sayıldı")


## Ordu kurulamazsa (o an askerli oba yok) baskın ertelenir; çıkış anı bir daha işlenmez.
func test_raid_tick_never_repeats_failed_departure() -> void:
	var db := real_db()
	var s := _raid_state()
	s.raid_next = s.last + 3600.0
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_camp():
			site.troops = {} as Dictionary[String, int]
			site.respawn_at = 0.0
	var before := s.raid_next
	var result := Raids.tick(db, s, s.last + 10.0, s.last + 10.0)
	check(s.raid_march == null, "ordu yok")
	check(s.raid_next > before or result.get("kind", "") == "arrived", "baskın ertelendi")
