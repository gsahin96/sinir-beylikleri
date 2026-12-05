class_name World
extends RefCounted
## Dünya haritası kuralları: tohumdan arazi, oba ve vaha üretimi, ganimet büyümesi,
## yeniden dolma, yol süresi ve vaha ilhakı. Saf fonksiyonlar. Rakip beylikler: Rivals.
## Koordinatlar: köy (0,0); x ve y −radius..radius. y dünyada z eksenidir.

const RESULT_OK := ""
const FAIL_NOT_OASIS := "not_oasis"
const FAIL_ALREADY_ANNEXED := "already_annexed"
const FAIL_DEFENDED := "defended"
const FAIL_NO_SLOT := "no_slot"


## (0,0)'a uzaklık (harita üretimi: obalar/vahalar/rakipler ilk köye göre yerleşir).
static func distance(x: int, y: int) -> float:
	return Vector2(x, y).length()


static func distance_between(ax: int, ay: int, bx: int, by: int) -> float:
	return Vector2(bx - ax, by - ay).length()


## Bağlam köyünden (x, y) karesine uzaklık.
static func village_distance(s: GameStateData, x: int, y: int) -> float:
	return distance_between(s.village.x, s.village.y, x, y)


## Yerin bağlı olduğu köyün kimliği (ilhaklı vaha / tabi beylik; 0 ise başkent).
static func owner_id(s: GameStateData, site: MapSite) -> int:
	var v := s.any_village_by_id(site.owner_village)
	return v.id if v != null else s.capital().id   # 0 (eski kayıt) veya kaybolmuş köy: bağlam oyuncusunun başkenti


static func in_bounds(db: GameDb, x: int, y: int) -> bool:
	return absi(x) <= db.world.radius and absi(y) <= db.world.radius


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


## Tohumdan obaları ve vahaları üretir (önce obalar, sonra vahalar; prototiple aynı sıra).
static func generate_sites(db: GameDb, map_seed: int, now: float) -> Dictionary[String, MapSite]:
	var w := db.world
	var rng := SeededRandom.new(map_seed)
	var sites: Dictionary[String, MapSite] = {}
	var camps := 0
	var oases := 0
	var attempts := 0
	while (camps < w.camps.count or oases < w.oases.count) and attempts < w.max_attempts:
		attempts += 1
		var x := rng.next_int(2 * w.radius + 1) - w.radius
		var y := rng.next_int(2 * w.radius + 1) - w.radius
		var d := distance(x, y)
		if d < w.site_min_distance or terrain(db, map_seed, x, y) in w.blocked_terrain \
				or sites.has(MapSite.key_of(x, y)):
			continue
		var site := MapSite.new()
		site.x = x
		site.y = y
		site.last = now
		if camps < w.camps.count:
			site.kind = MapSite.KIND_CAMP
			site.level = _roll_level(w.camps, d, rng)
			site.base_troops = _roll_troops(w.camps, site.level, rng)
			for res_id in db.resource_ids:
				site.stash[res_id] = w.camps.loot_start_per_level * site.level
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
	var cap := rules.loot_cap_per_level * site.level
	var growth := site.level * rules.loot_growth_per_level_hour * s.speed * hours
	for res_id in db.resource_ids:
		if site.is_camp() or res_id == site.resource:
			site.stash[res_id] = minf(cap, site.stash.get(res_id, 0.0) + growth)
	if site.troop_count() == 0 and site.respawn_at > 0.0 and t >= site.respawn_at:
		site.troops = site.base_troops.duplicate()
		site.respawn_at = 0.0


## Savunanları sıfırlanan yerin yeniden dolma zamanını kurar (zaten kurulduysa dokunmaz).
static func schedule_respawn(db: GameDb, s: GameStateData, site: MapSite, t: float) -> void:
	if site.troop_count() == 0 and site.respawn_at <= 0.0 and not site.annexed and not site.is_rival():
		site.respawn_at = t + db.world.respawn_hours * 3600.0 / s.speed


# --- Vaha ilhakı ---

## İlhak hakkı: annex_levels_per_slot etkili binalar için taban(seviye / değer) toplamı.
static func annex_slots(db: GameDb, s: GameStateData) -> int:
	var slots := 0
	for b in db.buildings_with_effect("annex_levels_per_slot"):
		slots += floori(s.building_level(b.id) / float(b.effects["annex_levels_per_slot"]))
	return slots


## Bağlam köyüne bağlı ilhaklı vaha sayısı (hak köyün Konak'ından).
static func annexed_count(s: GameStateData) -> int:
	var n := 0
	for k: String in s.sites:
		if s.sites[k].annexed and owner_id(s, s.sites[k]) == s.village.id:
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
	site.troops.clear()
	site.respawn_at = 0.0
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
