class_name FieldModel
extends BuildingModel
## Kaynak alanı modellerinin ortak temeli (low-poly, düz renk): altıgen taban ve altıgen tıklama alanı,
## "Ad · seviye" etiketi, seviye 0'da da model (işlenmemiş arazi). Aşama visuals.json › params.stage
## (0 işlenmemiş, 1–3). Yerleşim her alanda farklı ama tohumlu (alan kimliğinden), her açılışta aynı.
## info'da ek olarak `hex_radius` (merkezden köşeye, metre) gelir.

## Modelin yerleşebileceği güvenli yarıçap (altıgenin iç çemberinin bu oranı).
const SAFE_RATIO := 0.85
## Tıklama alanı: tüm tabanı kaplayan alçak levha (zeminden bu kadar yüksek) + ortada modelin tam
## yüksekliğinde çekirdek (yarıçapın bu oranı). Tam yükseklikte tek prizma, öndeki alanın havadaki boş
## kısmıyla arkadaki alana yapılan tıklamayı yutuyordu.
const CLICK_LOW_HEIGHT := 0.35
const CLICK_CORE_RATIO := 0.6

## Kalın, katmanlı blok (Gemini arazi çizimlerindeki gibi; Görkem'in isteği, 2026-12-12): yukarıdan aşağı
## [üst kenarın blok yüksekliğine oranı, yarıçap oranı, renk anahtarı]. En üstte arazinin rengi (_plot, seçimde
## sararır), altında toprak, koyu toprak ve taş bantları; renkler türün paletinden (side_*).
const BLOCK_HEIGHT := 0.85
const BLOCK_TOP := 0.12
const BLOCK_BANDS := [[1.0, 1.0, "side_soil"], [0.55, 0.992, "side_soil_dark"], [0.28, 0.98, "side_rock"]]
## Yanlara gömülü taşlar (blok başına).
const SIDE_STONES := 14

var _radius := 2.0
var _seed := 0
## Parçalar kurulduktan sonra tek meshte birleşsin mi (köşe rengi; çizim çağrısı parça başına değil arazi başına
## bir). Kendi birleştirmesi olan harita kareleri kapatır.
var _bake_parts := true
## Etiket arazinin ortasında, alçakta (modelin tepesinde arkadaki araziye aitmiş gibi duruyordu); harita kareleri
## kapatır.
var _label_low := true
const LABEL_LOW_HEIGHT := 0.45
var _baked_material: StandardMaterial3D = null
var _block: Node3D = null


func _init() -> void:
	ground_height = BLOCK_HEIGHT
	_night_light = false   # arazilerde ve harita karelerinde gece nokta ışığı yok (pencereler yine ışır)


## Paletin yanında blok ve arazi ayrıntılarının renkleri (BLOCK_COLORS; alt sınıf colors'ta geçersiz kılar).
func _color(key: String) -> Color:
	if not colors.has(key) and BLOCK_COLORS.has(key):
		return Color.from_string(str(BLOCK_COLORS[key]), Color.MAGENTA)
	return super._color(key)


const BLOCK_COLORS := {
	"side_soil": "#7A5232",
	"side_soil_dark": "#573A24",
	"side_rock": "#6B6357",
	"side_stone": "#8A8172",
	"side_grass": "#5E8A45",
	"bush": "#4C7A3E",
	"bush_dark": "#3B6232",
	"pine": "#3E6B47",
	"pine_dark": "#2F5539",
	"flower": "#E8D35A",
	"flower_white": "#EDE8DA",
	"dirt": "#B08C5E",
	"dirt_dark": "#8E6E48",
	"log": "#8A5A34",
	"log_end": "#D2A86E",
	"shingle": "#5C4836",
	"thatch": "#C9A55A",
	"ore": "#3D3D45",
	"ore_shine": "#6F7F98",
	"earth_hill": "#8A644A",
	"clay_patch": "#A9653F",
	"rope": "#C9B48A",
	"wheat_dark": "#C2962E",
	"clay_light": "#D08A58",
	"clay_wall": "#9C4F30",
}


func apply_visual(info: Dictionary) -> void:
	var radius := float(info.get("hex_radius", 2.0))
	var seed := int(str(info.get("id", "0")).hash() & 0xFFFF)
	if not is_equal_approx(radius, _radius) or seed != _seed:
		_seed = seed
		_radius = radius
		plot_size = _inner() * 1.6
		_rebuild_plot()
		_built_stage = -1
	var before := _built_stage
	super.apply_visual(info)
	if _bake_parts and _built_stage != before:
		_bake_model()
	if _label_low:
		_label.position.y = ground_height + LABEL_LOW_HEIGHT
	if _baked_material != null:
		var selected := bool(info.get("selected", false))
		_baked_material.emission_enabled = selected
		_baked_material.emission = selected_color
		_baked_material.emission_energy_multiplier = EMISSION_ENERGY


## Altıgenin iç çemberi (kenara uzaklık).
func _inner() -> float:
	return _radius * sqrt(3.0) / 2.0


## Modelin kullanabileceği yarıçap.
func _safe() -> float:
	return _inner() * SAFE_RATIO


func _builds_at_level_zero() -> bool:
	return true


func _plot_color(_level: int) -> Color:
	return _color("plot")


func _label_text(info: Dictionary, level: int, constructing: bool) -> String:
	var status := str(level)
	if constructing:
		status = "%d → %d" % [level, info.get("target_level", level + 1)]
	return "%s · %s" % [info.get("name", ""), status]


func _rebuild_plot() -> void:
	if ground_height < BLOCK_HEIGHT * 0.9:
		# İnce taban (eski görünüm; köy minyatürü değil, yalnızca ground_height'ı küçülten alt sınıflar).
		_plot.mesh = _hex_mesh(_radius, ground_height)
		_plot.position.y = ground_height / 2.0
		_shape.shape = BoxShape3D.new()
		return
	# Üst kapak (arazinin rengi, kenardan hafif taşar) ve altında katmanlı yan bantlar.
	_plot.mesh = _hex_mesh(_radius * 1.012, BLOCK_TOP)
	_plot.position.y = ground_height - BLOCK_TOP / 2.0
	_shape.shape = BoxShape3D.new()
	if _block != null:
		_block.queue_free()
	_block = Node3D.new()
	_block.name = "Block"
	add_child(_block)
	var parts := Node3D.new()
	var top := ground_height - BLOCK_TOP
	for i in BLOCK_BANDS.size():
		var band: Array = BLOCK_BANDS[i]
		var upper := top * float(band[0])
		var lower := top * float(BLOCK_BANDS[i + 1][0]) if i + 1 < BLOCK_BANDS.size() else 0.0
		_mesh(parts, _hex_mesh(_radius * float(band[1]), upper - lower), Vector3(0, (upper + lower) / 2.0, 0),
				_material(str(band[2])))
	# Üst kenarın altında sarkan çimen saçağı ve yanlara gömülü taşlar.
	_mesh(parts, _hex_mesh(_radius * 1.006, 0.08), Vector3(0, top - 0.04, 0), _material("side_grass"))
	var inner := _inner()
	for i in SIDE_STONES:
		var edge := floori(_rand(i, 91) * 6.0)
		var a := deg_to_rad(30.0 + 60.0 * edge)
		var along := (_rand(i, 92) - 0.5) * _radius * 0.85
		var normal := Vector3(sin(a), 0, cos(a))
		var tangent := Vector3(normal.z, 0, -normal.x)
		# Taşlar çoğunlukla alt bantta, birkaçı toprakta; yarısı bloğa gömülü faset kaya.
		var size := lerpf(0.1, 0.19, _rand(i, 93))
		var h := lerpf(0.04, top * (0.35 if i % 3 else 0.8), _rand(i, 94))
		var sphere := SphereMesh.new()
		sphere.radius = size
		sphere.height = size * 2.0
		sphere.radial_segments = 5
		sphere.rings = 2
		var stone := _mesh(parts, sphere, normal * (inner * 1.0 + size * 0.15) + tangent * along + Vector3(0, h, 0),
				_material("side_stone" if i % 3 else "side_rock"))
		stone.rotation = Vector3(_rand(i, 96) * 0.6, a + _rand(i, 95) * 1.2, 0.0)
		stone.scale = Vector3(1.4, 0.75, 1.0)
	var baked := MeshInstance3D.new()
	baked.mesh = _bake_meshes(parts.get_children(), parts)
	baked.material_override = _vertex_color_material()
	_block.add_child(baked)
	parts.free()


func _fit_shape(height: float) -> void:
	var low := minf(height, ground_height + CLICK_LOW_HEIGHT)
	_shape.shape = _hex_mesh(_radius, low).create_convex_shape()
	_shape.position.y = low / 2.0
	var core := _core_shape()
	core.shape = _hex_mesh(_radius * CLICK_CORE_RATIO, height).create_convex_shape()
	core.position.y = height / 2.0


## Tıklama çekirdeği: Body altında ikinci şekil (ilk çağrıda kurulur).
func _core_shape() -> CollisionShape3D:
	var body := _shape.get_parent()
	var core := body.get_node_or_null(^"CoreShape") as CollisionShape3D
	if core == null:
		core = CollisionShape3D.new()
		core.name = "CoreShape"
		body.add_child(core)
	return core


static func _hex_mesh(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	mesh.rings = 1
	return mesh


# --- Tek mesh ---

func _vertex_color_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


## Modelin düz parçalarını (StandardMaterial3D'li, çocuksuz MeshInstance3D'ler) tek meshte birleştirir; hareketli
## parçalar (dalgalanan bez, su, duman, dönen parçalar) olduğu gibi kalır.
func _bake_model() -> void:
	var parts: Array[Node] = []
	for child in _model.get_children():
		var mi := child as MeshInstance3D
		if mi == null or child.is_queued_for_deletion() or child.get_child_count() > 0 or mi.mesh == null \
				or child.has_meta(&"keep") \
				or not (mi.material_override is StandardMaterial3D) or mi.material_override == _materials.get("water"):
			continue
		parts.append(child)
	if parts.size() < 2:
		return
	var mesh := _bake_meshes(parts, _model)
	for part in parts:
		part.queue_free()
	if _baked_material == null:
		_baked_material = _vertex_color_material()
	var baked := MeshInstance3D.new()
	baked.name = "Baked"
	baked.mesh = mesh
	baked.material_override = _baked_material
	_model.add_child(baked)


## Meshleri köşe renkli tek ArrayMesh'te toplar; dönüşümler `root`'a göre, renk her parçanın malzemesinden.
static func _bake_meshes(nodes: Array, root: Node3D) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var cols := PackedColorArray()
	var indices := PackedInt32Array()
	for node: Node in nodes:
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != root:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var normal_xf := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
		var color := (mi.material_override as StandardMaterial3D).albedo_color
		for surface in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(surface)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var nm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null \
					else PackedVector3Array()
			if nm.size() != v.size():
				nm.resize(v.size())
				nm.fill(Vector3.UP)
			var base := verts.size()
			verts.append_array(xf * v)
			var nt := normal_xf * nm
			for i in nt.size():
				nt[i] = nt[i].normalized()
			normals.append_array(nt)
			var c := PackedColorArray()
			c.resize(v.size())
			c.fill(color)
			cols.append_array(c)
			var idx: Variant = arrays[Mesh.ARRAY_INDEX]
			if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
				for i: int in idx:
					indices.append(base + i)
			else:
				for i in v.size():
					indices.append(base + i)
	var mesh := ArrayMesh.new()
	if verts.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Tohumlu yerleşim ---

## 0..1 arası tohumlu sayı (alan + i + tuz).
func _rand(i: int, salt: int) -> float:
	return SeededRandom.hash2(_seed, i, salt)


## Güvenli yarıçap içinde, `min_r`..`max_r` halkasında tohumlu bir nokta (y = `y`).
## `avoid` merkezli `avoid_r` yarıçaplı bölgeden kaçınır (birkaç deneme).
func _spot(i: int, y: float, min_r: float, max_r: float, avoid: Vector3 = Vector3(99, 0, 99),
		avoid_r: float = 0.0) -> Vector3:
	for attempt in 6:
		var a := _rand(i, 11 + attempt * 7) * TAU
		var r := lerpf(min_r, max_r, sqrt(_rand(i, 13 + attempt * 7)))
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		if Vector2(p.x - avoid.x, p.z - avoid.z).length() >= avoid_r:
			return p
	return Vector3(0, y, 0)


# --- Parçalar ---

## Low-poly ağaç: gövde + bir iki kat yaprak konisi. `scale` boyut çarpanı.
func _tree(ground: Vector3, scale: float, dark: bool = false) -> void:
	_cylinder(ground, 0.06 * scale, 0.35 * scale, "timber", 5)
	var leaf := "leaf_dark" if dark else "leaf"
	_cone(ground + Vector3(0, 0.25 * scale, 0), 0.38 * scale, 0.7 * scale, leaf, 6)
	_cone(ground + Vector3(0, 0.6 * scale, 0), 0.28 * scale, 0.55 * scale, leaf, 6)


## Kütük (kesilmiş ağaç).
func _stump(ground: Vector3) -> void:
	_cylinder(ground, 0.1, 0.14, "timber", 6)
	_cylinder(ground + Vector3(0, 0.14, 0), 0.08, 0.01, "hay", 6)


## Kaya (yassı, eğik kutu).
func _rock(ground: Vector3, size: float, i: int) -> void:
	var instance := _part(_model, Vector3(size, size * 0.6, size * 0.8), ground, _material("rock" if i % 2 == 0 else "rock_dark"))
	instance.rotation = Vector3(0.15 * (_rand(i, 51) - 0.5), _rand(i, 52) * TAU, 0.2 * (_rand(i, 53) - 0.5))


## Yassı disk (toprak, çukur, çayır lekesi).
func _disc(center: Vector3, radius: float, height: float, material: String, sides: int = 8) -> void:
	_cylinder(center, radius, height, material, sides)


## Küçük kulübe: badanalı gövde, kırma çatı, kapı.
func _hut(ground: Vector3, w: float, d: float, h: float) -> void:
	_box(Vector3(w, h, d), ground, "plaster")
	_timber_frame(w, d, ground.y, h, Vector3(ground.x, 0, ground.z))
	_door(ground + Vector3(0, 0, d / 2.0), w * 0.3, h * 0.75, Vector3.BACK)
	_roof(w + 0.25, d + 0.25, 0.35, ground.y + h, Vector3(ground.x, 0, ground.z))


# --- Gemini çizimlerindeki ayrıntılar (2026-12-12) ---

## Nokta altıgenin içinde mi (sivri uç ±z'de; kenardan `margin` içeride).
func _in_hex(p: Vector3, margin: float = 0.15) -> bool:
	var lim := _inner() - margin
	return absf(p.x) <= lim and absf(p.x) * 0.5 + absf(p.z) * 0.866 <= lim


## Altıgen içinde tohumlu nokta (dikdörtgen örnekleyip içeride olanı alır); `avoid` kutularından [merkez, yarı x,
## yarı z] kaçınır.
func _hex_spot(i: int, y: float, margin: float = 0.2, avoid: Array = []) -> Vector3:
	var lim := _inner()
	for attempt in 12:
		var p := Vector3((_rand(i, 61 + attempt * 5) * 2.0 - 1.0) * lim, y, (_rand(i, 62 + attempt * 5) * 2.0 - 1.0) * lim * 1.15)
		if not _in_hex(p, margin):
			continue
		var clear := true
		for box: Array in avoid:
			var c: Vector3 = box[0]
			if absf(p.x - c.x) < float(box[1]) and absf(p.z - c.z) < float(box[2]):
				clear = false
				break
		if clear:
			return p
	return Vector3(99, y, 99)


## Az yüzlü küre (çalı, yaprak öbeği, kaya). `squash` dikey ölçek.
func _blob(center: Vector3, radius: float, material: String, squash: float = 1.0, segments: int = 6) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = 3 if segments > 5 else 2
	var instance := _mesh(_model, mesh, center, _material(material))
	instance.scale.y = squash
	return instance


## Sivri çam: gövde + üç kat koni.
func _pine(g: Vector3, scale: float, dark: bool = false) -> void:
	_cylinder(g, 0.05 * scale, 0.3 * scale, "timber", 5)
	var leaf := "pine_dark" if dark else "pine"
	_cone(g + Vector3(0, 0.18 * scale, 0), 0.32 * scale, 0.55 * scale, leaf, 7)
	_cone(g + Vector3(0, 0.45 * scale, 0), 0.25 * scale, 0.5 * scale, leaf, 7)
	_cone(g + Vector3(0, 0.72 * scale, 0), 0.17 * scale, 0.45 * scale, leaf, 7)


## Yaprak döken ağaç: gövde + iki yaprak öbeği.
func _broadleaf(g: Vector3, scale: float, i: int) -> void:
	_cylinder(g, 0.055 * scale, 0.42 * scale, "timber", 5)
	var leaf := "leaf" if i % 2 == 0 else "bush"
	_blob(g + Vector3(0, 0.62 * scale, 0), 0.3 * scale, leaf, 0.9)
	_blob(g + Vector3(0.1 * scale, 0.82 * scale, -0.06 * scale), 0.2 * scale, "leaf_dark" if i % 3 == 0 else leaf, 0.9)


## Çalı öbeği.
func _bush(g: Vector3, scale: float, i: int) -> void:
	_blob(g + Vector3(0, 0.06 * scale, 0), 0.14 * scale, "bush" if i % 2 else "bush_dark", 0.75)
	_blob(g + Vector3(0.1 * scale, 0.05 * scale, 0.05 * scale), 0.1 * scale, "bush_dark" if i % 2 else "bush", 0.75)


## Ot öbeği ve arada çiçek.
func _tuft(g: Vector3, i: int) -> void:
	var s := lerpf(0.9, 1.5, _rand(i, 47))
	_cone(g, 0.06 * s, 0.17 * s, "side_grass", 4)
	_cone(g + Vector3(0.05, 0, 0.03) * s, 0.05 * s, 0.13 * s, "grass", 4)
	_cone(g + Vector3(-0.04, 0, 0.05) * s, 0.04 * s, 0.11 * s, "side_grass", 4)
	if i % 3 == 0:
		_box(Vector3(0.04, 0.04, 0.04), g + Vector3(-0.04, 0.08, 0.02), "flower" if i % 2 else "flower_white")


## Toprak yol: noktalar arasında yassı şeritler (köşelerde disk).
func _path(points: Array, width: float, material: String = "dirt") -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var length := a.distance_to(b)
		var strip := _part(_model, Vector3(length, 0.02, width), (a + b) / 2.0, _material(material))
		strip.rotation.y = atan2(-(b.z - a.z), b.x - a.x)
	for p: Vector3 in points:
		_cylinder(p, width / 2.0, 0.02, material, 8)


## Yatık kütük (x boyunca; `yaw` döndürür), uçları açık renk.
func _log(c: Vector3, length: float, r: float, yaw: float = 0.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = length
	mesh.radial_segments = 6
	mesh.rings = 1
	var instance := _mesh(_model, mesh, c + Vector3(0, r, 0), _material("log"))
	instance.rotation = Vector3(0, yaw, PI / 2.0)
	var dir := Vector3(cos(yaw), 0, -sin(yaw))
	for s: float in [-1.0, 1.0]:
		var cap := CylinderMesh.new()
		cap.top_radius = r * 0.8
		cap.bottom_radius = r * 0.8
		cap.height = 0.012
		cap.radial_segments = 6
		var end := _mesh(_model, cap, c + Vector3(0, r, 0) + dir * s * length / 2.0, _material("log_end"))
		end.rotation = Vector3(0, yaw, PI / 2.0)


## Kütük yığını (üçgen istif).
func _log_stack(g: Vector3, length: float, rows: int, yaw: float = 0.0) -> void:
	var r := 0.07
	var side := Vector3(sin(yaw), 0, cos(yaw))
	for row in rows:
		for k in rows - row:
			_log(g + side * ((k - (rows - row - 1) / 2.0) * r * 2.05) + Vector3(0, row * r * 1.7, 0), length, r, yaw)


## Kütükten ev: kütük renkli duvar, kütük çizgileri, ahşap kiremitli beşik çatı, kapı ve pencere (+z ve +x).
func _cabin(c: Vector3, w: float, d: float, h: float, ridge_along_z: bool = false) -> void:
	_box(Vector3(w, h, d), c, "log")
	for k in 3:
		var y := h * (k + 1) / 4.0
		_box(Vector3(w + 0.02, 0.025, d + 0.02), c + Vector3(0, y, 0), "timber")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.07, h, 0.07), c + Vector3(sx * w / 2.0, 0, sz * d / 2.0), "log_end")
	_box(Vector3(w * 0.22, h * 0.7, 0.03), c + Vector3(w * 0.15, 0, d / 2.0), "door")
	_box(Vector3(0.03, h * 0.25, d * 0.25), c + Vector3(w / 2.0, h * 0.45, 0), "glass")
	_gable(w + 0.18, d + 0.18, h * 0.6, c.y + h, Vector3(c.x, 0, c.z), ridge_along_z, "shingle", "log")


## Testere tezgâhı üstünde kütük.
func _sawhorse(g: Vector3, yaw: float = 0.0) -> void:
	var side := Vector3(sin(yaw), 0, cos(yaw))
	var dir := Vector3(cos(yaw), 0, -sin(yaw))
	for s: float in [-0.25, 0.25]:
		for t: float in [-0.08, 0.08]:
			var leg := _part(_model, Vector3(0.035, 0.24, 0.035), g + dir * s + side * t, _material("timber"))
			leg.rotation = Vector3(t * 3.0, yaw, 0)
	_log(g + Vector3(0, 0.17, 0), 0.75, 0.07, yaw)


## Tahta istifi (x boyunca, `yaw`).
func _plank_stack(g: Vector3, length: float, layers: int, yaw: float = 0.0) -> void:
	for k in layers:
		var plank := _part(_model, Vector3(length, 0.05, 0.36), g + Vector3(0, k * 0.055, 0),
				_material("plank" if k % 2 == 0 else "log"))
		plank.rotation.y = yaw
		if k % 2 == 1:
			var bar := _part(_model, Vector3(0.05, 0.03, 0.4), g + Vector3(0, k * 0.055 + 0.05, 0), _material("timber"))
			bar.rotation.y = yaw


## Ortası delik, kenarları altıgen yükseltilmiş zemin (kil ocağının basamakları): altıgenin içi `y`'den `h` kadar
## yükselir, `hole` merkezli `r` yarıçaplı yuvarlak çukur açık kalır; çukurun duvarı `wall` renginde.
func _raised_ring(y: float, h: float, hole: Vector3, r: float, top: String, wall: String) -> void:
	var n := 18
	var lim := _inner() * 0.995
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outer: Array[Vector3] = []
	var inner: Array[Vector3] = []
	for k in n:
		var a := TAU * k / n
		var d := Vector3(sin(a), 0, cos(a))
		# Altıgen kenarına ışın: sivri uç ±z (kenar normalleri 30° + 60°k).
		var best := INF
		for e in 6:
			var en := Vector3(sin(deg_to_rad(30.0 + 60.0 * e)), 0, cos(deg_to_rad(30.0 + 60.0 * e)))
			var dn := d.dot(en)
			if dn > 0.0001:
				best = minf(best, lim / dn)
		outer.append(d * best)
		inner.append(Vector3(hole.x, 0, hole.z) + d * r)
	var c_top := _color(top)
	var c_wall := _color(wall)
	for k in n:
		var k2 := (k + 1) % n
		var o1 := outer[k] + Vector3(0, y + h, 0)
		var o2 := outer[k2] + Vector3(0, y + h, 0)
		var i1 := inner[k] + Vector3(0, y + h, 0)
		var i2 := inner[k2] + Vector3(0, y + h, 0)
		for v: Vector3 in [o1, i2, o2, o1, i1, i2]:
			st.set_color(c_top)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
		var wn := (Vector3(hole.x, 0, hole.z) - (inner[k] + inner[k2]) / 2.0).normalized()
		var b1 := inner[k] + Vector3(0, y, 0)
		var b2 := inner[k2] + Vector3(0, y, 0)
		for v: Vector3 in [i1, b2, i2, i1, b1, b2]:
			st.set_color(c_wall)
			st.set_normal(wn)
			st.add_vertex(v)
		var on := (outer[k] + outer[k2]).normalized()
		var ob1 := outer[k] + Vector3(0, y, 0)
		var ob2 := outer[k2] + Vector3(0, y, 0)
		for v: Vector3 in [o1, o2, ob2, o1, ob2, ob1]:
			st.set_color(c_top.darkened(0.25))
			st.set_normal(on)
			st.add_vertex(v)
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = _vertex_color_material()
	instance.set_meta(&"keep", true)
	_model.add_child(instance)


## Faset kaya (az yüzlü, eğik, yassı küre).
func _crag(c: Vector3, size: float, i: int, material: String = "") -> void:
	var mat := material if not material.is_empty() else ("rock" if i % 3 else "rock_dark")
	var rock := _blob(c, size, mat, lerpf(0.55, 0.9, _rand(i, 81)), 4)
	rock.rotation = Vector3((_rand(i, 82) - 0.5) * 0.5, _rand(i, 83) * TAU, (_rand(i, 84) - 0.5) * 0.5)
	rock.scale = Vector3(lerpf(0.9, 1.3, _rand(i, 85)), rock.scale.y, lerpf(0.8, 1.15, _rand(i, 86)))

