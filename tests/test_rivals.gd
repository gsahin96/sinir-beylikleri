extends TestCase
## Rakip beylikler (Adım 1): tohumdan üretim, büyüme (seviye atlama olayı, çevrimdışı çoklu seviye),
## toparlanma, ganimet, sur, savaş ve raporlar, kayıt v9 ve göç.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


func _rivals(s: GameStateData) -> Array[MapSite]:
	var result: Array[MapSite] = []
	for k: String in s.sites:
		if s.sites[k].is_rival():
			result.append(s.sites[k])
	return result


## (5,0)'da elle kurulmuş, verilen seviyede bir rakip (hız ×1, zaman 1000).
func _state_with_rival(level: int) -> Array:
	var db := real_db()
	var s := new_state(1000.0)
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	site.color = "#7A3E9D"
	site.x = 5
	site.y = 0
	site.level = level
	site.base_troops = Rivals.base_troops(db, level)
	site.troops = site.base_troops.duplicate()
	for res_id in db.resource_ids:
		site.stash[res_id] = db.rivals.loot_start_per_level * level
	site.last = 1000.0
	site.next_level_at = 1000.0 + Rivals.level_up_seconds(db, level, 1)
	s.sites = {site.key(): site}
	return [s, site]


# --- Üretim ---

func test_new_game_has_rivals_placed_by_rules() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42)
	var rivals := _rivals(s)
	check_eq(rivals.size(), db.world.size_def(15).rivals)
	var names := {}
	for site in rivals:
		check(World.distance(site.x, site.y) >= db.rivals.min_distance, "köye uzaklık %s" % site.key())
		check(World.terrain(db, 42, site.x, site.y) not in db.world.blocked_terrain, "gölde değil")
		check(World.in_bounds(db, s, site.x, site.y))
		check(site.level >= db.rivals.level_min and site.level <= db.rivals.level_max, "başlangıç seviyesi")
		check_eq(site.troops, Rivals.base_troops(db, site.level, site.civ), "tam güçte başlar")
		var pool: Array = db.rivals.civ_names.get(site.civ, db.rivals.names)
		check(site.name in pool, "ad kendi medeniyetinin listesinden")
		check(not names.has(site.name), "adlar farklı")
		names[site.name] = true
		check(Color.html_is_valid(site.color), "renk")
		check_approx(site.next_level_at, 1000.0 + Rivals.level_up_seconds(db, site.level, s.speed), 0.01)
		for other in rivals:
			if other != site:
				check(Vector2(site.x - other.x, site.y - other.y).length() >= db.rivals.min_spacing, "aralık")
	var civs := rivals.map(func(site: MapSite) -> String: return site.civ)
	for i in db.rivals.civ_pattern.size():
		var civ := db.rivals.civ_pattern[i]
		var expected := ceili(float(rivals.size() - i) / db.rivals.civ_pattern.size())
		check_eq(civs.count(civ), expected, "medeniyet sırası: " + civ)
	check_eq(civs.count("japon"), rivals.size() / 4, "dörtte biri Japon klanı")


func test_rivals_do_not_move_camps_and_oases() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42)
	var original := World.generate_sites(db, 42, 1000.0, GameStateData.MODE_SINGLE, db.world.size_def(15))
	check_eq(s.sites.size(), original.size() + db.world.size_def(15).rivals + db.gold.vein_count(15))
	for k: String in original:
		check(s.sites.has(k) and s.sites[k].kind == original[k].kind, "oba/vaha yerinde: %s" % k)


func test_generation_is_deterministic() -> void:
	var db := real_db()
	var a := GameStateData.create_new(db, 1000.0, 7)
	var b := GameStateData.create_new(db, 1000.0, 7)
	var keys_a: Array[String] = []
	for site in _rivals(a):
		keys_a.append("%s|%s|%d" % [site.key(), site.name, site.level])
	var keys_b: Array[String] = []
	for site in _rivals(b):
		keys_b.append("%s|%s|%d" % [site.key(), site.name, site.level])
	check_eq(keys_a, keys_b)


func test_base_troops_by_level() -> void:
	var db := real_db()
	# Gözcüler 2 + 2 × seviye (Görkem'in isteği, 2026-12-11: keşfe karşı korurlar).
	# Görkem'in "Belirgin" seçimi (2026-12-14): ×1,5 ve seviye 6'dan koçbaşı.
	check_eq(Rivals.base_troops(db, 1), _troops({"mizrakci": 24, "gozcu": 4}))
	check_eq(Rivals.base_troops(db, 5), _troops({"mizrakci": 60, "kilic": 30, "akinci": 15, "gozcu": 12}))
	check_eq(Rivals.base_troops(db, 10), _troops({"mizrakci": 105, "kilic": 60, "akinci": 30, "gozcu": 22,
			"kocbasi": 20}))


# --- Büyüme ---

func test_level_up_event_adds_recruits() -> void:
	var db := real_db()
	var pair := _state_with_rival(1)
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	var due := site.next_level_at   # level_up_hours × 1,5 (seviye 1'den 2'ye)
	check_approx(due - 1000.0, db.rivals.level_up_hours * db.rivals.level_up_growth * 3600.0, 0.01)
	var events := Simulation.advance(db, s, due - 1.0)
	check_eq(site.level, 1, "süresi dolmadan seviye atlamaz")
	events = Simulation.advance(db, s, due + 1.0)
	var rival_events := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RIVAL)
	check_eq(rival_events.size(), 1, "tek seviye atlama olayı")
	check_eq(site.level, 2)
	check_eq(site.troops, _troops({"mizrakci": 33, "kilic": 12, "gozcu": 6}), "yeni seviyenin birlikleri katılır")
	check_approx(site.next_level_at, due + Rivals.level_up_seconds(db, 2, 1), 0.01, "sonraki seviye zamanı")


func test_offline_growth_levels_in_order_up_to_max() -> void:
	var db := real_db()
	var pair := _state_with_rival(1)
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	var events := Simulation.advance(db, s, 1000.0 + 5000.0 * 3600.0)
	var levels: Array[int] = []
	for e in events:
		if e["type"] == Simulation.EVENT_RIVAL and e["site"] == site and not e.has("news"):
			levels.append(e["level"])
	check_eq(levels, [2, 3, 4, 5, 6, 7, 8, 9, 10] as Array[int], "seviyeler sırayla (kurduğu köylerinki ayrı)")
	check_eq(site.level, db.rivals.max_level)
	check_eq(site.next_level_at, 0.0, "en yüksek seviyede zamanlayıcı yok")
	check_eq(site.troops, Rivals.full_troops(db, site))


func test_regen_is_linear_and_step_independent() -> void:
	var db := real_db()
	var pair := _state_with_rival(1)
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	site.troops = {}
	World.update_site(db, s, site, 1000.0 + 3.0 * 3600.0)   # regen_hours 6'nın yarısı
	check_eq(site.troops.get("mizrakci", 0), 12, "yarı sürede yarısı")
	# Küçük adımlarla geri kalan yarı: toplam yine tam güç.
	for i in 30:
		World.update_site(db, s, site, 1000.0 + 3.0 * 3600.0 + (i + 1) * 360.0)
	check_eq(site.troops.get("mizrakci", 0), 24, "6 saatte tamamı")
	check(site.regen.is_empty(), "tam güçte kesir kalmaz")


func test_rival_does_not_respawn_instantly() -> void:
	var db := real_db()
	var pair := _state_with_rival(1)
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	site.troops = {}
	World.schedule_respawn(db, s, site, 1000.0)
	check_eq(site.respawn_at, 0.0, "rakipte yeniden dolma zamanlayıcısı yok")


func test_stash_grows_to_level_cap() -> void:
	var db := real_db()
	var pair := _state_with_rival(2)
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	site.next_level_at = 0.0   # bu testte seviye atlamasın
	World.update_site(db, s, site, 1000.0 + 3600.0)
	check_approx(site.stash["wood"], 800.0 + 2.0 * 25.0, 0.001, "saatte 25 × seviye")
	World.update_site(db, s, site, 1000.0 + 500.0 * 3600.0)
	check_approx(site.stash["wood"], 2000.0, 0.001, "üst sınır 1000 × seviye")


# --- Savaş ---

func test_attack_uses_rival_wall() -> void:
	var db := real_db()
	var pair := _state_with_rival(1)
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	s.troops["kilic"] = 40
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 5, 0, _troops({"kilic": 40}), 1000.0), Expeditions.RESULT_OK)
	var move: Expedition = s.moves[0]
	var expected := Combat.fight(db, _troops({"kilic": 40}), site.troops, 1.04, 12.0)
	Simulation.advance(db, s, move.end_time)
	var report: Dictionary = s.reports[0]
	check_eq(report["kind"], Expeditions.REPORT_ATTACK)
	check_eq(report["defense"], roundi(expected["defense"]), "sur: sabit 12 × seviye, çarpan 1 + 0,04 × seviye")
	check_eq(report["site_kind"], MapSite.KIND_RIVAL)
	check_eq(report["site_name"], "Deneme Beyliği", "raporda rakibin adı")
	check_eq(report["win"], expected["attacker_won"])


func test_scout_reports_rival_troops() -> void:
	var db := real_db()
	var pair := _state_with_rival(3)
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	# Seviye 3 beyliğin 8 gözcüsü var: 1 gözcü göremez, 20 gözcü görür (beyliğin gözcüleri ölmez, 2026-12-13).
	s.troops["gozcu"] = 21
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, 5, 0, _troops({"gozcu": 1}), 1000.0)
	Simulation.advance(db, s, s.moves[0].end_time)
	check_eq(s.reports[0]["kind"], Expeditions.REPORT_SCOUT)
	check(not s.reports[0]["win"], "1 gözcü 8 gözcülü beyliği göremez")
	Expeditions.send(db, s, Expedition.TYPE_SCOUT, 5, 0, _troops({"gozcu": 20}), s.last)
	Simulation.advance(db, s, s.moves[0].end_time)
	check(s.reports[0]["win"])
	check_eq(site.troops.get("gozcu", 0), 8, "beyliğin gözcüleri ölmez")
	check_eq(site.intel_of(s.player.id)["troops"], site.troops)


# --- Kayıt ---

func test_save_roundtrip_keeps_rival() -> void:
	var db := real_db()
	var pair := _state_with_rival(4)
	var s: GameStateData = pair[0]
	var site: MapSite = pair[1]
	site.troops = _troops({"mizrakci": 20, "kilic": 3})
	site.regen = {"mizrakci": 0.25, "kilic": 0.5}
	var text := JSON.stringify(SaveCodec.encode(s))
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	var back := loaded.site_at(5, 0)
	check(back != null and back.is_rival())
	check_eq(back.name, "Deneme Beyliği")
	check_eq(back.color, "#7A3E9D")
	check_eq(back.level, 4)
	check_eq(back.troops, site.troops)
	check_approx(back.next_level_at, site.next_level_at, 0.01)
	check_approx(back.regen["kilic"], 0.5)
	check_eq(_rivals(loaded).size(), 1, "v9 kayıtta rakipler yeniden üretilmez")


func test_v8_save_gets_rivals_without_touching_sites() -> void:
	var db := real_db()
	var s := new_state(1000.0)   # rakipsiz
	var camp_keys := s.sites.keys()
	var d := SaveCodec.encode(s)
	d = flatten_villages(d)
	d["version"] = 8
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 2000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(_rivals(loaded).size(), db.world.size_def(15).rivals, "göçte rakipler eklenir")
	for k: String in camp_keys:
		check(loaded.sites.has(k) and not loaded.sites[k].is_rival(), "oba/vaha korunur: %s" % k)
	for site in _rivals(loaded):
		check_eq(site.last, 2000.0, "rakipler okuma anında doğar")


func test_decode_fixes_rival_against_data() -> void:
	var db := real_db()
	var pair := _state_with_rival(2)
	var s: GameStateData = pair[0]
	var d := SaveCodec.encode(s)
	var entry: Dictionary = d["sites"]["5,0"]
	entry["level"] = 99
	entry["troops"] = {"mizrakci": 5000, "yok_boyle_birim": 3}
	entry["next_level_at"] = 12345.0
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1000.0, warnings)
	var back := loaded.site_at(5, 0)
	check_eq(back.level, db.rivals.max_level, "seviye sınıra çekilir")
	check_eq(back.troops["mizrakci"], Rivals.max_troops(db, back)["mizrakci"], "fazla birlik en büyük güce kırpılır")
	check(back.troops["mizrakci"] < 5000)
	check(not back.troops.has("yok_boyle_birim"))
	check_eq(back.next_level_at, 0.0, "en yüksek seviyede zamanlayıcı yok")


func test_rival_without_name_is_dropped() -> void:
	var db := real_db()
	var pair := _state_with_rival(2)
	var d := SaveCodec.encode(pair[0])
	d["sites"]["5,0"]["name"] = ""
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1000.0, warnings)
	check(_rivals(loaded).is_empty(), "adsız rakip atılır")
	check(not warnings.is_empty(), "uyarı yazılır")


func test_roman_city_defends_with_roman_units() -> void:
	var db := real_db()
	check_eq(Rivals.base_troops(db, 5, "roma"), _troops({"triarius": 60, "legionarius": 30, "eques": 15, "explorator": 12}))
	check_eq(Rivals.base_troops(db, 5), _troops({"mizrakci": 60, "kilic": 30, "akinci": 15, "gozcu": 12}), "beylik Osmanlı birimleriyle")
	check_eq(Rivals.base_troops(db, 6, "roma").get("aries", 0), 12, "seviye 6'dan kendi koçbaşısı")
	var s := GameStateData.create_new(db, 1000.0, 42)
	for site in _rivals(s):
		if site.civ == "roma":
			check(site.name in db.rivals.civ_names["roma"], "gerçek şehir adı: " + site.name)
	var site: MapSite = _rivals(s).filter(func(r: MapSite) -> bool: return r.civ == "roma")[0]
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check_eq(back.site_at(site.x, site.y).civ, "roma", "medeniyet kayıtta")
	check_eq(back.site_at(site.x, site.y).troops, site.troops)
