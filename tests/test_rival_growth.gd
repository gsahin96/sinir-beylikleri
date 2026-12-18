extends TestCase
## Beyliklerin gelişmesi (RivalGrowth; Görkem, 2026-12-16: "beylikler hiç gelişmiyor"): köy kurma, vaha ilhakı,
## zayıf beyliğin merkezini alma, oyuncunun tuttuğu merkeze el koyma; sıralamada ana beyliğe sayılma.


func _state() -> GameStateData:
	var s := new_state(1000.0)
	s.sites.clear()
	s.regions.clear()
	return s


func _rival(s: GameStateData, x: int, y: int, level: int, region: bool = true) -> MapSite:
	var db := real_db()
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Beylik %d" % x
	site.color = "#7A3E9D"
	site.x = x
	site.y = y
	site.level = level
	site.base_troops = Rivals.base_troops(db, level)
	site.troops = site.base_troops.duplicate()
	for res_id in db.resource_ids:
		site.stash[res_id] = 0.0
	site.last = s.last
	site.next_level_at = 0.0
	site.next_attack_at = 0.0
	s.sites[site.key()] = site
	if region:
		Victory.ensure_regions(db, s)
	return site


func _oasis(s: GameStateData, x: int, y: int, level: int) -> MapSite:
	var db := real_db()
	var oasis := MapSite.new()
	oasis.kind = MapSite.KIND_OASIS
	oasis.resource = "clay"
	oasis.x = x
	oasis.y = y
	oasis.level = level
	oasis.base_troops = World.troops_for(db.world.oases.troops, level, null)
	oasis.troops = oasis.base_troops.duplicate()
	oasis.last = s.last
	s.sites[oasis.key()] = oasis
	return oasis


func test_rival_founds_village_that_counts_for_it() -> void:
	var db := real_db()
	var s := _state()
	var root := _rival(s, 6, 0, 5)
	root.next_found_at = 1000.0
	var result := RivalGrowth.try_found(db, s, root, 1000.0)
	check_eq(result.get("news"), RivalGrowth.NEWS_FOUNDED)
	var village: MapSite = result["target"]
	check_eq(village.parent, root.key())
	check(village.name.begins_with(root.name + " · "), village.name)
	var d := World.distance_between(root.x, root.y, village.x, village.y)
	check(d >= 3.0 and d <= 5.0, "3–5 kare ötede: %s" % d)
	check_eq(village.level, 1)
	check(RivalGrowth.try_found(db, s, root, 1001.0).is_empty(), "bir sonraki köy 4 gün sonra")
	Victory.ensure_regions(db, s)
	check_eq(s.regions.size(), 1, "köy bölge kurmaz")
	var rows := Victory.standings(db, s)
	var rival_rows := rows.filter(func(r: Dictionary) -> bool: return r["kind"] == Victory.HOLDER_RIVAL)
	check_eq(rival_rows.size(), 1, "köy sıralamada ayrı satır değil")
	check_eq(int(rival_rows[0]["population"]),
			Rivals.template_population(db, 5) + Rivals.template_population(db, 1), "nüfusu ana beyliğe")
	var loaded := SaveCodec.decode(db, SaveCodec.encode(s), 1000.0, PackedStringArray())
	check_eq((loaded.sites[village.key()] as MapSite).parent, root.key(), "kayıtta")


func test_rival_annexes_oasis_and_grows() -> void:
	var db := real_db()
	var s := _state()
	var root := _rival(s, 6, 0, 6)
	var oasis := _oasis(s, 8, 1, 1)
	var before := Rivals.army_strength(db, Rivals.full_troops(db, root))
	var result := RivalGrowth.try_annex(db, s, root, 1000.0)
	check_eq(result.get("news"), RivalGrowth.NEWS_ANNEXED)
	check_eq(oasis.rival_owner, root.key())
	check(oasis.troops.has("mizrakci") or oasis.troops.has("kilic"), "beyliğin askerleri bekçi: %s" % oasis.troops)
	Rivals.update_pace(db, s, root)
	check(Rivals.army_strength(db, Rivals.full_troops(db, root)) > before, "vaha ordusunu büyütür")
	# Oyuncu bekçileri yenip kahramanla ilhak edince vaha onundur.
	oasis.troops.clear()
	s.building_levels["konak"] = 3
	check_eq(World.annex(db, s, oasis.key(), 1000.0), World.RESULT_OK)
	check_eq(oasis.rival_owner, "")
	# Tabi olan beyliğin vahaları serbest kalır.
	var other := _oasis(s, 4, 2, 1)
	other.rival_owner = root.key()
	RivalGrowth.release_oases(db, s, root)
	check_eq(other.rival_owner, "")
	check(other.troops.has("kurt"), "yeniden hayvanlar")


func test_strong_rival_takes_weak_rival_center() -> void:
	var db := real_db()
	var s := _state()
	var strong := _rival(s, 6, 0, 9)
	var weak := _rival(s, 10, 3, 1)
	var village := RivalGrowth.try_found(db, s, weak, INF)   # zayıfın bir köyü olmasın; bulunmaz (seviye 1)
	check(village.is_empty())
	var result := RivalGrowth.try_conquer(db, s, strong, 1000.0)
	check_eq(result.get("news"), RivalGrowth.NEWS_CONQUERED)
	check_eq(weak.parent, strong.key())
	check_eq(weak.color, strong.color)
	check(RivalGrowth.root_of(s, weak) == strong)
	weak.vp = 10.0
	var rows := Victory.standings(db, s)
	var row: Dictionary = rows.filter(func(r: Dictionary) -> bool: return r["name"] == strong.name)[0]
	check_eq(int(row["regions"]), 2, "iki bölge")
	check_approx(float(row["vp"]), 10.0, 0.001, "aldığı merkezin ZP'si onun")


func test_rival_takes_player_held_center() -> void:
	var db := real_db()
	var s := _state()
	var root := _rival(s, 8, 0, 7)
	# Oyuncunun fethettiği bir merkez: bölge ve köy aynı karede.
	var center := _rival(s, 4, 4, 2)
	var village := Rivals.conquer(db, s, center)
	village.vp = 4.0
	Victory.refresh(db, s)
	check(Victory.is_player_held(s, Victory.region_with_center(s, 4, 4)))
	check(RivalGrowth.center_target(db, s, root, 1000.0) == village, "önce oyuncunun tuttuğu merkez hedef")
	village.loyalty = 10.0
	village.loyalty_time = 1000.0
	var survivors := {"kilic": 12} as Dictionary[String, int]
	var conquest := RivalGrowth.strike_center(db, s, root, village, survivors, 1000.0)
	check_eq(conquest["result"], "conquered")
	check(s.any_village_at(4, 4) == null, "köy oyuncudan çıktı")
	var site: MapSite = s.site_at(4, 4)
	check(site != null and site.is_rival())
	check_eq(site.parent, root.key())
	check_eq(site.troops, survivors)
	check_approx(site.vp, 4.0, 0.001, "köyde biriken ZP beyliğe geçer")
	Victory.refresh(db, s)
	check(not Victory.is_player_held(s, Victory.region_with_center(s, 4, 4)))
	check(s.village == s.capital(), "oyuncu başkentine döner")


func test_growth_tick_schedules_and_reports() -> void:
	var db := real_db()
	var s := _state()
	var root := _rival(s, 6, 0, 5)
	Rivals.update(db, s, root, 1000.0)
	check(root.next_expand_at > 1000.0, "zamanlayıcı kurulur")
	root.next_found_at = 1000.0
	var events := Simulation.advance(db, s, root.next_expand_at + 1.0)
	var news := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_RIVAL and e.has("news"))
	check_eq(news.size(), 1, "bir gelişme haberi")
	check(str(news[0]["text"]).contains("yeni bir köy kurdu"), str(news[0]["text"]))


## Görkem (2026-12-16): "bütün beyler bana çok fazla gözcü yolluyor": beylik ailesi (ana beylik, köyleri, aldığı
## merkezler) keşif bilgisini paylaşır ve aynı hedefe aynı anda tek keşif yollar.
func test_family_shares_scouting() -> void:
	var db := real_db()
	var s := with_rivals(new_state())
	var root: MapSite = null
	var child: MapSite = null
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival():
			if root == null:
				root = site
			elif child == null:
				child = site
	child.parent = root.key()
	for site: MapSite in [root, child]:
		site.troops["gozcu"] = 6
	var target := s.capital()
	check(RivalMind.send_scouts(db, s, root, target, s.last) != null, "ana beylik keşfe çıkar")
	check(RivalMind.send_scouts(db, s, child, target, s.last) == null, "köyü aynı hedefe ikinci keşif yollamaz")
	root.scouted[str(target.id)] = {"time": s.last}
	check(not RivalMind.fresh_intel(db, s, child, target, s.last).is_empty(), "köy ailenin bilgisini kullanır")


## Ana beylik fethedilince yavru köy yetim kalır: tally onu kendi tarafı sayar, sıralamada da kendi satırı olur
## (QA raporu Y-4, 2026-12-18: ZP topluyor ama sıralamada görünmüyordu).
func test_orphan_village_keeps_standings_row() -> void:
	var db := real_db()
	var s := _state()
	var root := _rival(s, 6, 0, 5)
	root.next_found_at = 1000.0
	var village: MapSite = RivalGrowth.try_found(db, s, root, 1000.0)["target"]
	village.vp = 12.0
	Rivals.conquer(db, s, root)
	check(not s.sites.has(root.key()), "ana beylik haritadan kalktı")
	var rival_rows := Victory.standings(db, s).filter(func(r: Dictionary) -> bool: return r["kind"] == Victory.HOLDER_RIVAL)
	check_eq(rival_rows.size(), 1, "yetim köy kendi satırında")
	check_eq(str(rival_rows[0]["name"]), village.name)
	check_approx(float(rival_rows[0]["vp"]), 12.0, 0.001, "ZP'si görünür")
	check_eq(int(rival_rows[0]["population"]), Rivals.template_population(db, 1))
