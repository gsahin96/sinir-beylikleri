extends Node3D
## Köy yaşamı (yalnızca görsel; oyun durumunu değiştirmez): yollarda yürüyen köylüler ve surda nöbet
## tutan askerler. Sayılar durumdan okunur:
##   köylü = sınırla(villagers_base + nüfus / population_per_villager, villagers_min, villagers_max)
##   nöbetçi = min(köydeki toplam birlik, guards_max); Sur inşa edilmemişse 0.
## Köylüler Merkez Konak'tan çıkan yollarda (village_layout.json › roads) ağır ağır yürür, yolun sonunda
## binaya "girer" (kısa süre görünmez), döner; Konak'ın çevresinden dolanarak başka bir yola geçer. Kapıdan
## çıkan yolun sonu köyün dışıdır (gelen giden köylüler). Yolda yakınlaşan iki köylü durup birbirine döner ve
## el kol hareketleriyle sohbet eder; arada biri tek başına durup etrafına bakar.
## Nöbetçiler surun üstünde kendi bölümlerinde ileri geri yürür, dururken surun dışına bakar (ahşap çitte
## çitin iç tarafında, zeminde).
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


func _range(min_key: String, max_key: String, min_default: float, max_default: float) -> float:
	return _rng.randf_range(float(_p(min_key, min_default)), float(_p(max_key, max_default)))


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
		var gone: Dictionary = _villagers.pop_back()
		(gone["node"] as Node3D).queue_free()
		for v in _villagers:
			if v.get("partner") == gone:
				_end_chat(v)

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
	var lateral := float(_p("lateral", 0.35))
	return {
		"node": node, "mode": "road", "road": road, "s": _rng.randf() * _length(_roads[road]), "dir": 1.0,
		"lateral": _rng.randf_range(-lateral, lateral),
		"speed": float(_p("walk_speed", 0.55)) * _rng.randf_range(0.8, 1.2), "phase": _rng.randf() * TAU,
		"wait": 0.0,             # binada / yol sonunda bekleme (görünmez)
		"idle": 0.0,             # yolda tek başına durma
		"chat": 0.0,             # sohbet süresi
		"partner": null,         # sohbet eşi (Dictionary)
		"cooldown": _range("chat_cooldown_min", "chat_cooldown_max", 10.0, 20.0) * _rng.randf(),
		"gesture": _rng.randf() * TAU, "angle": 0.0, "angle_to": 0.0,
	}


func _update_villager(v: Dictionary, delta: float) -> void:
	var node: Node3D = v["node"]
	v["cooldown"] = maxf(0.0, v["cooldown"] - delta)
	if v["wait"] > 0.0:
		v["wait"] -= delta
		if v["wait"] <= 0.0:
			node.visible = true
		return
	if v["chat"] > 0.0:
		v["chat"] -= delta
		var partner: Variant = v["partner"]
		if partner is Dictionary:
			_face(node, (partner["node"] as Node3D).position - node.position)
		_animate(node, v, 0.0, true, delta)
		if v["chat"] <= 0.0:
			_end_chat(v)
		return
	if v["idle"] > 0.0:
		v["idle"] -= delta
		_animate(node, v, 0.0, false, delta)
		return
	# Arada bir tek başına dur ve etrafına bak (yalnızca yolda).
	if v["mode"] == "road" and _rng.randf() < float(_p("idle_chance", 0.02)) * delta:
		v["idle"] = _range("idle_min", "idle_max", 2.0, 5.0)
		node.rotation.y += _rng.randf_range(-1.2, 1.2)
		return
	match v["mode"]:
		"road":
			var points := _roads[v["road"]]
			var total := _length(points)
			v["s"] += v["dir"] * v["speed"] * delta
			if v["s"] >= total:
				v["s"] = total
				v["dir"] = -1.0
				_pause(v)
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
			_animate(node, v, delta, false, delta)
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
			_animate(node, v, delta, false, delta)


## Sohbete uygun mu: görünür, yolda yürüyor, beklemiyor, bekleme süresi dolmuş.
static func _can_chat(v: Dictionary) -> bool:
	return v["mode"] == "road" and v["wait"] <= 0.0 and v["chat"] <= 0.0 and v["idle"] <= 0.0 \
			and v["cooldown"] <= 0.0 and (v["node"] as Node3D).visible


## Yolda yakınlaşan iki köylüyü sohbete başlatır.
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
				# Aralarında boşlukla karşılıklı dursunlar (üst üste kalmasınlar).
				var mid := (node_a.position + node_b.position) / 2.0
				var across := node_b.position - node_a.position
				across.y = 0.0
				if across.length() < 0.05:
					across = Vector3(1, 0, 0).rotated(Vector3.UP, node_a.rotation.y)
				across = across.normalized() * float(_p("chat_spacing", 0.55)) / 2.0
				node_a.position = mid - across
				node_b.position = mid + across
				var duration := _range("chat_min", "chat_max", 4.0, 10.0)
				for pair: Array in [[a, b], [b, a]]:
					var v: Dictionary = pair[0]
					v["chat"] = duration + _rng.randf() * 0.5
					v["partner"] = pair[1]
				break


## Sohbet biter: yeni bir hızla ve yarı olasılıkla geri dönerek yoluna devam eder (eşinden ayrılsın).
func _end_chat(v: Dictionary) -> void:
	v["chat"] = 0.0
	v["partner"] = null
	v["cooldown"] = _range("chat_cooldown_min", "chat_cooldown_max", 10.0, 20.0)
	v["speed"] = float(_p("walk_speed", 0.55)) * _rng.randf_range(0.75, 1.25)
	if v["mode"] == "road" and _rng.randf() < 0.5:
		v["dir"] = -v["dir"]


func _start_angle(road: int) -> float:
	var p := _roads[road][0]
	return atan2(p.z, p.x)


## Yolun sonunda bekle; binaya "girer" (görünmez). Köyün dışına çıkan yolda da görünmez (uzaklaştı).
func _pause(v: Dictionary) -> void:
	v["wait"] = _range("pause_min", "pause_max", 2.0, 6.0)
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
		"node": node, "a0": a0 + span * 0.1, "a1": a0 + span * 0.9, "t": _rng.randf(),
		"dir": 1.0 if index % 2 == 0 else -1.0,
		"rx": float(wall.get("radius_x", 21.0)) - inset, "rz": float(wall.get("radius_z", 14.5)) - inset,
		"y": 0.0 if stage == 1 else float(shape[0]), "speed": float(_p("guard_speed", 0.3)), "wait": 0.0,
		"phase": _rng.randf() * TAU, "gesture": 0.0,
	}


func _update_guard(g: Dictionary, delta: float) -> void:
	var node: Node3D = g["node"]
	if g["wait"] > 0.0:
		g["wait"] -= delta
		_animate(node, g, 0.0, false, delta)
		return
	var a0: float = g["a0"]
	var a1: float = g["a1"]
	var arc := (a1 - a0) * (float(g["rx"]) + float(g["rz"])) / 2.0
	g["t"] += g["dir"] * g["speed"] * delta / maxf(arc, 0.1)
	var a := lerpf(a0, a1, clampf(g["t"], 0.0, 1.0))
	var pos := Vector3(g["rx"] * cos(a), g["y"], g["rz"] * sin(a))
	if g["t"] >= 1.0 or g["t"] <= 0.0:
		# Bölümün ucunda dur, surun dışına (ufka) bak.
		g["t"] = clampf(g["t"], 0.0, 1.0)
		g["dir"] = -g["dir"]
		g["wait"] = _range("guard_pause_min", "guard_pause_max", 3.0, 7.0)
		_place(node, pos, Vector3(cos(a) / float(g["rx"]), 0, sin(a) / float(g["rz"])))
		return
	var tangent: Vector3 = Vector3(-g["rx"] * sin(a), 0, g["rz"] * cos(a)).normalized() * g["dir"]
	_place(node, pos, tangent)
	_animate(node, g, delta, false, delta)


# --- Figür ---

func _process(delta: float) -> void:
	_match_chats()
	for v in _villagers:
		_update_villager(v, delta)
	for g in _guards:
		_update_guard(g, delta)


static func _place(node: Node3D, pos: Vector3, facing: Vector3) -> void:
	node.position = pos
	_face(node, facing)


static func _face(node: Node3D, facing: Vector3) -> void:
	if Vector2(facing.x, facing.z).length_squared() > 0.0001:
		node.rotation.y = atan2(facing.x, facing.z)


## Yürürken bacaklar ve kollar ters sallanır, gövde seker (`walk_delta` 0 ise durur). Sohbette
## kollar ara ara açılır, baş hafifçe sallanır. Nöbetçinin sağ eli mızrağı tutar.
static func _animate(node: Node3D, state: Dictionary, walk_delta: float, chatting: bool, delta: float) -> void:
	var parts: Dictionary = node.get_meta("parts")
	var walking := walk_delta > 0.0
	if walking:
		state["phase"] += walk_delta * float(state["speed"]) * 9.0
	var swing := sin(state["phase"]) * 0.5 if walking else 0.0
	(parts["leg_l"] as Node3D).rotation.x = swing
	(parts["leg_r"] as Node3D).rotation.x = -swing
	(parts["upper"] as Node3D).position.y = 0.36 + (absf(cos(state["phase"])) * 0.02 if walking else 0.0)
	var arm_l := parts["arm_l"] as Node3D
	var arm_r := parts["arm_r"] as Node3D
	var head := parts["head"] as Node3D
	if chatting:
		state["gesture"] += delta
		var g: float = state["gesture"]
		# Konuşurken bir kol öne kalkıp iner, öteki yanda; baş hafifçe sallanır.
		arm_r.rotation = Vector3(-0.9 - 0.35 * sin(g * 2.3), 0, -0.25 * absf(sin(g * 0.9)))
		arm_l.rotation = Vector3(-0.2 * absf(sin(g * 1.3)), 0, 0.15)
		head.rotation = Vector3(0.12 * sin(g * 3.1), 0.25 * sin(g * 0.7), 0)
		return
	head.rotation = Vector3.ZERO
	arm_l.rotation = Vector3(-swing * 0.8, 0, 0.08)
	if parts.get("soldier", false):
		arm_r.rotation = Vector3(-0.35, 0, -0.1)
	else:
		arm_r.rotation = Vector3(swing * 0.8, 0, -0.08)


## Low-poly insan: iki bacak (kalçadan döner), gövde; omuzdan dönen iki kol ve eller; baş ve başlık;
## askerde sağ elde mızrak. Parçalar meta "parts"ta.
func _figure(clothes: Color, headwear: Color, soldier: bool) -> Node3D:
	var height := float(_p("figure_height", 0.85))
	var root := Node3D.new()
	root.scale = Vector3.ONE * (height / 0.85)
	var skin := _mat(Color.from_string(str(_p("skin_color", "#D9A87A")), Color.BISQUE))
	var clothes_mat := _mat(clothes)
	var leg_mat := _mat(Color("#4A3A2C") if not soldier else Color.from_string(str(_p("guard_trousers", "#1F4E9C")), Color.BLUE))
	var parts := {"soldier": soldier}
	for side: Array in [["leg_l", -0.06], ["leg_r", 0.06]]:
		var hip := Node3D.new()
		hip.position = Vector3(float(side[1]), 0.36, 0)
		_add(hip, _box(Vector3(0.08, 0.36, 0.09)), Vector3(0, -0.18, 0), leg_mat)
		root.add_child(hip)
		parts[side[0]] = hip
	var upper := Node3D.new()
	upper.position.y = 0.36
	root.add_child(upper)
	parts["upper"] = upper
	_add(upper, _box(Vector3(0.24, 0.32, 0.15)), Vector3(0, 0.16, 0), clothes_mat)
	for side: Array in [["arm_l", -0.155], ["arm_r", 0.155]]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(float(side[1]), 0.29, 0)
		_add(shoulder, _box(Vector3(0.065, 0.26, 0.075)), Vector3(0, -0.13, 0), clothes_mat)
		_add(shoulder, _box(Vector3(0.06, 0.06, 0.065)), Vector3(0, -0.29, 0), skin)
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
	_add(head, head_mesh, Vector3(0, 0.08, 0), skin)
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.06 if soldier else 0.085
	cap_mesh.bottom_radius = 0.085
	cap_mesh.height = 0.2 if soldier else 0.06
	cap_mesh.radial_segments = 6
	_add(head, cap_mesh, Vector3(0, 0.14 + cap_mesh.height / 2.0, 0), _mat(headwear))
	if soldier:
		# Mızrak sağ eldedir (kolla birlikte döner).
		var arm_r: Node3D = parts["arm_r"]
		var spear := _mat(Color.from_string(str(_p("spear_color", "#6B4A32")), Color.BROWN))
		_add(arm_r, _box(Vector3(0.03, 1.0, 0.03)), Vector3(0, -0.05, 0.05), spear)
		_add(arm_r, _box(Vector3(0.05, 0.1, 0.03)), Vector3(0, 0.49, 0.05), _mat(Color("#687690")))
	root.set_meta("parts", parts)
	return root


static func _add(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	parent.add_child(instance)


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
