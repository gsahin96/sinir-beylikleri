class_name RivalGrowth
extends RefCounted
## Beyliklerin gelişmesi (Görkem'in isteği ve seçimleri, 2026-12-16: "beylikler hiç gelişmiyor"). Saf fonksiyonlar;
## sayılar rivals.json › growth. Bağımsız (ana) beylik her `check_days` oyun gününde bir sırayla dener:
##   1. Bölge merkezi: menzildeki zayıf bir ana beyliğin merkezini alır (o beylik ve köyleri onun olur; ZP'si de) ya da
##      oyuncunun tuttuğu bir merkeze saldırır (RivalMind.target_for onu seçer; zaferde köyün sadakati düşer, sıfırda
##      köy beyliğin olur: take_village).
##   2. Vaha: menzildeki sahipsiz vahaya ordusunun bir kısmını yollar (anında çözülür), hayvanları yenerse vahayı alır
##      ve bir bölüğü bekçi bırakır (`MapSite.rival_owner`); her vaha beyliğin ordusunu `bonus` kadar büyütür.
##      Oyuncu bekçileri yenip kahramanıyla ilhak edince vaha onundur.
##   3. Köy: `found.every_days`'te bir, yakında kendi adıyla 1. seviyeden bir köy kurar (en çok `max_villages`).
## Köyler ve alınan beylikler ana beyliğe bağlıdır (`MapSite.parent`): büyür, saldırır, keşfeder, oyuncu onları da
## yener ya da fetheder; bölge kurmazlar (Victory.ensure_regions), sıralamada ve ZP'de ana beyliğe sayılır.

const NEWS_FOUNDED := "founded"
const NEWS_ANNEXED := "annexed"
const NEWS_CONQUERED := "conquered"
const NEWS_TOOK_VILLAGE := "took_village"


## Yerin bağlı olduğu ana beylik (zincir kırıksa ya da yoksa kendisi).
static func root_of(s: GameStateData, site: MapSite) -> MapSite:
	var current := site
	for i in 8:
		if current.parent.is_empty():
			return current
		var up: MapSite = s.sites.get(current.parent, null)
		if up == null or not up.is_rival():
			return current
		current = up
	return current


static func is_root(site: MapSite) -> bool:
	return site != null and site.is_rival() and site.parent.is_empty()


## Ana beyliğe bağlı bütün beylik yerleri (kendisi dahil).
static func domain(s: GameStateData, root: MapSite) -> Array[MapSite]:
	var result: Array[MapSite] = []
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and root_of(s, site) == root:
			result.append(site)
	return result


## Beyliğin kurduğu köyler (bölge merkezi olmayan bağlı yerler).
static func founded(s: GameStateData, root: MapSite) -> Array[MapSite]:
	var result: Array[MapSite] = []
	for site in domain(s, root):
		if site != root and Victory.region_with_center(s, site.x, site.y) == null:
			result.append(site)
	return result


## Beyliğin tuttuğu vahalar.
static func oases_of(s: GameStateData, root: MapSite) -> Array[MapSite]:
	var result: Array[MapSite] = []
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_oasis() and site.rival_owner == root.key():
			result.append(site)
	return result


## Vahaların ordu çarpanı (Rivals.full_troops): 1 + bonus × tutulan vaha.
static func oasis_factor(db: GameDb, s: GameStateData, site: MapSite) -> float:
	if not is_root(site) or db.rivals.growth.is_empty():
		return 1.0
	return 1.0 + float(db.rivals.growth["annex"]["bonus"]) * oases_of(s, site).size()


static func _check_seconds(db: GameDb, s: GameStateData) -> float:
	return float(db.rivals.growth["check_days"]) * 86400.0 / maxf(s.speed, 0.001)


## Zamanlayıcılar (Rivals.update her güncellemede çağırır): yoksa kurulur.
static func ensure_timers(db: GameDb, s: GameStateData, site: MapSite, t: float) -> void:
	if db.rivals.growth.is_empty() or not is_root(site):
		return
	if site.next_expand_at <= 0.0:
		site.next_expand_at = t + _check_seconds(db, s)
	if site.next_found_at <= 0.0:
		site.next_found_at = t + float(db.rivals.growth["found"]["every_days"]) * 86400.0 / maxf(s.speed, 0.001)


## Sıradaki gelişme denemesinin anı (INF = yok).
static func next_time(db: GameDb, s: GameStateData) -> float:
	if db.rivals.growth.is_empty():
		return INF
	var best := INF
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if is_root(site) and site.next_expand_at > 0.0:
			best = minf(best, site.next_expand_at)
	return best


## `t` anında vadesi gelen beylikler gelişmeyi dener. Dönen: [{"site", "news": NEWS_*, "text": oyuncuya bildirim}]
static func tick(db: GameDb, s: GameStateData, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if db.rivals.growth.is_empty() or Victory.is_finished(s):
		return results
	var roots: Array[MapSite] = []
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if is_root(site) and site.next_expand_at > 0.0 and site.next_expand_at <= t:
			roots.append(site)
	for root in roots:
		if not s.sites.has(root.key()) or not is_root(root):
			continue   # bu adımda başka bir beylik onu aldı
		Rivals.update(db, s, root, t)
		root.next_expand_at = t + _check_seconds(db, s)
		var news := try_conquer(db, s, root, t)
		if news.is_empty():
			news = try_annex(db, s, root, t)
		if news.is_empty():
			news = try_found(db, s, root, t)
		if not news.is_empty():
			results.append(news)
	return results


# --- 1. Bölge merkezi ---

## Menzildeki zayıf bir ana beyliği (bölge merkezi) alır: ordusunun `army_share`'i karşı tarafın savunmasının
## `power_ratio` katını aşarsa savaş anında çözülür; yenilen beylik ve köyleri alanın olur.
static func try_conquer(db: GameDb, s: GameStateData, root: MapSite, t: float) -> Dictionary:
	var rules: Dictionary = db.rivals.growth["conquer"]
	if root.level < int(rules["min_level"]):
		return {}
	var army := _army(db, root, float(rules["army_share"]))
	var attack := Rivals.army_strength(db, army)
	if attack <= 0.0:
		return {}
	var best: MapSite = null
	var best_d := INF
	for k: String in s.sites:
		var other: MapSite = s.sites[k]
		if not is_root(other) or other == root \
				or Victory.region_with_center(s, other.x, other.y) == null:
			continue
		var d := World.distance_between(root.x, root.y, other.x, other.y)
		if d > float(rules["max_distance"]) or d >= best_d:
			continue
		Rivals.update(db, s, other, t)
		var wall := Rivals.defense(db, other)
		var defense := (Rivals.army_strength(db, other.troops, true) + wall.x) * wall.y
		if attack >= defense * float(rules["power_ratio"]):
			best = other
			best_d = d
	if best == null:
		return {}
	var wall := Rivals.defense(db, best)
	var defense := (Rivals.army_strength(db, best.troops, true) + wall.x) * wall.y
	var loss := pow(defense / attack, db.balance.combat_loss_exponent) if attack > 0.0 else 1.0
	for unit_id: String in army:
		root.troops[unit_id] = maxi(0, root.troops.get(unit_id, 0) - roundi(army[unit_id] * loss))
	var old_name := best.name
	_annex_rival(db, s, root, best, t)
	return {"site": root, "news": NEWS_CONQUERED, "target": best,
			"text": "%s, %s beyliğini ele geçirdi; bölgesi artık onun" % [root.name, old_name]}


## Yenilen beyliği ana beyliğe bağlar: adı ve bayrağı değişir, askerleri dağılır (toparlanır), yoldaki ordusu ve
## gözcüleri geri çekilir, vahaları alanın olur.
static func _annex_rival(db: GameDb, s: GameStateData, root: MapSite, target: MapSite, _t: float) -> void:
	for army in s.rival_attacks.duplicate():
		if Rivals.site_of(s, army) == target:
			s.rival_attacks.erase(army)
	for scout in s.rival_scouts.duplicate():
		if Rivals.site_of(s, scout) == target:
			s.rival_scouts.erase(scout)
	for oasis in oases_of(s, target):
		oasis.rival_owner = root.key()
	target.parent = root.key()
	target.name = "%s · %s" % [root.name, target.name]
	target.color = root.color
	target.civ = root.civ
	# Askerler dağılır ve yeni medeniyetin birlikleriyle toparlanır (2026-12-22'ye kadar tablo eski medeniyette
	# kalıyordu; kayıt okununca düzeliyordu: sunucu ile istemci farklı beylik görüyordu).
	target.base_troops = Rivals.base_troops(db, target.level, target.civ)
	target.troops.clear()
	target.regen.clear()
	target.next_expand_at = 0.0
	target.next_found_at = 0.0


## Oyuncunun tuttuğu menzildeki bölge merkezi (başkent değil, korumada değil); RivalMind.target_for önce bunu seçer.
static func center_target(db: GameDb, s: GameStateData, site: MapSite, t: float) -> VillageState:
	if db.rivals.growth.is_empty():
		return null
	var root := root_of(s, site)
	var rules: Dictionary = db.rivals.growth["conquer"]
	if root.level < int(rules["min_level"]):
		return null
	var best: VillageState = null
	var best_d := INF
	for region in s.regions:
		var village := s.any_village_at(region.x, region.y)
		if village == null or village.capital or Pvp.is_protected(s.owner_of(village), t):
			continue
		var d := World.distance_between(site.x, site.y, village.x, village.y)
		if d <= float(rules["max_distance"]) and d < best_d:
			best = village
			best_d = d
	return best


## Beylik ordusu oyuncunun tuttuğu bir merkezde savaşı kazandı: köyün sadakati düşer; sıfıra inerse köy beyliğin
## olur. Dönen: {} (merkez değil) ya da {"before", "after", "result": "dropped" | "conquered"}.
static func strike_center(db: GameDb, s: GameStateData, site: MapSite, village: VillageState,
		survivors: Dictionary[String, int], t: float) -> Dictionary:
	if db.rivals.growth.is_empty() or village == null or village.capital \
			or Victory.region_with_center(s, village.x, village.y) == null:
		return {}
	var owner := s.owner_of(village)
	if owner == null:
		return {}
	var before := Pvp.loyalty_at(db, s, village, t)
	var after := maxf(0.0, before - Rivals.roll_loyalty_drop(db, s))
	village.loyalty = after
	village.loyalty_time = t
	if after > 0.0:
		return {"before": before, "after": after, "result": "dropped"}
	take_village(db, s, root_of(s, site), village, owner, survivors, t)
	return {"before": before, "after": 0.0, "result": "conquered"}


## Oyuncunun köyünü beyliğe çevirir: köy oyuncudan çıkar (seferleri, kahramanı, hedefleri başkente döner; destekler
## evine), aynı karede ana beyliğe bağlı bir beylik yeri kurulur (seviye köyün Konak'ından, askerleri saldırıdan
## sağ kalanlar, ganimeti köyün kaynakları). Köyde biriken ZP beyliğe geçer.
static func take_village(db: GameDb, s: GameStateData, root: MapSite, village: VillageState, owner: PlayerState,
		survivors: Dictionary[String, int], t: float) -> MapSite:
	var capital: VillageState = null
	for v in owner.villages:
		if v.capital:
			capital = v
	if capital == null or capital == village:
		return null
	owner.villages.erase(village)
	for move in owner.moves:
		if move.from_village == village.id:
			move.from_village = capital.id
	Support.send_all_home(db, s, village, t)
	for pair in Support.abroad(s, owner.id, village.id):
		(pair[1] as SupportGroup).from_village = capital.id
	for pair in JointAttacks.groups_of(s, owner.id, village.id):
		(pair[1] as JointGroup).from_village = capital.id
	if owner.hero_village == village.id:
		owner.hero_village = capital.id
	if owner.raid_target == village.id:
		owner.raid_target = capital.id
	if owner.raid_march != null and owner.raid_march.target_id == village.id:
		owner.raid_march.target_id = capital.id
	if owner.active_village == village.id:
		owner.active_village = capital.id
	if owner.village == village:
		owner.village = capital
	for k: String in s.sites:   # köye bağlı ilhaklı vahalar ve tabi beylikler başkente
		var other: MapSite = s.sites[k]
		if other.owner_village == village.id:
			other.owner_village = capital.id
	var level := clampi(village.building_levels.get("konak", 1), db.rivals.level_min, db.rivals.max_level)
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.x = village.x
	site.y = village.y
	site.last = t
	site.parent = root.key()
	site.name = "%s · %s" % [root.name, village.name]
	site.civ = root.civ
	site.color = root.color
	site.level = level
	site.base_troops = Rivals.base_troops(db, level, root.civ)
	site.troops = {}
	for unit_id: String in survivors:
		if survivors[unit_id] > 0:
			site.troops[unit_id] = survivors[unit_id]
	for res_id in db.resource_ids:
		site.stash[res_id] = floorf(village.resources.get(res_id, 0.0))
	site.next_level_at = t + Rivals.level_up_seconds(db, level, s.speed) if level < db.rivals.max_level else 0.0
	site.next_attack_at = maxf(t + Rivals.attack_interval_seconds(db, s), root.next_attack_at)
	site.loyalty = db.rivals.loyalty_max
	site.vp = village.vp   # köyde biriken ZP beyliğe geçer
	s.sites[site.key()] = site
	return site


# --- 2. Vaha ---

static func try_annex(db: GameDb, s: GameStateData, root: MapSite, t: float) -> Dictionary:
	var rules: Dictionary = db.rivals.growth["annex"]
	if root.level < int(rules["min_level"]):
		return {}
	if oases_of(s, root).size() >= root.level / int(rules["levels_per_oasis"]):
		return {}
	var army := _army(db, root, float(rules["army_share"]))
	var attack := Rivals.army_strength(db, army)
	var best: MapSite = null
	var best_d := INF
	for k: String in s.sites:
		var oasis: MapSite = s.sites[k]
		if not oasis.is_oasis() or oasis.annexed or not oasis.rival_owner.is_empty():
			continue
		var d := World.distance_between(root.x, root.y, oasis.x, oasis.y)
		if d > float(rules["max_distance"]) or d >= best_d:
			continue
		World.update_site(db, s, oasis, t)
		if attack >= Rivals.army_strength(db, oasis.troops, true) * float(rules["power_ratio"]):
			best = oasis
			best_d = d
	if best == null:
		return {}
	var defense := Rivals.army_strength(db, best.troops, true)
	var loss := pow(defense / attack, db.balance.combat_loss_exponent) if attack > 0.0 else 1.0
	var garrison: Dictionary[String, int] = {}
	for unit_id: String in army:
		var left := army[unit_id] - roundi(army[unit_id] * loss)
		var keep := ceili(left * float(rules["garrison_share"]))
		root.troops[unit_id] = maxi(0, root.troops.get(unit_id, 0) - army[unit_id] + left - keep)
		if keep > 0:
			garrison[unit_id] = keep
	best.rival_owner = root.key()
	best.troops = garrison
	best.base_troops = garrison.duplicate()
	best.respawn_at = 0.0
	return {"site": root, "news": NEWS_ANNEXED, "target": best,
			"text": "%s, %s %s ele geçirdi" % [root.name, oasis_name(db, best), _coord(best)]}


## Beylik fethedilince vahaları serbest kalır: yeniden hayvanlar korur.
static func release_oases(db: GameDb, s: GameStateData, root: MapSite) -> void:
	for oasis in oases_of(s, root):
		oasis.rival_owner = ""
		oasis.base_troops = World.troops_for(db.world.oases.troops, oasis.level, null)
		oasis.troops = World.full_troops(oasis)
		oasis.respawn_at = 0.0


# --- 3. Köy ---

static func try_found(db: GameDb, s: GameStateData, root: MapSite, t: float) -> Dictionary:
	var rules: Dictionary = db.rivals.growth["found"]
	if root.level < int(rules["min_level"]) or t < root.next_found_at:
		return {}
	if founded(s, root).size() >= int(rules["max_villages"]):
		return {}
	var tile := _free_tile_near(db, s, root, rules["distance"])
	if tile.x == 999999:
		return {}
	root.next_found_at = t + float(rules["every_days"]) * 86400.0 / maxf(s.speed, 0.001)
	var level := int(rules["level"])
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.x = tile.x
	site.y = tile.y
	site.last = t
	site.parent = root.key()
	site.name = "%s · %s" % [root.name, _village_name(db, s, root)]
	site.civ = root.civ
	site.color = root.color
	site.level = level
	site.base_troops = Rivals.base_troops(db, level, root.civ)
	site.troops = site.base_troops.duplicate()
	for res_id in db.resource_ids:
		site.stash[res_id] = db.rivals.loot_start_per_level * level
	site.next_level_at = t + Rivals.level_up_seconds(db, level, s.speed) if level < db.rivals.max_level else 0.0
	# Ana beyliğin sıradaki denemesinden önce değil (çevrimdışı dönüşte en çok bir saldırı kuralı bozulmasın).
	site.next_attack_at = maxf(t + Rivals.first_attack_seconds(db, s), root.next_attack_at)
	site.loyalty = db.rivals.loyalty_max
	s.sites[site.key()] = site
	return {"site": root, "news": NEWS_FOUNDED, "target": site,
			"text": "%s yeni bir köy kurdu: %s %s" % [root.name, site.name, _coord(site)]}


## Beyliğe `distance` [en az, en çok] kare uzaklıkta boş, geçilebilir, nehirsiz kare (tohumdan; yoksa x = 999999).
static func _free_tile_near(db: GameDb, s: GameStateData, root: MapSite, distance: Array) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(s.map_seed, root.x * 1000 + root.y, founded(s, root).size() + 17))
	var low := float(distance[0])
	var high := float(distance[1])
	var reach := ceili(high)
	var candidates: Array[Vector2i] = []
	for dx in range(-reach, reach + 1):
		for dy in range(-reach, reach + 1):
			var d := Vector2(dx, dy).length()
			if d < low or d > high:
				continue
			var x := root.x + dx
			var y := root.y + dy
			if _is_free(db, s, x, y):
				candidates.append(Vector2i(x, y))
	if candidates.is_empty():
		return Vector2i(999999, 0)
	return candidates[rng.randi() % candidates.size()]


static func _is_free(db: GameDb, s: GameStateData, x: int, y: int) -> bool:
	if not World.in_bounds(db, s, x, y) or s.sites.has(MapSite.key_of(x, y)) or s.any_village_at(x, y) != null:
		return false
	if World.terrain(db, s.map_seed, x, y) in db.world.blocked_terrain or Rivers.is_river(s, x, y):
		return false
	# Oyuncu köylerine en az player_distance, başka yerlere (obalar, vahalar, beylikler) en az site_distance kare.
	var rules: Dictionary = db.rivals.growth["found"]
	for v in s.all_villages():
		if World.distance_between(x, y, v.x, v.y) < float(rules["player_distance"]):
			return false
	for k: String in s.sites:
		var other: MapSite = s.sites[k]
		if World.distance_between(x, y, other.x, other.y) < float(rules["site_distance"]):
			return false
	for p in s.players:
		for adventure in p.adventures:
			if adventure.x == x and adventure.y == y:
				return false
	return true


static func _village_name(db: GameDb, s: GameStateData, root: MapSite) -> String:
	var names: Array = db.rivals.growth["village_names"].get(root.civ, db.rivals.growth["village_names"].get("default", []))
	if names.is_empty():
		return "Köy"
	var used := {}
	for site in domain(s, root):
		used[site.name.get_slice(" · ", 1)] = true
	var start := absi(hash(root.key())) % names.size()
	for i in names.size():
		var name := str(names[(start + i) % names.size()])
		if not used.has(name):
			return name
	return str(names[start])


## Ordunun `share` kadarı (gözcü ve kuşatma hariç).
static func _army(db: GameDb, site: MapSite, share: float) -> Dictionary[String, int]:
	var army: Dictionary[String, int] = {}
	for unit_id: String in site.troops:
		var unit: UnitDef = db.units.get(unit_id)
		if unit == null or unit.scout or not unit.siege.is_empty():
			continue
		var n := floori(site.troops[unit_id] * share)
		if n > 0:
			army[unit_id] = n
	return army


static func _coord(site: MapSite) -> String:
	return "(%d|%d)" % [site.x, site.y]


## Vahanın adı (core arayüze bağımlı olmasın diye kaynak adından): "Kil Vahası".
static func oasis_name(db: GameDb, site: MapSite) -> String:
	if Gold.is_vein(site):
		return "Altın Damarı"
	var res: ResourceDef = db.resources.get(site.resource)
	return "%s Vahası" % (res.name if res != null else "")
