class_name TownStreets
extends Node3D
## Köyün şehir görünümü (yalnızca görsel; oyun durumuna bakmaz). Görkem'in isteği (2026-12-11), örnek Gemini'nin şehir
## çizimi (`art/gemini/sehir_osm.jpg`): sur içinde sıkıştırılmış toprak zemin, Arnavut kaldırımı sokaklar (kenar
## taşlı, köşeleri yumuşatılarak kıvrılan; village_layout.json › roads), Konak'ın çevresinde taş döşeli meydan ve sur
## içinde servi ile yuvarlak ağaçlar (`Scenery`). Ayarlar visuals.json › village_town (medeniyete özgü:
## "roma:village_town").

const COBBLE_SHADER := preload("res://assets/shaders/cobble.gdshader")
const EARTH_SHADER := preload("res://assets/shaders/packed_earth.gdshader")
const SCENERY_SCENE := preload("res://scenes/views/scenery.tscn")
## Katmanların üst yüzü (zeminin üstünde): toprak, kenar taşı, kaldırım.
const EARTH_LIFT := 0.06
const CURB_LIFT := 0.17
const COBBLE_LIFT := 0.2
const ELLIPSE_SIDES := 72
const DISC_SIDES := 14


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
	var cobble: Dictionary = params.get("cobble", {})
	var stones: Array = cobble.get("colors", ["#B9AE98", "#A79B84", "#C7BDA6"])
	var cobble_material := ShaderMaterial.new()
	cobble_material.shader = COBBLE_SHADER
	for k in 3:
		cobble_material.set_shader_parameter(["stone_a", "stone_b", "stone_c"][k], _color(stones[min(k, stones.size() - 1)]))
	cobble_material.set_shader_parameter("mortar", _color(cobble.get("mortar", "#7D7262")))
	cobble_material.set_shader_parameter("cell", float(cobble.get("cell", 0.26)))
	_add_mesh("Cobbles", _strip_mesh(streets, half, circles, 0.0, ground_y + COBBLE_LIFT), cobble_material)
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


## Yatay şerit + köşelerde diskler + meydan daireleri (tek mesh, yukarı bakan yüzler).
func _strip_mesh(streets: Array, half: float, circles: Array[Vector3], grow: float, y: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	for points: Array[Vector2] in streets:
		for k in points.size() - 1:
			var a: Vector2 = points[k]
			var b: Vector2 = points[k + 1]
			if a.distance_to(b) < 0.001:
				continue
			var side := (b - a).normalized().orthogonal() * half
			_quad(verts, a - side, b - side, b + side, a + side, y)
		for k in points.size():
			# Uçlarda yuvarlak kapak yok: yol binanın arsasında biter.
			if k == 0 or k == points.size() - 1:
				continue
			_disc(verts, points[k], half, DISC_SIDES, y)
	for circle in circles:
		_disc(verts, Vector2(circle.x, circle.y), circle.z + grow, ELLIPSE_SIDES, y)
	return _mesh(verts)


func _ellipse_mesh(r: Vector2, y: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	for k in ELLIPSE_SIDES:
		var a0 := TAU * k / ELLIPSE_SIDES
		var a1 := TAU * (k + 1) / ELLIPSE_SIDES
		_tri(verts, Vector2.ZERO, Vector2(cos(a0) * r.x, sin(a0) * r.y), Vector2(cos(a1) * r.x, sin(a1) * r.y), y)
	return _mesh(verts)


## Yukarı bakan dörtgen (a, b, c, d sırasıyla; sarım her yönde yukarı bakacak biçimde düzeltilir).
static func _quad(verts: PackedVector3Array, a: Vector2, b: Vector2, c: Vector2, d: Vector2, y: float) -> void:
	_tri(verts, a, b, c, y)
	_tri(verts, a, c, d, y)


static func _disc(verts: PackedVector3Array, center: Vector2, r: float, sides: int, y: float) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		_tri(verts, center, center + Vector2(cos(a0), sin(a0)) * r, center + Vector2(cos(a1), sin(a1)) * r, y)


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


static func _mesh(verts: PackedVector3Array) -> ArrayMesh:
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
