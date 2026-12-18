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
	check_approx(March.army_seconds(db, s, _troops({"kilic": 2, "akinci": 1}), 3, 0), 180.0)
	check_approx(March.army_seconds(db, s, _troops({"gozcu": 1}), 3, 4), 5.0 / 18.0 * 3600.0 / 10.0)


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
	check_eq(site.intel_of(s.player.id)["troops"], {"eskiya": 10}, "keşfedenin bilgisi")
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
	check_eq(report["own_village_name"], s.village.name, "raporda çıkış köyünün adı")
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
	var p0 := float(db.fields.production_per_hour[0])
	check_approx(Economy.production_per_hour(db, s)["wood"], 4.0 * p0 * 1.25, 0.0001, "+%25 kereste")
	check_approx(Economy.production_per_hour(db, s)["clay"], 4.0 * p0, 0.0001, "diğer kaynaklar değişmez")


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
	d = flatten_villages(d)
	d["version"] = 2
	for key: String in ["sites", "moves", "reports", "flags", "next_id"]:
		d.erase(key)
	d["map_seed"] = 42
	var warnings := PackedStringArray()
	var s := SaveCodec.decode(db, d, 2000.0, warnings)
	check(s != null)
	check(warnings.is_empty(), str(warnings))
	check_eq(s.sites.size(), 16 + real_db().world.size_def(15).rivals + real_db().gold.vein_count(15), "yerler (ve v9 öncesi olduğu için rakipler) tohumdan üretilir")
	check(s.sites.has("2,-1"), "tohum 42'nin ilk obası (prototiple aynı)")


func test_hamam_heals_part_of_the_fallen_after_victory() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["hamam"] = 10  # %30
	s.troops["kilic"] = 10
	# Kayıp round(10 × (200/450)^1.5) = 3 → iyileşen round(3 × 0,3) = 1
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"kilic": 10}), 1000.0)
	Simulation.advance(db, s, s.moves[0].end_time + 0.001)
	var report := s.reports[0]
	check(report["win"], "zafer")
	check_eq(int(report["lost"]["kilic"]), 3, "rapordaki kayıp savaşta düşenlerdir")
	check_eq(report["healed"], _troops({"kilic": 1}))
	var back := s.moves[0]
	check_eq(back.troops["kilic"], 8, "7 sağ + 1 iyileşen döner")
	var loot_total := Combat.total(report["loot"])
	check(loot_total <= 7 * 50, "iyileşenler ganimet taşımaz: %d" % loot_total)
	Simulation.advance(db, s, back.end_time + 0.001)
	check_eq(s.troops["kilic"], 8)


func test_hamam_does_not_heal_after_defeat() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["hamam"] = 10
	s.troops["mizrakci"] = 3
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, _troops({"mizrakci": 3}), 1000.0)
	Simulation.advance(db, s, s.moves[0].end_time + 1.0)
	check(not s.reports[0]["win"], "yenilgi")
	check(s.reports[0]["healed"].is_empty(), "yenilgide iyileşen yok")
	check(s.moves.is_empty(), "kimse dönmez")


func test_heal_ratio_and_rounding() -> void:
	var db := real_db()
	var s := _state()
	check_approx(Combat.heal_ratio(db, s), 0.0, 0.0001, "Hamam yok")
	check(Combat.healed(_troops({"kilic": 5}), 0.0).is_empty())
	s.building_levels["hamam"] = 4
	check_approx(Combat.heal_ratio(db, s), 0.12, 0.0001, "%3 × 4")
	check_eq(Combat.healed(_troops({"kilic": 10, "mizrakci": 2, "akinci": 0}), 0.12), _troops({"kilic": 1}),
			"round(1,2) = 1, round(0,24) = 0, sıfırlar çıkar")
	check_eq(Combat.healed(_troops({"kilic": 3}), 1.0), _troops({"kilic": 3}), "kayıptan fazla iyileşmez")


func test_heal_ratio_is_capped_at_one() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	files["buildings"]["buildings"]["hamam"]["effects"]["heal_per_level"] = 0.2
	var db := GameDb.from_dicts(files)
	check(db.is_valid(), str(db.errors))
	var s := new_state()
	s.building_levels["hamam"] = 10
	check_approx(Combat.heal_ratio(db, s), 1.0, 0.0001, "toplam en fazla 1")


## Vaha kahramanla ilhak edilir (Görkem'in kararı, 2026-12-11): temizlenmiş vahaya kahraman gidince ilhak.
func test_hero_annexes_cleared_oasis() -> void:
	var db := real_db()
	var s := with_hero(new_state())
	s.building_levels["konak"] = 3
	var oasis := MapSite.new()
	oasis.kind = MapSite.KIND_OASIS
	oasis.resource = "iron"
	oasis.level = 1
	oasis.x = 2
	oasis.y = 1
	oasis.last = 1000.0
	s.sites = {oasis.key(): oasis}
	s.troops["mizrakci"] = 5
	# Hayvanları olan vahaya kahramansız: ilhak yok.
	oasis.troops = {"kurt": 1} as Dictionary[String, int]
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 2, 1, _troops({"mizrakci": 5}), 1000.0), Expeditions.RESULT_OK)
	Simulation.advance(db, s, 1000.0 + March.army_seconds(db, s, _troops({"mizrakci": 5}), 2, 1) + 1.0)
	check(not oasis.annexed, "kahraman yoktu")
	check_eq(oasis.troop_count(), 0, "temizlendi")
	# Kahraman tek başına gider: ilhak.
	var t := s.last
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 2, 1, {} as Dictionary[String, int], t, true), Expeditions.RESULT_OK)
	Simulation.advance(db, s, t + March.army_seconds(db, s, {} as Dictionary[String, int], 2, 1, true) + 1.0)
	check(oasis.annexed, "kahramanla ilhak edildi")
	var report: Dictionary = s.reports.filter(func(r: Dictionary) -> bool: return r.has("annex"))[0]
	check_eq(report["annex"], "annexed")
