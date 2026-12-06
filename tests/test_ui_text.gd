extends TestCase
## Oyuncuya görünen metinlerin biçimi: sayılar, süreler, Türkçe ekler, bina etkileri, engel nedenleri.


func test_number_uses_dot_grouping() -> void:
	check_eq(UiText.number(0), "0")
	check_eq(UiText.number(999.9), "999")
	check_eq(UiText.number(1200), "1.200")
	check_eq(UiText.number(11800), "11.800")
	check_eq(UiText.number(1234567), "1.234.567")
	check_eq(UiText.number(-1500), "-1.500")


func test_duration() -> void:
	check_eq(UiText.duration(0), "0:00")
	check_eq(UiText.duration(6.624), "0:07", "yukarı yuvarlanır")
	check_eq(UiText.duration(125), "2:05")
	check_eq(UiText.duration(3725), "1:02:05")
	check_eq(UiText.duration(-5), "0:00")


func test_rate() -> void:
	check_eq(UiText.rate(275.9), "+275/sa")
	check_eq(UiText.rate(-12.2), "−12/sa")
	check_eq(UiText.rate(-0.0), "0/sa", "sıfırda işaret yok")
	check_eq(UiText.rate(0.4), "0/sa")


func test_locative_suffix() -> void:
	var expected := {1: "'de", 2: "'de", 3: "'te", 4: "'te", 5: "'te", 6: "'da", 9: "'da", 10: "'da",
			20: "'de", 40: "'ta", 60: "'ta", 70: "'te", 100: "'de"}
	for n: int in expected:
		check_eq(UiText.locative_suffix(n), expected[n], str(n))


func test_dative_suffix() -> void:
	var expected := {1: "'e", 2: "'ye", 3: "'e", 4: "'e", 5: "'e", 6: "'ya", 7: "'ye", 9: "'a", 10: "'a",
			20: "'ye", 30: "'a", 50: "'ye", 70: "'e", 100: "'e"}
	for n: int in expected:
		check_eq(UiText.dative_suffix(n), expected[n], str(n))


func test_building_effects_match_prototype() -> void:
	var db := real_db()
	check_eq(UiText.building_effects(db, db.buildings["konak"], 3), PackedStringArray(["İnşaat süresi −%22", "Vaha ilhak hakkı 1"]))
	check_eq(UiText.building_effects(db, db.buildings["elcilik"], 0), PackedStringArray(["Tabiiyet hakkı 0", "İttifak kapalı"]))
	check_eq(UiText.building_effects(db, db.buildings["elcilik"], 1),
			PackedStringArray(["Tabiiyet hakkı 0", "İttifaka katılabilir (çevrimiçi; kurmak için seviye 3)"]))
	check_eq(UiText.building_effects(db, db.buildings["elcilik"], 3), PackedStringArray(["Tabiiyet hakkı 1", "İttifak kurabilir (çevrimiçi)"]))
	check_eq(UiText.vassal_slot_hint(db), "Elçilik her 3 seviyede 1 hak")
	check_eq(UiText.building_effects(db, db.buildings["depo"], 2), PackedStringArray(["Kapasite 1.700"]))
	check_eq(UiText.building_effects(db, db.buildings["ambar"], 0), PackedStringArray(["Tahıl kapasitesi 800"]))
	check_eq(UiText.building_effects(db, db.buildings["kisla"], 0), PackedStringArray(["Eğitim kapalı"]))
	check_eq(UiText.building_effects(db, db.buildings["kisla"], 3), PackedStringArray(["Eğitim süresi −%19"]))
	check_eq(UiText.building_effects(db, db.buildings["pazar"], 5), PackedStringArray(["Takas oranı %80"]))
	check_eq(UiText.building_effects(db, db.buildings["siginak"], 4), PackedStringArray(["Kaynak başına 420 gizli"]))
	check_eq(UiText.building_effects(db, db.buildings["degirmen"], 0), PackedStringArray(["Tahıl üretimi +%0"]))
	check_eq(UiText.building_effects(db, db.buildings["dokumhane"], 3), PackedStringArray(["Demir üretimi +%15"]))
	check_eq(UiText.building_effects(db, db.buildings["hamam"], 3), PackedStringArray(["İyileşme oranı %9"]))
	check_eq(UiText.building_effects(db, db.buildings["ahir"], 5),
			PackedStringArray(["Eğitim süresi −%34", "Atlı tahıl tüketimi −%15"]))
	check_eq(UiText.building_effects(db, db.buildings["silahhane"], 0), PackedStringArray(["Güçlendirme kapalı"]))
	check_eq(UiText.building_effects(db, db.buildings["silahhane"], 3),
			PackedStringArray(["Donanım sınırı 3 (en fazla +%6 güç)"]))
	check_eq(UiText.decimal(1.4), "1,4")
	check_eq(UiText.move_type_name(Expedition.TYPE_ADVENTURE), "Macera")
	check_eq(UiText.hero_report_line({}), "", "kahramansız rapor")
	check_eq(UiText.hero_report_line({"hero": {"present": true, "xp": 45.0, "health_lost": 24.5, "died": false,
			"levels": 1, "level": 3}}), "+45 deneyim · −24,5 can · seviye 3'e çıktı")
	check_eq(UiText.hero_report_line({"hero": {"present": true, "xp": 0.0, "health_lost": 100.0, "died": true}}),
			"−100 can · öldü")
	var hs := with_hero(new_state())
	check_eq(UiText.hero_status(hs, 1000.0), "Köyde")
	Hero.assign_point(db, hs, HeroDef.POINT_STRENGTH)
	Hero.assign_point(db, hs, HeroDef.POINT_ATTACK_BONUS)
	check_eq(UiText.hero_point_effect(db, hs, HeroDef.POINT_STRENGTH), "+15 saldırı ve savunma")
	check_eq(UiText.hero_point_effect(db, hs, HeroDef.POINT_ATTACK_BONUS), "ordu saldırısı +%1")
	Hero.die(hs)
	check_eq(UiText.hero_status(hs, 1000.0), "Ölü")
	check_eq(UiText.decimal(2.0), "2")
	check_eq(UiText.decimal(14.2), "14,2")
	check_eq(UiText.decimal(1234.56), "1.234,6")
	check_eq(UiText.decimal(0.04), "0")
	check_eq(UiText.healed_suffix({"healed": {"kilic": 2, "mizrakci": 1}}), " · Hamam: 3 asker iyileşti")
	check_eq(UiText.healed_suffix({"healed": {}}), "")
	check_eq(UiText.healed_suffix({}), "", "eski raporlarda alan yok")


func test_block_reasons() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(UiText.building_block_reason(db, s, "depo"), "")
	check_eq(UiText.building_block_reason(db, s, "pazar"), "Gerekli: Merkez Konak 3, Depo 1")
	check_eq(UiText.building_block_reason(db, s, "degirmen"), "Gerekli: bir Tarla 5, Merkez Konak 5")
	Construction.start_building_upgrade(db, s, "depo", 1000.0)
	check_eq(UiText.building_block_reason(db, s, "depo"), "Bu bina şu an inşa ediliyor.")
	check(UiText.building_block_reason(db, s, "ambar").begins_with("Köy kuyruğu dolu"))
	s.queue.clear()
	s.building_levels["siginak"] = 10
	check_eq(UiText.building_block_reason(db, s, "siginak"), "En yüksek seviyede.")


func test_field_block_reasons() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(UiText.field_block_reason(db, s, 0), "")
	Construction.start_field_upgrade(db, s, 0, 1000.0)
	check_eq(UiText.field_block_reason(db, s, 0), "Bu alan şu an yükseltiliyor.")
	check(UiText.field_block_reason(db, s, 1).begins_with("Arazi kuyruğu dolu"))
	s.queue.clear()
	s.field_levels[2] = 9
	check(UiText.field_block_reason(db, s, 2).begins_with("Maliyet depo kapasitesini aşıyor"))
	s.field_levels[3] = 10
	check_eq(UiText.field_block_reason(db, s, 3), "En yüksek seviyede.")


func test_with_locative() -> void:
	var expected := {"Kışla": "Kışlada", "Merkez Konak": "Merkez Konakta", "Depo": "Depoda", "Sur": "Surda",
			"Pazar": "Pazarda", "Sığınak": "Sığınakta", "Ev": "Evde",
			"Kilise": "Kilisede", "Köprü": "Köprüde", "Bahçe": "Bahçede", "Sokak": "Sokakta", "Gözcüt": "Gözcütte"}
	for word: String in expected:
		check_eq(UiText.with_locative(word), expected[word], word)


func test_upper_tr() -> void:
	check_eq(UiText.upper_tr("Keşif"), "KEŞİF")
	check_eq(UiText.upper_tr("Tahıl ılık"), "TAHIL ILIK")
	check_eq(UiText.upper_tr("az önce"), "AZ ÖNCE")
