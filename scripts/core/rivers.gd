class_name Rivers
extends RefCounted
## Haritadaki nehirler (Görkem'in kararları, 2026-12-11; CLAUDE.md §4.40; kurallar world.json › rivers). Saf.
## Nehirler harita kurulurken bir kez üretilir ve kayda yazılır (GameStateData.rivers: [{tiles, bridges}]); her biri
## haritanın bir kenarından karşı kenarına 4-komşulu kareler zinciri olarak akar, köylerin, yerlerin, maceraların ve
## doğma yerlerinin üstünden geçmez; yolundaki göl kareleri de nehir olur (nehrin üstünde göl kalmaz), çıkmaz kolu
## olmaz (_tidy). Nehir karesine bir şey kurulmaz
## (World.tile_terrain). Yol süresi düz yol yerine etkin uzaklıkla: köprüsüz her geçiş crossing_penalty_tiles kare
## ekler; bir köprüden dolanmak daha kısaysa ordu köprüden geçer (travel_distance, route).

## Geçiş sayımında yol üzerindeki örnekleme adımı (kare).
const SAMPLE_STEP := 0.2


## Nehirleri üretir ve duruma yazar (yeni dünya ve kayıt göçü). Dolu kareler o anki durumdan.
static func generate(db: GameDb, s: GameStateData) -> void:
	var w := db.world
	var list: Array[Dictionary] = []
	var count := int(w.river_counts.get(s.map_size, 0))
	if count <= 0 or w.river_terrain.is_empty():
		set_rivers(s, list)
		return
	var r := World.radius(db, s)
	var margin := clampi(w.river_edge_margin, 0, maxi(r - 2, 0))
	var rng := SeededRandom.new((s.map_seed + w.river_seed_offset) & SeededRandom.MASK)
	var avoid := _occupied(db, s)
	var horizontal := rng.next_int(2) == 0
	for i in count:
		if i > 0:
			horizontal = not horizontal   # ikinci nehir öbür yönde: haritayı dörde böler
		var limit := r - margin
		# Başlangıç şeridi kenardan bir kare içeride (iki yana da kıvrılabilsin), merkezden en az 2 kare uzakta.
		var lane_limit := maxi(limit - 1, 2)
		var lane := rng.next_int(2 * lane_limit + 1) - lane_limit
		if absi(lane) < 2:
			lane = 2 if lane >= 0 else -2
		var tiles: Array[Vector2i] = []
		var c := lane
		for m in range(-r, r + 1):
			var target := c
			if rng.next_float() < w.river_meander:
				target = c + (1 if rng.next_int(2) == 0 else -1)
				# Başladığı şeritten çok uzaklaşmasın (haritanın yarısını geçmesin).
				if absi(target - lane) > maxi(limit / 2, 1):
					target = c - signi(target - c)
			target = clampi(target, -limit, limit)
			var column := _column(m, c, target, horizontal, avoid)
			if column.is_empty():
				# Önü kapalı (köy, yer): önceki sütunda yana kayıp engelin yanından dolanır; olmazsa boşluk kalır.
				for d: int in [1, -1, 2, -2]:
					var alt := c + d
					if absi(alt) > r:   # dolanırken kenar payı aşılabilir (harita içinde)
						continue
					var side: Array[Vector2i] = []
					if m > -r:
						side = _column(m - 1, c + signi(d), alt, horizontal, avoid)
						if side.is_empty():
							continue
					var ahead := _column(m, alt, alt, horizontal, avoid)
					if ahead.is_empty():
						continue
					column = side + ahead
					target = alt
					break
				if column.is_empty():
					continue
			c = target
			for pos in column:
				if not tiles.has(pos):
					tiles.append(pos)
		tiles = _tidy(db, s, tiles)
		var bridges: Array[Vector2i] = []
		var n := w.river_bridges_min + rng.next_int(maxi(w.river_bridges_max - w.river_bridges_min + 1, 1))
		for k in n:
			if tiles.is_empty():
				break
			var at := tiles[clampi(int(float(k + 1) * tiles.size() / (n + 1)), 0, tiles.size() - 1)]
			if not bridges.has(at):
				bridges.append(at)
		list.append({"tiles": tiles, "bridges": bridges})
	set_rivers(s, list)


## Nehri düzeltir (üretimde ve eski kayıtlarda): ardışık iki kare bitişik değilse aradaki göl kareleri eklenir (eski
## kurala göre göller nehir sayılmıyordu), sonra ilk kareden son kareye en kısa yol tutulur: dolanırken oluşan çıkmaz
## kollar ve kendine değen kıvrımların fazlası atılır. Sıra akış yönündedir.
static func _tidy(db: GameDb, s: GameStateData, tiles: Array[Vector2i]) -> Array[Vector2i]:
	if tiles.size() < 2:
		return tiles
	var water: String = db.world.noise["water_terrain"]
	var filled: Array[Vector2i] = [tiles[0]]
	for k in range(1, tiles.size()):
		var a: Vector2i = filled[filled.size() - 1]
		var b: Vector2i = tiles[k]
		if absi(b.x - a.x) + absi(b.y - a.y) > 1:
			for lake in _lake_path(db, s, a, b, water):
				if not filled.has(lake):
					filled.append(lake)
		if not filled.has(b):
			filled.append(b)
	# İlk kareden son kareye en kısa yol (yalnızca nehrin kendi kareleri üzerinden, 4-komşu).
	var allowed := {}
	for pos in filled:
		allowed[pos] = true
	var start: Vector2i = filled[0]
	var goal: Vector2i = filled[filled.size() - 1]
	var came := {start: start}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		if cur == goal:
			break
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := cur + d
			if allowed.has(n) and not came.has(n):
				came[n] = cur
				queue.append(n)
	if not came.has(goal):
		return filled   # kopuk nehir (dolanma başaramadı): olduğu gibi
	var path: Array[Vector2i] = [goal]
	while path[path.size() - 1] != start:
		path.append(came[path[path.size() - 1]])
	path.reverse()
	return path


## `a`'dan `b`'ye yalnızca göl kareleri üzerinden en kısa ara kareler (a ve b hariç); yoksa boş.
static func _lake_path(db: GameDb, s: GameStateData, a: Vector2i, b: Vector2i, water: String) -> Array[Vector2i]:
	var came := {a: a}
	var queue: Array[Vector2i] = [a]
	var head := 0
	while head < queue.size() and head < 64:
		var cur := queue[head]
		head += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := cur + d
			if came.has(n):
				continue
			if n == b:
				var path: Array[Vector2i] = []
				var p := cur
				while p != a:
					path.append(p)
					p = came[p]
				path.reverse()
				return path
			if World.terrain(db, s.map_seed, n.x, n.y) == water:
				came[n] = cur
				queue.append(n)
	return []


## Sütun `m`'de `from`'dan `to`'ya (dahil) kareler; biri doluysa boş.
static func _column(m: int, from: int, to: int, horizontal: bool, avoid: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var step := 1 if to >= from else -1
	var c := from
	while true:
		var pos := Vector2i(m, c) if horizontal else Vector2i(c, m)
		if avoid.has(pos):
			return []
		result.append(pos)
		if c == to:
			break
		c += step
	return result


## Nehrin geçemeyeceği kareler: tüm köyler, yerler, maceralar, çok oyunculuda doğma yerleri.
static func _occupied(db: GameDb, s: GameStateData) -> Dictionary:
	var avoid := {}
	for v in s.all_villages():
		avoid[Vector2i(v.x, v.y)] = true
	for key: String in s.sites:
		avoid[Vector2i(s.sites[key].x, s.sites[key].y)] = true
	for p in s.players:
		for a in p.adventures:
			avoid[Vector2i(a.x, a.y)] = true
	if s.is_multiplayer():
		for slot in World.spawn_slots(db, s.map_seed, World.size_rules(db, s)):
			avoid[slot] = true
	return avoid


## Nehirleri duruma yazar ve dizinleri kurar (kare → nehir, köprüler; yol önbelleği sıfırlanır).
static func set_rivers(s: GameStateData, list: Array[Dictionary]) -> void:
	s.rivers = list
	s.river_tiles.clear()
	s.bridge_tiles.clear()
	s.route_cache.clear()
	for i in list.size():
		for pos: Vector2i in list[i]["tiles"]:
			s.river_tiles[pos] = i
		for pos: Vector2i in list[i]["bridges"]:
			s.bridge_tiles[pos] = i


static func is_river(s: GameStateData, x: int, y: int) -> bool:
	return s.river_tiles.has(Vector2i(x, y))


static func is_bridge(s: GameStateData, x: int, y: int) -> bool:
	return s.bridge_tiles.has(Vector2i(x, y))


## Nehir karesinin akış bağlantıları ((1,0), (-1,0), (0,1), (0,-1)): nehir komşusuna ve harita kenarına (nehir
## dışarı akar; yandaki göle kol açılmaz). Haritada nehir karesinin modeli için.
static func connections(db: GameDb, s: GameStateData, x: int, y: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not is_river(s, x, y):
		return result
	var r := World.radius(db, s)
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n := Vector2i(x, y) + d
		if absi(n.x) > r or absi(n.y) > r or is_river(s, n.x, n.y):
			result.append(d)
	return result


## Nehir karesinin akışı (haritada akan su için; yalnızca görsel): `up` suyun geldiği, `down` gittiği yön (birim
## kare adımı; yoksa sıfır) ve `order` karenin nehir boyunca sırası. Nehir kenardan kenara karelerin sırasıyla akar;
## sıradaki kare bitişik değilse (arada göl) ona en yakın göl komşusuna, ilk ve son karede harita kenarına bakılır.
static func flow(db: GameDb, s: GameStateData, x: int, y: int) -> Dictionary:
	var pos := Vector2i(x, y)
	var result := {"up": Vector2i.ZERO, "down": Vector2i.ZERO, "order": 0}
	if not s.river_tiles.has(pos):
		return result
	var tiles: Array = s.rivers[s.river_tiles[pos]]["tiles"]
	var k := tiles.find(pos)
	result["order"] = k
	result["up"] = _flow_neighbor(db, s, pos, tiles[k - 1] if k > 0 else null, Vector2i.ZERO)
	result["down"] = _flow_neighbor(db, s, pos, tiles[k + 1] if k + 1 < tiles.size() else null, result["up"])
	return result


## Nehirde `other`'a (önceki/sonraki kare; null ise harita kenarına) giden komşu yönü; `taken` öbür yön.
static func _flow_neighbor(db: GameDb, s: GameStateData, pos: Vector2i, other: Variant, taken: Vector2i) -> Vector2i:
	var r := World.radius(db, s)
	var water: String = db.world.noise["water_terrain"]
	var best := Vector2i.ZERO
	var best_distance := INF
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if d == taken:
			continue
		var n := pos + d
		if other != null and n == other:
			return d
		var outside := absi(n.x) > r or absi(n.y) > r
		if other == null:
			if outside:
				return d
			continue
		if outside or World.terrain(db, s.map_seed, n.x, n.y) != water:
			continue
		var target: Vector2i = other
		var distance := float(absi(target.x - n.x) + absi(target.y - n.y))
		if distance < best_distance:
			best_distance = distance
			best = d
	return best


## `a`'dan `b`'ye düz yolun köprüsüz nehir geçişleri: yol üzerindeki kareler sırayla; nehir karelerinden oluşan her
## kesintisiz dizi bir geçiştir, dizide köprü varsa ceza yok.
static func crossings(s: GameStateData, a: Vector2, b: Vector2) -> int:
	if s.river_tiles.is_empty():
		return 0
	var length := a.distance_to(b)
	var steps := maxi(1, ceili(length / SAMPLE_STEP))
	var count := 0
	var in_run := false
	var bridged := false
	var last := Vector2i(1 << 30, 1 << 30)
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		var cell := Vector2i(roundi(p.x), roundi(p.y))
		if cell == last:
			continue
		last = cell
		if s.river_tiles.has(cell):
			if not in_run:
				in_run = true
				bridged = false
			bridged = bridged or s.bridge_tiles.has(cell)
		elif in_run:
			in_run = false
			if not bridged:
				count += 1
	if in_run and not bridged:
		count += 1
	return count


## `from`'dan `to`'ya etkin uzaklık (kare): düz yol + köprüsüz geçiş cezaları ya da bir köprüden dolanma, hangisi
## kısaysa. Herkesin yol süresi bunu kullanır.
static func travel_distance(db: GameDb, s: GameStateData, from: Vector2i, to: Vector2i) -> float:
	return float(_best_route(db, s, from, to)["distance"])


## Haritada yürüyüşün izlediği yol: [from, (köprü), to] (dünya karesi koordinatı).
static func route(db: GameDb, s: GameStateData, from: Vector2i, to: Vector2i) -> Array[Vector2]:
	var best: Dictionary = _best_route(db, s, from, to)
	var points: Array[Vector2] = [Vector2(from)]
	if best["via"] != null:
		points.append(Vector2(best["via"] as Vector2i))
	points.append(Vector2(to))
	return points


static func _best_route(db: GameDb, s: GameStateData, from: Vector2i, to: Vector2i) -> Dictionary:
	var key := Vector4i(from.x, from.y, to.x, to.y)
	if s.route_cache.has(key):
		return s.route_cache[key]
	var penalty := db.world.river_crossing_penalty
	var a := Vector2(from)
	var b := Vector2(to)
	var best := {"distance": a.distance_to(b) + penalty * crossings(s, a, b), "via": null}
	if best["distance"] > a.distance_to(b):
		for bridge: Vector2i in s.bridge_tiles:
			var m := Vector2(bridge)
			var d := a.distance_to(m) + m.distance_to(b) + penalty * (crossings(s, a, m) + crossings(s, m, b))
			if d < float(best["distance"]) - 0.0001:
				best = {"distance": d, "via": bridge}
	if s.route_cache.size() > 4096:
		s.route_cache.clear()
	s.route_cache[key] = best
	return best


## `tiles` içinde `pos`'a en yakın, köprüsü olmayan kare (yoksa pos).
static func _nearest_free(tiles: Array[Vector2i], bridges: Array[Vector2i], pos: Vector2i) -> Vector2i:
	var best := pos
	var best_distance := 1 << 30
	for t in tiles:
		var d := absi(t.x - pos.x) + absi(t.y - pos.y)
		if d < best_distance and not bridges.has(t):
			best_distance = d
			best = t
	return best


## Kayıt biçimi: [{"tiles": [[x, y], ...], "bridges": [[x, y], ...]}].
static func to_list(s: GameStateData) -> Array:
	var result := []
	for river: Dictionary in s.rivers:
		var tiles := []
		for pos: Vector2i in river["tiles"]:
			tiles.append([pos.x, pos.y])
		var bridges := []
		for pos: Vector2i in river["bridges"]:
			bridges.append([pos.x, pos.y])
		result.append({"tiles": tiles, "bridges": bridges})
	return result


## Kayıttan okur: harita dışı kareler atılır, köprü nehrin karesi olmalı. Biçim bozuksa null (yeniden üretilir).
static func from_list(db: GameDb, s: GameStateData, src: Variant) -> Variant:
	if not src is Array:
		return null
	var list: Array[Dictionary] = []
	for entry: Variant in src:
		if not entry is Dictionary or not (entry.get("tiles") is Array):
			return null
		var tiles: Array[Vector2i] = []
		for xy: Variant in entry["tiles"]:
			if xy is Array and (xy as Array).size() == 2 and (xy[0] is float or xy[0] is int) \
					and (xy[1] is float or xy[1] is int):
				var pos := Vector2i(int(xy[0]), int(xy[1]))
				if World.in_bounds(db, s, pos.x, pos.y) and not tiles.has(pos):
					tiles.append(pos)
		var raw := tiles
		tiles = _tidy(db, s, raw)
		var bridges: Array[Vector2i] = []
		for xy: Variant in (entry.get("bridges") if entry.get("bridges") is Array else []):
			if xy is Array and (xy as Array).size() == 2:
				var pos := Vector2i(int(xy[0]), int(xy[1]))
				if not raw.has(pos):
					continue
				if not tiles.has(pos):
					pos = _nearest_free(tiles, bridges, pos)   # atılan çıkmaz koldaki köprü nehre taşınır
				if tiles.has(pos) and not bridges.has(pos):
					bridges.append(pos)
		list.append({"tiles": tiles, "bridges": bridges})
	return list
