class_name TownStreets
extends Node3D
## Köyün şehir görünümü (yalnızca görsel; oyun durumuna bakmaz). Görkem'in isteği (2026-12-11), örnek Gemini'nin şehir
## çizimi (`art/gemini/sehir_osm.jpg`): sur içinde sıkıştırılmış toprak zemin, Arnavut kaldırımı sokaklar (kenar
## taşlı, köşeleri yumuşatılarak kıvrılan; village_layout.json › roads), Konak'ın çevresinde taş döşeli meydan ve sur
## içinde servi ile yuvarlak ağaçlar (`Scenery`). Ayarlar visuals.json › village_town (medeniyete özgü:
## "roma:village_town"; Vikinglerde "viking:village_town": params.planks varsa taş yerine tahta döşeme).

const COBBLE_SHADER := preload("res://assets/shaders/cobble.gdshader")
const EARTH_SHADER := preload("res://assets/shaders/packed_earth.gdshader")
const PLANK_SHADER := preload("res://assets/shaders/planks.gdshader")
const SCENERY_SCENE := preload("res://scenes/views/scenery.tscn")
## Katmanların üst yüzü (zeminin üstünde): toprak, kenar taşı, kaldırım.
const EARTH_LIFT := 0.06
const CURB_LIFT := 0.17
const COBBLE_LIFT := 0.2
const ELLIPSE_SIDES := 72
## Yollar arasındaki yükseklik farkı (kesiştikleri yerde biri üstte kalsın).
const STREET_STEP := 0.002


## `roads`: Array[Array[Vector2]] (köy yolları); `radii`: sur elipsi (0 ise sur içi zemin ve ağaçlar yok);
## `plots`: bina kimliği → arsa merkezi (Vector2); `ground_y`: görünümün zemin üstü.
func build(params: Dictionary, roads: Array, road_width: float, radii: Vector2, plots: Dictionary,
		plot_size: float, ground_y: float) -> void:
	for child in get_children():
		child.queue_free()
	if not bool(params.get("enabled", true)):
		return
	var iterations := int(params.get("smooth_iterations", 2))
	var streets: Array = []
	for road: Variant in roads:
		var points: Array[Vector2] = []
		points.assign(Array(road))
		streets.append(smooth(points, iterations))
	var half := road_width / 2.0
	var plaza: Dictionary = params.get("plaza", {})
	var plaza_center := _vec2(plaza.get("center", [0, 0]))
	var plaza_radius := float(plaza.get("radius", 0.0))
	var circles: Array[Vector3] = []   # x, z, yarıçap
	if plaza_radius > 0.0:
		circles.append(Vector3(plaza_center.x, plaza_center.y, plaza_radius))
	var inset := float(params.get("wall_inset", 0.3))
	if radii.x > inset and radii.y > inset:
		var earth: Dictionary = params.get("earth", {})
		var colors: Array = earth.get("colors", ["#C9B48C", "#B9A27A"])
		var material := ShaderMaterial.new()
		material.shader = EARTH_SHADER
		material.set_shader_parameter("color_a", _color(colors[0]))
		material.set_shader_parameter("color_b", _color(colors[min(1, colors.size() - 1)]))
		material.set_shader_parameter("scale", float(earth.get("scale", 3.0)))
		material.set_shader_parameter("grass", _color(earth.get("grass", "#8FA35A")))
		material.set_shader_parameter("grass_amount", float(earth.get("grass_amount", 0.0)))
		_add_mesh("Earth", _ellipse_mesh(radii - Vector2.ONE * inset, ground_y + EARTH_LIFT), material)
	var curb := float(params.get("curb_width", 0.2))
	if curb > 0.0:
		var curb_material := StandardMaterial3D.new()
		curb_material.albedo_color = _color(params.get("curb_color", "#8C8170"))
		curb_material.roughness = 1.0
		_add_mesh("Curbs", _strip_mesh(streets, half + curb, circles, curb, ground_y + CURB_LIFT), curb_material)
	var paving: ShaderMaterial
	if params.has("planks"):
		paving = _plank_material(params["planks"])
	else:
		var cobble: Dictionary = params.get("cobble", {})
		var stones: Array = cobble.get("colors", ["#B9AE98", "#A79B84", "#C7BDA6"])
		paving = ShaderMaterial.new()
		paving.shader = COBBLE_SHADER
		for k in 3:
			paving.set_shader_parameter(["stone_a", "stone_b", "stone_c"][k], _color(stones[min(k, stones.size() - 1)]))
		paving.set_shader_parameter("mortar", _color(cobble.get("mortar", "#7D7262")))
		paving.set_shader_parameter("cell", float(cobble.get("cell", 0.26)))
	_add_mesh("Cobbles", _strip_mesh(streets, half, circles, 0.0, ground_y + COBBLE_LIFT), paving)
	var trees: Dictionary = params.get("trees", {})
	if radii.x > inset and radii.y > inset and not trees.is_empty():
		_build_trees(trees, streets, half, circles, radii, plots, plot_size, ground_y + EARTH_LIFT)


## Chaikin köşe kesme: uçlar sabit kalır, her turda köşeler yumuşar (iki noktalı yol değişmez).
static func smooth(points: Array[Vector2], iterations: int) -> Array[Vector2]:
	var result := points.duplicate()
	for _i in iterations:
		if result.size() < 3:
			break
		var next: Array[Vector2] = [result[0]]
		for k in result.size() - 1:
			var a: Vector2 = result[k]
			var b: Vector2 = result[k + 1]
			if k > 0:
				next.append(a.lerp(b, 0.25))
			if k < result.size() - 2:
				next.append(a.lerp(b, 0.75))
		next.append(result[result.size() - 1])
		result = next
	return result


## Sur içinde servi ve yuvarlak ağaçlar: arsalardan (öndeki tarafta daha geniş pay: çizimin önünü örtmesin),
## sokaklardan, meydandan ve surdan uzak.
func _build_trees(trees: Dictionary, streets: Array, half: float, circles: Array[Vector3], radii: Vector2,
		plots: Dictionary, plot_size: float, ground_y: float) -> void:
	var margin := float(trees.get("plot_margin", 0.4))
	var front := float(trees.get("plot_front_margin", 1.5))
	var wall_margin := float(trees.get("wall_margin", 1.0))
	var occupied := func(p: Vector2) -> float:
		var best := INF
		for id: String in plots:
			var c: Vector2 = plots[id]
			var lo := c - Vector2.ONE * (plot_size / 2.0 + margin)
			var hi := c + Vector2.ONE * (plot_size / 2.0 + margin + front)
			var q := Vector2(maxf(lo.x - p.x, p.x - hi.x), maxf(lo.y - p.y, p.y - hi.y))
			best = minf(best, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0))
		for points: Array[Vector2] in streets:
			best = minf(best, Scenery.distance_to_polyline(p, points) - half)
		for circle in circles:
			best = minf(best, p.distance_to(Vector2(circle.x, circle.y)) - circle.z)
		return best
	var scenery := SCENERY_SCENE.instantiate() as Scenery
	scenery.name = "Trees"
	add_child(scenery)
	var area := PackedVector2Array()
	var r := radii - Vector2.ONE * wall_margin
	for k in ELLIPSE_SIDES:
		var a := TAU * k / ELLIPSE_SIDES
		area.append(Vector2(cos(a) * r.x, sin(a) * r.y))
	scenery.build(trees, area, ground_y, occupied)


## Tahta döşeme (Viking; visuals.json › planks: colors [3], gap, board, length).
static func _plank_material(planks: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PLANK_SHADER
	var woods: Array = planks.get("colors", ["#8C6B4A", "#785A3D", "#9E7B56"])
	for k in 3:
		material.set_shader_parameter(["wood_a", "wood_b", "wood_c"][k], _color(woods[min(k, woods.size() - 1)]))
	material.set_shader_parameter("gap", _color(planks.get("gap", "#3A2A1C")))
	material.set_shader_parameter("board", float(planks.get("board", 0.24)))
	material.set_shader_parameter("plank_length", float(planks.get("length", 2.4)))
	return material


## Yatay şerit (köşelerde gönyeli, tek parça: tahta dokusu üst üste binmesin) + meydan daireleri (tek mesh, yukarı
## bakan yüzler). UV metre cinsinden: şeritte x yol boyunca, y yola enine (tahtalar yola enine dizilir); meydanda dünya
## x, z. Her yol bir öncekinden biraz yukarıda, meydan hepsinin üstünde (kesiştikleri yerde titreşmesin).
func _strip_mesh(streets: Array, half: float, circles: Array[Vector3], grow: float, y: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	for index in streets.size():
		var points: Array[Vector2] = []
		for p: Vector2 in streets[index]:
			if points.is_empty() or p.distance_to(points[points.size() - 1]) > 0.001:
				points.append(p)
		if points.size() < 2:
			continue
		var level := y + STREET_STEP * index
		var lefts: Array[Vector2] = []
		var rights: Array[Vector2] = []
		var marks: Array[float] = []
		var along := 0.0
		for k in points.size():
			if k > 0:
				along += points[k].distance_to(points[k - 1])
			marks.append(along)
			var before := (points[k] - points[maxi(k - 1, 0)]).normalized() if k > 0 else Vector2.ZERO
			var after := (points[mini(k + 1, points.size() - 1)] - points[k]).normalized() \
					if k < points.size() - 1 else Vector2.ZERO
			var n_before := before.orthogonal()
			var n_after := after.orthogonal()
			var n := (n_before + n_after).normalized()
			if n == Vector2.ZERO:
				n = n_after if k == 0 else n_before
			# Gönye: köşede şerit genişliği korunsun (çok keskin köşede sınırlı).
			var reference := n_after if k == 0 else n_before
			var stretch := 1.0 / maxf(n.dot(reference), 0.35)
			lefts.append(points[k] - n * half * stretch)
			rights.append(points[k] + n * half * stretch)
		for k in points.size() - 1:
			var u0 := marks[k]
			var u1 := marks[k + 1]
			_tri_uv(verts, uvs, [lefts[k], lefts[k + 1], rights[k + 1]],
					[Vector2(u0, -half), Vector2(u1, -half), Vector2(u1, half)], level)
			_tri_uv(verts, uvs, [lefts[k], rights[k + 1], rights[k]],
					[Vector2(u0, -half), Vector2(u1, half), Vector2(u0, half)], level)
	var top := y + STREET_STEP * streets.size()
	for circle in circles:
		var c := Vector2(circle.x, circle.y)
		var r := circle.z + grow
		for s in ELLIPSE_SIDES:
			var p0 := c + Vector2(cos(TAU * s / ELLIPSE_SIDES), sin(TAU * s / ELLIPSE_SIDES)) * r
			var p1 := c + Vector2(cos(TAU * (s + 1) / ELLIPSE_SIDES), sin(TAU * (s + 1) / ELLIPSE_SIDES)) * r
			_tri_uv(verts, uvs, [c, p0, p1], [c, p0, p1], top)
	return _mesh(verts, uvs)


func _ellipse_mesh(r: Vector2, y: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	for k in ELLIPSE_SIDES:
		var a0 := TAU * k / ELLIPSE_SIDES
		var a1 := TAU * (k + 1) / ELLIPSE_SIDES
		_tri(verts, Vector2.ZERO, Vector2(cos(a0) * r.x, sin(a0) * r.y), Vector2(cos(a1) * r.x, sin(a1) * r.y), y)
	return _mesh(verts)


## Godot'da ön yüz saat yönünde dolanır (sağ el kuralının normali arkaya bakar): (x, z) düzleminde çapraz çarpım
## pozitifse ön yüz yukarı bakar.
static func _tri(verts: PackedVector3Array, a: Vector2, b: Vector2, c: Vector2, y: float) -> void:
	var cross := (b - a).cross(c - a)
	if cross < 0.0:
		var t := b
		b = c
		c = t
	verts.append(Vector3(a.x, y, a.y))
	verts.append(Vector3(b.x, y, b.y))
	verts.append(Vector3(c.x, y, c.y))


## `_tri` gibi, köşelerin UV'leriyle (sarım düzeltilirken UV'ler de yer değiştirir).
static func _tri_uv(verts: PackedVector3Array, uvs: PackedVector2Array, p: Array, uv: Array, y: float) -> void:
	var a: Vector2 = p[0]
	var b: Vector2 = p[1]
	var c: Vector2 = p[2]
	var ua: Vector2 = uv[0]
	var ub: Vector2 = uv[1]
	var uc: Vector2 = uv[2]
	if (b - a).cross(c - a) < 0.0:
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
	verts.append_array([Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y)])
	uvs.append_array([ua, ub, uc])


static func _mesh(verts: PackedVector3Array, uvs: PackedVector2Array = PackedVector2Array()) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if verts.is_empty():
		return mesh
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	if uvs.size() == verts.size():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add_mesh(node_name: String, mesh: ArrayMesh, material: Material) -> void:
	if mesh.get_surface_count() == 0:
		return
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


static func _vec2(src: Variant) -> Vector2:
	var a: Array = src if src is Array else [0, 0]
	return Vector2(float(a[0]), float(a[1])) if a.size() >= 2 else Vector2.ZERO


static func _color(src: Variant) -> Color:
	return Color.from_string(str(src), Color.MAGENTA)
