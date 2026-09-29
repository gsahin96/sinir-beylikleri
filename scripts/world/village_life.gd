extends Node3D
## Köy yaşamı (yalnızca görsel; oyun durumunu değiştirmez): yollarda yürüyen köylüler ve surda nöbet
## tutan askerler. Sayılar durumdan okunur:
##   köylü = sınırla(villagers_base + nüfus / population_per_villager, villagers_min, villagers_max)
##   nöbetçi = min(köydeki toplam birlik, guards_max); Sur inşa edilmemişse 0.
## Köylüler Merkez Konak'tan çıkan yollarda (village_layout.json › roads) yürür, yolun sonunda binaya
## "girer" (kısa süre görünmez), döner; Konak'ın çevresinden dolanarak başka bir yola geçer. Kapıdan çıkan
## yolun sonu köyün dışıdır (gelen giden köylüler). Nöbetçiler surun üstünde kendi bölümlerinde ileri geri
## yürür (ahşap çitte çitin iç tarafında, zeminde).
## Ayarlar visuals.json › village_life.params'ta.

var _params: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _roads: Array[PackedVector3Array] = []     # Konak'tan çıkan, kırpılmış yol çizgileri
var _road_ends_outside: Array[bool] = []
var _villagers: Array[Dictionary] = []
var _guards: Array[Dictionary] = []
var _wall_key := ""
var _material_cache: Dictionary[String, StandardMaterial3D] = {}


func _ready() -> void:
	_rng.seed = 20260929
	_params = GameData.db.visuals.params_for("village_life", 0)
	_build_roads()
	EventBus.state_loaded.connect(_refresh_counts)
	EventBus.troops_changed.connect(_refresh_counts)
	EventBus.building_level_changed.connect(func(_id: String, _level: int) -> void: _refresh_counts())
	EventBus.field_level_changed.connect(func(_index: int, _level: int) -> void: _refresh_counts())
	if GameState.is_running():
		_refresh_counts()


func _p(key: String, fallback: Variant) -> Variant:
	return _params.get(key, fallback)


# --- Yollar ---

## Konak'tan (0,0) çıkan yolları alır; baştan road_start_offset (Konak'ın dışı), binaya giden yollarda
## sondan road_end_offset (binanın önü) kırpar.
func _build_roads() -> void:
	var layout := GameData.db.village_layout
	var start_offset := float(_p("road_start_offset", 2.4))
	var end_offset := float(_p("road_end_offset", 2.1))
	var plots: Array = layout.plots.values()
	for road in layout.roads:
		if road.is_empty() or road[0].length() > 0.01:
			continue
		var points := PackedVector3Array()
		for p in road:
			points.append(Vector3(p.x, 0.0, p.y))
		var ends_at_plot := false
		for plot: Vector2 in plots:
			if plot.distance_to(road[road.size() - 1]) < 0.5:
				ends_at_plot = true
		points = _trim(points, start_offset, end_offset if ends_at_plot else 0.0)
		if points.size() >= 2:
			_roads.append(points)
			_road_ends_outside.append(not ends_at_plot)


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


## Yol üzerindeki `s` noktası, yola dik `lateral` kaydırılmış; ve yürüme yönü.
static func _pose_on(points: PackedVector3Array, s: float, lateral: float) -> Array:
	for i in range(1, points.size()):
		var seg := points[i - 1].distance_to(points[i])
		if s <= seg or i == points.size() - 1:
			var dir := (points[i] - points[i - 1]).normalized()
			var pos := points[i - 1].lerp(points[i], clampf(s / seg, 0.0, 1.0) if seg > 0.0 else 0.0)
			return [pos + Vector3(-dir.z, 0, dir.x) * lateral, dir]
		s -= seg
	return [points[points.size() - 1], Vector3.BACK]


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
		(_villagers.pop_back()["node"] as Node3D).queue_free()

	var wall_level := _wall_level(db, s)
	var guards := 0
	if wall_level > 0:
		guards = mini(Combat.total(s.troops), int(_p("guards_max", 12)))
	var wall_params := db.visuals.params_for(_wall_id(db), wall_level) if wall_level > 0 else {}
	var key := "%d|%s|%d" % [guards, wall_params.get("stage", 0), wall_params.get("radius_x", 0)]
	if key != _wall_key:
		_wall_key = key
		for g in _guards:
			(g["node"] as Node3D).queue_free()
		_guards.clear()
		for i in guards:
			_guards.append(_new_guard(i, guards, wall_params))


## Sur binası: savunma (defense) etkili bina (kimlik kodda yazılmaz).
static func _wall_id(db: GameDb) -> String:
	var walls := db.buildings_with_effect("defense")
	return walls[0].id if not walls.is_empty() else ""


static func _wall_level(db: GameDb, s: GameStateData) -> int:
	var id := _wall_id(db)
	return s.building_level(id) if not id.is_empty() else 0


# --- Köylüler ---

func _new_villager() -> Dictionary:
	var colors: Array = _p("clothes_colors", ["#1F4E9C", "#B8332E", "#3F7D4E", "#C79E23", "#EFE7D6"])
	var head_colors: Array = _p("headwear_colors", ["#EFE7D6", "#B4543A", "#5A3A24"])
	var node := _figure(Color.from_string(str(colors[_rng.randi() % colors.size()]), Color.WHITE),
			Color.from_string(str(head_colors[_rng.randi() % head_colors.size()]), Color.WHITE), false)
	add_child(node)
	var road := _rng.randi() % _roads.size()
	var v := {
		"node": node, "mode": "road", "road": road, "s": _rng.randf() * _length(_roads[road]), "dir": 1.0,
		"lateral": _rng.randf_range(-float(_p("lateral", 0.35)), float(_p("lateral", 0.35))),
		"speed": float(_p("walk_speed", 1.1)) * _rng.randf_range(0.8, 1.2), "wait": 0.0, "phase": _rng.randf() * TAU,
		"angle": 0.0, "angle_to": 0.0,
	}
	return v


func _update_villager(v: Dictionary, delta: float) -> void:
	var node: Node3D = v["node"]
	if v["wait"] > 0.0:
		v["wait"] -= delta
		_animate(node, v, 0.0)
		if v["wait"] <= 0.0:
			node.visible = true
		return
	match v["mode"]:
		"road":
			var points := _roads[v["road"]]
			var total := _length(points)
			v["s"] += v["dir"] * v["speed"] * delta
			if v["s"] >= total:
				v["s"] = total
				v["dir"] = -1.0
				_pause(v, true)
			elif v["s"] <= 0.0:
				# Konak'a döndü: çevresinden başka bir yola geç.
				v["s"] = 0.0
				var next := _rng.randi() % _roads.size()
				v["angle"] = _start_angle(v["road"])
				v["angle_to"] = _start_angle(next)
				v["road"] = next
				v["dir"] = 1.0
				v["mode"] = "circle"
				return
			var pose := _pose_on(points, v["s"], v["lateral"] * v["dir"])
			_place(node, pose[0], pose[1] * v["dir"])
			_animate(node, v, delta)
		"circle":
			var radius := float(_p("road_start_offset", 2.4))
			var diff := wrapf(v["angle_to"] - v["angle"], -PI, PI)
			var step: float = v["speed"] * delta / radius
			if absf(diff) <= step:
				v["angle"] = v["angle_to"]
				v["mode"] = "road"
			else:
				v["angle"] += signf(diff) * step
			var pos := Vector3(cos(v["angle"]), 0, sin(v["angle"])) * radius
			var tangent: Vector3 = Vector3(-sin(v["angle"]), 0, cos(v["angle"])) * signf(diff)
			_place(node, pos, tangent)
			_animate(node, v, delta)


func _start_angle(road: int) -> float:
	var p := _roads[road][0]
	return atan2(p.z, p.x)


## Yolun sonunda bekle; binaya "girer" (görünmez). Köyün dışına çıkan yolda da görünmez (uzaklaştı).
func _pause(v: Dictionary, at_end: bool) -> void:
	v["wait"] = _rng.randf_range(float(_p("pause_min", 1.5)), float(_p("pause_max", 5.0)))
	if at_end:
		(v["node"] as Node3D).visible = false


# --- Nöbetçiler ---

func _new_guard(index: int, count: int, wall: Dictionary) -> Dictionary:
	var node := _figure(Color.from_string(str(_p("guard_color", "#B8332E")), Color.RED),
			Color.from_string(str(_p("guard_cap_color", "#F2EEE4")), Color.WHITE), true)
	add_child(node)
	var stage := int(wall.get("stage", 1))
	var shape: Array = WallModel.STAGE_SHAPES.get(stage, [1.5, 0.3])
	# Kapı çevresi (+z, açı π/2) hariç tutulur; kalan çevre eşit bölümlere ayrılır.
	var gap := float(_p("gate_gap_radians", 0.25))
	var span := (TAU - 2.0 * gap) / count
	var a0 := PI / 2.0 + gap + span * index
	var inset := float(_p("guard_inset", 0.25)) + (0.5 if stage == 1 else 0.0)
	return {
		"node": node, "a0": a0 + span * 0.1, "a1": a0 + span * 0.9, "t": _rng.randf(), "dir": 1.0 if index % 2 == 0 else -1.0,
		"rx": float(wall.get("radius_x", 21.0)) - inset, "rz": float(wall.get("radius_z", 14.5)) - inset,
		"y": 0.0 if stage == 1 else float(shape[0]), "speed": float(_p("guard_speed", 0.55)), "wait": 0.0,
		"phase": _rng.randf() * TAU,
	}


func _update_guard(g: Dictionary, delta: float) -> void:
	var node: Node3D = g["node"]
	if g["wait"] > 0.0:
		g["wait"] -= delta
		_animate(node, g, 0.0)
		return
	var a0: float = g["a0"]
	var a1: float = g["a1"]
	var arc := (a1 - a0) * (float(g["rx"]) + float(g["rz"])) / 2.0
	g["t"] += g["dir"] * g["speed"] * delta / maxf(arc, 0.1)
	if g["t"] >= 1.0 or g["t"] <= 0.0:
		g["t"] = clampf(g["t"], 0.0, 1.0)
		g["dir"] = -g["dir"]
		g["wait"] = _rng.randf_range(1.0, 3.0)
	var a := lerpf(a0, a1, g["t"])
	var pos := Vector3(g["rx"] * cos(a), g["y"], g["rz"] * sin(a))
	var tangent: Vector3 = Vector3(-g["rx"] * sin(a), 0, g["rz"] * cos(a)).normalized() * g["dir"]
	_place(node, pos, tangent)
	_animate(node, g, delta)


# --- Figür ---

func _process(delta: float) -> void:
	for v in _villagers:
		_update_villager(v, delta)
	for g in _guards:
		_update_guard(g, delta)


static func _place(node: Node3D, pos: Vector3, facing: Vector3) -> void:
	node.position = pos
	if facing.length_squared() > 0.0001:
		node.rotation.y = atan2(facing.x, facing.z)


## Yürüme: bacaklar sallanır, gövde hafifçe seker. `delta` 0 ise durur.
static func _animate(node: Node3D, state: Dictionary, delta: float) -> void:
	var walking := delta > 0.0
	if walking:
		state["phase"] += delta * float(state["speed"]) * 7.0
	var swing := sin(state["phase"]) * 0.55 if walking else 0.0
	(node.get_child(0) as Node3D).rotation.x = swing
	(node.get_child(1) as Node3D).rotation.x = -swing
	(node.get_child(2) as Node3D).position.y = 0.36 + (absf(cos(state["phase"])) * 0.03 if walking else 0.0)


## Low-poly insan: iki bacak (kalçadan döner), gövde+baş düğümü (baş, başlık; askerde mızrak).
func _figure(clothes: Color, headwear: Color, soldier: bool) -> Node3D:
	var height := float(_p("figure_height", 0.85))
	var k := height / 0.85
	var root := Node3D.new()
	root.scale = Vector3.ONE * k
	var leg_mat := _mat(Color("#4A3A2C") if not soldier else Color.from_string(str(_p("guard_trousers", "#1F4E9C")), Color.BLUE))
	for sx: float in [-0.06, 0.06]:
		var hip := Node3D.new()
		hip.position = Vector3(sx, 0.36, 0)
		var leg := MeshInstance3D.new()
		leg.mesh = _box(Vector3(0.08, 0.36, 0.09))
		leg.position = Vector3(0, -0.18, 0)
		leg.material_override = leg_mat
		hip.add_child(leg)
		root.add_child(hip)
	var upper := Node3D.new()
	upper.position.y = 0.36
	root.add_child(upper)
	var body := MeshInstance3D.new()
	body.mesh = _box(Vector3(0.24, 0.32, 0.15))
	body.position.y = 0.16
	body.material_override = _mat(clothes)
	upper.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.08
	head_mesh.height = 0.16
	head_mesh.radial_segments = 6
	head_mesh.rings = 3
	head.mesh = head_mesh
	head.position.y = 0.41
	head.material_override = _mat(Color("#D9A87A"))
	upper.add_child(head)
	var cap := MeshInstance3D.new()
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.06 if soldier else 0.085
	cap_mesh.bottom_radius = 0.085
	cap_mesh.height = 0.2 if soldier else 0.06
	cap_mesh.radial_segments = 6
	cap.mesh = cap_mesh
	cap.position.y = 0.47 + cap_mesh.height / 2.0
	cap.material_override = _mat(headwear)
	upper.add_child(cap)
	if soldier:
		var spear := MeshInstance3D.new()
		spear.mesh = _box(Vector3(0.03, 0.95, 0.03))
		spear.position = Vector3(0.17, 0.2, 0.02)
		spear.material_override = _mat(Color.from_string(str(_p("spear_color", "#6B4A32")), Color.BROWN))
		upper.add_child(spear)
		var tip := MeshInstance3D.new()
		tip.mesh = _box(Vector3(0.05, 0.1, 0.03))
		tip.position = Vector3(0.17, 0.72, 0.02)
		tip.material_override = _mat(Color("#687690"))
		upper.add_child(tip)
	return root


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
