extends Node3D
## Köy yaşamı (yalnızca görsel; oyun durumunu değiştirmez): yollarda yürüyen köylüler ve surda nöbet
## tutan askerler. Sayılar durumdan okunur:
##   köylü = sınırla(villagers_base + nüfus / population_per_villager, villagers_min, villagers_max)
##   nöbetçi = min(köydeki toplam birlik, guards_max); Sur inşa edilmemişse 0.
## Köylüler Merkez Konak'tan çıkan yollarda (village_layout.json › roads) ağır ağır yürür, yolun sonunda
## binaya "girer" (son adımlarda solar, kısa süre görünmez), döner; Konak'ın çevresinden dolanarak başka bir
## yola geçer. Kapıdan çıkan yolun sonu köyün dışıdır (gelen giden köylüler). Yolda yakınlaşan iki köylü
## durup birbirine döner ve el kol hareketleriyle sohbet eder; arada biri tek başına durup etrafına bakar.
## Önündeki köylüye yetişen arkasında yavaşlar ya da yanından geçer; duranın yanından dolanır.
## Nöbetçiler surun üstünde kendi bölümlerinde (kuleler ve kapı arasında) ileri geri yürür, dururken surun
## dışına bakar (ahşap çitte çitin iç tarafında, zeminde).
## Figürler hedef konuma ve yöne yumuşakça yaklaşır (köşelerde, sohbete girerken sıçramasınlar).
## Yerinde yaşam (3. tur, Onur'un isteği):
##   - Banklarda oturup sohbet eden gruplar (bench_groups): biri konuşur (el kol), ötekiler ona döner, başını
##     sallar; arada grup güler.
##   - Yük taşıyanlar: üretim binalarından (production_bonus) ve köy kapısından (işlenen arazilerin ürünü) o kaynağı
##     saklayan depoya (storage) yük götürür, eli boş döner; yük kaynağa göre (carry_props: omuzda kütük/çuval,
##     önde kerpiç/demir). Yalnızca inşa edilmiş binalar; sayı nüfusla (population_per_carrier, carriers_max).
##   - Pazar (trade_rate etkili bina inşa edildiyse): aşamaya göre tezgâhlarda tüccarlar (market_merchants) el
##     sallar, müşteriye döner; Pazar yolunun sonuna gelen köylü boş bir müşteri yeri (market_customers) varsa
##     ara noktalardan (market_path) tezgâha yürür, bakınır, ürüne uzanır, çıkınca elinde bohçayla döner.
## Ayarlar visuals.json › village_life.params'ta.

var _params: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _roads: Array[PackedVector3Array] = []     # Konak'tan çıkan, kırpılmış yol çizgileri
var _road_ends_outside: Array[bool] = []
var _road_plot: Array[String] = []            # yolun bittiği arsanın bina kimliği ("" = köyün dışı)
var _carriers: Array[Dictionary] = []
var _routes: Array[Dictionary] = []            # {source: yol, dest: yol, resource: kaynak}
var _routes_key := ""
var _groups: Array[Dictionary] = []            # bank grupları
var _merchants: Array[Dictionary] = []
var _market_key := ""
var _market_origin := Vector3.ZERO
var _market_road := -1
var _market_spots: Array[Dictionary] = []      # {pos: Vector3, yaw: float, taken: bool}
var _villagers: Array[Dictionary] = []
var _leaving: Array[Dictionary] = []           # sayı azalınca solup kaybolanlar
var _guards: Array[Dictionary] = []
var _wall_key := ""
var _material_cache: Dictionary[String, StandardMaterial3D] = {}


func _ready() -> void:
	_rng.seed = 20260929
	_params = GameData.db.visuals.params_for("village_life", 0)
	_build_roads()
	_build_benches()
	EventBus.state_loaded.connect(_refresh_counts)
	EventBus.troops_changed.connect(_refresh_counts)
	EventBus.building_level_changed.connect(func(_id: String, _level: int) -> void: _refresh_counts())
	EventBus.field_level_changed.connect(func(_index: int, _level: int) -> void: _refresh_counts())
	if GameState.is_running():
		_refresh_counts()


func _p(key: String, fallback: Variant) -> Variant:
	return _params.get(key, fallback)


func _range(min_key: String, max_key: String, min_default: float, max_default: float) -> float:
	return _rng.randf_range(float(_p(min_key, min_default)), float(_p(max_key, max_default)))


## Kare hızından bağımsız yumuşatma katsayısı (hız 1/sn).
static func _ease(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * delta)


# --- Yollar ---

## Konak'tan (0,0) çıkan yolları alır; baştan road_start_offset (Konak'ın dışı), binaya giden yollarda
## sondan road_end_offset (binanın önü) kırpar.
func _build_roads() -> void:
	var layout := GameData.db.village_layout
	var start_offset := float(_p("road_start_offset", 2.4))
	var end_offset := float(_p("road_end_offset", 2.1))
	var lines: Array = []
	for road in layout.roads:
		if not road.is_empty() and road[0].length() <= 0.01:
			lines.append(road)
	if lines.is_empty():
		lines = _network_roads(layout.roads)   # şehir sokakları (2026-12-11): ağdan Konak'tan çıkan yollar
	for road: Array in lines:
		var points := PackedVector3Array()
		for p: Vector2 in road:
			points.append(Vector3(p.x, 0.0, p.y))
		var end_id := ""
		for plot_id: String in layout.plots:
			if (layout.plots[plot_id] as Vector2).distance_to(road[road.size() - 1]) < 0.5 and plot_id != _wall_id(GameData.db):
				end_id = plot_id
		var ends_at_plot := not end_id.is_empty()
		points = _trim(points, start_offset, end_offset if ends_at_plot else 0.0)
		if points.size() >= 2:
			_roads.append(points)
			_road_ends_outside.append(not ends_at_plot)
			_road_plot.append(end_id)


## Şehir görünümünün sokakları (village_layout.roads: kapı yolu, meydanı çevreleyen halka, ara sokaklar, binalara kısa
## sokaklar; Konak'tan başlamaz) birbirine bağlı bir ağdır. Köylüler eskisi gibi Konak'tan bir yola çıkıp sonuna gider:
## ağın düğümleri birleştirilir (uçlar başka bir sokağın ortasına değiyorsa orada bölünür), meydanın kenarındaki uçlar
## Konak'a (0, 0) bağlanır ve Konak'tan her bina sokağının ucuna ve köyün dışına giden en kısa yollar çıkarılır.
static func _network_roads(roads: Array) -> Array:
	const MERGE := 0.35
	const SNAP := 0.8
	const SQUARE := 4.6
	var lines: Array = []
	for road: Array in roads:
		if road.size() >= 2:
			lines.append(road.duplicate())
	# Uçlar başka bir sokağın ortasına değiyorsa o sokağa bölme noktası eklenir.
	for li in lines.size():
		for end_i: int in [0, (lines[li] as Array).size() - 1]:
			var e: Vector2 = lines[li][end_i]
			for lj in lines.size():
				if lj == li:
					continue
				var other: Array = lines[lj]
				for k in other.size() - 1:
					var a: Vector2 = other[k]
					var b: Vector2 = other[k + 1]
					var q := Geometry2D.get_closest_point_to_segment(e, a, b)
					if q.distance_to(e) < SNAP and q.distance_to(a) > MERGE and q.distance_to(b) > MERGE:
						other.insert(k + 1, q)
						lines[li][end_i] = q
						break
	var nodes: Array[Vector2] = [Vector2.ZERO]   # 0: Konak
	var edges: Dictionary = {0: {}}
	var find := func(p: Vector2) -> int:
		for i in nodes.size():
			if nodes[i].distance_to(p) < MERGE:
				return i
		nodes.append(p)
		edges[nodes.size() - 1] = {}
		return nodes.size() - 1
	var link := func(i: int, j: int) -> void:
		if i != j:
			var d := nodes[i].distance_to(nodes[j])
			(edges[i] as Dictionary)[j] = d
			(edges[j] as Dictionary)[i] = d
	var degree_one: Array[int] = []
	for line: Array in lines:
		var prev := -1
		for p: Vector2 in line:
			var i: int = find.call(p)
			if prev >= 0:
				link.call(prev, i)
			prev = i
	for i in range(1, nodes.size()):
		if nodes[i].length() < SQUARE:
			link.call(0, i)   # meydanın kenarı Konak'a
	for i in range(1, nodes.size()):
		if (edges[i] as Dictionary).size() == 1:
			degree_one.append(i)
	# Konak'tan en kısa yollar (Dijkstra).
	var dist: Dictionary = {0: 0.0}
	var prev_of: Dictionary = {}
	var open: Array[int] = [0]
	while not open.is_empty():
		var best := 0
		for k in open.size():
			if float(dist[open[k]]) < float(dist[open[best]]):
				best = k
		var u: int = open[best]
		open.remove_at(best)
		for v: int in edges[u]:
			var nd: float = float(dist[u]) + float(edges[u][v])
			if not dist.has(v) or nd < float(dist[v]):
				dist[v] = nd
				prev_of[v] = u
				open.append(v)
	var result: Array = []
	for target in degree_one:
		if not dist.has(target) or nodes[target].length() < SQUARE:
			continue
		var path: Array = []
		var at := target
		while true:
			path.push_front(nodes[at])
			if at == 0:
				break
			at = prev_of[at]
		result.append(path)
	return result


static func _trim(points: PackedVector3Array, from_start: float, from_end: float) -> PackedVector3Array:
	var total := _length(points)
	if total <= from_start + from_end + 0.5:
		return PackedVector3Array()
	var result := PackedVector3Array([_point_at(points, from_start)])
	var s := 0.0
	for i in range(1, points.size()):
		s += points[i - 1].distance_to(points[i])
		if s > from_start and s < total - from_end:
			result.append(points[i])
	result.append(_point_at(points, total - from_end))
	return result


static func _length(points: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total


static func _point_at(points: PackedVector3Array, s: float) -> Vector3:
	for i in range(1, points.size()):
		var seg := points[i - 1].distance_to(points[i])
		if s <= seg or i == points.size() - 1:
			return points[i - 1].lerp(points[i], clampf(s / seg, 0.0, 1.0) if seg > 0.0 else 0.0)
		s -= seg
	return points[points.size() - 1]


static func _normal(dir: Vector3) -> Vector3:
	return Vector3(-dir.z, 0, dir.x)


## Yol üzerindeki `s` noktası, yola dik `lateral` kaydırılmış; yolun ileri yönü ve normali. Köşelerin
## `blend` metre çevresinde normal iki parçanın ortasına doğru kayar (kaydırılmış çizgi köşede kopmasın).
static func _pose_on(points: PackedVector3Array, s: float, lateral: float, blend: float) -> Array:
	var n := points.size()
	for i in range(1, n):
		var seg := points[i - 1].distance_to(points[i])
		if s <= seg or i == n - 1:
			var dir := (points[i] - points[i - 1]).normalized()
			var local := clampf(s, 0.0, seg)
			var pos := points[i - 1].lerp(points[i], local / seg if seg > 0.0 else 0.0)
			var normal := _normal(dir)
			var b := minf(blend, seg / 2.0)
			if b > 0.0 and i > 1 and local < b:
				var prev := _normal((points[i - 1] - points[i - 2]).normalized())
				normal = (prev + normal).normalized().lerp(normal, local / b)
			elif b > 0.0 and i < n - 1 and seg - local < b:
				var next := _normal((points[i + 1] - points[i]).normalized())
				normal = (normal + next).normalized().lerp(normal, (seg - local) / b)
			return [pos + normal * lateral, dir, normal]
		s -= seg
	return [points[n - 1], Vector3.BACK, Vector3.RIGHT]


# --- Sayılar ---

func _refresh_counts() -> void:
	if not GameState.is_running() or _roads.is_empty():
		return
	var db := GameState.db
	var s := GameState.data
	var villagers := clampi(int(_p("villagers_base", 2)) + floori(Economy.population(db, s)
			/ float(_p("population_per_villager", 3))), int(_p("villagers_min", 3)), int(_p("villagers_max", 20)))
	while _villagers.size() < villagers:
		_villagers.append(_new_villager())
	while _villagers.size() > villagers:
		var gone: Dictionary = _villagers.pop_back()
		for v in _villagers:
			if v.get("partner") == gone:
				_end_chat(v)
		_release_spot(gone)
		gone["fade"] = maxf(float(gone["alpha"]), 0.0)
		_leaving.append(gone)
	_refresh_market(db, s)
	_refresh_carriers(db, s)

	var wall_level := _wall_level(db, s)
	var guards := 0
	if wall_level > 0:
		guards = mini(Combat.total(s.troops), int(_p("guards_max", 12)))
	var wall_params := db.visuals.params_for(_wall_id(db), wall_level) if wall_level > 0 else {}
	var key := "%d|%s|%s|%s|%s" % [guards, wall_params.get("stage", 0), wall_params.get("radius_x", 0),
			wall_params.get("radius_z", 0), wall_params.get("towers", 0)]
	if key != _wall_key:
		_wall_key = key
		for g in _guards:
			(g["node"] as Node3D).queue_free()
		_guards.clear()
		for arc in _guard_arcs(guards, wall_params):
			_guards.append(_new_guard(arc, _guards.size(), wall_params))


## Sur binası: savunma (defense) etkili bina (kimlik kodda yazılmaz).
static func _wall_id(db: GameDb) -> String:
	var walls := db.buildings_with_effect("defense")
	return walls[0].id if not walls.is_empty() else ""


static func _wall_level(db: GameDb, s: GameStateData) -> int:
	var id := _wall_id(db)
	return s.building_level(id) if not id.is_empty() else 0


# --- Köylüler ---

func _new_villager() -> Dictionary:
	var node := _random_figure()
	var bag := _add_prop(node, "bag", Color.from_string(str(_p("bag_color", "#C79E23")), Color.GOLDENROD))
	var road := _rng.randi() % _roads.size()
	var lateral := _rng.randf_range(-1.0, 1.0) * float(_p("lateral", 0.35))
	var speed := float(_p("walk_speed", 0.55)) * _rng.randf_range(0.8, 1.2)
	return {
		"node": node, "mode": "road", "road": road, "s": _rng.randf() * _length(_roads[road]), "dir": 1.0,
		"lateral": lateral,      # yürüme yönüne göre yandaki yeri (yön dönünce yol üstünde karşıya geçer)
		"lane": lateral,         # yolun normaline göre şu anki yan konum (yumuşak)
		"shift": 0.0,            # başkasının yanından geçmek için ek yan kayma (yumuşak)
		"lat": lateral,          # lane + shift (kaçınma hesabı için)
		"speed": speed, "cur_speed": speed, "phase": _rng.randf() * TAU,
		"wait": 0.0,             # binada / yol sonunda bekleme (görünmez)
		"idle": 0.0,             # yolda tek başına durma
		"chat": 0.0,             # sohbet süresi
		"partner": null,         # sohbet eşi (Dictionary)
		"hold": Vector3.ZERO,    # sohbette durulan yer
		"cooldown": _range("chat_cooldown_min", "chat_cooldown_max", 10.0, 20.0) * _rng.randf(),
		"gesture": _rng.randf() * TAU,
		"angle": 0.0, "angle_to": 0.0, "angle_span": 0.0, "radius_from": 0.0, "radius_to": 0.0,
		"yaw": 0.0, "look": 0.0, "fresh": true,
		"fade": 0.0,             # belirme / kaybolma (0..1)
		"alpha": -1.0,           # uygulanan görünürlük
		"forward": Vector3.FORWARD, "normal": Vector3.RIGHT,
		"bag": false, "bag_node": bag,   # pazardan dönerken elde bohça
		"spot": -1, "path": PackedVector3Array(), "path_s": 0.0, "shop": 0.0, "reach": 0.0,
	}


## Rastgele giysili, başlıklı köylü figürü (sahneye eklenmiş).
func _random_figure() -> Node3D:
	var colors: Array = _p("clothes_colors", ["#1F4E9C", "#B8332E", "#3F7D4E", "#C79E23", "#EFE7D6"])
	var head_colors: Array = _p("headwear_colors", ["#EFE7D6", "#B4543A", "#5A3A24"])
	var node := _figure(Color.from_string(str(colors[_rng.randi() % colors.size()]), Color.WHITE),
			Color.from_string(str(head_colors[_rng.randi() % head_colors.size()]), Color.WHITE), false)
	add_child(node)
	return node


func _update_villager(v: Dictionary, delta: float) -> void:
	var node: Node3D = v["node"]
	(v["bag_node"] as Node3D).visible = v["bag"]
	if v.has("prop"):
		(v["prop"] as Node3D).visible = v["carrying"]
	if v["mode"] in ["shop_in", "shop", "shop_out"]:
		_update_shopper(v, delta)
		return
	v["cooldown"] = maxf(0.0, v["cooldown"] - delta)
	v["fade"] = minf(1.0, v["fade"] + delta / float(_p("fade_time", 0.6)))
	if v["wait"] > 0.0:
		v["wait"] -= delta
		_apply_alpha(v, 0.0)
		return
	if v["chat"] > 0.0:
		v["chat"] -= delta
		var partner: Variant = v["partner"]
		var facing: Vector3 = (partner["node"] as Node3D).position - node.position if partner is Dictionary \
				else v["forward"]
		_steer(v, v["hold"], atan2(facing.x, facing.z), delta)
		_animate(node, v, 0.0, true, delta)
		_apply_alpha(v, v["fade"])
		if v["chat"] <= 0.0:
			_end_chat(v)
		return
	if v["idle"] > 0.0:
		v["idle"] -= delta
		_steer(v, _road_target(v), v["look"], delta)
		_animate(node, v, 0.0, false, delta)
		_apply_alpha(v, v["fade"] * _end_fade(v))
		return
	# Arada bir tek başına dur ve etrafına bak (yalnızca yolda, görünürken).
	if v["mode"] == "road" and not v.has("route") and _end_fade(v) >= 1.0 \
			and _rng.randf() < float(_p("idle_chance", 0.02)) * delta:
		v["idle"] = _range("idle_min", "idle_max", 2.0, 5.0)
		v["look"] = v["yaw"] + _rng.randf_range(-1.4, 1.4)
		return
	match v["mode"]:
		"road":
			var half := float(_p("road_half_width", 0.6))
			_avoid(v, delta, v["forward"] * v["dir"], v["normal"], v["lateral"] * v["dir"], -half, half)
			var total := _length(_roads[v["road"]])
			v["s"] += v["dir"] * v["cur_speed"] * delta
			if v["s"] >= total:
				v["s"] = total
				if not _try_shop(v):
					_pause(v)
				return
			elif v["s"] <= 0.0:
				v["s"] = 0.0
				_start_circle(v)
				return
			var target := _road_target(v)
			var facing: Vector3 = v["forward"] * v["dir"]
			_steer(v, target, atan2(facing.x, facing.z), delta)
			_animate(node, v, delta, false, delta)
			_apply_alpha(v, v["fade"] * _end_fade(v))
		"circle":
			var diff := wrapf(v["angle_to"] - v["angle"], -PI, PI)
			var outward := Vector3(cos(v["angle"]), 0, sin(v["angle"]))
			var tangent := Vector3(-outward.z, 0, outward.x) * signf(diff)
			# Konak çevresinde yan kayma yarıçap yönündedir (içeri az, dışarı daha çok açılabilir).
			v["forward"] = tangent
			_avoid(v, delta, tangent, outward, 0.0, -0.2, float(_p("road_half_width", 0.6)) + 0.2)
			var radius: float = v["radius_from"]
			var step: float = v["cur_speed"] * delta / maxf(radius, 0.5)
			if absf(diff) <= step:
				v["angle"] = v["angle_to"]
				v["mode"] = "road"
			else:
				v["angle"] += signf(diff) * step
			var progress := 1.0 - absf(wrapf(v["angle_to"] - v["angle"], -PI, PI)) / maxf(v["angle_span"], 0.001)
			radius = lerpf(v["radius_from"], v["radius_to"], clampf(progress, 0.0, 1.0))
			var a: float = v["angle"]
			var pos: Vector3 = Vector3(cos(a), 0, sin(a)) * (radius + float(v["lat"]))
			if v["mode"] == "road":
				v["lane"] = v["lateral"]
				v["shift"] = 0.0
				v["lat"] = v["lateral"]
			_steer(v, pos, atan2(tangent.x, tangent.z), delta)
			_animate(node, v, delta, false, delta)
			_apply_alpha(v, v["fade"])


## Yol üzerindeki hedef konum (şerit ve kaçınma kayması dahil); ileri yönü ve normali de saklar.
func _road_target(v: Dictionary) -> Vector3:
	var pose := _pose_on(_roads[v["road"]], v["s"], v["lat"], float(_p("corner_blend", 0.8)))
	v["forward"] = pose[1]
	v["normal"] = pose[2]
	return pose[0]


## Yolun sonuna yaklaşırken (binaya girerken / köyden çıkarken) son fade_distance metrede solar.
func _end_fade(v: Dictionary) -> float:
	if v["mode"] != "road":
		return 1.0
	var left: float = _length(_roads[v["road"]]) - v["s"]
	return clampf(left / float(_p("fade_distance", 0.6)), 0.0, 1.0)


## Önündekilere göre hız ve yan kayma: aynı yöne yürüyen yavaşsa arkasında yavaşlar (çok yavaşsa
## yanından geçer); duran ya da karşıdan gelen biri varsa yanından dolanır. `normal` yan kaymanın yönü,
## `base_lane` şeridin olması gereken yeri; toplam yan konum (lat) [min_lat, max_lat] içinde kalır.
func _avoid(v: Dictionary, delta: float, forward: Vector3, normal: Vector3, base_lane: float,
		min_lat: float, max_lat: float) -> void:
	var look := float(_p("avoid_look", 1.0))
	var clearance := float(_p("avoid_clearance", 0.4))
	var gap := float(_p("follow_gap", 0.6))
	var node: Node3D = v["node"]
	var speed: float = v["speed"]
	var shift_target := 0.0
	var nearest := INF
	for o in _villagers + _carriers:
		if o == v or o["wait"] > 0.0 or not (o["node"] as Node3D).visible:
			continue
		var rel := (o["node"] as Node3D).position - node.position
		rel.y = 0.0
		var ahead := rel.dot(forward)
		if ahead <= 0.0 or ahead > look or ahead > nearest:
			continue
		var side := rel.dot(normal)   # o'nun benim konumuma göre yol normali yönündeki yeri
		if absf(side) >= clearance:
			continue
		var moving: bool = o["chat"] <= 0.0 and o["idle"] <= 0.0
		var o_forward: Vector3 = o["forward"] * (o["dir"] if o["mode"] == "road" else 1.0)
		var same_way := moving and o_forward.dot(forward) > 0.5
		nearest = ahead
		if same_way and o["cur_speed"] > speed * 0.8:
			# Yetişiyor: arkasında kal.
			speed = minf(speed, float(o["cur_speed"]) * clampf((ahead - gap * 0.6) / (gap * 0.4), 0.0, 1.0))
			shift_target = 0.0
		else:
			# Duran, karşıdan gelen ya da çok yavaş: yanından geç (daha geniş taraftan).
			var o_lat: float = v["lat"] + side
			var away := -signf(side) if absf(side) > 0.02 else (1.0 if v["lat"] <= (min_lat + max_lat) / 2.0 else -1.0)
			var goal := o_lat + away * clearance * 1.2
			if goal > max_lat or goal < min_lat:
				goal = o_lat - away * clearance * 1.2
			shift_target = clampf(goal, min_lat, max_lat) - v["lane"]
			speed = v["speed"] * (0.7 if not moving else 1.0)
	v["cur_speed"] = lerpf(v["cur_speed"], speed, _ease(6.0, delta))
	var rate := float(_p("sidestep_rate", 3.0))
	v["lane"] = lerpf(v["lane"], base_lane, _ease(rate * 0.5, delta))
	v["shift"] = lerpf(v["shift"], shift_target, _ease(rate, delta))
	v["lat"] = clampf(v["lane"] + v["shift"], min_lat, max_lat)


## Konak'a döndü: çevresinden başka bir yolun başına dolanır. Yay, bu yolun şu anki şerit noktasından
## yeni yolun şerit noktasına gider (geçişte sıçrama olmasın).
func _start_circle(v: Dictionary) -> void:
	var from := _road_target(v)
	var next := _pick_road()
	if v.has("route"):
		var route: Dictionary = v["route"]
		next = route["dest"] if v["carrying"] else route["source"]
	v["road"] = next
	v["dir"] = 1.0
	v["lane"] = v["lateral"]
	v["shift"] = 0.0
	v["lat"] = v["lateral"]
	var to := _road_target(v)
	v["lane"] = 0.0
	v["shift"] = 0.0
	v["lat"] = 0.0
	v["angle"] = atan2(from.z, from.x)
	v["angle_to"] = atan2(to.z, to.x)
	v["angle_span"] = absf(wrapf(v["angle_to"] - v["angle"], -PI, PI))
	v["radius_from"] = Vector2(from.x, from.z).length()
	v["radius_to"] = Vector2(to.x, to.z).length()
	v["mode"] = "circle"


## Sonraki yol: rastgele; Pazar yolu (müşteri yeri varsa) market_weight kat daha olası.
func _pick_road() -> int:
	var weight := float(_p("market_weight", 4.0)) if _market_road >= 0 and not _market_spots.is_empty() else 1.0
	var total := _roads.size() - 1 + weight
	var roll := _rng.randf() * total
	for i in _roads.size():
		roll -= weight if i == _market_road else 1.0
		if roll <= 0.0:
			return i
	return _roads.size() - 1


## Sohbete uygun mu: tam görünür, yolda yürüyor, beklemiyor, bekleme süresi dolmuş.
func _can_chat(v: Dictionary) -> bool:
	return v["mode"] == "road" and v["wait"] <= 0.0 and v["chat"] <= 0.0 and v["idle"] <= 0.0 \
			and v["cooldown"] <= 0.0 and v["fade"] >= 1.0 and _end_fade(v) >= 1.0


## Yolda yakınlaşan iki köylüyü sohbete başlatır; ikisi aralarında boşlukla karşılıklı yerlerine süzülür.
func _match_chats() -> void:
	var distance := float(_p("chat_distance", 1.3))
	for i in _villagers.size():
		var a := _villagers[i]
		if not _can_chat(a):
			continue
		for j in range(i + 1, _villagers.size()):
			var b := _villagers[j]
			if not _can_chat(b):
				continue
			var node_a: Node3D = a["node"]
			var node_b: Node3D = b["node"]
			if node_a.position.distance_to(node_b.position) < distance:
				var mid := (node_a.position + node_b.position) / 2.0
				var across := node_b.position - node_a.position
				across.y = 0.0
				if across.length() < 0.05:
					across = a["forward"]
				across = across.normalized() * float(_p("chat_spacing", 0.8)) / 2.0
				a["hold"] = mid - across
				b["hold"] = mid + across
				var duration := _range("chat_min", "chat_max", 4.0, 10.0)
				for pair: Array in [[a, b], [b, a]]:
					var v: Dictionary = pair[0]
					v["chat"] = duration + _rng.randf() * 0.5
					v["partner"] = pair[1]
				break


## Sohbet biter: yeni bir hızla ve yarı olasılıkla geri dönerek yoluna devam eder (eşinden ayrılsın).
## Yol üstündeki yerine yumuşakça döner.
func _end_chat(v: Dictionary) -> void:
	v["chat"] = 0.0
	v["partner"] = null
	v["cooldown"] = _range("chat_cooldown_min", "chat_cooldown_max", 10.0, 20.0)
	v["speed"] = float(_p("walk_speed", 0.55)) * _rng.randf_range(0.75, 1.25)
	if v["mode"] == "road" and _rng.randf() < 0.5:
		v["dir"] = -v["dir"]


## Yolun sonunda bekle; binaya "girdi" (görünmez). Köyün dışına çıkan yolda da görünmez (uzaklaştı).
## Dönüşte yolun öbür yanından yürür.
func _pause(v: Dictionary) -> void:
	v["wait"] = _range("pause_min", "pause_max", 2.0, 6.0)
	v["bag"] = false
	if v.has("route"):
		v["carrying"] = v["road"] == v["route"]["source"]
	v["dir"] = -1.0
	v["lane"] = v["lateral"] * v["dir"]
	v["shift"] = 0.0
	v["lat"] = v["lane"]
	v["fresh"] = true
	_apply_alpha(v, 0.0)


# --- Nöbetçiler ---

## Nöbet bölümleri: kapı ve kulelerin çevresi (tower_clearance payıyla) dışarıda kalır; boş yaylar
## nöbetçilere uzunluklarına göre paylaştırılır, her yay kendi nöbetçileri arasında eşit bölünür.
## Dönen: [a0, a1] açı çiftleri (elips açısı; nokta = (rx·cos a, rz·sin a)).
func _guard_arcs(count: int, wall: Dictionary) -> Array:
	if count <= 0:
		return []
	var stage := int(wall.get("stage", 1))
	var rx := float(wall.get("radius_x", 21.0))
	var rz := float(wall.get("radius_z", 14.5))
	var gap := float(_p("gate_gap_radians", 0.25))
	var clearance := WallModel.tower_radius(stage) + float(_p("guard_tower_clearance", 0.45))
	var start := PI / 2.0 + gap
	var finish := PI / 2.0 - gap + TAU
	var blocked: Array = []
	for a in WallModel.tower_angles(rx, rz, int(wall.get("towers", 0))):
		var half := clearance / _ellipse_speed(rx, rz, a)
		var c := wrapf(a, start, start + TAU)
		blocked.append([c - half, c + half])
	blocked.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var free: Array = []
	var cursor := start
	for b: Array in blocked:
		if b[0] > cursor:
			free.append([cursor, minf(b[0], finish)])
		cursor = maxf(cursor, b[1])
	if cursor < finish:
		free.append([cursor, finish])
	var min_length := float(_p("guard_min_arc", 1.2))
	var arcs: Array = []
	for f: Array in free:
		var length := _arc_length(rx, rz, f[0], f[1])
		if length >= min_length:
			arcs.append([f[0], f[1], length, 0])
	if arcs.is_empty():
		return []
	for i in count:
		var best: Array = arcs[0]
		for arc: Array in arcs:
			if arc[2] / (arc[3] + 1) > best[2] / (best[3] + 1):
				best = arc
		best[3] += 1
	var result: Array = []
	for arc: Array in arcs:
		var n: int = arc[3]
		for k in n:
			var a0 := lerpf(arc[0], arc[1], float(k) / n)
			var a1 := lerpf(arc[0], arc[1], float(k + 1) / n)
			var pad := (a1 - a0) * 0.1
			result.append([a0 + pad, a1 - pad])
	return result


## Elips üzerinde açıya göre yol hızı |dp/da| (m/radyan).
static func _ellipse_speed(rx: float, rz: float, a: float) -> float:
	return maxf(Vector2(rx * sin(a), rz * cos(a)).length(), 0.01)


static func _arc_length(rx: float, rz: float, a0: float, a1: float) -> float:
	var steps := 8
	var total := 0.0
	for i in steps:
		total += _ellipse_speed(rx, rz, lerpf(a0, a1, (i + 0.5) / steps)) * (a1 - a0) / steps
	return total


func _new_guard(arc: Array, index: int, wall: Dictionary) -> Dictionary:
	var node := _figure(Color.from_string(str(_p("guard_color", "#B8332E")), Color.RED),
			Color.from_string(str(_p("guard_cap_color", "#F2EEE4")), Color.WHITE), true)
	add_child(node)
	var stage := int(wall.get("stage", 1))
	var shape: Array = WallModel.STAGE_SHAPES.get(stage, [1.5, 0.3])
	var inset := float(_p("guard_inset", 0.25)) + (0.5 if stage == 1 else 0.0)
	var speed := float(_p("guard_speed", 0.3))
	return {
		"node": node, "a0": arc[0], "a1": arc[1], "a": lerpf(arc[0], arc[1], _rng.randf()),
		"dir": 1.0 if index % 2 == 0 else -1.0,
		"rx": float(wall.get("radius_x", 21.0)) - inset, "rz": float(wall.get("radius_z", 14.5)) - inset,
		"y": 0.0 if stage == 1 else float(shape[0]), "speed": speed, "cur_speed": speed, "wait": 0.0,
		"phase": _rng.randf() * TAU, "gesture": 0.0, "yaw": 0.0, "fresh": true,
	}


func _update_guard(g: Dictionary, delta: float) -> void:
	var node: Node3D = g["node"]
	var rx: float = g["rx"]
	var rz: float = g["rz"]
	if g["wait"] > 0.0:
		g["wait"] -= delta
		var out := Vector3(cos(g["a"]) / rx, 0, sin(g["a"]) / rz)
		_steer(g, node.position, atan2(out.x, out.z), delta)
		_animate(node, g, 0.0, false, delta)
		return
	var a: float = g["a"] + g["dir"] * g["speed"] * delta / _ellipse_speed(rx, rz, g["a"])
	if a >= g["a1"] or a <= g["a0"]:
		# Bölümün ucunda dur, surun dışına (ufka) bak.
		a = clampf(a, g["a0"], g["a1"])
		g["dir"] = -g["dir"]
		g["wait"] = _range("guard_pause_min", "guard_pause_max", 3.0, 7.0)
	g["a"] = a
	var pos := Vector3(rx * cos(a), g["y"], rz * sin(a))
	var tangent: Vector3 = Vector3(-rx * sin(a), 0, rz * cos(a)).normalized() * g["dir"]
	_steer(g, pos, atan2(tangent.x, tangent.z), delta)
	_animate(node, g, delta, false, delta)


# --- Banklarda oturup sohbet edenler ---

func _build_benches() -> void:
	var spacing := float(_p("bench_spacing", 1.25))
	var seat := float(_p("seat_height", 0.3))
	var scale := float(_p("figure_height", 0.85)) / 0.85
	var bench_mat := _mat(Color.from_string(str(_p("bench_color", "#7A5236")), Color.SADDLE_BROWN))
	for entry: Variant in _p("bench_groups", []):
		var e: Array = entry
		var center := Vector3(float(e[0]), 0, float(e[1]))
		var axis_yaw := float(e[2])
		var axis := Vector3(sin(axis_yaw), 0, cos(axis_yaw))
		var side := Vector3(axis.z, 0, -axis.x)
		var sitters: Array[Dictionary] = []
		for b in 2:
			var sgn := -1.0 if b == 0 else 1.0
			var bench_pos := center + axis * sgn * spacing / 2.0
			_add_bench(bench_pos, side, seat, bench_mat)
			var facing := -axis * sgn   # iki bank birbirine bakar
			var count := int(e[3 + b])
			for i in count:
				var node := _random_figure()
				var kit := CharacterKit.is_kit(node)
				var pos := bench_pos + side * ((i - (count - 1) / 2.0) * (float(_p("kit_bench_spacing", 0.6)) if kit else 0.42))
				node.position = Vector3(pos.x, seat - (0.36 - 0.04) * scale, pos.z)
				var yaw := atan2(facing.x, facing.z)
				node.rotation.y = yaw
				if kit:
					# Oturma animasyonunda kalça modelin kökünden seat_height kadar yukarıda; kök yerde, bankın önünde.
					node.position = Vector3(pos.x, 0.0, pos.z) + facing * float(_p("kit_seat_forward", 0.1))
					CharacterKit.play(node, "sit")
					CharacterKit.randomize_phase(node)
				var parts: Dictionary = node.get_meta("parts")
				for leg: String in ["leg_l", "leg_r"]:
					(parts[leg] as Node3D).rotation.x = -1.45   # bacaklar öne, oturur
				sitters.append({"node": node, "yaw": yaw, "gesture": _rng.randf() * TAU, "nod": _rng.randf() * TAU})
		_groups.append({"sitters": sitters, "speaker": 0, "talk": _range("talk_min", "talk_max", 3.0, 6.0),
				"laugh": 0.0})


## Bank: oturak ve iki ayak; `side` bankın uzandığı yön.
func _add_bench(pos: Vector3, side: Vector3, seat: float, material: Material) -> void:
	var yaw := atan2(side.x, side.z)
	var seat_mesh := MeshInstance3D.new()
	seat_mesh.mesh = _box(Vector3(0.3, 0.06, 1.0))
	seat_mesh.material_override = material
	seat_mesh.position = pos + Vector3(0, seat - 0.03, 0)
	seat_mesh.rotation.y = yaw
	add_child(seat_mesh)
	for sgn: float in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		leg.mesh = _box(Vector3(0.26, seat - 0.06, 0.06))
		leg.material_override = material
		leg.position = pos + side * sgn * 0.42 + Vector3(0, (seat - 0.06) / 2.0, 0)
		leg.rotation.y = yaw
		add_child(leg)


## Konuşan sıra ile değişir; o el kol hareketi yapar, ötekiler başını ona çevirip arada sallar; arada
## grup güler (gövdeler sarsılır, başlar geriye).
func _update_groups(delta: float) -> void:
	for group in _groups:
		var sitters: Array[Dictionary] = group["sitters"]
		if sitters.is_empty():
			continue
		group["talk"] -= delta
		if group["talk"] <= 0.0:
			group["speaker"] = _rng.randi() % sitters.size()
			group["talk"] = _range("talk_min", "talk_max", 3.0, 6.0)
		if group["laugh"] > 0.0:
			group["laugh"] -= delta
		elif _rng.randf() < float(_p("laugh_chance", 0.08)) * delta:
			group["laugh"] = float(_p("laugh_time", 1.2))
		var laughing: bool = group["laugh"] > 0.0
		var speaker: Dictionary = sitters[group["speaker"]]
		var k := _ease(6.0, delta)
		for st in sitters:
			var node: Node3D = st["node"]
			if CharacterKit.is_kit(node):
				CharacterKit.play(node, "sit_talk" if st == speaker and not laughing else "sit")
				continue
			var parts: Dictionary = node.get_meta("parts")
			st["gesture"] += delta
			var g: float = st["gesture"]
			var upper := parts["upper"] as Node3D
			upper.position.y = 0.36 + (absf(sin(g * 16.0)) * 0.025 if laughing else 0.0)
			var arm_l := parts["arm_l"] as Node3D
			var arm_r := parts["arm_r"] as Node3D
			var head := parts["head"] as Node3D
			var look := 0.0
			if st != speaker:
				var to := (speaker["node"] as Node3D).position - node.position
				look = clampf(wrapf(atan2(to.x, to.z) - float(st["yaw"]), -PI, PI), -1.1, 1.1)
			if st == speaker and not laughing:
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.9 - 0.4 * sin(g * 2.6), 0, -0.3 * absf(sin(g * 1.1))), k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.7 - 0.2 * absf(sin(g * 1.7)), 0, 0.15), k)
				head.rotation = head.rotation.lerp(Vector3(0.1 * sin(g * 3.3), 0.3 * sin(g * 0.8), 0), k)
			else:
				# Eller dizlerde; dinleyen konuşana bakar, arada başını sallar.
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.85, 0, -0.1), k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.85, 0, 0.1), k)
				var nod := 0.15 * maxf(0.0, sin(g * 2.2 + float(st["nod"])))
				head.rotation = head.rotation.lerp(Vector3(-0.35 if laughing else nod, look, 0), k)


# --- Yük taşıyanlar ---

## Rotalar: üretim binası (production_bonus) → o kaynağı saklayan depo (storage), kapı (işlenen arazilerin
## ürünü) → depo. Yalnızca inşa edilmiş binalar ve yük görünümü tanımlı kaynaklar.
func _refresh_carriers(db: GameDb, s: GameStateData) -> void:
	var props: Dictionary = _p("carry_props", {})
	var dest_for := {}
	for b in db.buildings_with_effect("storage"):
		var road := _road_plot.find(b.id)
		if s.building_level(b.id) <= 0 or road < 0:
			continue
		for res_id: Variant in b.effects["storage"]["resources"]:
			if not dest_for.has(str(res_id)):
				dest_for[str(res_id)] = road
	var routes: Array[Dictionary] = []
	for b in db.buildings_with_effect("production_bonus"):
		var res_id := str(b.effects["production_bonus"]["resource"])
		var road := _road_plot.find(b.id)
		if s.building_level(b.id) > 0 and road >= 0 and dest_for.has(res_id) and props.has(res_id):
			routes.append({"source": road, "dest": dest_for[res_id], "resource": res_id})
	var gate := _road_ends_outside.find(true)
	if bool(_p("gate_carries_field_resources", true)) and gate >= 0:
		var worked := {}
		for i in s.field_levels.size():
			if s.field_levels[i] > 0:
				worked[db.fields.types[db.fields.layout[i]].resource] = true
		for res_id in db.resource_ids:
			if worked.has(res_id) and dest_for.has(res_id) and props.has(res_id):
				routes.append({"source": gate, "dest": dest_for[res_id], "resource": res_id})
	var count := 0
	if not routes.is_empty():
		count = clampi(floori(Economy.population(db, s) / float(_p("population_per_carrier", 15))), 1,
				int(_p("carriers_max", 4)))
	var key := "%d|%s" % [count, str(routes)]
	if key == _routes_key:
		return
	_routes_key = key
	_routes = routes
	for c in _carriers:
		(c["node"] as Node3D).queue_free()
	_carriers.clear()
	for i in count:
		_carriers.append(_new_carrier(routes[i % routes.size()]))


func _new_carrier(route: Dictionary) -> Dictionary:
	var c := _new_villager()
	var look: Dictionary = (_p("carry_props", {}) as Dictionary).get(route["resource"], {})
	c["route"] = route
	c["style"] = str(look.get("style", "shoulder"))
	c["prop"] = _add_prop(c["node"], str(look.get("shape", "log")),
			Color.from_string(str(look.get("color", "#8B5A2B")), Color.SADDLE_BROWN))
	c["speed"] = float(_p("carry_speed", 0.45)) * _rng.randf_range(0.9, 1.1)
	c["cur_speed"] = c["speed"]
	# Kaynaktan yüklü çıkmış, Konak'a doğru yürüyor.
	c["road"] = route["source"]
	c["s"] = _rng.randf() * _length(_roads[route["source"]])
	c["dir"] = -1.0
	c["carrying"] = true
	c["lane"] = c["lateral"] * c["dir"]
	c["lat"] = c["lane"]
	return c


## Figüre yük ekler (başta görünmez): log/sack omuzda, crate önde, bag sol elde. Meshler solma listesine girer.
func _add_prop(node: Node3D, shape: String, color: Color) -> Node3D:
	var parts: Dictionary = node.get_meta("parts")
	var meshes: Array[MeshInstance3D] = parts["meshes"]
	var root := Node3D.new()
	var mat := _mat(color)
	match shape:
		"log":
			(parts["upper"] as Node3D).add_child(root)
			var log_mesh := CylinderMesh.new()
			log_mesh.top_radius = 0.055
			log_mesh.bottom_radius = 0.06
			log_mesh.height = 0.7
			log_mesh.radial_segments = 6
			var inst := MeshInstance3D.new()
			inst.mesh = log_mesh
			inst.material_override = mat
			inst.position = Vector3(0.13, 0.38, 0.0)
			inst.rotation.x = PI / 2.0
			root.add_child(inst)
			meshes.append(inst)
		"sack":
			(parts["upper"] as Node3D).add_child(root)
			meshes.append(_add(root, _box(Vector3(0.2, 0.17, 0.3)), Vector3(0.12, 0.4, 0.0), mat))
		"crate":
			(parts["upper"] as Node3D).add_child(root)
			meshes.append(_add(root, _box(Vector3(0.24, 0.14, 0.16)), Vector3(0.0, 0.12, 0.2), mat))
		_:
			(parts["arm_l"] as Node3D).add_child(root)
			meshes.append(_add(root, _box(Vector3(0.1, 0.11, 0.1)), Vector3(0.0, -0.39, 0.0), mat))
	root.visible = false
	return root


# --- Pazar ---

## Pazar (trade_rate etkili bina) inşa edildiyse aşamasına göre tüccarlar ve müşteri yerleri.
func _refresh_market(db: GameDb, s: GameStateData) -> void:
	var markets := db.buildings_with_effect("trade_rate")
	var id := markets[0].id if not markets.is_empty() else ""
	var level := s.building_level(id) if not id.is_empty() else 0
	var stage := int(db.visuals.params_for(id, level).get("stage", 1)) if level > 0 else 0
	var key := "%s|%d" % [id, stage]
	if key == _market_key:
		return
	_market_key = key
	for m in _merchants:
		(m["node"] as Node3D).queue_free()
	_merchants.clear()
	for v in _villagers:
		if v["mode"] in ["shop_in", "shop", "shop_out"]:
			_leave_market(v)
	_market_spots.clear()
	_market_road = -1
	if stage == 0 or not db.village_layout.plots.has(id):
		return
	var plot: Vector2 = db.village_layout.plots[id]
	_market_origin = Vector3(plot.x, 0, plot.y)
	_market_road = _road_plot.find(id)
	for entry: Variant in (_p("market_merchants", {}) as Dictionary).get(str(stage), []):
		var e: Array = entry
		var node := _random_figure()
		node.position = _market_origin + Vector3(float(e[0]), 0, float(e[1]))
		node.rotation.y = float(e[2])
		_merchants.append({"node": node, "yaw": float(e[2]), "beckon": _range("beckon_min", "beckon_max", 4.0, 9.0),
				"wave": 0.0, "gesture": _rng.randf() * TAU})
	for entry: Variant in (_p("market_customers", {}) as Dictionary).get(str(stage), []):
		var e: Array = entry
		_market_spots.append({"pos": _market_origin + Vector3(float(e[0]), 0, float(e[1])), "yaw": float(e[2]),
				"taken": false})


## Pazar yolunun sonuna gelen köylü boş bir müşteri yeri varsa tezgâha yürür (yoksa her zamanki gibi girer).
func _try_shop(v: Dictionary) -> bool:
	if v["road"] != _market_road or _market_road < 0 or v.has("route"):
		return false
	var free: Array[int] = []
	for i in _market_spots.size():
		if not _market_spots[i]["taken"]:
			free.append(i)
	if free.is_empty():
		return false
	var index: int = free[_rng.randi() % free.size()]
	var spot: Dictionary = _market_spots[index]
	spot["taken"] = true
	v["spot"] = index
	v["path"] = _market_path((v["node"] as Node3D).position, spot["pos"])
	v["path_s"] = 0.0
	v["mode"] = "shop_in"
	return true


## Yol sonundan tezgâha: market_path ara noktalarının en kısa yolu veren başlangıç kısmı üzerinden.
func _market_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var waypoints: Array[Vector3] = []
	for w: Variant in _p("market_path", []):
		var p: Array = w
		waypoints.append(_market_origin + Vector3(float(p[0]), 0, float(p[1])))
	var best := PackedVector3Array([from, to])
	var best_length := _length(best)
	for k in range(1, waypoints.size() + 1):
		var path := PackedVector3Array([from])
		for i in k:
			path.append(waypoints[i])
		path.append(to)
		var length := _length(path)
		if length < best_length:
			best = path
			best_length = length
	return best


func _update_shopper(v: Dictionary, delta: float) -> void:
	var node: Node3D = v["node"]
	_apply_alpha(v, v["fade"])
	match v["mode"]:
		"shop_in", "shop_out":
			var path: PackedVector3Array = v["path"]
			v["path_s"] += v["speed"] * delta
			var total := _length(path)
			var pose := _pose_on(path, minf(v["path_s"], total), 0.0, 0.3)
			var facing: Vector3 = pose[1]
			_steer(v, pose[0], atan2(facing.x, facing.z), delta)
			v["cur_speed"] = v["speed"]
			_animate(node, v, delta, false, delta)
			if v["path_s"] >= total:
				if v["mode"] == "shop_in":
					v["mode"] = "shop"
					v["shop"] = _range("shop_min", "shop_max", 5.0, 10.0)
					v["reach"] = _rng.randf_range(1.0, 2.5)
				else:
					_leave_market(v)
		"shop":
			v["shop"] -= delta
			var spot: Dictionary = _market_spots[v["spot"]]
			_steer(v, spot["pos"], spot["yaw"], delta)
			v["cur_speed"] = 0.0
			_animate(node, v, 0.0, false, delta)
			# Bakınır, arada ürüne uzanır.
			v["reach"] -= delta
			var parts: Dictionary = node.get_meta("parts")
			var k := _ease(6.0, delta)
			if v["reach"] < 0.0:
				(parts["arm_r"] as Node3D).rotation = (parts["arm_r"] as Node3D).rotation.lerp(Vector3(-1.3, 0, -0.1), k)
				(parts["head"] as Node3D).rotation = (parts["head"] as Node3D).rotation.lerp(Vector3(0.3, 0, 0), k)
				if v["reach"] < -0.9:
					v["reach"] = _rng.randf_range(1.5, 3.0)
			else:
				var look := 0.35 * sin(float(v["gesture"]) + v["shop"] * 0.9)
				(parts["head"] as Node3D).rotation = (parts["head"] as Node3D).rotation.lerp(Vector3(0.15, look, 0), k)
			if v["shop"] <= 0.0:
				var back := _market_path(spot["pos"], _roads[v["road"]][_roads[v["road"]].size() - 1])
				v["path"] = back
				v["path_s"] = 0.0
				v["mode"] = "shop_out"
				v["bag"] = true


## Pazardan ayrılır: yeri boşalır, yolun sonundan Konak'a doğru yürümeye devam eder.
func _leave_market(v: Dictionary) -> void:
	_release_spot(v)
	v["mode"] = "road"
	v["s"] = _length(_roads[v["road"]])
	v["dir"] = -1.0
	v["lane"] = v["lateral"] * v["dir"]
	v["shift"] = 0.0
	v["lat"] = v["lane"]


func _release_spot(v: Dictionary) -> void:
	var index: int = v.get("spot", -1)
	if index >= 0 and index < _market_spots.size():
		_market_spots[index]["taken"] = false
	v["spot"] = -1


## Tüccarlar: yakındaki müşteriye döner, arada el sallar (müşteri çağırır), gövde hafifçe salınır.
func _update_merchants(delta: float) -> void:
	for m in _merchants:
		var node: Node3D = m["node"]
		var parts: Dictionary = node.get_meta("parts")
		m["gesture"] += delta
		var g: float = m["gesture"]
		var k := _ease(5.0, delta)
		var target_yaw: float = m["yaw"]
		var nearest := 2.6
		for v in _villagers:
			if v["mode"] == "shop":
				var to := (v["node"] as Node3D).position - node.position
				if to.length() < nearest:
					nearest = to.length()
					target_yaw = atan2(to.x, to.z)
		node.rotation.y = lerp_angle(node.rotation.y, target_yaw, k)
		var talking := nearest < 2.6
		m["beckon"] -= delta
		if m["beckon"] <= 0.0 and m["wave"] <= 0.0:
			m["wave"] = 1.6
			m["beckon"] = _range("beckon_min", "beckon_max", 4.0, 9.0)
		var arm_r := parts["arm_r"] as Node3D
		var arm_l := parts["arm_l"] as Node3D
		var head := parts["head"] as Node3D
		(parts["upper"] as Node3D).position.y = 0.36 + 0.008 * sin(g * 1.3)
		if m["wave"] > 0.0:
			m["wave"] -= delta
			arm_r.rotation = arm_r.rotation.lerp(Vector3(0, 0, PI - 0.5 + 0.35 * sin(g * 9.0)), k * 2.0)
		elif talking:
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.9 - 0.35 * sin(g * 2.4), 0, -0.2), k)
		else:
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.25, 0, -0.08), k)
		arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.3 - (0.3 * absf(sin(g * 1.9)) if talking else 0.0), 0, 0.1), k)
		head.rotation = head.rotation.lerp(Vector3(0.08 * sin(g * 2.7) if talking else 0.0, 0.2 * sin(g * 0.6), 0), k)


# --- Figür ---

func _process(delta: float) -> void:
	_match_chats()
	for v in _villagers:
		_update_villager(v, delta)
	for c in _carriers:
		_update_villager(c, delta)
	_update_groups(delta)
	_update_merchants(delta)
	for g in _guards:
		_update_guard(g, delta)
	for i in range(_leaving.size() - 1, -1, -1):
		var v := _leaving[i]
		v["fade"] -= delta / float(_p("fade_time", 0.6))
		_animate(v["node"], v, 0.0, false, delta)
		if v["fade"] <= 0.0:
			(v["node"] as Node3D).queue_free()
			_leaving.remove_at(i)
		else:
			_apply_alpha(v, v["fade"])


## Figür hedef konuma ve yöne yumuşakça yaklaşır (ilk karede ve görünmezken doğrudan yerleşir).
func _steer(state: Dictionary, target: Vector3, yaw: float, delta: float) -> void:
	var node: Node3D = state["node"]
	if state["fresh"]:
		state["fresh"] = false
		node.position = target
		state["yaw"] = yaw
	else:
		node.position = node.position.lerp(target, _ease(float(_p("follow_rate", 10.0)), delta))
		state["yaw"] = lerp_angle(state["yaw"], yaw, _ease(float(_p("turn_rate", 7.0)), delta))
	node.rotation.y = state["yaw"]


## Görünürlük (0 görünmez, 1 tam): figürün tüm parçalarına saydamlık olarak uygulanır.
static func _apply_alpha(state: Dictionary, alpha: float) -> void:
	alpha = clampf(alpha, 0.0, 1.0)
	if is_equal_approx(alpha, state.get("alpha", -1.0)):
		return
	state["alpha"] = alpha
	var node: Node3D = state["node"]
	node.visible = alpha > 0.0
	for mesh: MeshInstance3D in (node.get_meta("parts") as Dictionary)["meshes"]:
		mesh.transparency = 1.0 - alpha


## Yürürken bacaklar ve kollar ters sallanır, gövde seker (`walk_delta` 0 ise ya da figür neredeyse
## duruyorsa adım yarıda kalmadan toparlanır). Sohbette kollar ara ara açılır, baş hafifçe sallanır.
## Nöbetçinin sağ eli mızrağı tutar.
static func _animate(node: Node3D, state: Dictionary, walk_delta: float, chatting: bool, delta: float) -> void:
	var parts: Dictionary = node.get_meta("parts")
	var speed: float = state.get("cur_speed", state["speed"])
	var walking := walk_delta > 0.0 and speed > 0.05
	if CharacterKit.is_kit(node):
		# Hazır model: yürüme / konuşma / bekleme animasyonu (yürüyüş hızı gerçek hıza uyar).
		var first := str(node.get_meta("kit_anim")).is_empty()
		if chatting:
			CharacterKit.play(node, "talk")
		elif walking:
			CharacterKit.play(node, "guard_walk" if parts.get("soldier", false) else "walk", speed)
		else:
			CharacterKit.play(node, "idle")
		if first:
			CharacterKit.randomize_phase(node)
		return
	if walking:
		state["phase"] += walk_delta * speed * 9.0
		state["stride"] = minf(1.0, state.get("stride", 0.0) + delta * 4.0)
	else:
		state["stride"] = maxf(0.0, state.get("stride", 0.0) - delta * 4.0)
	var stride: float = state["stride"]
	var swing := sin(state["phase"]) * 0.5 * stride
	(parts["leg_l"] as Node3D).rotation.x = swing
	(parts["leg_r"] as Node3D).rotation.x = -swing
	(parts["upper"] as Node3D).position.y = 0.36 + absf(cos(state["phase"])) * 0.02 * stride
	var arm_l := parts["arm_l"] as Node3D
	var arm_r := parts["arm_r"] as Node3D
	var head := parts["head"] as Node3D
	if chatting:
		state["gesture"] += delta
		var g: float = state["gesture"]
		# Konuşurken bir kol öne kalkıp iner, öteki yanda; baş hafifçe sallanır.
		var k := _ease(8.0, delta)
		arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.9 - 0.35 * sin(g * 2.3), 0, -0.25 * absf(sin(g * 0.9))), k)
		arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.2 * absf(sin(g * 1.3)), 0, 0.15), k)
		head.rotation = head.rotation.lerp(Vector3(0.12 * sin(g * 3.1), 0.25 * sin(g * 0.7), 0), k)
		return
	var k := _ease(8.0, delta)
	head.rotation = head.rotation.lerp(Vector3.ZERO, k)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-swing * 0.8, 0, 0.08), k)
	if parts.get("soldier", false):
		arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.35, 0, -0.1), k)
	else:
		arm_r.rotation = arm_r.rotation.lerp(Vector3(swing * 0.8, 0, -0.08), k)
	# Yük: omuzda (bir kol yukarıda tutar) veya önde (iki kol öne uzanır).
	if state.get("carrying", false):
		match str(state.get("style", "")):
			"shoulder":
				arm_r.rotation = arm_r.rotation.lerp(Vector3(0, 0, PI - 0.45), k)
			"front":
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.15, 0, 0.12), k)
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.15, 0, -0.12), k)


## Low-poly insan: iki bacak (kalçadan döner), gövde; omuzdan dönen iki kol ve eller; baş ve başlık;
## askerde sağ elde mızrak. Parçalar meta "parts"ta (tüm meshler "meshes"te; solma için).
func _figure(clothes: Color, headwear: Color, soldier: bool) -> Node3D:
	if bool(_p("kit", false)) and CharacterKit.is_available():
		# Hazır CC0 köylüler (Görkem, 2026-12-14): kadın / erkek köylü, nöbetçide korucu kıyafeti.
		var kind := "guard" if soldier else ("peasant_f" if _rng.randf() < float(_p("kit_women", 0.45)) else "peasant_m")
		return CharacterKit.make(kind, float(_p("kit_height", 1.6)), _rng)
	var height := float(_p("figure_height", 0.85))
	var root := Node3D.new()
	root.scale = Vector3.ONE * (height / 0.85)
	var skin := _mat(Color.from_string(str(_p("skin_color", "#D9A87A")), Color.BISQUE))
	var clothes_mat := _mat(clothes)
	var leg_mat := _mat(Color("#4A3A2C") if not soldier else Color.from_string(str(_p("guard_trousers", "#1F4E9C")), Color.BLUE))
	var meshes: Array[MeshInstance3D] = []
	var parts := {"soldier": soldier, "meshes": meshes}
	for side: Array in [["leg_l", -0.06], ["leg_r", 0.06]]:
		var hip := Node3D.new()
		hip.position = Vector3(float(side[1]), 0.36, 0)
		meshes.append(_add(hip, _box(Vector3(0.08, 0.36, 0.09)), Vector3(0, -0.18, 0), leg_mat))
		root.add_child(hip)
		parts[side[0]] = hip
	var upper := Node3D.new()
	upper.position.y = 0.36
	root.add_child(upper)
	parts["upper"] = upper
	meshes.append(_add(upper, _box(Vector3(0.24, 0.32, 0.15)), Vector3(0, 0.16, 0), clothes_mat))
	for side: Array in [["arm_l", -0.155], ["arm_r", 0.155]]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(float(side[1]), 0.29, 0)
		meshes.append(_add(shoulder, _box(Vector3(0.065, 0.26, 0.075)), Vector3(0, -0.13, 0), clothes_mat))
		meshes.append(_add(shoulder, _box(Vector3(0.06, 0.06, 0.065)), Vector3(0, -0.29, 0), skin))
		upper.add_child(shoulder)
		parts[side[0]] = shoulder
	var head := Node3D.new()
	head.position.y = 0.33
	upper.add_child(head)
	parts["head"] = head
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.08
	head_mesh.height = 0.16
	head_mesh.radial_segments = 6
	head_mesh.rings = 3
	meshes.append(_add(head, head_mesh, Vector3(0, 0.08, 0), skin))
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.06 if soldier else 0.085
	cap_mesh.bottom_radius = 0.085
	cap_mesh.height = 0.2 if soldier else 0.06
	cap_mesh.radial_segments = 6
	meshes.append(_add(head, cap_mesh, Vector3(0, 0.14 + cap_mesh.height / 2.0, 0), _mat(headwear)))
	if soldier:
		# Mızrak sağ eldedir (kolla birlikte döner).
		var arm_r: Node3D = parts["arm_r"]
		var spear := _mat(Color.from_string(str(_p("spear_color", "#6B4A32")), Color.BROWN))
		meshes.append(_add(arm_r, _box(Vector3(0.03, 1.0, 0.03)), Vector3(0, -0.05, 0.05), spear))
		meshes.append(_add(arm_r, _box(Vector3(0.05, 0.1, 0.03)), Vector3(0, 0.49, 0.05), _mat(Color("#687690"))))
	root.set_meta("parts", parts)
	return root


static func _add(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	parent.add_child(instance)
	return instance


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _material_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		_material_cache[key] = mat
	return _material_cache[key]
