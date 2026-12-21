class_name World
extends RefCounted
## Dünya haritası kuralları: tohumdan arazi, oba ve vaha üretimi, ganimet büyümesi,
## yeniden dolma, yol süresi ve vaha ilhakı. Saf fonksiyonlar. Rakip beylikler: Rivals.
## Koordinatlar: harita ortası (0,0); x ve y −radius..radius. y dünyada z eksenidir. Tek oyunculuda başkent
## (0,0)'dadır; çok oyunculuda (s.mode) başkentler doğma halkasındadır. Harita boyutu dünyada (s.map_size;
## kurallar world.json › map_sizes).

const RESULT_OK := ""
const FAIL_NOT_OASIS := "not_oasis"
const FAIL_ALREADY_ANNEXED := "already_annexed"
const FAIL_DEFENDED := "defended"
const FAIL_NO_SLOT := "no_slot"
const FAIL_NOT_ANNEXED := "not_annexed"
## Kare bulunamadı (doğma yeri kalmadı).
const NO_TILE := Vector2i(1 << 30, 1 << 30)


## (0,0)'a uzaklık (harita üretimi: obalar/vahalar/rakipler ilk köye göre yerleşir).
static func distance(x: int, y: int) -> float:
	return Vector2(x, y).length()


static func distance_between(ax: int, ay: int, bx: int, by: int) -> float:
	return Vector2(bx - ax, by - ay).length()


## İki kare arasındaki yol uzaklığı (kare): nehir geçişleri ve köprüden dolanma dahil (Rivers.travel_distance).
## Yol süreleri bunu kullanır.
static func travel_distance(db: GameDb, s: GameStateData, ax: int, ay: int, bx: int, by: int) -> float:
	return Rivers.travel_distance(db, s, Vector2i(ax, ay), Vector2i(bx, by))


## Bağlam köyünden (x, y) karesine uzaklık.
static func village_distance(s: GameStateData, x: int, y: int) -> float:
	return distance_between(s.village.x, s.village.y, x, y)


## Yerin bağlı olduğu köyün kimliği (ilhaklı vaha / tabi beylik; 0 ise başkent).
static func owner_id(s: GameStateData, site: MapSite) -> int:
	var v := s.any_village_by_id(site.owner_village)
	return v.id if v != null else s.capital().id   # 0 (eski kayıt) veya kaybolmuş köy: bağlam oyuncusunun başkenti


## Haritanın yarıçapı (kare): (kenar − 1) / 2.
static func radius(_db: GameDb, s: GameStateData) -> int:
	return (s.map_size - 1) / 2


## Dünyanın boyut kuralları (oba/vaha/beylik sayısı, doğma halkası).
static func size_rules(db: GameDb, s: GameStateData) -> MapSizeDef:
	return db.world.size_rules(s.map_size, s.mode)


static func in_bounds(db: GameDb, s: GameStateData, x: int, y: int) -> bool:
	var r := radius(db, s)
	return absi(x) <= r and absi(y) <= r


## Çok oyunculu doğma yerleri, halkadaki açı sırasıyla (yer i: açı 2π·i/n). Her yer ideal noktaya en yakın
## çayır (home_terrain) karesi; çayır yoksa engelli olmayan en yakın kare. Tohumdan hesaplanır (kayıtta yok).
static func spawn_slots(db: GameDb, map_seed: int, rules: MapSizeDef) -> Array[Vector2i]:
	var n := rules.spawn_order.size()
	var home: String = db.world.noise["home_terrain"]
	var slots: Array[Vector2i] = []
	for i in n:
		var angle := TAU * float(i) / n
		var ideal := Vector2(cos(angle), sin(angle)) * rules.spawn_ring_radius
		var tile := _nearest_tile(db, map_seed, rules.radius(), ideal, slots, [home])
		if tile == NO_TILE:
			tile = _nearest_tile(db, map_seed, rules.radius(), ideal, slots, [])
		slots.append(tile)
	return slots


## Takımlı modda doğma yerleri, takım başına liste: takım t'nin kümesi halkada 2π·t/T açısında, üyeler halka
## boyunca birbirinden teams.json › team_spacing kare (yay) uzakta; her yer ideal noktaya en yakın çayır karesi.
static func team_slots(db: GameDb, map_seed: int, rules: MapSizeDef, team_count: int,
		team_size: int) -> Array[Array]:
	var home: String = db.world.noise["home_terrain"]
	var ring := maxf(rules.spawn_ring_radius, 1.0)
	var taken: Array[Vector2i] = []
	var result: Array[Array] = []
	for t in team_count:
		var team: Array[Vector2i] = []
		var base := TAU * float(t) / team_count
		for j in team_size:
			var angle := base + (float(j) - (team_size - 1) / 2.0) * db.teams.team_spacing / ring
			var ideal := Vector2(cos(angle), sin(angle)) * ring
			var tile := _nearest_tile(db, map_seed, rules.radius(), ideal, taken, [home])
			if tile == NO_TILE:
				tile = _nearest_tile(db, map_seed, rules.radius(), ideal, taken, [])
			taken.append(tile)
			team.append(tile)
		result.append(team)
	return result


## Oyuncu başkentlerinin doğma yerleri: takımlı modda takımların yerleri art arda (takım t'nin j. üyesi
## t × takım boyu + j), herkes tekte halka (spawn_slots).
static func slots_for(db: GameDb, map_seed: int, rules: MapSizeDef, team_mode: String) -> Array[Vector2i]:
	var l := db.teams.layout(team_mode, rules.spawn_order.size())
	if l.x <= 0:
		return spawn_slots(db, map_seed, rules)
	var result: Array[Vector2i] = []
	for team in team_slots(db, map_seed, rules, l.x, l.y):
		for tile: Vector2i in team:
			result.append(tile)
	return result


## Dünyanın doğma yerleri (çok oyunculu; takım moduna göre).
static func player_slots(db: GameDb, s: GameStateData) -> Array[Vector2i]:
	return slots_for(db, s.map_seed, size_rules(db, s), s.team_mode)


## `ideal`'e en yakın, engelli olmayan, `taken`'da olmayan kare (`terrains` boş değilse yalnızca o türler).
static func _nearest_tile(db: GameDb, map_seed: int, r: int, ideal: Vector2, taken: Array[Vector2i],
		terrains: Array[String]) -> Vector2i:
	var best := NO_TILE
	var best_d := INF
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var d := Vector2(x, y).distance_to(ideal)
			if d >= best_d or Vector2i(x, y) in taken:
				continue
			var kind := terrain(db, map_seed, x, y)
			if kind in db.world.blocked_terrain or (not terrains.is_empty() and kind not in terrains):
				continue
			best = Vector2i(x, y)
			best_d = d
	return best


## Obaların, vahaların ve rakiplerin uzaklığının ölçüldüğü noktalar: tek oyunculuda (0,0), çok oyunculuda
## doğma yerleri (takım moduna göre).
static func site_centers(db: GameDb, map_seed: int, mode: String, rules: MapSizeDef,
		team_mode: String = TeamsDef.FFA) -> Array[Vector2i]:
	if mode == GameStateData.MODE_MULTIPLAYER:
		return slots_for(db, map_seed, rules, team_mode)
	return [Vector2i.ZERO]


## (x, y)'nin en yakın merkeze uzaklığı.
static func nearest_distance(centers: Array[Vector2i], x: int, y: int) -> float:
	var best := INF
	for c in centers:
		best = minf(best, distance_between(c.x, c.y, x, y))
	return best


## Çok oyunculu dünyada yeni oyuncunun başkenti: spawn_order sırasıyla ilk boş doğma yeri (bir başkentin en yakın
## doğma yeri dolu sayılır); yerin karesi doluysa ona en yakın boş kare. Yer kalmadıysa NO_TILE. Takımlı modda
## yalnızca `team`. takımın yerleri (takım arkadaşları yan yana başlar).
static func spawn_tile(db: GameDb, s: GameStateData, team: int = 0) -> Vector2i:
	var rules := size_rules(db, s)
	var slots := player_slots(db, s)
	var order: Array[int] = []
	var m := Alliances.mode(db, s)
	if int(m["teams"]) > 0:
		if team < 0 or team >= int(m["teams"]):
			return NO_TILE
		var size := int(m["team_size"])
		for j in size:
			order.append(team * size + j)
	else:
		order.assign(rules.spawn_order)
	var taken := {}
	for p in s.players:
		for v in p.villages:
			if v.capital:
				taken[_nearest_slot(slots, v.x, v.y)] = true
	for index in order:
		if taken.has(index) or slots[index] == NO_TILE:
			continue
		var slot := slots[index]
		if Villages.is_free_tile(db, s, slot.x, slot.y):
			return slot
		var best := NO_TILE
		var best_d := INF
		var r := radius(db, s)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var d := distance_between(slot.x, slot.y, x, y)
				if d < best_d and Villages.is_free_tile(db, s, x, y):
					best = Vector2i(x, y)
					best_d = d
		if best != NO_TILE:
			return best
	return NO_TILE


static func _nearest_slot(slots: Array[Vector2i], x: int, y: int) -> int:
	var best := -1
	var best_d := INF
	for i in slots.size():
		var d := distance_between(slots[i].x, slots[i].y, x, y)
		if d < best_d:
			best = i
			best_d = d
	return best


## Oyundaki arazi türü: nehir karesiyse nehir (world.json › rivers.terrain), değilse tohumdaki arazi.
static func tile_terrain(db: GameDb, s: GameStateData, x: int, y: int) -> String:
	if Rivers.is_river(s, x, y):
		return db.world.river_terrain
	if s.terrain_cache_seed != s.map_seed or s.terrain_cache.is_empty():
		s.terrain_cache.clear()
		s.terrain_cache_seed = s.map_seed
	var key := Vector2i(x, y)
	var cached: Variant = s.terrain_cache.get(key)
	if cached != null:
		return cached
	var result := terrain(db, s.map_seed, x, y)
	s.terrain_cache[key] = result
	return result


## Karenin arazi türü (tohumdan hesaplanır, kayıtta tutulmaz).
static func terrain(db: GameDb, map_seed: int, x: int, y: int) -> String:
	var n: Dictionary = db.world.noise
	if x == 0 and y == 0:
		return n["home_terrain"]
	var h_scale: float = n["height_scale"]
	var h_offset: float = n["height_offset"]
	var m_scale: float = n["moisture_scale"]
	var m_offset: float = n["moisture_offset"]
	var h_weight: float = n["height_weight"]
	var d_weight: float = n["detail_weight"]
	var height: float = SeededRandom.value_noise(x / h_scale + h_offset, y / h_scale + h_offset, map_seed) * h_weight \
			+ SeededRandom.hash2(x, y, map_seed + int(n["detail_seed_offset"])) * d_weight
	var moisture: float = SeededRandom.value_noise(x / m_scale + m_offset, y / m_scale + m_offset,
			map_seed + int(n["moisture_seed_offset"]))
	if height < float(n["water_below"]):
		return n["water_terrain"]
	if moisture > float(n["forest_above"]):
		return n["forest_terrain"]
	if height > float(n["hill_above"]):
		return n["hill_terrain"]
	return n["default_terrain"]


## Tohumdan obaları ve vahaları üretir (önce obalar, sonra vahalar; prototiple aynı sıra). Uzaklık (en az
## uzaklık ve seviye) en yakın merkezden (site_centers); sayılar boyuttan (`rules`). Tek oyunculu 15×15 dünya
## prototiple birebir.
static func generate_sites(db: GameDb, map_seed: int, now: float, mode: String,
		rules: MapSizeDef, team_mode: String = TeamsDef.FFA) -> Dictionary[String, MapSite]:
	var w := db.world
	var r := rules.radius()
	var camps_target := rules.camps
	var oases_target := rules.oases
	var centers := site_centers(db, map_seed, mode, rules, team_mode)
	var rng := SeededRandom.new(map_seed)
	var sites: Dictionary[String, MapSite] = {}
	var camps := 0
	var oases := 0
	var attempts := 0
	while (camps < camps_target or oases < oases_target) and attempts < w.max_attempts:
		attempts += 1
		var x := rng.next_int(2 * r + 1) - r
		var y := rng.next_int(2 * r + 1) - r
		var d := nearest_distance(centers, x, y)
		if d < w.site_min_distance or terrain(db, map_seed, x, y) in w.blocked_terrain \
				or sites.has(MapSite.key_of(x, y)):
			continue
		var site := MapSite.new()
		site.x = x
		site.y = y
		site.last = now
		if camps < camps_target:
			site.kind = MapSite.KIND_CAMP
			site.level = _roll_level(w.camps, d, rng)
			site.base_troops = _roll_troops(w.camps, site.level, rng)
			for res_id in db.resource_ids:
				site.stash[res_id] = w.camps.loot_start_per_level * site.level
			site.stash[Gold.ID] = Gold.start_stash(db, site)
			camps += 1
		else:
			site.kind = MapSite.KIND_OASIS
			site.level = _roll_level(w.oases, d, rng)
			site.resource = db.resource_ids[rng.next_int(db.resource_ids.size())]
			site.base_troops = _roll_troops(w.oases, site.level, rng)
			for res_id in db.resource_ids:
				site.stash[res_id] = w.oases.loot_start_per_level * site.level if res_id == site.resource else 0.0
			oases += 1
		site.troops = site.base_troops.duplicate()
		sites[site.key()] = site
	return sites


static func _roll_level(rules: SiteRulesDef, d: float, rng: SeededRandom) -> int:
	return clampi(roundi(d / rules.level_distance_divisor + rng.next_float() * rules.level_random),
			rules.level_min, rules.level_max)


static func _roll_troops(rules: SiteRulesDef, level: int, rng: SeededRandom) -> Dictionary[String, int]:
	return troops_for(rules.troops, level, rng)


## Birlik tablosundan seviyedeki adetler: base + per_level × seviye (+ rastgele(0..random−1), `rng` varsa),
## yalnızca min_level..max_level seviyelerinde.
static func troops_for(entries: Array[Dictionary], level: int, rng: SeededRandom) -> Dictionary[String, int]:
	var troops: Dictionary[String, int] = {}
	for entry in entries:
		if level < int(entry["min_level"]) or level > int(entry["max_level"]):
			continue
		var n: int = entry["base"] + entry["per_level"] * level
		if rng != null and int(entry["random"]) > 0:
			n += rng.next_int(entry["random"])
		if n > 0:
			troops[entry["unit"]] = troops.get(entry["unit"], 0) + n
	return troops


static func rules_for(db: GameDb, site: MapSite) -> SiteRulesDef:
	return db.world.camps if site.is_camp() else db.world.oases


## Yeri `t` anına getirir: ganimet büyür (üst sınıra kadar), süresi dolmuşsa savunanlar yeniden dolar.
## İlhak edilmiş vahalar değişmez. Rakipler kendi kurallarıyla (Rivals.update).
static func update_site(db: GameDb, s: GameStateData, site: MapSite, t: float) -> void:
	if site.is_rival():
		Rivals.update(db, s, site, t)
		return
	var hours := maxf(0.0, (t - site.last) / 3600.0)
	site.last = maxf(site.last, t)
	if site.annexed:
		return
	var rules := rules_for(db, site)
	if rules.growth_days_per_level > 0.0 and site.rival_owner.is_empty():   # obalar, vahalar, damarlar güçlenir (beyliğin vahası değil)
		_grow_site(db, s, site, rules, t)
	if site.rival_owner.is_empty():
		_grow_troops(s, site, rules, t)
	var cap := rules.loot_cap_per_level * site.level
	var growth := site.level * rules.loot_growth_per_level_hour * s.speed * hours
	for res_id in db.resource_ids:
		if site.is_camp() or res_id == site.resource:
			site.stash[res_id] = minf(cap, site.stash.get(res_id, 0.0) + growth)
	Gold.grow_site(db, s, site, hours)
	if site.troop_count() == 0 and site.respawn_at > 0.0 and t >= site.respawn_at:
		site.troops = full_troops(site)
		site.respawn_at = 0.0


## Yerin tam gücü: taban askerler × hayvanların artış çarpanı (vaha ve damar; obada çarpan 1).
static func full_troops(site: MapSite) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for unit_id: String in site.base_troops:
		result[unit_id] = roundi(site.base_troops[unit_id] * site.troop_growth)
	return result


## Tam güç `before`dan bugüne arttıysa farkı yerdekilere ekler (temizlenmiş yer yeniden dolarken tam güçle döner).
static func _add_growth(site: MapSite, before: Dictionary[String, int]) -> void:
	if site.respawn_at > 0.0:
		return
	var after := full_troops(site)
	for unit_id: String in after:
		var added: int = after[unit_id] - before.get(unit_id, 0)
		if added > 0:
			site.troops[unit_id] = site.troops.get(unit_id, 0) + added


## Vaha ve damarda hayvanlar her oyun günü artar (oases.growth.troops_per_day, sınırsız; Görkem 2026-12-21: "ilhak
## etmek çok kolay"): zamanlayıcı yoksa kurulur, vadesi gelen her günde çarpan × (1 + oran).
static func _grow_troops(s: GameStateData, site: MapSite, rules: SiteRulesDef, t: float) -> void:
	if rules.growth_troops_per_day <= 0.0:
		return
	var step := 86400.0 / maxf(s.speed, 0.001)
	if site.troop_growth_at <= 0.0:
		site.troop_growth_at = t + step
		return
	while site.troop_growth_at <= t:
		var before := full_troops(site)
		site.troop_growth *= 1.0 + rules.growth_troops_per_day
		_add_growth(site, before)
		site.troop_growth_at += step


## Oba (world.json › camps.growth; Görkem, 2026-12-14), vaha ve altın damarı (oases.growth; 2026-12-15) zamanla
## güçlenir: zamanlayıcı yoksa kurulur; vadesi gelen her seviyede yeni seviyenin askerleri (rastgele payı olmadan) tam
## güce ve o an yerdekilere eklenir.
static func _grow_site(db: GameDb, s: GameStateData, site: MapSite, rules: SiteRulesDef, t: float) -> void:
	if rules.growth_days_per_level <= 0.0 or site.level >= rules.growth_max_level:
		site.next_level_at = 0.0
		return
	var step := rules.growth_days_per_level * 86400.0 / maxf(s.speed, 0.001)
	if site.next_level_at <= 0.0:
		site.next_level_at = t + step
		return
	while site.next_level_at > 0.0 and site.next_level_at <= t and site.level < rules.growth_max_level:
		var before := troops_for(rules.troops, site.level, null)
		var full_before := full_troops(site)
		site.level += 1
		var after := troops_for(rules.troops, site.level, null)
		for unit_id: String in after:
			var added: int = after[unit_id] - before.get(unit_id, 0)
			if added > 0:
				site.base_troops[unit_id] = site.base_troops.get(unit_id, 0) + added
		_add_growth(site, full_before)   # vahada hayvanların artış çarpanıyla
		site.next_level_at = site.next_level_at + step if site.level < rules.growth_max_level else 0.0


## Savunanları sıfırlanan yerin yeniden dolma zamanını kurar (zaten kurulduysa dokunmaz).
static func schedule_respawn(db: GameDb, s: GameStateData, site: MapSite, t: float) -> void:
	if site.troop_count() == 0 and site.respawn_at <= 0.0 and not site.annexed and not site.is_rival():
		site.respawn_at = t + db.world.respawn_hours * 3600.0 / s.speed


# --- Vaha ilhakı ---

## İlhak hakkı: bağlam oyuncusunun bütün köylerinde annex_levels_per_slot etkili binalar için taban(seviye / değer)
## toplamı. Haklar ortak havuz (Görkem, 2026-12-18; önceden köy başına, kahramanın çıktığı köyün Konak'ından).
static func annex_slots(db: GameDb, s: GameStateData) -> int:
	var slots := 0
	for v in s.villages:
		for b in db.buildings_with_effect("annex_levels_per_slot"):
			slots += floori(int(v.building_levels.get(b.id, 0)) / float(b.effects["annex_levels_per_slot"]))
	return slots


## Bağlam oyuncusunun bütün köylerine bağlı ilhaklı vaha ve damar sayısı (ortak hak havuzundan düşer).
static func annexed_count(s: GameStateData) -> int:
	var n := 0
	for k: String in s.sites:
		if s.sites[k].annexed and s.village_by_id(owner_id(s, s.sites[k])) != null:
			n += 1
	return n


## Tüm köylerin ilhaklı vahaları (görevler).
static func annexed_total(s: GameStateData) -> int:
	var n := 0
	for k: String in s.sites:
		if s.sites[k].annexed:
			n += 1
	return n


static func check_annex(db: GameDb, s: GameStateData, site: MapSite) -> String:
	if site == null or not site.is_oasis():
		return FAIL_NOT_OASIS
	if site.annexed:
		return FAIL_ALREADY_ANNEXED
	if site.troop_count() > 0:
		return FAIL_DEFENDED
	if annexed_count(s) >= annex_slots(db, s):
		return FAIL_NO_SLOT
	return RESULT_OK


## Vahayı ilhak eder (önce `now` anına getirilir). Sonuç kodu döner.
static func annex(db: GameDb, s: GameStateData, site_key: String, now: float) -> String:
	var site: MapSite = s.sites.get(site_key, null)
	if site != null:
		update_site(db, s, site, now)
	var result := check_annex(db, s, site)
	if result != RESULT_OK:
		return result
	site.annexed = true
	site.owner_village = s.village.id
	site.rival_owner = ""   # beylikten geri alındı (RivalGrowth)
	site.troops.clear()
	site.respawn_at = 0.0
	return RESULT_OK


## Bağlam oyuncusunun köyüne bağlı ilhaklı vaha ya da damar mı (serbest bırakılabilir).
static func check_release(s: GameStateData, site: MapSite) -> String:
	if site == null or not site.is_oasis():
		return FAIL_NOT_OASIS
	if not site.annexed or s.village_by_id(owner_id(s, site)) == null:
		return FAIL_NOT_ANNEXED
	return RESULT_OK


## İlhaklı vahayı ya da damarı serbest bırakır (Görkem, 2026-12-21): ilhak hakkı boşalır, vaha temizlenmiş gibi
## yeniden dolma süresi sonra (respawn_hours ÷ hız) hayvanlarıyla tam güçle döner, büyümesi sürer; o arada boştur.
static func release(db: GameDb, s: GameStateData, site_key: String, now: float) -> String:
	var site: MapSite = s.sites.get(site_key, null)
	var result := check_release(s, site)
	if result != RESULT_OK:
		return result
	update_site(db, s, site, now)
	site.annexed = false
	site.owner_village = 0
	site.troops.clear()
	site.respawn_at = 0.0
	schedule_respawn(db, s, site, now)
	return RESULT_OK


## Kaynak kimliği → bağlam köyüne bağlı ilhaklı vahaların üretim bonusu toplamı (0.25, 0.5 ...).
static func production_bonus(db: GameDb, s: GameStateData) -> Dictionary[String, float]:
	var bonus: Dictionary[String, float] = {}
	for res_id in db.resource_ids:
		bonus[res_id] = 0.0
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.annexed and bonus.has(site.resource) and owner_id(s, site) == s.village.id:
			bonus[site.resource] += db.world.oases.production_bonus
	return bonus
