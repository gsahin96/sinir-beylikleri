class_name Rivals
extends RefCounted
## Rakip beylikler (hafif model; kurallar data/rivals.json). Saf fonksiyonlar.
## Rakip, haritada `MapSite.KIND_RIVAL` türünde bir yerdir (s.sites içinde); keşif ve yağma obalardaki
## gibidir. Farkları:
##   - Zamanla büyür: seviye S'den S+1'e level_up_hours × level_up_growth^S oyun saati (÷ hız). Seviye
##     atlayınca tam güçteki birlikler yeni seviyeye göre hesaplanır, fark kadar yeni birlik katılır.
##   - Yenilince bir anda dolmaz: kayıplar regen_hours oyun saatinde doğrusal toparlanır.
##   - Suru var: sabit savunma ve savunma çarpanı seviyeyle artar.
## Seviye atlamaları simülasyon olayıdır (Simulation.EVENT_RIVAL); ganimet ve toparlanma yer her
## güncellendiğinde (World.update_site) o ana kadar hesaplanır.

## Toparlanma kesirleri toplanırken kayan nokta payı (0,2 × 5 = 0,9999… olmasın).
const REGEN_EPSILON := 0.000001


## Tohumdan rakipleri üretir. `occupied`: dolu karelerin anahtarları ("x,y"; obalar, vahalar, maceralar).
## Obaların ve vahaların yerleşiminden bağımsız bir üreteç kullanır (map_seed + seed_offset).
static func generate(db: GameDb, map_seed: int, occupied: Dictionary, now: float, speed: float) -> Array[MapSite]:
	var r := db.rivals
	var w := db.world
	var rng := SeededRandom.new((map_seed + r.seed_offset) & SeededRandom.MASK)
	var result: Array[MapSite] = []
	var names := r.names.duplicate()
	var attempts := 0
	while result.size() < r.count and attempts < r.max_attempts and not names.is_empty():
		attempts += 1
		var x := rng.next_int(2 * w.radius + 1) - w.radius
		var y := rng.next_int(2 * w.radius + 1) - w.radius
		var d := World.distance(x, y)
		if d < r.min_distance or World.terrain(db, map_seed, x, y) in w.blocked_terrain \
				or occupied.has(MapSite.key_of(x, y)):
			continue
		var too_close := false
		for other in result:
			if Vector2(x - other.x, y - other.y).length() < r.min_spacing:
				too_close = true
		if too_close:
			continue
		var site := MapSite.new()
		site.kind = MapSite.KIND_RIVAL
		site.x = x
		site.y = y
		site.last = now
		site.name = names.pop_at(rng.next_int(names.size()))
		site.color = r.colors[result.size() % r.colors.size()]
		site.level = clampi(roundi(d / r.level_distance_divisor + rng.next_float() * r.level_random),
				r.level_min, r.level_max)
		site.base_troops = base_troops(db, site.level)
		site.troops = site.base_troops.duplicate()
		for res_id in db.resource_ids:
			site.stash[res_id] = r.loot_start_per_level * site.level
		site.next_level_at = now + level_up_seconds(db, site.level, speed) if site.level < r.max_level else 0.0
		result.append(site)
	return result


## Kayıtta rakip yoksa (yeni oyun veya v9 öncesi kayıt) tohumdan ekler. Dolu kareler: yerler + maceralar.
static func ensure(db: GameDb, s: GameStateData, now: float) -> void:
	for k: String in s.sites:
		if s.sites[k].is_rival():
			return
	var occupied := {}
	for k: String in s.sites:
		occupied[k] = true
	for adventure in s.adventures:
		occupied[MapSite.key_of(adventure.x, adventure.y)] = true
	for site in generate(db, s.map_seed, occupied, now, s.speed):
		s.sites[site.key()] = site


## Seviye `level`'dan bir sonrakine geçiş süresi (gerçek saniye).
static func level_up_seconds(db: GameDb, level: int, speed: float) -> float:
	return db.rivals.level_up_hours * pow(db.rivals.level_up_growth, level) * 3600.0 / maxf(speed, 0.001)


## Seviyedeki tam güçteki birlikler.
static func base_troops(db: GameDb, level: int) -> Dictionary[String, int]:
	return World.troops_for(db.rivals.troops, level, null)


## Rakibin sur savunması: x = sabit savunma, y = savunma çarpanı.
static func defense(db: GameDb, site: MapSite) -> Vector2:
	return Vector2(db.rivals.defense_flat_per_level * site.level, 1.0 + db.rivals.defense_bonus_per_level * site.level)


## Rakibi `t` anına getirir: seviye atlamaları kendi anlarında olur; aralarda ganimet büyür ve kayıplar
## toparlanır (her parçada o anki seviyeyle).
static func update(db: GameDb, s: GameStateData, site: MapSite, t: float) -> void:
	var r := db.rivals
	while site.last < t:
		var level_due := site.next_level_at > 0.0 and site.level < r.max_level and site.next_level_at <= t
		var seg_end := maxf(site.last, site.next_level_at) if level_due else t
		_grow(db, s, site, (seg_end - site.last) / 3600.0)
		site.last = seg_end
		if level_due:
			_level_up(db, s, site)
		if not level_due:
			break
	site.last = maxf(site.last, t)


## Ganimet büyümesi ve toparlanma (`hours` gerçek saat; oyun hızıyla çarpılır).
static func _grow(db: GameDb, s: GameStateData, site: MapSite, hours: float) -> void:
	if hours <= 0.0:
		return
	var r := db.rivals
	var cap := r.loot_cap_per_level * site.level
	var growth := site.level * r.loot_growth_per_level_hour * s.speed * hours
	for res_id in db.resource_ids:
		site.stash[res_id] = minf(cap, site.stash.get(res_id, 0.0) + growth)
	for unit_id: String in site.base_troops:
		var full: int = site.base_troops[unit_id]
		var have: int = site.troops.get(unit_id, 0)
		if have >= full:
			site.regen.erase(unit_id)
			continue
		var carry: float = site.regen.get(unit_id, 0.0) + full * s.speed * hours / r.regen_hours
		var whole := floori(carry + REGEN_EPSILON)
		if have + whole >= full:
			site.troops[unit_id] = full
			site.regen.erase(unit_id)
		else:
			site.troops[unit_id] = have + whole
			site.regen[unit_id] = carry - whole


static func _level_up(db: GameDb, s: GameStateData, site: MapSite) -> void:
	var old_base := site.base_troops
	site.level += 1
	site.base_troops = base_troops(db, site.level)
	# Yeni seviyenin getirdiği birlikler hemen katılır; eksikler toparlanmaya devam eder.
	for unit_id: String in site.base_troops:
		var added: int = site.base_troops[unit_id] - old_base.get(unit_id, 0)
		if added > 0:
			site.troops[unit_id] = site.troops.get(unit_id, 0) + added
	site.next_level_at = site.next_level_at + level_up_seconds(db, site.level, s.speed) \
			if site.level < db.rivals.max_level else 0.0


## En erken seviye atlama anı; yoksa INF.
static func next_event_time(db: GameDb, s: GameStateData) -> float:
	var best := INF
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and site.next_level_at > 0.0 and site.level < db.rivals.max_level:
			best = minf(best, site.next_level_at)
	return best


## `t` anında seviye atlaması gelen rakipleri günceller. Dönen: [{"site": MapSite, "level": int}]
static func tick(db: GameDb, s: GameStateData, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and site.next_level_at > 0.0 and site.next_level_at <= t:
			var before := site.level
			update(db, s, site, t)
			if site.level > before:
				results.append({"site": site, "level": site.level})
	return results
