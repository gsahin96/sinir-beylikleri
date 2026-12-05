class_name FieldsScenery
extends Node3D
## Araziler görünümünün çevresi (yalnızca görsel; oyun durumuna bakmaz): alanların dışında kalan zemine tohumlu
## orman — iğne yapraklı ve yaprak döken ağaçlar, çalılar, kayalar. Yoğunluk değer gürültüsüyle kümelenir (koruluklar
## ve açıklıklar), zeminin kenarına doğru artar, alanların yanında boş kalır. Tüm parçalar tek meshte (köşe
## renkleri; tek çizim çağrısı). Ağaç konmayan noktalara (alanların hemen kenarı dahil) ot öbekleri ve çiçekler.
## Ayarlar visuals.json › fields_scenery.params.

var _st := SurfaceTool.new()
var _params: Dictionary = {}
var _colors: Dictionary = {}
var _seed := 0


## `ground_radius`: zemin altıgeninin köşe yarıçapı; `ground_y`: zemin üstü; `fields`: alanların (ve köy
## altıgeninin) merkezleri; `hex_radius`: alan altıgeninin köşe yarıçapı.
func build(params: Dictionary, ground_radius: float, ground_y: float, fields: Array[Vector3], hex_radius: float) -> void:
	for child in get_children():
		child.queue_free()
	_params = params
	if not bool(params.get("enabled", true)):
		return
	_seed = int(params.get("seed", 7))
	var color_src: Dictionary = params.get("colors", {})
	for key: String in color_src:
		_colors[key] = Color.from_string(str(color_src[key]), Color.MAGENTA)
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var spacing := float(params.get("spacing", 1.2))
	var jitter := float(params.get("jitter", 0.45)) * spacing
	var clearance := hex_radius + float(params.get("field_clearance", 0.6))
	var edge_margin := float(params.get("edge_margin", 0.5))
	var edge_band := maxf(0.1, float(params.get("edge_band", 6.0)))
	var noise_scale := maxf(0.1, float(params.get("noise_scale", 6.0)))
	var ground := _hex_polygon(ground_radius - edge_margin)
	var count := ceili(ground_radius / spacing)
	var i := 0
	for gz in range(-count, count + 1):
		for gx in range(-count, count + 1):
			i += 1
			var p := Vector2(gx * spacing + (_rand(i, 1) - 0.5) * 2.0 * jitter,
					gz * spacing + (_rand(i, 2) - 0.5) * 2.0 * jitter)
			if not Geometry2D.is_point_in_polygon(p, ground):
				continue
			var near_field := INF
			for c in fields:
				near_field = minf(near_field, Vector2(c.x, c.z).distance_to(p))
			if near_field < hex_radius + float(params.get("meadow_clearance", 0.2)):
				continue
			if near_field < clearance:
				_meadow(Vector3(p.x, ground_y, p.y), i)
				continue
			# Yoğunluk: taban + gürültü (kümeler) + kenara yakınlık; alan çevresinde inceltilir.
			var to_edge := _distance_to_edge(p, ground_radius)
			var edge_factor := 1.0 - clampf(to_edge / edge_band, 0.0, 1.0)
			var noise := SeededRandom.value_noise(p.x / noise_scale, p.y / noise_scale, _seed) * 2.0 - 1.0
			var field_factor := clampf((near_field - clearance) / maxf(0.1, float(params.get("field_fade", 2.5))), 0.0, 1.0)
			var density := (float(params.get("density_base", 0.3)) + float(params.get("density_noise", 0.6)) * noise
					+ float(params.get("density_edge", 0.6)) * edge_factor) * lerpf(0.35, 1.0, field_factor)
			if _rand(i, 3) > density:
				_meadow(Vector3(p.x, ground_y, p.y), i)
				continue
			_place(Vector3(p.x, ground_y, p.y), i)

	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	_st.set_material(material)
	var instance := MeshInstance3D.new()
	instance.name = "Forest"
	instance.mesh = _st.commit()
	add_child(instance)


## Noktaya bir süs koyar: türü paylara göre (kaya, çalı, iğne yapraklı, yaprak döken).
func _place(at: Vector3, i: int) -> void:
	var roll := _rand(i, 4)
	var rock := float(_params.get("rock_share", 0.05))
	var bush := float(_params.get("bush_share", 0.12))
	var pine := float(_params.get("pine_share", 0.55))
	var scale := lerpf(float(_params.get("tree_scale_min", 0.8)), float(_params.get("tree_scale_max", 1.5)), _rand(i, 5))
	var turn := _rand(i, 6) * TAU
	if roll < rock:
		_rock(at, 0.25 + 0.35 * _rand(i, 7), turn)
	elif roll < rock + bush:
		_bush(at, 0.25 + 0.2 * _rand(i, 7), _shade("bush", "leaf", _rand(i, 8)))
	elif roll < rock + bush + (1.0 - rock - bush) * pine:
		_pine(at, scale, turn, _shade("pine", "pine_dark", _rand(i, 8)))
	else:
		_deciduous(at, scale, turn, _shade("leaf", "leaf_light", _rand(i, 8)))


## Çayır süsü (isteğe bağlı): ot öbeği veya çiçek; ızgara noktasından biraz kaydırılmış.
func _meadow(at: Vector3, i: int) -> void:
	var roll := _rand(i, 20)
	var tuft := float(_params.get("tuft_share", 0.3))
	var flower := float(_params.get("flower_share", 0.1))
	if roll >= tuft + flower:
		return
	var p := at + Vector3((_rand(i, 21) - 0.5) * 0.6, 0, (_rand(i, 22) - 0.5) * 0.6)
	if roll < tuft:
		var grass := _shade("grass", "grass_light", _rand(i, 23))
		for k in 3:
			var a := _rand(i, 24 + k) * TAU
			var blade := p + Vector3(cos(a), 0, sin(a)) * 0.07
			_cone(blade, 0.035, 0.18 + 0.1 * _rand(i, 27 + k), 3, grass, a)
	else:
		var palette: Array = _params.get("flower_colors", ["#E8D25A"])
		var color := Color.from_string(str(palette[floori(_rand(i, 30) * palette.size()) % palette.size()]), Color.YELLOW)
		var stem := _shade("grass", "grass_light", 0.5)
		for k in 2:
			var bloom := p + Vector3((_rand(i, 31 + k) - 0.5) * 0.25, 0, (_rand(i, 33 + k) - 0.5) * 0.25)
			_cylinder(bloom, 0.012, 0.14, 3, stem, 0.0)
			_ball(bloom + Vector3(0, 0.16, 0), Vector3(0.045, 0.035, 0.045), color, 0.0)


func _shade(a: String, b: String, t: float) -> Color:
	return (_colors.get(a, Color.DARK_GREEN) as Color).lerp(_colors.get(b, Color.DARK_GREEN), t)


# --- Parçalar (dizinsiz üçgenler: yüzler düz gölgelenir) ---

## İğne yapraklı: gövde + üç kat koni.
func _pine(at: Vector3, s: float, turn: float, leaf: Color) -> void:
	var trunk: Color = _colors.get("trunk", Color.SADDLE_BROWN)
	_cylinder(at, 0.07 * s, 0.4 * s, 5, trunk, turn)
	_cone(at + Vector3(0, 0.3 * s, 0), 0.5 * s, 0.75 * s, 6, leaf, turn)
	_cone(at + Vector3(0, 0.65 * s, 0), 0.38 * s, 0.6 * s, 6, leaf.lightened(0.05), turn + 0.5)
	_cone(at + Vector3(0, 0.95 * s, 0), 0.25 * s, 0.5 * s, 6, leaf.lightened(0.1), turn)


## Yaprak döken: gövde + yuvarlak taç.
func _deciduous(at: Vector3, s: float, turn: float, leaf: Color) -> void:
	var trunk: Color = _colors.get("trunk", Color.SADDLE_BROWN)
	_cylinder(at, 0.08 * s, 0.55 * s, 5, trunk, turn)
	_ball(at + Vector3(0, 0.85 * s, 0), Vector3(0.48, 0.42, 0.48) * s, leaf, turn)


func _bush(at: Vector3, r: float, leaf: Color) -> void:
	_ball(at + Vector3(0, r * 0.5, 0), Vector3(r, r * 0.7, r), leaf, 0.0)


func _rock(at: Vector3, r: float, turn: float) -> void:
	var color: Color = _colors.get("rock", Color.GRAY)
	_frustum(at, r, r * 0.55, r * 0.45, 5, color, turn)


## Üçgen; `inside` parçanın içinde bir nokta: yüz ondan dışa bakar (Godot'da ön yüz saat yönünde), normal düz.
func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color, inside: Vector3) -> void:
	var cross := (b - a).cross(c - a)
	if cross.dot((a + b + c) / 3.0 - inside) > 0.0:
		var swap := b
		b = c
		c = swap
		cross = -cross
	var normal := -cross.normalized()
	for v: Vector3 in [a, b, c]:
		_st.set_color(color)
		_st.set_normal(normal)
		_st.add_vertex(v)


func _ring(center: Vector3, r: float, sides: int, turn: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for k in sides:
		var a := turn + TAU * k / sides
		points.append(center + Vector3(cos(a) * r, 0, sin(a) * r))
	return points


func _cone(base: Vector3, r: float, h: float, sides: int, color: Color, turn: float) -> void:
	var ring := _ring(base, r, sides, turn)
	var tip := base + Vector3(0, h, 0)
	var inside := base + Vector3(0, h * 0.3, 0)
	for k in sides:
		var a := ring[k]
		var b := ring[(k + 1) % sides]
		_tri(a, tip, b, color, inside)
		_tri(a, b, base, color.darkened(0.25), inside)


func _cylinder(base: Vector3, r: float, h: float, sides: int, color: Color, turn: float) -> void:
	_frustum(base, r, r, h, sides, color, turn)


## Kesik koni: alt yarıçap `r0`, üst `r1`, yükseklik `h` (üst kapak dahil).
func _frustum(base: Vector3, r0: float, r1: float, h: float, sides: int, color: Color, turn: float) -> void:
	var bottom := _ring(base, r0, sides, turn)
	var top_center := base + Vector3(0, h, 0)
	var top := _ring(top_center, r1, sides, turn)
	var inside := base + Vector3(0, h * 0.5, 0)
	for k in sides:
		var n := (k + 1) % sides
		_tri(bottom[k], top[k], bottom[n], color, inside)
		_tri(bottom[n], top[k], top[n], color, inside)
		_tri(top[k], top_center, top[n], color.lightened(0.08), inside)


## Alçak çokgenli küre (6 dilim × 3 kat), `radii` ile basık/uzun.
func _ball(center: Vector3, radii: Vector3, color: Color, turn: float) -> void:
	var rows := 3
	var sides := 6
	var points: Array[PackedVector3Array] = []
	for row in rows + 1:
		var phi := PI * row / rows
		var ring := PackedVector3Array()
		for k in sides:
			var a := turn + TAU * (k + 0.5 * (row % 2)) / sides
			ring.append(center + Vector3(sin(phi) * cos(a) * radii.x, cos(phi) * radii.y, sin(phi) * sin(a) * radii.z))
		points.append(ring)
	for row in rows:
		var shade := color.lightened(0.08) if row == 0 else (color if row == 1 else color.darkened(0.15))
		for k in sides:
			var n := (k + 1) % sides
			var a := points[row][k]
			var b := points[row][n]
			var c := points[row + 1][k]
			var d := points[row + 1][n]
			if row > 0:
				_tri(a, b, c, shade, center)
			if row < rows - 1:
				_tri(b, d, c, shade, center)


# --- Yardımcılar ---

func _rand(i: int, salt: int) -> float:
	return SeededRandom.hash2(i, salt, _seed)


## Zemin altıgeninin köşeleri (CylinderMesh 6 dilim: köşeler +z'den başlar).
static func _hex_polygon(r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 6:
		var a := TAU * k / 6.0
		points.append(Vector2(sin(a) * r, cos(a) * r))
	return points


## Noktanın altıgen zeminin kenarına uzaklığı (iç teğet çember yaklaşımı yerine kenarlara dik uzaklık).
static func _distance_to_edge(p: Vector2, r: float) -> float:
	var apothem := r * sqrt(3.0) / 2.0
	var best := INF
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var normal := Vector2(sin(a), cos(a))
		best = minf(best, apothem - p.dot(normal))
	return best
