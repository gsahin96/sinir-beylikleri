extends TestCase
## Rakip saldırıları: deneme zamanlaması, yürüyüş, köy savunması (Raids.defend), ganimet ve dönüş, toparlanmada yoldaki
## birlikler, aynı anda tek ordu, min_gap / çevrimdışı kuralı, aç/kapa, kayıt. Akıl (RivalMind; Görkem, 2026-12-14):
## önce keşif, savunmayı yenecek en küçük ordu, güçlü köyde bekleme, intikam, koçbaşı; obaların büyümesi.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## Verilen yerde, seviyede, tam güçte rakip; saldırı denemesi `attack_at`'ta (0 = kurulmadı). `known`: oyuncunun köyünü
## şimdi keşfetmiş (keşif atlanır).
func _rival(s: GameStateData, x: int, y: int, level: int, attack_at: float, known: bool = true) -> MapSite:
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
	if known:
		rival_knows(s, site, s.village, s.last)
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


func test_launch_sends_smallest_winning_army() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	var events := Simulation.advance(db, s, 1100.0)
	var launched := _events(events, "launched")
	check_eq(launched.size(), 1, "deneme anında yola çıkar")
	var army: Expedition = launched[0]["army"]
	check_eq(int(launched[0].get("player", 0)), s.player.id, "olay hedefin sahibine (çevrimiçinde yalnızca ona duyurulur)")
	# Birliksiz köy (sabit savunma 10): ordunun %80'inin onda biri yeter (S3: 42 mızrakçı, 18 kılıç → 4 + 2).
	check_eq(army.troops, _troops({"mizrakci": 4, "kilic": 2}), "savunmayı yenecek en küçük ordu")
	check_eq(site.troops, Combat.minus(site.base_troops, army.troops), "gidenler beylikten düşer; gözcüler kalır")
	# uzaklık 5, en yavaş Kılıç (6 kare/sa), hız ×1: 3000 sn
	check_approx(army.end_time - army.start_time, 3000.0, 0.01, "yürüyüş süresi oyuncu seferleriyle aynı formül")
	var interval := site.next_attack_at - 1100.0
	check(interval >= 24.0 * 3600.0 - 0.01 and interval <= 36.0 * 3600.0 + 0.01, "sonraki deneme 24–36 sa sonra")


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
	var weak := _rival(s, 5, 0, 1, 1100.0)
	Simulation.advance(db, s, 1100.0)
	check(s.rival_attacks.is_empty(), "seviye 1 saldırmaz")
	check(weak.next_attack_at > 1100.0, "deneme ertelenir")
	var s2 := _state()
	s2.rival_attacks_enabled = false
	_rival(s2, 5, 0, 5, 1100.0)
	Simulation.advance(db, s2, 1100.0)
	check(s2.rival_attacks.is_empty(), "kapalıyken saldırmaz")
	check(s2.rival_scouts.is_empty(), "kapalıyken keşfe de çıkmaz")


func test_rival_wins_steals_and_returns() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	for res_id in db.resource_ids:
		s.resources[res_id] = 700.0
	Simulation.advance(db, s, 1100.0)
	var army: Expedition = s.rival_attacks[0]
	var home := site.troops.duplicate()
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
	check_eq(site.troops, Combat.plus(home, survivors), "sağ kalanlar döner")
	check(s.rival_attacks.is_empty())


func test_village_repels_stale_intel_and_rival_stays_weak() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	s.troops["mizrakci"] = 100   # keşiften sonra güçlendi: beylik eski bilgiyle küçük ordu yollar
	Simulation.advance(db, s, 1100.0)
	var army: Expedition = s.rival_attacks[0]
	var events := Simulation.advance(db, s, army.end_time)
	var report: Dictionary = _events(events, "arrived")[0]["report"]
	check(report["win"], "köy püskürtür")
	check_eq(Combat.total(report["lost"]), Combat.total(army.troops), "saldıranların tamamı düşer")
	check(Combat.total(site.troops) <= Combat.total(Rivals.full_troops(db, site)) - Combat.total(army.troops) + 4,
			"beylik zayıf kalır")
	# Sonra kayıplar toparlanır (6 oyun saati; oyuncunun ordusuna ayak uydurduğu sayıya).
	World.update_site(db, s, site, army.end_time + 6.0 * 3600.0)
	check_eq(site.troops, Rivals.full_troops(db, site), "toparlanır")


func test_marching_troops_are_not_regenerated_at_home() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	Simulation.advance(db, s, 1100.0)
	var army: Expedition = s.rival_attacks[0]
	World.update_site(db, s, site, 2000.0)
	check_eq(site.troops, Combat.minus(site.base_troops, army.troops), "yoldakiler eksik sayılmaz")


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


## Görkem (2026-12-21, çevrimiçi): "beylikler düzgün çalışmıyor": aynı anda tek beylik ordusu sınırı dünya genelindeydi,
## 6 oyunculu dünyada beylikler neredeyse yalnızca gözcü yolluyordu. Artık her oyuncuya ayrı (tek oyunculuda aynı).
func test_one_army_per_player_in_multiplayer() -> void:
	var db := real_db()
	var s := _state()
	var other := GameStateData.add_player(db, s, 20, 0, 1000.0)
	other.protected_until = 0.0
	_rival(s, 5, 0, 3, 1100.0)
	var far := _rival(s, 24, 0, 3, 1100.0, false)
	rival_knows(s, far, other.villages[0], s.last)
	_rival(s, -5, 0, 3, 1100.0)
	Simulation.advance(db, s, 1100.0)
	var targets := {}
	for army in s.rival_attacks:
		targets[s.owner_of(s.any_village_by_id(army.target_id)).id] = true
	check_eq(s.rival_attacks.size(), 2, "iki oyuncuya birer ordu")
	check_eq(targets.size(), 2)


## Görkem (2026-12-21): tabi etme kalktı; "saldırılardan çok zarar gören beylikler daha fazla savunma askeri üretsin",
## seçimi her ağır yenilgide (savunanlar sıfırlanınca) savunma birlikleri +%25, en çok ×3.
func test_defeated_rival_trains_more_defenders() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["konak"] = 9   # eskiden tabiiyet hakkı verirdi
	var site := _rival(s, 5, 0, 3, 1.0e12)
	s.troops["kilic"] = 1000
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 5, 0, _troops({"kilic": 1000}), s.last),
			Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves[0].end_time)
	var report: Dictionary = s.reports[0]
	check(report["win"], "zafer")
	check(not report.has("vassal"), "tabi olmaz")
	check(site.is_rival())
	check_approx(site.defense_boost, 1.0 + db.rivals.defense_per_defeat, 0.0001)
	var full := Rivals.full_troops(db, site)
	var defenders := 0
	for unit_id: String in site.base_troops:
		var factor := maxf(site.pace, 1.0) * (site.defense_boost if Rivals.is_defensive(db, unit_id) else 1.0)
		if db.units[unit_id].scout or not db.units[unit_id].siege.is_empty():
			factor = 1.0
		check_eq(full[unit_id], ceili(site.base_troops[unit_id] * factor) if factor > 1.0 else site.base_troops[unit_id],
				unit_id)
		defenders += 1 if Rivals.is_defensive(db, unit_id) else 0
	check(defenders > 0, "beylikte savunma birliği var (Mızrakçı)")
	for i in 20:
		Rivals.note_defeat(db, site)
	check_approx(site.defense_boost, db.rivals.defense_max_factor, 0.0001, "en çok ×3")
	var back := MapSite.from_dict(JSON.parse_string(JSON.stringify(site.to_dict())))
	check_approx(back.defense_boost, site.defense_boost, 0.0001, "kayıtta")


## Eski kayıtta tabi olan beylik (kayıt v63) yeniden bağımsız: büyür ve saldırır.
func test_old_vassal_becomes_independent() -> void:
	var db := real_db()
	var s := _state()
	_rival(s, 5, 0, 3, 0.0)
	var d := SaveCodec.encode(s)
	d["version"] = 62
	d["sites"]["5,0"]["vassal"] = true
	d["sites"]["5,0"]["owner"] = s.village.id
	d["sites"]["5,0"]["next_attack_at"] = 0.0
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(d)), 2000.0, warnings)
	var site := back.site_at(5, 0)
	check(site.next_attack_at > 2000.0, "saldırı zamanlandı")
	check_eq(site.owner_village, 0)
	check(not site.to_dict().has("vassal"))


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
	_rival(s, 5, 0, 5, 1100.0)
	_rival(s, -5, 0, 5, 1200.0)
	_rival(s, 0, 5, 5, 1300.0)
	s.troops["mizrakci"] = 500   # keşiften sonra: hepsini püskürtsün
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


func test_save_roundtrip_keeps_marching_army_and_intel() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0)
	Simulation.advance(db, s, 1100.0)
	var army: Expedition = s.rival_attacks[0]
	site.grudges["1"] = 9999.0
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1100.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(loaded.rival_attacks.size(), 1)
	check_eq(loaded.rival_attacks[0].troops, army.troops)
	check_approx(loaded.rival_attacks[0].end_time, army.end_time, 0.01)
	check_approx(loaded.site_at(5, 0).next_attack_at, site.next_attack_at, 0.01)
	check_eq(loaded.rival_rng, s.rival_rng)
	check(loaded.rival_attacks_enabled)
	check_eq(loaded.site_at(5, 0).scouted.keys(), site.scouted.keys(), "keşif bilgisi kayıtta")
	check_approx(float(loaded.site_at(5, 0).grudges["1"]), 9999.0, 0.01, "kin kayıtta")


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


# --- Akıl (RivalMind) ---

func test_scouts_first_then_attack() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0, false)
	Simulation.advance(db, s, 1100.0)
	check(s.rival_attacks.is_empty(), "bilgi yokken saldırmaz")
	check_eq(s.rival_scouts.size(), 1, "önce gözcü yollar")
	var scout: Expedition = s.rival_scouts[0]
	check_eq(scout.troops, _troops({"gozcu": 4}), "gözcülerinin yarısı (8'in 4'ü)")
	check_eq(scout.target_id, s.village.id)
	var events := Simulation.advance(db, s, scout.end_time + 1.0)
	var scouted := _events(events, RivalMind.KIND_SCOUTED)
	check_eq(scouted.size(), 1)
	check(scouted[0]["success"], "gözcüsüz köy keşfedilir")
	check(site.scouted.has(str(s.village.id)), "bilgi beyliğe yazılır")
	var report: Dictionary = s.reports[0]
	check_eq(report["kind"], Expeditions.REPORT_DEFENSE)
	check(report["scout"], "oyuncuya keşif raporu")
	check_eq(report["site_name"], site.name)
	check_eq(site.troops.get("gozcu", 0), 8, "gözcüler döner")
	# Keşiften sonra karar: saldırı.
	Simulation.advance(db, s, site.next_attack_at + 1.0)
	check_eq(s.rival_attacks.size(), 1, "keşiften sonra saldırır")


func test_village_scouts_repel_rival_scouts() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 3, 1100.0, false)
	s.troops["gozcu"] = 20
	Simulation.advance(db, s, 1100.0)
	var scout: Expedition = s.rival_scouts[0]
	var events := Simulation.advance(db, s, scout.end_time + 1.0)
	var scouted := _events(events, RivalMind.KIND_SCOUTED)
	check(not scouted[0]["success"], "köyün gözcüleri püskürtür")
	check(not site.scouted.has(str(s.village.id)), "bilgi yok")
	check(s.reports[0]["win"], "oyuncunun raporunda kazanç")
	check(site.troops.get("gozcu", 0) < 8, "beyliğin gözcüleri düşer")
	check_eq(s.troops["gozcu"], 20, "savunan gözcüler ölmez")
	check(site.next_attack_at >= scout.end_time + Rivals.attack_interval_seconds(db, s) * 0.5, "bir aralık bekler")


func test_waits_when_village_too_strong() -> void:
	var db := real_db()
	var s := _state()
	s.troops["mizrakci"] = 500
	var site := _rival(s, 5, 0, 5, 1100.0)
	Simulation.advance(db, s, 1100.0)
	check(s.rival_attacks.is_empty(), "yenemeyeceği köye saldırmaz")
	check(Combat.total(site.troops) >= Combat.total(site.base_troops), "ordusunu harcamaz (ayak uydurup büyüyebilir)")
	check_eq(site.holds, 1, "bir kez bekledi")
	check(site.next_attack_at > 1100.0, "sonra yeniden dener")


func test_grudge_targets_the_player_who_struck() -> void:
	var db := real_db()
	var s := _state()
	var tile := Vector2i(0, 9)
	var second := GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	second.raid_enabled = false
	var site := _rival(s, 0, 4, 3, 0.0)   # oyuncu 1 (0,0) 4, oyuncu 2 (0,9) 5 kare uzakta
	check(RivalMind.target_for(db, s, site, 1100.0) == s.players[0].villages[0], "kinsiz: en yakın köy")
	s.use_player(second)
	RivalMind.note_grudge(db, s, site, 1000.0)
	s.use_player(s.players[0])
	check(RivalMind.target_for(db, s, site, 1100.0) == second.villages[0], "kin: ona saldıranın köyü")
	var expired := 1000.0 + db.rivals.attack_grudge_hours * 3600.0 / s.speed + 1.0
	check(RivalMind.target_for(db, s, site, expired) == s.players[0].villages[0], "kin süresi geçince en yakın köy")


func test_player_strike_makes_rival_hold_grudge() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 3, 0, 3, 0.0)
	s.troops["gozcu"] = 3
	check_eq(Expeditions.send(db, s, Expedition.TYPE_SCOUT, 3, 0, _troops({"gozcu": 3}), 1000.0), Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves[0].end_time + 0.5)
	check(site.grudges.has(str(s.player.id)), "keşfedilen beylik kin tutar")


func test_rams_join_against_walls() -> void:
	var db := real_db()
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.level = 6
	site.base_troops = Rivals.base_troops(db, 6)
	site.troops = site.base_troops.duplicate()
	check_eq(site.troops.get("kocbasi", 0), 12, "seviye 6'da 12 koçbaşı")
	# Duvarsız bu savunmayı yenemez, koçbaşıyla bir Sur seviyesi düşünce yener.
	# Sayılar power_ratio 1,1'e göre kuruldu; oran değişince (2026-12-22: 1,5) savunma ölçeklenir, gereken saldırı aynı.
	var k := 1.1 / db.rivals.attack_power_ratio
	var intel := {"inf": 2400.0 * k, "cav": 2400.0 * k, "flat": 70.0 * k, "bonus": 1.25, "wall": 5, "wall_flat": 12.0 * k,
			"wall_bonus": 0.05}
	var army := RivalMind.plan_army(db, site, intel)
	check(not army.is_empty(), "koçbaşıyla yeter")
	check_eq(army.get("kocbasi", 0), 12, "koçbaşılar katılır")
	var no_wall := intel.duplicate()
	no_wall["wall"] = 0
	no_wall["flat"] = 10.0
	no_wall["bonus"] = 1.0
	no_wall["inf"] = 4000.0 * k
	no_wall["cav"] = 4000.0 * k
	check(RivalMind.plan_army(db, site, no_wall).is_empty(), "surla yıkılacak bir şey yoksa ve yetmiyorsa beklenir")


func test_camp_grows_every_few_days() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	var camp: MapSite = null
	for k: String in s.sites:
		if s.sites[k].is_camp():
			camp = s.sites[k]
			break
	camp.level = 2
	camp.base_troops = World.troops_for(db.world.camps.troops, 2, null)
	camp.troops = camp.base_troops.duplicate()
	camp.next_level_at = 0.0
	World.update_site(db, s, camp, 1000.0)
	check(camp.next_level_at > 1000.0, "büyüme zamanlayıcısı kurulur")
	var step := db.world.camps.growth_days_per_level * 86400.0 / s.speed
	World.update_site(db, s, camp, 1000.0 + step + 1.0)
	check_eq(camp.level, 3, "3 oyun gününde bir seviye")
	check_eq(camp.troops.get("eskiya", 0), World.troops_for(db.world.camps.troops, 2, null)["eskiya"] + 5,
			"yeni seviyenin askerleri katılır")
	check(camp.troops.get("okcu", 0) > 0, "seviye 3'te okçular gelir")
	World.update_site(db, s, camp, 1000.0 + step * 20.0)
	check_eq(camp.level, db.world.camps.growth_max_level, "en çok 7")
	check_eq(camp.next_level_at, 0.0)


## Görkem (2026-12-15): vahalar ve altın damarları da güçlenir (3 oyun gününde bir seviye, en çok 6); ilhaklı büyümez.
func test_oasis_and_vein_grow_every_few_days() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	var oases: Array[MapSite] = []
	for k: String in s.sites:
		if s.sites[k].is_oasis():
			oases.append(s.sites[k])
	var oasis := oases[0]
	oasis.level = 3
	oasis.base_troops = World.troops_for(db.world.oases.troops, 3, null)
	oasis.troops = oasis.base_troops.duplicate()
	oasis.next_level_at = 0.0
	World.update_site(db, s, oasis, 1000.0)
	var step := db.world.oases.growth_days_per_level * 86400.0 / s.speed
	World.update_site(db, s, oasis, 1000.0 + step + 1.0)
	check_eq(oasis.level, 4)
	check_eq(oasis.base_troops.get("domuz", 0), 9, "4. seviye: 9 domuz")
	check_eq(oasis.base_troops.get("ayi", 0), 5, "3 + 2 ayı")
	check_eq(oasis.troops, World.full_troops(oasis), "yerdekiler tam güçte (günlük artışla)")
	World.update_site(db, s, oasis, 1000.0 + step * 20.0)
	check_eq(oasis.level, 6, "en çok 6")
	check_eq(oasis.base_troops.get("domuz", 0), 15)
	check_eq(oasis.base_troops.get("ayi", 0), 9)
	check_eq(oasis.troops, World.full_troops(oasis))
	var annexed := oases[1]
	annexed.annexed = true
	annexed.troops.clear()
	var level := annexed.level
	annexed.next_level_at = 0.0
	World.update_site(db, s, annexed, 1000.0 + step * 20.0)
	check_eq(annexed.level, level, "ilhaklı vaha büyümez")


## Görkem (2026-12-21): "altın damarlarını ve vahaları ilhak etmek çok kolay, zamanla hayvanlar artsın"; seçimi her
## oyun günü %10, sınırsız (seviyelerin üstüne). Küçük sayılar da büyür (çarpan; 3 ayı × 1,1 yuvarlanıp kaybolmaz).
func test_oasis_animals_grow_ten_percent_a_day() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	var oasis: MapSite = null
	for k: String in s.sites:
		if s.sites[k].is_oasis():
			oasis = s.sites[k]
	oasis.level = 6
	oasis.base_troops = World.troops_for(db.world.oases.troops, 6, null)
	oasis.troops = oasis.base_troops.duplicate()
	oasis.next_level_at = 0.0
	oasis.troop_growth_at = 0.0
	var day := 86400.0 / s.speed
	World.update_site(db, s, oasis, 1000.0)
	World.update_site(db, s, oasis, 1000.0 + day * 10.0 + 1.0)
	check_approx(oasis.troop_growth, pow(1.1, 10.0), 0.0001, "10 günde ×1,1^10")
	check_eq(oasis.troops.get("domuz", 0), roundi(15 * pow(1.1, 10.0)), "15 domuz → 39")
	check_eq(oasis.troops.get("ayi", 0), roundi(9 * pow(1.1, 10.0)), "9 ayı → 23")
	# Temizlenen vaha yeniden dolunca o günün tam gücüyle döner.
	oasis.troops.clear()
	World.schedule_respawn(db, s, oasis, 1000.0 + day * 10.0 + 1.0)
	World.update_site(db, s, oasis, oasis.respawn_at + 1.0)
	check_eq(oasis.troops, World.full_troops(oasis))
	# Kayıtta saklanır.
	var back := MapSite.from_dict(JSON.parse_string(JSON.stringify(oasis.to_dict())))
	check_approx(back.troop_growth, oasis.troop_growth, 0.0001)
	check_approx(back.troop_growth_at, oasis.troop_growth_at, 0.01)
	# Obalarda günlük artış yok (yalnızca seviyeler).
	check_approx(db.world.camps.growth_troops_per_day, 0.0)


## Görkem (2026-12-15): baskınlar durmuştu: baskın ordusu obadan çıkıp yok olunca oba boş kalıyor, yeniden dolma
## zamanı kurulmuyordu. Artık kurulur; eski kayıtlarda boş obalar açılışta dolar.
func test_camp_emptied_by_raid_refills() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	s.raid_enabled = true
	var camp := Raids.source(db, s, 1000.0)
	var wanted: Dictionary[String, int] = {}
	for unit_id: String in camp.troops:
		wanted[unit_id] = camp.troops[unit_id] + 100
	Raids.take_from_camp(wanted, camp)
	World.schedule_respawn(db, s, camp, 1000.0)
	check_eq(camp.troop_count(), 0)
	check(camp.respawn_at > 1000.0, "yeniden dolma kurulur")
	World.update_site(db, s, camp, camp.respawn_at + 1.0)
	check(camp.troop_count() > 0, "oba doldu")
	# Eski kayıt: askersiz, zamanlayıcısız oba açılışta dolar.
	camp.troops.clear()
	camp.respawn_at = 0.0
	var loaded := SaveCodec.decode(db, SaveCodec.encode(s), 5000.0, PackedStringArray())
	var again := loaded.site_at(camp.x, camp.y)
	World.update_site(db, loaded, again, 5000.0)
	check(again.troop_count() > 0, "eski kayıttaki boş oba doldu")


func test_raids_cannot_be_disabled_online() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	check(s.raid_enabled)
	var r := Commands.execute(db, s, s.player.id, "set_raids_enabled", {"enabled": false}, 1000.0)
	check(not r["ok"], "çevrimiçinde kapatılamaz")
	check(s.raid_enabled)
	s.raid_enabled = false
	var loaded := SaveCodec.decode(db, SaveCodec.encode(s), 1000.0, PackedStringArray())
	check(loaded.raid_enabled, "eski dünyada kapalıysa açılır")


## Görkem (2026-12-15: "beylikler sadece gözcü yolluyor"): beylik en yakın insan oyuncunun ordusuna ayak uydurur
## (gücünün %80'ine kadar, en çok ×6) ve üç kez bekledikten sonra bütün ordusuyla saldırır.
func test_rival_keeps_pace_and_loses_patience() -> void:
	var db := real_db()
	var s := _state()
	var site := _rival(s, 5, 0, 5, 1100.0)
	Rivals.update_pace(db, s, site)
	check_approx(site.pace, 1.0, 0.0001, "küçük orduya karşı büyümez")
	s.troops["mizrakci"] = 500
	Rivals.update_pace(db, s, site)
	var own := Rivals.army_strength(db, Rivals.full_troops(db, site))
	var player := Rivals.nearest_human_defense(db, s, site, 0.0)
	check(site.pace > 1.0, "büyük orduya ayak uydurur")
	check(own >= player * 0.7 or is_equal_approx(site.pace, db.rivals.pace_max_factor), "savunmanın %80'ine yakın")
	check(Rivals.full_troops(db, site)["gozcu"] == site.base_troops["gozcu"], "gözcüler büyümez")
	# Toparlanma süresinde yeni sayıya dolar.
	Rivals.update(db, s, site, 1100.0 + db.rivals.regen_hours * 3600.0 / s.speed + 1.0)
	check_eq(site.troops, Rivals.full_troops(db, site))
	# Bekleme: sabrı tükenince bütün ordusuyla saldırır.
	s.troops["mizrakci"] = 5000
	site.holds = db.rivals.attack_patience - 1
	site.scouted[str(s.village.id)] = RivalMind.read_village(db, s, s.village).merged({"time": site.next_attack_at})
	site.next_attack_at = 1100.0 + db.rivals.regen_hours * 3600.0 / s.speed + 2.0
	site.scouted[str(s.village.id)]["time"] = site.next_attack_at
	Simulation.advance(db, s, site.next_attack_at + 0.1)
	check_eq(s.rival_attacks.size(), 1, "sabrı tükendi: saldırır")
	check_eq(site.holds, 0)
