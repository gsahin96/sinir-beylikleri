extends TestCase
## Kayıt biçimi: gidiş-dönüş, JSON üzerinden geçiş, eksik/bozuk alanlara hoşgörü, sürüm kontrolü.


## Durumu gerçek kayıttaki gibi JSON metnine çevirip geri okur.
func _through_json(s: GameStateData, now: float, warnings: PackedStringArray) -> GameStateData:
	var text := JSON.stringify(SaveCodec.encode(s), "\t", false, true)
	var parsed: Dictionary = JSON.parse_string(text)
	return SaveCodec.decode(real_db(), parsed, now, warnings)


func test_round_trip_through_json() -> void:
	var db := real_db()
	var s := with_oxen(new_state(1727550000.25))
	s.speed = 10
	s.village_name = "Söğüt"
	s.field_levels[3] = 4
	s.building_levels["depo"] = 2
	check_eq(Construction.start_building_upgrade(db, s, "ambar", s.last), Construction.RESULT_OK)
	check_eq(Construction.start_field_upgrade(db, s, 5, s.last), Construction.RESULT_OK)
	s.resources["iron"] = 123.456

	var warnings := PackedStringArray()
	var loaded := _through_json(s, s.last + 5.0, warnings)
	check(loaded != null, "kayıt okunmalı")
	check(warnings.is_empty(), "uyarı olmamalı: %s" % warnings)
	check_eq(loaded.map_seed, 42)
	check_eq(loaded.speed, 10)
	check_eq(loaded.village_name, "Söğüt")
	check_approx(loaded.last, 1727550000.25, 0.001)
	check_eq(loaded.field_levels, s.field_levels)
	check_eq(loaded.building_levels, s.building_levels)
	for res_id in db.resource_ids:
		check_approx(loaded.resources[res_id], s.resources[res_id], 0.0001, res_id)
	check_eq(loaded.queue.size(), 2)
	var job := loaded.job_in(GameStateData.SLOT_VILLAGE)
	check_eq(job.building_id, "ambar")
	check_eq(job.to_level, 1)
	check_approx(job.end_time, s.job_in(GameStateData.SLOT_VILLAGE).end_time, 0.001)
	check_eq(job.cost, s.job_in(GameStateData.SLOT_VILLAGE).cost)
	check_eq(loaded.job_in(GameStateData.SLOT_FIELD).field_index, 5)


func test_encode_has_version() -> void:
	check_eq(SaveCodec.encode(new_state())["version"], SaveCodec.CURRENT_VERSION)


func test_newer_version_is_rejected() -> void:
	var d := SaveCodec.encode(new_state())
	d["version"] = SaveCodec.CURRENT_VERSION + 1
	var warnings := PackedStringArray()
	check(SaveCodec.decode(real_db(), d, 2000.0, warnings) == null, "yeni sürüm kaydı açılmamalı")
	check(not warnings.is_empty())


func test_missing_fields_use_defaults() -> void:
	var warnings := PackedStringArray()
	var s := SaveCodec.decode(real_db(), {"version": 1, "building_levels": {"konak": 4}}, 2000.0, warnings)
	check(s != null)
	check_eq(s.building_level("konak"), 4)
	check_eq(s.resources["wood"], 750.0)
	check_eq(s.last, 2000.0, "zaman yoksa çevrimdışı ilerleme yapılmaz")
	check_eq(s.speed, 25)
	check_eq(s.field_levels.size(), 18)
	check(not warnings.is_empty(), "düzeltmeler uyarı olarak bildirilmeli")


func test_save_without_version_is_migrated() -> void:
	var d := SaveCodec.encode(new_state())
	d = flatten_villages(d)
	d.erase("version")
	var warnings := PackedStringArray()
	var s := SaveCodec.decode(real_db(), d, 2000.0, warnings)
	check(s != null, "sürümsüz kayıt v0 kabul edilip taşınmalı")
	check_eq(s.building_level("konak"), 1)


## v57 → v58: yerin tek "intel"i ilk oyuncunun keşif bilgisi olur.
func test_v57_intel_belongs_to_first_player() -> void:
	var s := new_state()
	var key: String = s.sites.keys()[0]
	var d := SaveCodec.encode(s)
	d["version"] = 57
	d["sites"][key]["intel"] = {"time": 500.0, "troops": {"eskiya": 4}, "stash": {"wood": 10}}
	var loaded := SaveCodec.decode(real_db(), d, 2000.0, PackedStringArray())
	var intel: Dictionary = loaded.sites[key].intel_of(loaded.player.id)
	check_approx(float(intel.get("time", 0.0)), 500.0, 0.001, "ilk oyuncunun bilgisi")
	check_eq(int(intel["troops"]["eskiya"]), 4)


func test_field_count_mismatch_is_tolerated() -> void:
	var d := SaveCodec.encode(new_state())
	d["players"][0]["villages"][0]["field_levels"] = [3, 2, 1]
	var warnings := PackedStringArray()
	var s := SaveCodec.decode(real_db(), d, 2000.0, warnings)
	check_eq(s.field_levels.size(), 18)
	check_eq(s.field_levels[0], 3)
	check_eq(s.field_levels[17], 0)
	check(not warnings.is_empty())


func test_levels_are_clamped() -> void:
	var d := SaveCodec.encode(new_state())
	d["players"][0]["villages"][0]["building_levels"]["depo"] = 99
	d["players"][0]["villages"][0]["field_levels"][0] = -4
	var s := SaveCodec.decode(real_db(), d, 2000.0, PackedStringArray())
	check_eq(s.building_level("depo"), 10)
	check_eq(s.field_levels[0], 0)


func test_invalid_job_is_dropped_and_refunded() -> void:
	var db := real_db()
	var st := new_state()
	Construction.start_building_upgrade(db, st, "depo", 1000.0)
	var d := SaveCodec.encode(st)
	d["players"][0]["villages"][0]["queue"]["village"]["building_id"] = "kale"  # artık tanımlı olmayan bina
	var warnings := PackedStringArray()
	var s := SaveCodec.decode(db, d, 2000.0, warnings)
	check(s.queue.is_empty(), "geçersiz iş kaldırılmalı")
	check_eq(s.resources["clay"], 750.0, "ödenen maliyet iade edilmeli")
	check(not warnings.is_empty())


func test_unknown_speed_falls_back_to_default() -> void:
	var d := SaveCodec.encode(new_state())
	d["speed"] = 7
	var s := SaveCodec.decode(real_db(), d, 2000.0, PackedStringArray())
	check_eq(s.speed, 25)
