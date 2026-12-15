class_name Gold
extends RefCounted
## Altın (Görkem'in isteği ve sayıları, 2026-12-15; kurallar data/gold.json). Saf fonksiyonlar.
## Altın köy deposunda değil, oyuncunun hazinesinde durur (s.gold; sınırsız, yağmalanmaz). Gelir yolları:
##   - Altın damarı: kaynağı ID olan vaha (World ile aynı kurallar: savunanlar, yeniden dolma, kahramanla ilhak).
##     Biriken altını yağmalanır; ilhak edilince sahibinin hazinesine saatte veins.income_per_hour × hız.
##   - Oba ve beylik ganimeti: obalarda ve rakiplerde biriken altın, yağmada diğer kaynaklarla taşınır
##     (Combat.take_loot); seferin ganimeti dönünce Economy.gain onu hazineye koyar.
##   - Haraç: tabi beylik saatte rivals.tribute_per_level_hour × seviye × hız.
##   - Macera kesesi (Adventures.resolve; ganimetle dönüşte hazineye).
## Harcama: seçkin birlikler (UnitDef.gold, Training) ve hükümdarlar (RulersDef.gold_cost, Rulers).

## Ganimet ve birikim sözlüklerinde altının anahtarı (kaynak kimliklerinden ayrı; db.resource_ids'te yok).
const ID := "gold"
const FAIL_GOLD := "gold"


static func amount(s: GameStateData) -> int:
	return floori(s.gold)


static func can_pay(s: GameStateData, cost: int) -> bool:
	return cost <= 0 or s.gold + 1e-6 >= cost


static func pay(s: GameStateData, cost: int) -> void:
	s.gold = maxf(0.0, s.gold - maxi(0, cost))


static func add(s: GameStateData, value: float) -> void:
	s.gold += maxf(0.0, value)


static func is_vein(site: MapSite) -> bool:
	return site != null and site.is_oasis() and site.resource == ID


## Yer bağlam oyuncusunun bir köyüne mi bağlı (ilhaklı damar, tabi beylik).
static func is_own(s: GameStateData, site: MapSite) -> bool:
	return s.village_by_id(World.owner_id(s, site)) != null


## Bağlam oyuncusunun saatlik altın geliri (oyun hızı dahil): ilhaklı damarlar + tabi beyliklerin haracı.
static func income_per_hour(db: GameDb, s: GameStateData) -> float:
	var total := 0.0
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if is_vein(site) and site.annexed and is_own(s, site):
			total += db.gold.vein_income_per_hour
		elif site.is_rival() and site.vassal and is_own(s, site):
			total += db.gold.rival_tribute_per_level_hour * site.level
	return total * s.speed


## Gelirin dökümü: {"veins": adet, "vein": saatlik, "vassals": adet, "tribute": saatlik} (hız dahil; arayüz).
static func income_breakdown(db: GameDb, s: GameStateData) -> Dictionary:
	var result := {"veins": 0, "vein": 0.0, "vassals": 0, "tribute": 0.0}
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if is_vein(site) and site.annexed and is_own(s, site):
			result["veins"] += 1
			result["vein"] += db.gold.vein_income_per_hour * s.speed
		elif site.is_rival() and site.vassal and is_own(s, site):
			result["vassals"] += 1
			result["tribute"] += db.gold.rival_tribute_per_level_hour * site.level * s.speed
	return result


## Bağlam oyuncusunun hazinesine `dt` saniyelik gelir (Simulation._accumulate).
static func accumulate(db: GameDb, s: GameStateData, dt: float) -> void:
	if dt > 0.0:
		s.gold += income_per_hour(db, s) * dt / 3600.0


## Yerde biriken altın büyür (oba, damar; rakipler Rivals'ta grow ile). `hours` gerçek saat, hız ayrıca çarpılır.
static func grow_site(db: GameDb, s: GameStateData, site: MapSite, hours: float) -> void:
	if hours <= 0.0:
		return
	var rules := db.gold
	var cap := 0.0
	var growth := 0.0
	if is_vein(site):
		cap = rules.vein_stash_cap
		growth = rules.vein_stash_growth_hour
	elif site.is_camp():
		cap = rules.camp_cap_per_level * site.level
		growth = rules.camp_growth_per_level_hour * site.level
	elif site.is_rival():
		cap = rules.rival_cap_per_level * site.level
		growth = rules.rival_growth_per_level_hour * site.level
	else:
		return
	site.stash[ID] = minf(cap, site.stash.get(ID, 0.0) + growth * s.speed * hours)


## Yeni yerin başlangıç altını.
static func start_stash(db: GameDb, site: MapSite) -> float:
	if is_vein(site):
		return db.gold.vein_stash_start
	if site.is_camp():
		return db.gold.camp_start_per_level * site.level
	if site.is_rival():
		return db.gold.rival_start_per_level * site.level
	return 0.0


## Maceradan sağ dönüşte altın kesesi (oyuncunun eşya üretecinden; macera sonuçlarını değiştirmez). Dönen: altın.
static func roll_purse(db: GameDb, s: GameStateData, distance: float) -> int:
	var rules := db.gold
	if rules.adventure_chance <= 0.0:
		return 0
	var rng := SeededRandom.new(s.hero_item_rng)
	var found := rng.next_float() < rules.adventure_chance
	s.hero_item_rng = rng.state()
	return floori(rules.adventure_base + rules.adventure_per_distance * distance) if found else 0


## Altın damarlarını haritaya yerleştirir (yeni dünyada ve damarsız eski kayıtlarda): boş, geçilebilir, nehirsiz,
## köylere ve doğma yerlerine en az veins.min_distance uzak kareler; tohumdan (aynı dünya hep aynı yerler).
## Eksik olanlar eklenir (zaten varsa dokunmaz). Eklenen damar sayısını döndürür.
static func place_veins(db: GameDb, s: GameStateData, now: float) -> int:
	var target := db.gold.vein_count(s.map_size)
	var existing := 0
	for k: String in s.sites:
		if is_vein(s.sites[k]):
			existing += 1
	if existing >= target:
		return 0
	var centers := World.site_centers(db, s.map_seed, s.mode, World.size_rules(db, s), s.team_mode)
	for v in s.all_villages():
		centers.append(Vector2i(v.x, v.y))
	var r := World.radius(db, s)
	var rng := SeededRandom.new((s.map_seed * 7919 + 101) & SeededRandom.MASK)
	var added := 0
	var attempts := 0
	while existing + added < target and attempts < db.world.max_attempts:
		attempts += 1
		var x := rng.next_int(2 * r + 1) - r
		var y := rng.next_int(2 * r + 1) - r
		if World.nearest_distance(centers, x, y) < db.gold.vein_min_distance \
				or World.tile_terrain(db, s, x, y) in db.world.blocked_terrain or Rivers.is_river(s, x, y) \
				or s.sites.has(MapSite.key_of(x, y)) or s.any_village_at(x, y) != null \
				or Adventures.at(s, x, y) != null:
			continue
		var site := MapSite.new()
		site.x = x
		site.y = y
		site.kind = MapSite.KIND_OASIS
		site.resource = ID
		site.level = clampi(db.gold.vein_level, db.world.oases.level_min, db.world.oases.level_max)
		site.base_troops = World.troops_for(db.world.oases.troops, site.level, rng)
		site.troops = site.base_troops.duplicate()
		site.stash[ID] = start_stash(db, site)
		site.last = now
		s.sites[site.key()] = site
		added += 1
	return added
