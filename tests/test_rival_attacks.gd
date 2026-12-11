extends TestCase
## Rakip saldırıları (Adım 2): deneme zamanlaması, ordu, yürüyüş, köy savunması (Raids.defend), ganimet ve
## dönüş, toparlanmada yoldaki birlikler, aynı anda tek ordu, min_gap / çevrimdışı kuralı, aç/kapa, kayıt v10.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## Verilen yerde, seviyede, tam güçte rakip; saldırı denemesi `attack_at`'ta (0 = kurulmadı).
func _rival(s: GameStateData, x: int, y: int, level: int, attack_at: float) -> MapSite:
	var db := real_db()
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği %d" % x
	site.color = "#7A3E9D"
	site.x = x
	site.y = y
	site.level = level
	site.base_troops = Rivals.base_troops(db, level)
	site.troops = site.base_troops.duplicate()
	for res_id in db.resource_ids:
		site.stash[res_id] = 0.0
	site.last = s.last
	site.next_level_at = 0.0   # bu testlerde seviye atlamasın
	site.next_attack_at = attack_at
	s.sites[site.key()] = site
	return site


func _state() -> GameStateData:
	var s := new_state(1000.0)
	s.sites.clear()
	s.rival_attacks_enabled = true
	return s


func _events(events: Array[Dictionary], kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for e in events:
		if e["type"] == Simulation.EVENT_RIVAL_ATTACK and e["result"]["kind"] == kind:
			result.append(e["result"])
	return result


func test_launch_sends_half_army_and_marches() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	var events := Simulation.advance(db, s, 1100.0)
	var launched := _events(events, "launched")
	check_eq(launched.size(), 1, "deneme anında yola çıkar")
	var army: Expedition = launched[0]["army"]
	check_eq(army.troops, _troops({"mizrakci": 14, "kilic": 6}), "her türün yarısı (S3: 28 + 12)")
	check_eq(site.troops, _troops({"mizrakci": 14, "kilic": 6, "gozcu": 8}), "gidenler beylikten düşer; gözcüler kalır")
	# uzaklık 5, en yavaş Kılıç (6 kare/sa), hız ×1: 3000 sn
	check_approx(army.end_time - army.start_time, 3000.0, 0.01, "yürüyüş süresi oyuncu seferleriyle aynı formül")
	var interval := site.next_attack_at - 1100.0
	check(interval >= 36.0 * 3600.0 - 0.01 and interval <= 60.0 * 3600.0 + 0.01, "sonraki deneme 36–60 sa sonra")


func test_min_warning_for_close_rivals() -> void:
	var db := real_db()
	var s := _state()
	s.speed = 100
	_rival(s, 4, 0, 3, 1100.0)
	Simulation.advance(db, s, 1100.0)
	var army: Expedition = s.rival_attacks[0]
	# 4 / 6 × 3600 / 100 = 24 sn < 60 → 60 sn
	check_approx(army.end_time - army.start_time, db.rivals.attack_min_warning_seconds, 0.01)


func test_no_launch_below_min_level_or_when_disabled() -> void:
	var db := real_db()
	var s := _state()
	var weak := _rival(s, 5, 0, 2, 1100.0)
	Simulation.advance(db, s, 1100.0)
	check(s.rival_attacks.is_empty(), "seviye 2 saldırmaz")
	check(weak.next_attack_at > 1100.0, "deneme ertelenir")
	var s2 := _state()
	s2.rival_attacks_enabled = false
	_rival(s2, 5, 0, 5, 1100.0)
	Simulation.advance(db, s2, 1100.0)
	check(s2.rival_attacks.is_empty(), "kapalıyken saldırmaz")


func test_rival_wins_steals_and_returns() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	for res_id in db.resource_ids:
		s.resources[res_id] = 700.0
	Simulation.advance(db, s, 1100.0)
	var army: Expedition = s.rival_attacks[0]
	var events := Simulation.advance(db, s, army.end_time)
	var arrived := _events(events, "arrived")
	check_eq(arrived.size(), 1)
	var report: Dictionary = arrived[0]["report"]
	check_eq(report["kind"], Expeditions.REPORT_DEFENSE)
	check(not report["win"], "birliksiz köy yenilir")
	check_eq(report["site_name"], site.name, "raporda saldıranın adı")
	check_eq(report["site_kind"], MapSite.KIND_RIVAL)
	var stolen := Combat.total(report["loot"])
	check(stolen > 0, "kaynak çalınır")
	var hidden := Raids.hidden_per_resource(db, s)
	check(s.resources["wood"] >= minf(700.0, hidden) - 0.01, "Sığınak'taki kısım korunur")
	var stash_total := 0.0
	for res_id in db.resource_ids:
		stash_total += site.stash[res_id]
	check(stash_total >= float(stolen) - 0.01, "çalınan beyliğin ganimetine eklenir (üstüne kendi büyümesi)")
	var survivors := Combat.minus(army.troops, report["lost"])
	check_eq(site.troops, Combat.plus(_troops({"mizrakci": 14, "kilic": 6, "gozcu": 8}), survivors), "sağ kalanlar döner")
	check(s.rival_attacks.is_empty())


func test_village_repels_and_rival_stays_weak() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	s.troops["mizrakci"] = 100
	Simulation.advance(db, s, 1100.0)
	var end_time: float = s.rival_attacks[0].end_time
	var events := Simulation.advance(db, s, end_time)
	var report: Dictionary = _events(events, "arrived")[0]["report"]
	check(report["win"], "köy püskürtür")
	check_eq(Combat.total(report["lost"]), 20, "saldıranların tamamı düşer")
	check_eq(site.troops, _troops({"mizrakci": 14, "kilic": 6, "gozcu": 8}), "beylik zayıf kalır")
	# Sonra kayıplar toparlanır (8 oyun saati).
	World.update_site(db, s, site, end_time + 8.0 * 3600.0)
	check_eq(site.troops, site.base_troops, "toparlanır")


func test_marching_troops_are_not_regenerated_at_home() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	Simulation.advance(db, s, 1100.0)
	World.update_site(db, s, site, 2000.0)
	check_eq(site.troops, _troops({"mizrakci": 14, "kilic": 6, "gozcu": 8}), "yoldakiler eksik sayılmaz")


func test_only_one_army_marches() -> void:
	var db := real_db()
	var s := _state()
	_rival(s, 5, 0, 3, 1100.0)
	var second := _rival(s, -5, 0, 3, 1100.0)
	Simulation.advance(db, s, 1100.0)
	check_eq(s.rival_attacks.size(), 1, "aynı anda tek ordu")
	var arrival: float = s.rival_attacks[0].end_time
	var waiting := second if s.rival_attacks[0].x == 5 else s.site_at(5, 0)
	check(waiting.next_attack_at >= arrival, "ikinci rakip ilk ordunun varışından sonra dener")


func test_gap_after_arrival_pushes_all_rivals() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	var other := _rival(s, -5, 0, 3, 1.0e9)
	Simulation.advance(db, s, 1100.0)
	var arrival: float = s.rival_attacks[0].end_time
	other.next_attack_at = arrival + 10.0
	site.next_attack_at = arrival + 20.0
	Simulation.advance(db, s, arrival)
	var gap := db.rivals.attack_min_gap_minutes * 60.0
	check(other.next_attack_at >= arrival + gap - 0.01, "diğer rakip en az min_gap sonra")
	check(site.next_attack_at >= arrival + gap - 0.01, "saldıran da en az min_gap sonra")


func test_offline_resolves_at_most_one_attack() -> void:
	var db := real_db()
	var s := _state()
	s.troops["mizrakci"] = 500   # hepsini püskürtsün, birlikler hep tam dönsün
	_rival(s, 5, 0, 5, 1100.0)
	_rival(s, -5, 0, 5, 1200.0)
	_rival(s, 0, 5, 5, 1300.0)
	var events := Simulation.advance(db, s, 1000.0 + 500.0 * 3600.0)
	check_eq(_events(events, "arrived").size(), 1, "çevrimdışı en fazla bir saldırı sonuçlanır")
	for k: String in s.sites:
		check(s.sites[k].next_attack_at >= 1000.0 + 500.0 * 3600.0, "sonraki denemeler dönüşten sonra")


func test_disabling_recalls_armies() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	Simulation.advance(db, s, 1100.0)
	Rivals.set_attacks_enabled(db, s, false, 1200.0)
	check(s.rival_attacks.is_empty(), "yoldaki ordu geri çekilir")
	check_eq(site.troops, site.base_troops, "birlikler beyliğe döner")
	check(not s.rival_attacks_enabled)


func test_save_roundtrip_keeps_marching_army() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	Simulation.advance(db, s, 1100.0)
	var army: Expedition = s.rival_attacks[0]
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1100.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(loaded.rival_attacks.size(), 1)
	check_eq(loaded.rival_attacks[0].troops, army.troops)
	check_approx(loaded.rival_attacks[0].end_time, army.end_time, 0.01)
	check_approx(loaded.site_at(5, 0).next_attack_at, site.next_attack_at, 0.01)
	check_eq(loaded.rival_rng, s.rival_rng)
	check(loaded.rival_attacks_enabled)


func test_v9_save_gets_attack_schedule() -> void:
	var db := real_db()
	var s := with_rivals(new_state(1000.0))
	var d := SaveCodec.encode(s)
	d = flatten_villages(d)
	d["version"] = 9
	d.erase("rival_attacks")
	for k: String in d["sites"]:
		d["sites"][k].erase("next_attack_at")
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 5000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check(loaded.rival_attacks_enabled, "varsayılan açık")
	var first_min := 5000.0 + db.rivals.attack_first_after_hours * 3600.0 / loaded.speed
	for k: String in loaded.sites:
		var site: MapSite = loaded.sites[k]
		if site.is_rival():
			check(site.next_attack_at >= first_min - 0.01, "ilk deneme şimdiden en az first_after sonra")


func test_army_with_unknown_rival_is_dropped() -> void:
	var db := real_db()
	var s := _state()
	_rival(s, 5, 0, 3, 1100.0)
	Simulation.advance(db, s, 1100.0)
	var d := SaveCodec.encode(s)
	d["rival_attacks"]["armies"][0]["x"] = 6
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1100.0, warnings)
	check(loaded.rival_attacks.is_empty())
	check(not warnings.is_empty())


func test_genitive_suffix() -> void:
	check_eq(UiText.with_genitive("Karaca Beyliği"), "Karaca Beyliği'nin")
	check_eq(UiText.with_genitive("Aksu"), "Aksu'nun")
	check_eq(UiText.with_genitive("Demirtaş"), "Demirtaş'ın")
