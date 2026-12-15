extends TestCase
## Kapasite, nüfus, üretim ve kaynak biriktirme kuralları.


func test_new_game_matches_start_settings() -> void:
	var s := GameStateData.create_new(real_db(), 500.0, 7)
	check_eq(s.speed, 25, "varsayılan hız")
	check_eq(s.village_name, "Kızılöz")
	check_eq(s.resources["wood"], 750.0)
	check_eq(s.field_levels.size(), 18)
	check_eq(s.building_level("konak"), 1)
	check_eq(s.building_level("kisla"), 0)
	check_eq(s.last, 500.0)
	check(s.queue.is_empty(), "kuyruk boş başlamalı")


func test_capacity_follows_storage_buildings() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Economy.capacity(db, s, "wood"), 800)
	check_eq(Economy.capacity(db, s, "crop"), 800)
	s.building_levels["depo"] = 3
	check_eq(Economy.capacity(db, s, "iron"), 2300, "depo 3")
	check_eq(Economy.capacity(db, s, "crop"), 800, "ambar değişmedi")
	s.building_levels["ambar"] = 10
	check_eq(Economy.capacity(db, s, "crop"), 16000, "ambar 10")


func test_population_is_sum_of_levels() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Economy.population(db, s), 1, "başlangıçta yalnızca Konak 1")
	s.field_levels[0] = 3
	s.field_levels[5] = 2
	s.building_levels["depo"] = 4
	check_eq(Economy.population(db, s), 1 + 3 + 2 + 5, "seviye 4'ün nüfusu 1+1+1+2")
	check_eq(db.balance.population_at(10), 22, "seviye 10'da toplam 22 (Görkem, 2026-12-15)")
	check_eq(db.balance.population_gain(7), 3, "7. seviye +3")


func test_production_and_upkeep() -> void:
	var db := real_db()
	var s := new_state()
	var p0 := float(db.fields.production_per_hour[0])
	var prod := Economy.production_per_hour(db, s)
	check_eq(prod["wood"], 4.0 * p0, "4 ormanlık × seviye 0 üretimi")
	check_eq(prod["crop"], 6.0 * p0, "6 tarla")
	check_eq(Economy.upkeep_per_hour(db, s), 1.0)
	var net := Economy.net_per_hour(db, s)
	check_eq(net["crop"], 6.0 * p0 - 1.0, "tahıl net = üretim − 1")
	check_eq(net["wood"], 4.0 * p0, "tüketim yalnızca tahıldan düşer")


func test_speed_multiplies_production_and_upkeep() -> void:
	var db := real_db()
	var s := new_state()
	s.speed = 25
	var p0 := float(db.fields.production_per_hour[0])
	check_eq(Economy.production_per_hour(db, s)["wood"], 4.0 * p0 * 25)
	check_eq(Economy.net_per_hour(db, s)["crop"], 6.0 * p0 * 25 - 25, "üretim − tüketim, ikisi de × hız")


func test_accumulate_one_hour() -> void:
	var db := real_db()
	var s := new_state()
	var p0 := float(db.fields.production_per_hour[0])
	Economy.accumulate(db, s, 3600.0)
	check_approx(s.resources["wood"], 750.0 + 4.0 * p0)
	check_approx(s.resources["crop"], 750.0 + 6.0 * p0 - 1.0)


func test_accumulate_is_capped_by_capacity() -> void:
	var db := real_db()
	var s := new_state()
	s.speed = 100
	Economy.accumulate(db, s, 36000.0)
	check_eq(s.resources["wood"], 800.0, "kapasiteyi aşan üretim kaybolur")


func test_negative_crop_stops_at_zero() -> void:
	var db := real_db()
	var s := new_state()
	# Nüfus 1 + 10 + 10 + 10 = 31, tahıl üretimi 6 × seviye 0 üretimi (24) → net eksi
	s.building_levels["depo"] = 10
	s.building_levels["sur"] = 10
	s.building_levels["pazar"] = 10
	s.resources["crop"] = 5.0
	Economy.accumulate(db, s, 3600.0)
	check_eq(s.resources["crop"], 0.0)


func test_gain_reports_lost_amount() -> void:
	var db := real_db()
	var s := new_state()
	var lost := Economy.gain(db, s, {"wood": 100, "clay": 10} as Dictionary[String, int])
	check_eq(s.resources["wood"], 800.0)
	check_eq(s.resources["clay"], 760.0)
	check_eq(lost, 50.0)


func test_field_production_per_hour() -> void:
	var db := real_db()
	var s := new_state()
	s.speed = 25
	s.field_levels[0] = 3
	var table := db.fields.production_per_hour
	check_eq(Economy.field_production_per_hour(db, s, 0), float(table[3]) * 25, "mevcut seviye")
	check_eq(Economy.field_production_per_hour(db, s, 0, 4), float(table[4]) * 25, "verilen seviye")
	check_eq(Economy.field_production_per_hour(db, s, 1), float(table[0]) * 25, "seviye 0")
	check_eq(Economy.production_per_hour(db, s)["wood"], (float(table[3]) + float(table[0]) * 3) * 25, "toplam kereste")


func test_production_buildings_add_bonus() -> void:
	var db := real_db()
	var s := new_state()
	var p0 := float(db.fields.production_per_hour[0])
	s.building_levels["degirmen"] = 3
	check_approx(Economy.production_per_hour(db, s)["crop"], 6.0 * p0 * 1.15, 0.0001, "Değirmen 3: +%15 tahıl")
	check_approx(Economy.production_per_hour(db, s)["wood"], 4.0 * p0, 0.0001, "diğer kaynaklar değişmez")
	s.building_levels["hizarhane"] = 5
	check_approx(Economy.production_per_hour(db, s)["wood"], 4.0 * p0 * 1.25, 0.0001, "Hızarhane 5: +%25 kereste")
	check_approx(Economy.field_production_per_hour(db, s, 0, 2), float(db.fields.production_per_hour[2]) * 1.25, 0.0001,
			"alan önizlemesi de bonuslu")


func test_production_building_bonus_adds_to_oasis_bonus() -> void:
	var db := real_db()
	var s := new_state()
	var oasis := MapSite.new()
	oasis.kind = MapSite.KIND_OASIS
	oasis.resource = "iron"
	oasis.x = 2
	oasis.y = 2
	oasis.annexed = true
	s.sites = {oasis.key(): oasis}
	s.building_levels["dokumhane"] = 2
	check_approx(Economy.production_bonus(db, s)["iron"], 0.35, 0.0001, "vaha %25 + Dökümhane %10")
	check_approx(Economy.production_per_hour(db, s)["iron"], 4.0 * float(db.fields.production_per_hour[0]) * 1.35, 0.0001,
			"bonuslar toplanır, çarpılmaz")


func test_fill_to_capacity() -> void:
	var db := real_db()
	var s := new_state()
	s.resources["wood"] = 100.0
	s.building_levels["depo"] = 2  # 1.700
	var added := Economy.fill_to_capacity(db, s)
	check_approx(s.resources["wood"], 1700.0)
	check_approx(s.resources["iron"], 1700.0)
	check_approx(s.resources["crop"], 800.0, 0.0001, "tahıl ambarı kapasitesi")
	check_approx(added, 1600.0 + 950.0 * 2 + 50.0)
	# balance.test_tools arkadaşlara verilen sürümde false (Ayarlar'daki düğme gizli); kural yine çalışır.


## Üst çubuktaki ipucunun dökümü: kaynaklar ayrı ayrı ve toplamı üretimle aynı.
func test_production_breakdown_sums_to_production() -> void:
	var db := real_db()
	var s := new_state()
	var oasis := MapSite.new()
	oasis.kind = MapSite.KIND_OASIS
	oasis.resource = "iron"
	oasis.x = 2
	oasis.y = 2
	oasis.annexed = true
	s.sites = {oasis.key(): oasis}
	s.building_levels["dokumhane"] = 2
	s.tree_levels["madencilik"] = 3
	s.field_levels[4] = 3
	var breakdown := Economy.production_breakdown(db, s)
	var production := Economy.production_per_hour(db, s)
	for res_id in db.resource_ids:
		var total := 0.0
		for part: Dictionary in breakdown[res_id]:
			total += float(part["amount"])
		check_approx(total, production[res_id], 0.001, "%s dökümünün toplamı" % res_id)
	var sources: Array = breakdown["iron"].map(func(p: Dictionary) -> String: return str(p["source"]))
	check_eq(sources, [Economy.SOURCE_FIELDS, Economy.SOURCE_OASES, Economy.SOURCE_BUILDING, Economy.SOURCE_TREE])
	var base := float(breakdown["iron"][0]["amount"])
	check_approx(float(breakdown["iron"][1]["amount"]), base * 0.25, 0.001, "vaha %25")
	check_eq(int(breakdown["iron"][1]["count"]), 1)
	check_approx(float(breakdown["iron"][3]["amount"]), base * 0.06, 0.001, "Madencilik 3 × %2")
	check_eq(breakdown["wood"].size(), 1, "yalnızca araziler")
	check(UiText.production_tooltip(db, s, "iron").contains("İlhaklı vahalar (1)"), "ipucunda vaha")
