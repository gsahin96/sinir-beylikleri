extends TestCase
## Seferler: gönderme kuralları, yol süresi, keşif, yağma (zafer/yenilgi), ganimet, dönüş,
## seferdeki ordunun tüketimi, vaha bonusu, raporlar ve kayıt v3.


## Kışla 1, hız ×1, (3,0)'da seviye 1 eşkıya obası (10 eşkıya, her kaynaktan 260 ganimet).
func _state() -> GameStateData:
	var s := new_state(1000.0)
	s.building_levels["kisla"] = 1
	var camp := MapSite.new()
	camp.kind = MapSite.KIND_CAMP
	camp.level = 1
	camp.x = 3
	camp.y = 0
	camp.base_troops = {"eskiya": 10}
	camp.troops = {"eskiya": 10}
	camp.stash = {"wood": 260.0, "clay": 260.0, "iron": 260.0, "crop": 260.0}
	camp.last = 1000.0
	s.sites = {camp.key(): camp}
	return s


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


func test_travel_time_uses_slowest_unit() -> void:
	var db := real_db()
	var s := _state()
	s.speed = 10
	# uzaklık 3, en yavaş Kılıç Ustası (6 kare/sa): 3 / 6 × 3600 / 10 = 180 sn
	check_approx(Expeditions.travel_time(db, s, _troops({"kilic": 2, "akinci": 1}), 3, 0), 180.0)
	check_approx(Expeditions.travel_time(db, s, _troops({"gozcu": 1}), 3, 4), 5.0 / 18.0 * 3600.0 / 10.0)


func test_send_checks() -> void:
	var db := real_db()
	var s := _state()
	s.troops["mizrakci"] = 5
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 5, 5, _troops({"mizrakci": 1})),
			Expeditions.FAIL_INVALID_TARGET, "boş kare")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, {} as Dictionary[String, int]),
			Expeditions.FAIL_NO_TROOPS)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"mizrakci": 6})),
			Expeditions.FAIL_NOT_ENOUGH)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_SCOUT, 3, 0, _troops({"mizrakci": 1})),
			Expeditions.FAIL_SCOUT_ONLY, "keşfe yalnızca keşifçi")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"mizrakci": 5})),
			Expeditions.RESULT_OK)


func test_send_moves_troops_out() -> void:
	var db := real_db()
	var s := _state()
	s.troops["mizrakci"] = 5
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"mizrakci": 3}), 1000.0),
			Expeditions.RESULT_OK)
	check_eq(s.troops["mizrakci"], 2)
	check_eq(s.moves.size(), 1)
	check_approx(s.moves[0].end_time, 1000.0 + 3.0 / 7.0 * 3600.0)
	check_eq(Economy.army_upkeep(db, s), 5, "seferdeki birlikler de tüketir")


func test_attack_with_only_scouts_becomes_scout() -> void:
	var db := real_db()
	var s := _state()
	s.troops["gozcu"] = 2
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"gozcu": 2}), 1000.0)
	check_eq(s.moves[0].type, Expedition.TYPE_SCOUT)


func test_scout_reports_without_losses() -> void:
	var db := real_db()
	var s := _state()
	s.troops["gozcu"] = 2
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, 3, 0, _troops({"gozcu": 2}), 1000.0)
	var arrival: float = s.moves[0].end_time
	var events := Simulation.advance(db, s, arrival + 1.0)
	check_eq(events.size(), 1)
	check_eq(s.reports.size(), 1)
	var report := s.reports[0]
	check_eq(report["kind"], Expeditions.REPORT_SCOUT)
	check_eq(report["defenders"], {"eskiya": 10})
	check(s.flags.get("scouted", false), "keşif işareti")
	var site := s.site_at(3, 0)
	check_eq(site.intel["troops"], {"eskiya": 10})
	check_eq(s.moves.size(), 1, "gözcüler dönüyor")
	check(s.moves[0].is_return())
	Simulation.advance(db, s, arrival * 2)
	check_eq(s.troops["gozcu"], 2, "kayıpsız döndüler")
	check(s.moves.is_empty())


func test_victorious_raid_brings_loot() -> void:
	var db := real_db()
	var s := _state()
	s.troops["kilic"] = 10
	var wood_before: float = s.resources["wood"]
	# 10 Kılıç (A 450) vs 10 eşkıya (D 200): kayıp round(10 × (200/450)^1.5) = 3
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"kilic": 10}), 1000.0)
	var arrival: float = s.moves[0].end_time
	Simulation.advance(db, s, arrival + 0.001)
	var report := s.reports[0]
	check(report["win"], "zafer")
	check_eq(int(report["lost"]["kilic"]), roundi(10 * pow(200.0 / 450.0, 1.5)))
	var survivors := 10 - int(report["lost"]["kilic"])
	var site := s.site_at(3, 0)
	check_eq(site.troop_count(), 0, "savunanlar yok edildi")
	check(site.respawn_at > 0.0, "yeniden dolma zamanı kuruldu")
	check(s.flags.get("camp_won", false), "oba yağmalandı işareti")
	# Ganimet: 7 × 50 = 350 taşıma; ganimet biraz büyümüş (yol süresince) ve orantılı alınır.
	var loot_total := 0
	for res_id: String in report["loot"]:
		loot_total += int(report["loot"][res_id])
	check(loot_total <= survivors * 50 and loot_total >= survivors * 50 - 4, "taşıma kapasitesi kadar: %d" % loot_total)
	var back := s.moves[0]
	check(back.is_return())
	check_eq(back.troops["kilic"], survivors)
	Simulation.advance(db, s, back.end_time + 0.001)
	check_eq(s.troops["kilic"], survivors)
	check(s.resources["wood"] > wood_before, "ganimet depoya girdi")


func test_lost_raid_returns_nobody() -> void:
	var db := real_db()
	var s := _state()
	s.troops["mizrakci"] = 3
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"mizrakci": 3}), 1000.0)
	Simulation.advance(db, s, s.moves[0].end_time + 1.0)
	check(not s.reports[0]["win"], "yenilgi")
	check(s.moves.is_empty(), "kimse dönmez")
	check_eq(s.troops["mizrakci"], 0)
	check_eq(s.site_at(3, 0).troops["eskiya"], 10 - roundi(10 * pow(30.0 / 200.0, 1.5)))


func test_reports_are_capped_newest_first() -> void:
	var db := real_db()
	var s := _state()
	for i in 45:
		var report := Expeditions.make_report(Expeditions.REPORT_SCOUT, 1000.0 + i, s.site_at(3, 0))
		Expeditions.add_report(db, s, report)
	check_eq(s.reports.size(), 40, "en fazla 40 rapor")
	check_eq(s.reports[0]["time"], 1044.0, "yeni rapor başta")
	check_eq(Expeditions.unread_count(s), 40)
	Expeditions.mark_all_read(s)
	check_eq(Expeditions.unread_count(s), 0)


func test_annexed_oasis_boosts_production() -> void:
	var db := real_db()
	var s := new_state()
	var oasis := MapSite.new()
	oasis.kind = MapSite.KIND_OASIS
	oasis.resource = "wood"
	oasis.x = 2
	oasis.y = 2
	oasis.annexed = true
	s.sites = {oasis.key(): oasis}
	check_approx(Economy.production_per_hour(db, s)["wood"], 8.0 * 1.25, 0.0001, "+%25 kereste")
	check_approx(Economy.production_per_hour(db, s)["clay"], 8.0, 0.0001, "diğer kaynaklar değişmez")


func test_save_round_trip_with_world() -> void:
	var db := real_db()
	var s := _state()
	s.troops["gozcu"] = 2
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, 3, 0, _troops({"gozcu": 1}), 1000.0)
	Expeditions.add_report(db, s, Expeditions.make_report(Expeditions.REPORT_SCOUT, 1000.0, s.site_at(3, 0)))
	s.flags["scouted"] = true
	var text := JSON.stringify(SaveCodec.encode(s), "", false, true)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(loaded.sites.size(), 1, "kayıttaki yerler korunur (yeniden üretilmez)")
	check_eq(loaded.site_at(3, 0).troops, {"eskiya": 10} as Dictionary[String, int])
	check_eq(loaded.moves.size(), 1)
	check_eq(loaded.moves[0].troops, {"gozcu": 1} as Dictionary[String, int])
	check_eq(loaded.reports.size(), 1)
	check(loaded.flags.get("scouted", false))
	check(loaded.next_id > loaded.moves[0].id, "kimlik sayacı ilerde")


func test_v2_save_gets_generated_world() -> void:
	var db := real_db()
	var d := SaveCodec.encode(new_state())
	d["version"] = 2
	for key: String in ["sites", "moves", "reports", "flags", "next_id"]:
		d.erase(key)
	d["map_seed"] = 42
	var warnings := PackedStringArray()
	var s := SaveCodec.decode(db, d, 2000.0, warnings)
	check(s != null)
	check(warnings.is_empty(), str(warnings))
	check_eq(s.sites.size(), 16, "yerler kayıttaki tohumdan üretilir")
	check(s.sites.has("2,-1"), "tohum 42'nin ilk obası (prototiple aynı)")
