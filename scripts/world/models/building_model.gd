class_name BuildingModel
extends Node3D
## Low-poly, düz renkli bina modellerinin ortak temeli (stil denemesi). Geometri kodla, basit
## parçalardan kurulur; alt sınıf _build_stage(stage, y) içinde modeli kurar ve _top'u ayarlar.
## Aşama visuals.json'dan gelir (params.stage; seviye 0'da 0 = boş arsa). Renkler `colors`'ta;
## params.colors ile (anahtar → "#rrggbb") değiştirilebilir.
##
## Görsel sözleşme (building_block.gd ile aynı): apply_visual(info) · info: {id, name, level, max_level,
## params, selected, under_construction, target_level}. Sahnede Plot, Model, Scaffold, Label ve
## Body/Shape (StaticBody3D) düğümleri bulunur (bkz. scenes/models/*.tscn).
## Ölçek: 1 birim = 1 m, arsa 4 × 4 m; kamera +x ve +z yüzlerini gördüğü için kapı ve pencereler oradadır.

@export var plot_size: float = 4.0
## Taban (arsa) kalınlığı; model bunun üstünden kurulur.
@export var ground_height: float = 0.12
@export var selected_color: Color = Color("#F2C94C")
@export var colors: Dictionary = {
	"plot": "#8A7F66",
	"stone": "#A39A88",
	"stone_dark": "#857C6B",
	"plaster": "#EFE7D6",
	"timber": "#6B4A32",
	"roof": "#B4543A",
	"roof_dark": "#8F3F2C",
	"trim": "#1F4E9C",
	"glass": "#2B3A4A",
	"door": "#5A3A24",
	"lead": "#8C959E",
	"flag": "#B8332E",
	"awning": "#C79E23",
	"goods": "#3F7D4E",
	"earth": "#8F7A55",
	"grass": "#7FA673",
	"hay": "#D9B95B",
	"brick": "#B4643C",
	"iron": "#687690",
	"water": "#5E8FB0",
	"horse": "#7A4E2D",
	"ember": "#E07A2C",
	"leaf": "#4F8A55",
	"leaf_dark": "#3F6B45",
	"soil": "#8A6A45",
	"soil_dark": "#6E5236",
	"wheat": "#D9B95B",
	"sprout": "#7FB069",
	"fruit": "#C8452E",
	"rock": "#8F8E88",
	"rock_dark": "#6F6E69",
	"clay_dark": "#7A3F24",
	"marble": "#E8DFC8",
	"paving": "#D8CBA8",
	"canvas": "#D9A85A",
	"amphora": "#B0603A",
	"sack": "#D6C7A1",
	"plank": "#B98A55",
	"clay": "#9C5A3C",
	"coal": "#2E2B2A",
	"cypress": "#3E5B3A",
	"bronze": "#8C6A3A",
	"gold": "#C9A227",
	"lamp": "#E8C27A",
	"wool": "#ECE5D3",
	"wool_dark": "#3F3A36",
	"hide": "#9C6B43",
}

const LABEL_GAP := 0.9
const EMISSION_ENERGY := 0.22
## İnşaat iskelesinin en az yüksekliği (boş arsada da görünsün).
const MIN_SCAFFOLD_HEIGHT := 1.6

var _materials: Dictionary[String, StandardMaterial3D] = {}
## Dalgalanan bayrak bezlerinin malzemeleri (renk anahtarı → gölgelendirici; Ambience.flag_material).
var _wave_materials: Dictionary[String, ShaderMaterial] = {}
## Bayraklar rüzgârda dalgalansın mı (harita kareleri parçaları tek meshte birleştirdiği için false yapar).
var _waving_flags := true
## Bacalardan duman tütsün mü (Ambience.smoke; harita kareleri false).
var _smoking := true
## "water" parçaları hareketli su gölgelendiricisiyle mi çizilsin (Ambience.water_material; harita kareleri parçaları
## birleştirip suyu köşe renginden tanıdığı için false yapar).
var _animated_water := true
var _water_material: ShaderMaterial = null
## Arsanın malzemesi: yüzey dokusu (_plot_layer katmanı; renk _plot_color, base_color'a yazılır).
var _plot_material := SurfaceTextures.material()
## Arsa / arazi üstünün doku katmanı (SurfaceTextures.LAYERS); alt sınıflar değiştirir.
var _plot_layer := "sand"
var _built_stage := -1
## Modelin en yüksek noktası (etiket ve çarpışma kutusu için); _build_stage ayarlar.
var _top := 0.0
var _pulse_time := 0.0
## Dönen parçalar (değirmen kanadı, su çarkı): [Node3D, eksen, rad/sn].
var _spinners: Array[Array] = []
## Gece ışığı (NightLights yakar): binanın görünen önünde sıcak nokta ışığı. Araziler ve harita kareleri kapatır.
var _night_light := true
## Işığın arsadaki yeri (m; y zeminden) ve erimi; alt sınıf büyük binada değiştirebilir.
var _night_light_at := Vector3(1.25, 1.0, 1.25)
var _night_light_range := 3.2
## Durağan parçalar kurulumdan sonra tek meshte birleşsin mi (köşe rengi; çizim çağrısı bina başına yüzlerce → birkaç).
## Işıyan cam ve fener, su, dalgalanan bez, duman ve dönen parçalar ayrı kalır. Araziler kendi birleştirmesini yapar.
var _bake_static := true
## Kiremit damlarda sıralar (`_roof` / `_gable`, malzemesi "roof" ile başlayan çatılar); araziler ve harita kareleri kapatır.
var _roof_detail := true
## Birleşik meshin malzemesi: yüzey dokuları (SurfaceTextures; köşe rengi palet, UV.x doku katmanı).
var _baked_static_material: ShaderMaterial = null
## Köyde binanın döndüğü yön (derece; info.facing). 0 değilse kameranın göreceği arka ve sol yüzler de süslenir.
var _facing := 0
## Ön (+z) ve sağ (+x) yüzdeki ince parçalar (pencere, kapı, kepenk, dikme) karşı yüzlere aynalansın mı (araziler kapatır).
var _mirror_facades := true

## Tıklama şeklinin kurulduğu model (aşama ve dönüşüm): değişmedikçe yeniden kurulmaz (apply_visual sık çağrılır).
var _model_shape_key: Array = []

@onready var _plot: MeshInstance3D = $Plot
@onready var _model: Node3D = $Model
@onready var _scaffold: Node3D = $Scaffold
@onready var _label: Label3D = $Label
@onready var _shape: CollisionShape3D = $Body/Shape


func _ready() -> void:
	_attach_plot()
	_rebuild_plot()
	set_process(false)


## Taban ve çarpışma kutusu için biçim (alt sınıf değiştirebilir: ör. altıgen arazi).
func _rebuild_plot() -> void:
	var plot_mesh := BoxMesh.new()
	plot_mesh.size = Vector3(plot_size, ground_height, plot_size)
	_plot.mesh = plot_mesh
	_plot.position.y = ground_height / 2.0
	_shape.shape = BoxShape3D.new()


## Tıklama şekli (alt sınıf değiştirebilir): alçak arsa levhası + modelin kendi yüzeyleri (`ModelShape`). Önceden
## arsa × tepe yüksekliğinde tek kutuydu; yüksek binanın görünmez kutusu arkadakilerin tıklamasını kapıyordu (Görkem,
## 2026-12-21, Japon köyü: Medrese'ye tıklamaların yarısı Konak'ı seçiyordu). İnşaatta kutu iskeleyi kaplar.
func _fit_shape(height: float) -> void:
	var low := height if _scaffold.visible else ground_height
	(_shape.shape as BoxShape3D).size = Vector3(plot_size, low, plot_size)
	_shape.position.y = low / 2.0
	var key := [_built_stage, _model.transform]
	if key == _model_shape_key:
		return
	_model_shape_key = key
	var body := _shape.get_parent()
	var model_shape := body.get_node_or_null(^"ModelShape") as CollisionShape3D
	if model_shape == null:
		model_shape = CollisionShape3D.new()
		model_shape.name = "ModelShape"
		body.add_child(model_shape)
	var faces := _model_faces()
	if faces.is_empty():
		model_shape.shape = null
		return
	var concave := ConcavePolygonShape3D.new()
	concave.backface_collision = true   # aynalanmış parçaların yüzleri ters dönük olabilir
	concave.set_faces(faces)
	model_shape.shape = concave


## Modelin görünen meshlerinin üçgenleri bu düğümün uzayında (tıklama şekli için).
func _model_faces() -> PackedVector3Array:
	var faces := PackedVector3Array()
	for child in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null or not mi.visible or mi.is_queued_for_deletion():
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != self:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for p in mi.mesh.get_faces():
			faces.append(xf * p)
	return faces


## Seviye 0'da da model kurulsun mu (ör. işlenmemiş arazi); true ise seviye 0'da params.stage kullanılır.
func _builds_at_level_zero() -> bool:
	return false


## Tabanın rengi (alt sınıf değiştirebilir).
func _plot_color(level: int) -> Color:
	var plot_color := _color("plot")
	return plot_color if level > 0 else plot_color.lightened(0.25)


## Etiket metni (alt sınıf değiştirebilir).
func _label_text(info: Dictionary, level: int, constructing: bool) -> String:
	var status := "Boş arsa" if level == 0 else "Seviye %d" % level
	if constructing:
		status = "Seviye %d → %d" % [level, info.get("target_level", level + 1)]
	return "%s\n%s" % [info.get("name", ""), status]


func apply_visual(info: Dictionary) -> void:
	var level: int = info.get("level", 0)
	var params: Dictionary = info.get("params", {})
	var selected: bool = info.get("selected", false)
	var constructing := bool(info.get("under_construction", false))
	_apply_palette(params.get("colors", {}))
	# Arsa binaya göre (köy görünümü; village_layout.json › plot_sizes): taban ve tıklama kutusu arsayla.
	var plot_param := float(info.get("plot_size", plot_size))
	if not is_equal_approx(plot_param, plot_size):
		plot_size = plot_param
		_rebuild_plot()
	_facing = int(info.get("facing", 0))

	var stage := int(params.get("stage", 1)) if level > 0 or _builds_at_level_zero() else 0
	if stage != _built_stage:
		_built_stage = stage
		_model_shape_key = []   # model yeniden kuruluyor: tıklama şekli de
		for child in _model.get_children():
			child.queue_free()
		_top = 0.0
		_spinners.clear()
		if stage > 0 or _builds_at_level_zero():
			_build_stage(stage, ground_height)
			if _animated_water:
				_swap_water()
			if _night_light and stage > 0:
				_add_night_light()
			if _mirror_facades and posmod(_facing, 360) != 0:
				_mirror_facade_parts()
			if _bake_static:
				_bake_static_parts()

	for key: String in _materials:
		if key in NightLights.GLOW_KEYS:
			continue   # gece ışığı NightLights'ta
		var mat := _materials[key]
		mat.emission_enabled = selected
		mat.emission = selected_color
		mat.emission_energy_multiplier = EMISSION_ENERGY
	if _baked_static_material != null:
		SurfaceTextures.set_emission(_baked_static_material, selected, selected_color, EMISSION_ENERGY)
	for wave: ShaderMaterial in _wave_materials.values():
		wave.set_shader_parameter("highlight", selected_color)
		wave.set_shader_parameter("highlight_energy", EMISSION_ENERGY if selected else 0.0)
	if _water_material != null:
		_water_material.set_shader_parameter("highlight", selected_color)
		_water_material.set_shader_parameter("highlight_energy", EMISSION_ENERGY if selected else 0.0)
	_plot_material.set_shader_parameter("base_color", selected_color if selected else _plot_color(level))

	# Ölçek (visuals.json › params.scale: sayı ya da [genel, dikey çarpan]): medeniyetler arası boy dengesi; köyde
	# ayrıca arsaya uyma (info.plot_fit [taban, yükseklik]: modeller 4 m'lik arsaya göre kurulu).
	var scale_param: Variant = params.get("scale", 1.0)
	var uniform := float(scale_param[0]) if scale_param is Array else float(scale_param)
	var vertical := float(scale_param[1]) if scale_param is Array and (scale_param as Array).size() > 1 else 1.0
	var fit: Array = info.get("plot_fit", [1.0, 1.0])
	_model.scale = Vector3(uniform * float(fit[0]), uniform * vertical * float(fit[1]), uniform * float(fit[0]))
	_model.position.y = ground_height * (1.0 - _model.scale.y)   # taban arsanın üstünde kalsın

	_scaffold.visible = constructing
	if constructing:
		_build_scaffold(maxf(_top * _model.scale.y, MIN_SCAFFOLD_HEIGHT))
	set_process(constructing or not _spinners.is_empty())
	var top := maxf(_top * _model.scale.y, MIN_SCAFFOLD_HEIGHT if constructing else 0.0)
	_fit_shape(ground_height + top)
	_label.text = _label_text(info, level, constructing)
	_label.position.y = ground_height + top + LABEL_GAP
	_label.modulate = selected_color if selected else Color.WHITE


func _process(delta: float) -> void:
	# İnşaat sürerken iskele hafifçe "nefes alır"; dönen parçalar döner.
	_pulse_time += delta
	if _scaffold.visible:
		_scaffold.scale = Vector3.ONE * (1.0 + 0.015 * sin(_pulse_time * 3.0))
	for spinner in _spinners:
		var node: Node3D = spinner[0]
		if is_instance_valid(node):
			node.rotate(spinner[1], float(spinner[2]) * delta)


## Dönen binada kameraya dönen çıplak yüzler (Görkem, 2026-12-16): +x ve +z yüzlerindeki ince parçalar (pencere
## çerçevesi ve camı, kapı, kemer, kepenk, dikme, tabela) aynı duvarın −x / −z yüzüne aynalanır. Duvar: eksenlere hizalı,
## her kenarı en az WALL_MIN olan kutu; parça: o eksende en çok FACADE_THICK kalınlıkta, duvarın yüzüne yapışık ve yüzün
## içinde kalan. Aynası başka bir duvarın içine düşerse (bitişik kanat) konmaz.
const FACADE_THICK := 0.14
const WALL_MIN := 0.45


func _mirror_facade_parts() -> void:
	var walls: Array[AABB] = []
	var parts: Array[Array] = []   # [MeshInstance3D, model uzayında dönüşüm, AABB]
	for child in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null or mi.get_child_count() > 0 or mi.is_queued_for_deletion() or not mi.visible:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		var moving := false
		while n != null and n != _model:
			xf = (n as Node3D).transform * xf
			for spinner in _spinners:
				moving = moving or spinner[0] == n
			n = n.get_parent()
		if moving:
			continue
		var box := xf * mi.mesh.get_aabb()
		parts.append([mi, xf, box])
		var axis_aligned := xf.basis.orthonormalized().is_equal_approx(Basis.IDENTITY)
		if mi.mesh is BoxMesh and axis_aligned and box.size.x >= WALL_MIN and box.size.y >= WALL_MIN \
				and box.size.z >= WALL_MIN:
			walls.append(box)
	for entry in parts:
		var box: AABB = entry[2]
		for axis in [0, 2]:
			if box.size[axis] > FACADE_THICK:
				continue
			var wall_index := _facade_wall(walls, box, axis)
			if wall_index < 0:
				continue
			var wall := walls[wall_index]
			var face := wall.end[axis]
			var offset := box.get_center()[axis] - face          # yüzün dışına taşma
			var target := wall.position[axis] - offset           # karşı yüzde aynı taşma
			var moved := box
			moved.position[axis] = target - box.size[axis] / 2.0
			var probe := moved.get_center()
			probe[axis] = wall.position[axis] - 0.08              # aynanın hemen dışı
			var blocked := false
			for k in walls.size():
				if k != wall_index and walls[k].grow(-0.01).has_point(probe):
					blocked = true
					break
			if blocked:
				continue
			var mi: MeshInstance3D = entry[0]
			var xf: Transform3D = entry[1]
			var copy := MeshInstance3D.new()
			copy.mesh = mi.mesh
			copy.material_override = mi.material_override
			var mirrored := xf
			mirrored.origin[axis] = target + (xf.origin[axis] - box.get_center()[axis])
			copy.transform = mirrored
			if mi.has_meta(&"keep"):
				copy.set_meta(&"keep", true)
			_model.add_child(copy)
			break


## `box` parçasının yapıştığı duvar (`axis` yönündeki + yüzüne; parça yüzün içinde): duvar listesindeki sırası, yoksa −1.
static func _facade_wall(walls: Array[AABB], box: AABB, axis: int) -> int:
	var other := 2 - axis
	var best := -1
	var best_size := 0.0
	for k in walls.size():
		var wall := walls[k]
		var face := wall.end[axis]
		if box.position[axis] < face - FACADE_THICK or box.position[axis] > face + 0.06:
			continue
		if box.end[axis] < face - 0.005:
			continue   # tümüyle duvarın içinde
		if box.position.y < wall.position.y - 0.05 or box.end.y > wall.end.y + 0.05:
			continue
		if box.position[other] < wall.position[other] - 0.05 or box.end[other] > wall.end[other] + 0.05:
			continue
		var area := wall.size.y * wall.size[other]
		if area > best_size:
			best_size = area
			best = k
	return best


## Durağan parçaları (StandardMaterial3D'li, çocuksuz MeshInstance3D'ler; iç içe düğümlerdekiler dahil) tek köşe renkli
## meshte birleştirir. Işıyan malzemeler (NightLights.GLOW_KEYS), su ve dönen parçaların altı olduğu gibi kalır.
func _bake_static_parts() -> void:
	var keep: Array[Material] = [_materials.get("water")]
	for key: String in NightLights.GLOW_KEYS:
		keep.append(_materials.get(key))
	var spinning: Array[Node] = []
	for spinner in _spinners:
		spinning.append(spinner[0])
	var parts: Array[Node] = []
	for child in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null or mi.get_child_count() > 0 or mi.is_queued_for_deletion() or mi.has_meta(&"keep") \
				or not (mi.material_override is StandardMaterial3D) or mi.material_override in keep \
				or not mi.visible:
			continue
		var moving := false
		var n: Node = mi.get_parent()
		while n != null and n != _model:
			if n in spinning:
				moving = true
				break
			n = n.get_parent()
		if not moving:
			parts.append(mi)
	if parts.size() < 2:
		return
	# Her parçanın doku katmanı malzemesinin palet anahtarından (SurfaceTextures.KEY_LAYER).
	var layers := {}
	for key: String in _materials:
		layers[_materials[key]] = SurfaceTextures.layer_value(key)
	var mesh := _bake_meshes(parts, _model, layers)
	for part in parts:
		part.get_parent().remove_child(part)
		part.queue_free()
	if _baked_static_material == null:
		_baked_static_material = SurfaceTextures.material()
	var baked := MeshInstance3D.new()
	baked.name = "BakedStatic"
	baked.mesh = mesh
	baked.material_override = _baked_static_material
	_model.add_child(baked)


func _vertex_color_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


## Meshleri köşe renkli tek ArrayMesh'te toplar; dönüşümler `root`'a göre, renk her parçanın malzemesinden.
## `layers`: malzeme → doku katmanı (UV.x'e yazılır; SurfaceTextures); boşsa 0.
static func _bake_meshes(nodes: Array, root: Node3D, layers: Dictionary = {}) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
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
			var uv := PackedVector2Array()
			uv.resize(v.size())
			uv.fill(Vector2(float(layers.get(mi.material_override, 0.0)), 0.0))
			uvs.append_array(uv)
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
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh



## Gece yanan sıcak nokta ışığı (gölgesiz; NightLights gündüz söndürür). Modelle birlikte yeniden kurulur.
func _add_night_light() -> void:
	var light := OmniLight3D.new()
	light.name = "NightLight"
	light.position = _night_light_at + Vector3(0, ground_height, 0)
	light.omni_range = _night_light_range
	light.shadow_enabled = false
	_model.add_child(light)
	NightLights.register_light(light)


## Arsanın dokulu malzemesini bağlar (katman _plot_layer; alt sınıflar düğümleri _ready'den önce kurarsa da çağırır).
func _attach_plot() -> void:
	_plot_material.set_shader_parameter("fixed_layer", SurfaceTextures.LAYERS.find(_plot_layer))
	_plot.material_override = _plot_material


## Alt sınıf uygular: `stage` aşamasının modelini `y` yüksekliğinden başlayarak kurar, _top'u ayarlar.
func _build_stage(_stage: int, _y: float) -> void:
	pass


# --- Parçalar ---

func _box(size: Vector3, bottom_center: Vector3, material: String) -> void:
	_part(_model, size, bottom_center, _material(material))


static func _part(parent: Node3D, size: Vector3, bottom_center: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, bottom_center + Vector3(0, size.y / 2.0, 0), material)


static func _mesh(parent: Node3D, mesh: Mesh, center: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = center
	parent.add_child(instance)
	return instance


## Dikey silindir (az yüzlü).
func _cylinder(bottom_center: Vector3, radius: float, height: float, material: String, sides: int = 8) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_mesh(_model, mesh, bottom_center + Vector3(0, height / 2.0, 0), _material(material))


## Koni (külah).
func _cone(bottom_center: Vector3, radius: float, height: float, material: String, sides: int = 8) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_mesh(_model, mesh, bottom_center + Vector3(0, height / 2.0, 0), _material(material))


## Yarım küre kubbe (az yüzlü), altı `bottom_center`'da.
func _dome(bottom_center: Vector3, radius: float, material: String) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius
	mesh.is_hemisphere = true
	mesh.radial_segments = 10
	mesh.rings = 3
	_mesh(_model, mesh, bottom_center, _material(material))


## Kemerli açıklık: dikdörtgen + üstte yarım daire (yana yatırılmış silindir). `facing`: BACK (+z) veya RIGHT (+x).
func _arch(bottom_center: Vector3, w: float, h: float, facing: Vector3, material: String = "door") -> void:
	var depth := 0.06
	var size := Vector3(w, h - w / 2.0, depth) if facing == Vector3.BACK else Vector3(depth, h - w / 2.0, w)
	_box(size, bottom_center + facing * 0.03, material)
	var mesh := CylinderMesh.new()
	mesh.top_radius = w / 2.0
	mesh.bottom_radius = w / 2.0
	mesh.height = depth
	mesh.radial_segments = 10
	mesh.rings = 1
	var instance := _mesh(_model, mesh, bottom_center + facing * 0.03 + Vector3(0, h - w / 2.0, 0), _material(material))
	instance.rotation = Vector3(PI / 2.0, 0, 0) if facing == Vector3.BACK else Vector3(0, 0, PI / 2.0)


## Pencere: mavi çerçeve + koyu cam, verilen yüzeyin dışına hafifçe taşar. `center` pencerenin üst ortası.
func _window(center: Vector3, facing: Vector3, w: float = 0.34, h: float = 0.46) -> void:
	var frame := Vector3(w + 0.1, h + 0.1, 0.05) if facing == Vector3.BACK else Vector3(0.05, h + 0.1, w + 0.1)
	var glass := Vector3(w, h, 0.05) if facing == Vector3.BACK else Vector3(0.05, h, w)
	_box(frame, center + facing * 0.02 - Vector3(0, (h + 0.1) / 2.0, 0), "trim")
	_box(glass, center + facing * 0.05 - Vector3(0, h / 2.0, 0), "glass")


## Kapı: koyu ahşap, yere oturur.
func _door(bottom_center: Vector3, w: float, h: float, facing: Vector3) -> void:
	var size := Vector3(w, h, 0.06) if facing == Vector3.BACK else Vector3(0.06, h, w)
	_box(size, bottom_center + facing * 0.03, "door")


## Köşe dikmeleri ve üst kiriş (ahşap çatkı izlenimi).
func _timber_frame(w: float, d: float, y: float, h: float, offset: Vector3 = Vector3.ZERO) -> void:
	var t := 0.1
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(t, h, t), offset + Vector3(sx * (w / 2.0 - t / 2.0 + 0.02), y, sz * (d / 2.0 - t / 2.0 + 0.02)),
					"timber")
	_box(Vector3(w + 0.06, t, d + 0.06), offset + Vector3(0, y + h - t, 0), "timber")


## Direk + bayrak (+x'e açılır); _waving_flags ise bez rüzgârda dalgalanır.
func _flag(bottom: Vector3, height: float, flag_size: Vector2 = Vector2(0.7, 0.45), material: String = "flag") -> void:
	_box(Vector3(0.07, height, 0.07), bottom, "timber")
	var center := bottom + Vector3(flag_size.x / 2.0 + 0.03, height - flag_size.y / 2.0 - 0.05, 0)
	if not _waving_flags:
		_box(Vector3(flag_size.x, flag_size.y, 0.04), center - Vector3(0, flag_size.y / 2.0, 0), material)
		return
	_cloth(center, flag_size, material)


## Rüzgârda dalgalanan bez (x-y düzleminde, +z'ye bakar): `center` ortası; `hanging` ise üstten asılı sancak.
func _cloth(center: Vector3, cloth_size: Vector2, material: String = "flag", hanging: bool = false) -> void:
	if not _waving_flags:
		_box(Vector3(cloth_size.x, cloth_size.y, 0.03), center - Vector3(0, cloth_size.y / 2.0, 0), material)
		return
	var cloth := PlaneMesh.new()
	cloth.size = cloth_size
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.subdivide_width = 2 if hanging else 7
	cloth.subdivide_depth = 6 if hanging else 2
	_mesh(_model, cloth, center, _wave_material(material, hanging))


## Baca: kare gövde + başlık; _smoking ise ağzından duman tüter (`smoke` çarpanı; 0 = tütmez).
func _chimney(g: Vector3, h: float, w: float = 0.3, material: String = "brick", smoke: float = 1.0) -> void:
	_box(Vector3(w, h, w), g, material)
	_box(Vector3(w + 0.06, 0.08, w + 0.06), g + Vector3(0, h, 0), "stone_dark")
	if smoke > 0.0:
		_smoke(g + Vector3(0, h + 0.1, 0), smoke)


## Duman (Ambience.smoke): ocak, fırın, baca ağzı. Harita karelerinde yok.
func _smoke(at: Vector3, strength: float = 1.0) -> void:
	if _smoking:
		Ambience.smoke(_model, at, strength)


## Mazgal dişleri: `from`→`to` doğrusu boyunca, `y` yüksekliğinde (yatay doğrultuda).
func _merlons(from: Vector3, to: Vector3, y: float, material: String, size: float = 0.3, spacing: float = 0.65) -> void:
	var length := from.distance_to(to)
	var count := maxi(1, floori(length / spacing))
	var yaw := atan2(-(to.z - from.z), to.x - from.x)
	for i in count:
		var p := from.lerp(to, (i + 0.5) / count)
		var instance := _part(_model, Vector3(size, size, size), Vector3(p.x, y, p.z), _material(material))
		instance.rotation.y = yaw


## Dönen bir göbek düğümü kurar (`center`'da); parçaları bu düğüme `_part(pivot, ...)` ile eklenir.
func _spinner(center: Vector3, axis: Vector3, speed: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = center
	_model.add_child(pivot)
	_spinners.append([pivot, axis.normalized(), speed])
	return pivot


## Yel değirmeni kanatları: `hub`'da, +z'ye bakan, `count` kanat, uzunluk `length`.
func _sails(hub: Vector3, length: float, count: int = 4) -> void:
	var pivot := _spinner(hub, Vector3.BACK, 0.6)
	for i in count:
		var arm := Node3D.new()
		arm.rotation.z = TAU * i / count
		pivot.add_child(arm)
		_part(arm, Vector3(0.08, length, 0.05), Vector3(0, 0, 0), _material("timber"))
		_part(arm, Vector3(0.3, length * 0.75, 0.02), Vector3(0.19, length * 0.22, 0.02), _material("plaster"))
	_mesh(pivot, _box_mesh_of(Vector3(0.2, 0.2, 0.2)), Vector3.ZERO, _material("timber"))


## Su çarkı: `hub`'da, x ekseni etrafında döner; yarıçap `radius`, genişlik `width`.
func _water_wheel(hub: Vector3, radius: float, width: float) -> void:
	var pivot := _spinner(hub, Vector3.RIGHT, -0.8)
	for i in 8:
		var spoke := Node3D.new()
		spoke.rotation.x = TAU * i / 8.0
		pivot.add_child(spoke)
		_part(spoke, Vector3(0.05, radius, 0.05), Vector3(0, 0, 0), _material("timber"))
		_part(spoke, Vector3(width, 0.08, 0.28), Vector3(0, radius - 0.04, 0), _material("timber"))
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.12
	hub_mesh.bottom_radius = 0.12
	hub_mesh.height = width + 0.2
	hub_mesh.radial_segments = 6
	var hub_instance := _mesh(pivot, hub_mesh, Vector3.ZERO, _material("timber"))
	hub_instance.rotation.z = PI / 2.0


## Basit at (low-poly): gövde, bacaklar, boyun, baş. `facing` +1 (+x'e bakar) veya −1.
func _horse(ground: Vector3, facing: float = 1.0) -> void:
	_box(Vector3(0.8, 0.32, 0.26), ground + Vector3(0, 0.42, 0), "horse")
	for sx: float in [-0.3, 0.3]:
		for sz: float in [-0.08, 0.08]:
			_box(Vector3(0.07, 0.42, 0.07), ground + Vector3(sx, 0, sz), "horse")
	var neck := _part(_model, Vector3(0.16, 0.4, 0.14), ground + Vector3(facing * 0.4, 0.6, 0), _material("horse"))
	neck.rotation.z = -facing * 0.5
	_box(Vector3(0.3, 0.14, 0.13), ground + Vector3(facing * 0.58, 0.88, 0), "horse")
	_box(Vector3(0.05, 0.3, 0.05), ground + Vector3(-facing * 0.43, 0.3, 0), "timber")  # kuyruk


## Kütük yığını: `count` sıra, x boyunca uzanan kütükler.
func _log_pile(ground: Vector3, length: float, rows: int = 2) -> void:
	var r := 0.13
	for row in rows:
		for i in rows - row + 1:
			var p := ground + Vector3(0, r + row * r * 1.7, (i - (rows - row) / 2.0) * r * 2.05)
			var mesh := CylinderMesh.new()
			mesh.top_radius = r
			mesh.bottom_radius = r
			mesh.height = length
			mesh.radial_segments = 6
			var instance := _mesh(_model, mesh, p, _material("timber"))
			instance.rotation.z = PI / 2.0


## Çuval/sandık yığını: `items` konumları (zemin), renk.
func _crates(ground_points: Array, size: float, material: String) -> void:
	for p: Vector3 in ground_points:
		_box(Vector3(size, size * 0.8, size), p, material)


## Toprak höyük (yassı kubbe).
func _mound(center: Vector3, radius: float, height: float, material: String = "earth") -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius
	mesh.is_hemisphere = true
	mesh.radial_segments = 10
	mesh.rings = 3
	var instance := _mesh(_model, mesh, center, _material(material))
	instance.scale.y = height / radius



# --- Köy dekorları (Görkem'in isteği, 2026-12-16; visuals.json › village_town.params.decor) ---
# Meydana ve sokaklara yalnızca görsel küçük parçalar: kuyu/çeşme, tezgâh, araba, fıçı, sandık, saman, odun, yalak,
# fener, sedir, çitli bostan. Medeniyetin dekor modeli (`<medeniyet>_decor_model`) bunlardan bazılarını kendi
# parçalarıyla yeniden yazar (_decor_<tür>). Her öğe kendi pivotunda (konum, yön, ölçek) kurulur, sonunda durağan
# parçalar tek meshte birleşir; fenerler gece yanar.

## Dekor öğelerini kurar: `items` [{type, at: [x, z], rot: derece, r: yarıçap, scale?}], `y` zemin üstü.
## Plot, etiket ve tıklama kutusu kullanılmaz.
func build_decor(items: Array, y: float, scale_all: float = 1.0) -> void:
	_plot.visible = false
	_label.visible = false
	_shape.disabled = true
	_spinners.clear()
	var root := _model
	for item: Dictionary in items:
		var kind := str(item.get("type", ""))
		var method := "_decor_" + kind
		if not has_method(method):
			push_warning("[Dekor] Bilinmeyen dekor türü: %s" % kind)
			continue
		var at: Array = item.get("at", [0, 0])
		var pivot := Node3D.new()
		pivot.position = Vector3(float(at[0]), y, float(at[1]))
		pivot.rotation.y = deg_to_rad(float(item.get("rot", 0.0)))
		pivot.scale = Vector3.ONE * scale_all * float(item.get("scale", 1.0))
		root.add_child(pivot)
		_model = pivot
		call(method, item)
	_model = root
	if _bake_static:
		_bake_static_parts()


## Fener öğesi için gece yanan küçük nokta ışığı (`_model` pivotunda, `at` yüksekliğinde).
func _decor_light(at: Vector3, light_range: float = 2.6) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.omni_range = light_range
	light.shadow_enabled = false
	_model.add_child(light)
	NightLights.register_light(light)


func _decor_well(_item: Dictionary) -> void:
	_fountain(Vector3.ZERO, 0.45)


func _decor_stall(_item: Dictionary) -> void:
	_stall(Vector3.ZERO, 0.9, 0.6)
	_crates([Vector3(0.65, 0, -0.1)], 0.24, "plank")


func _decor_cart(item: Dictionary) -> void:
	_cart(Vector3.ZERO, str(item.get("load", "sack")))


func _decor_haycart(_item: Dictionary) -> void:
	_cart(Vector3.ZERO, "hay")
	_mound(Vector3(0, 0.34, 0), 0.25, 0.18, "hay")


func _decor_barrels(_item: Dictionary) -> void:
	for p: Vector3 in [Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0.05), Vector3(0, 0, -0.22)]:
		_barrel(p)
	_barrel(Vector3(0.0, 0.3, -0.02))


func _decor_crates(_item: Dictionary) -> void:
	_crates([Vector3(-0.16, 0, 0), Vector3(0.16, 0, 0.04), Vector3(0, 0, -0.26)], 0.28, "plank")
	_crates([Vector3(0.0, 0.22, -0.02)], 0.24, "timber")
	_sacks(Vector3(0.3, 0, 0.28), 2)


func _decor_hay(_item: Dictionary) -> void:
	_hay_pile(Vector3(-0.15, 0, 0), 0.38)
	_hay_pile(Vector3(0.3, 0, 0.2), 0.26)


func _decor_woodpile(_item: Dictionary) -> void:
	_log_pile(Vector3.ZERO, 0.8, 2)
	_box(Vector3(0.22, 0.2, 0.22), Vector3(0.6, 0, 0.1), "timber")   # balta kütüğü


func _decor_trough(_item: Dictionary) -> void:
	_water_trough(Vector3.ZERO)


func _decor_lamp(_item: Dictionary) -> void:
	_box(Vector3(0.07, 1.0, 0.07), Vector3.ZERO, "iron")
	_box(Vector3(0.16, 0.18, 0.16), Vector3(0, 1.0, 0), "lamp")
	_pyramid(0.22, 0.1, 1.18, Vector3.ZERO, "iron")
	_decor_light(Vector3(0, 1.05, 0))


func _decor_bench(_item: Dictionary) -> void:
	_box(Vector3(0.7, 0.06, 0.2), Vector3(0, 0.2, 0), "timber")
	for sx: float in [-0.28, 0.28]:
		_box(Vector3(0.06, 0.2, 0.16), Vector3(sx, 0, 0), "timber")


## Çitli bostan: toprak sıralar, filizler, çevresinde çit (önde aralık).
func _decor_garden(item: Dictionary) -> void:
	var size: Array = item.get("size", [1.4, 1.0])
	var hx := float(size[0]) / 2.0
	var hz := float(size[1]) / 2.0
	_box(Vector3(hx * 2.0 - 0.1, 0.04, hz * 2.0 - 0.1), Vector3.ZERO, "soil")
	var rows := maxi(2, floori(hz * 2.0 / 0.28))
	for i in rows:
		var z := -hz + 0.18 + i * (hz * 2.0 - 0.36) / maxf(rows - 1, 1)
		_box(Vector3(hx * 2.0 - 0.3, 0.06, 0.1), Vector3(0, 0.04, z), "soil_dark")
		for k in floori(hx * 2.0 / 0.25):
			_box(Vector3(0.08, 0.12, 0.08), Vector3(-hx + 0.25 + k * 0.25, 0.08, z), "sprout")
	_decor_fence_run(Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz))
	_decor_fence_run(Vector3(-hx, 0, -hz), Vector3(-hx, 0, hz))
	_decor_fence_run(Vector3(hx, 0, -hz), Vector3(hx, 0, hz))
	_decor_fence_run(Vector3(-hx, 0, hz), Vector3(-0.2, 0, hz))
	_decor_fence_run(Vector3(0.2, 0, hz), Vector3(hx, 0, hz))


## Meyve bahçesi: çimenli zemin, sıra sıra meyveli ağaçlar, çevresinde çit (önde aralık).
func _decor_orchard(item: Dictionary) -> void:
	var size: Array = item.get("size", [2.4, 1.8])
	var hx := float(size[0]) / 2.0
	var hz := float(size[1]) / 2.0
	_box(Vector3(hx * 2.0 - 0.1, 0.03, hz * 2.0 - 0.1), Vector3.ZERO, "grass")
	var cols := maxi(2, floori(hx * 2.0 / 0.6))
	var rows := maxi(2, floori(hz * 2.0 / 0.6))
	for i in cols:
		for k in rows:
			var p := Vector3(-hx + (i + 0.5) * hx * 2.0 / cols, 0.03, -hz + (k + 0.5) * hz * 2.0 / rows)
			_fruit_tree(p, 0.85 + 0.1 * ((i * 7 + k * 3) % 4))
	_decor_fence_run(Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz))
	_decor_fence_run(Vector3(-hx, 0, -hz), Vector3(-hx, 0, hz))
	_decor_fence_run(Vector3(hx, 0, -hz), Vector3(hx, 0, hz))
	_decor_fence_run(Vector3(-hx, 0, hz), Vector3(-0.2, 0, hz))
	_decor_fence_run(Vector3(0.2, 0, hz), Vector3(hx, 0, hz))


## Meyve ağacı: kısa gövde, yuvarlağa yakın taç, tacın kenarında meyveler.
func _fruit_tree(g: Vector3, s: float) -> void:
	_cylinder(g, 0.04 * s, 0.34 * s, "timber", 5)
	_cylinder(g + Vector3(0, 0.28 * s, 0), 0.25 * s, 0.2 * s, "leaf", 7)
	_cone(g + Vector3(0, 0.48 * s, 0), 0.25 * s, 0.18 * s, "leaf", 7)
	for a: float in [0.4, 2.0, 3.6, 5.1]:
		_box(Vector3.ONE * 0.06 * s, g + Vector3(cos(a) * 0.24 * s, 0.34 * s, sin(a) * 0.24 * s), "fruit")


## Dekor çiti (medeniyetin dekor modeli kendi çitini verir).
func _decor_fence_run(a: Vector3, b: Vector3) -> void:
	_fence(a, b, 0.36)


# --- Hayvancılık parçaları (Ağıl, Tabakhane, Aşhane; dört medeniyet, 2026-12-16) ---

## Koyun: yün gövde, koyu baş ve bacaklar (`facing` +1 başı +x'e).
func _sheep(g: Vector3, facing: float = 1.0) -> void:
	_box(Vector3(0.36, 0.22, 0.24), g + Vector3(0, 0.14, 0), "wool")
	for sx: float in [-0.11, 0.11]:
		for sz: float in [-0.07, 0.07]:
			_box(Vector3(0.04, 0.14, 0.04), g + Vector3(sx, 0, sz), "wool_dark")
	_box(Vector3(0.13, 0.12, 0.12), g + Vector3(facing * 0.22, 0.24, 0), "wool_dark")


## İnek: kahverengi gövde, beyaz alın, küçük boynuzlar.
func _cow(g: Vector3, facing: float = 1.0) -> void:
	_box(Vector3(0.7, 0.34, 0.3), g + Vector3(0, 0.32, 0), "horse")
	for sx: float in [-0.26, 0.26]:
		for sz: float in [-0.1, 0.1]:
			_box(Vector3(0.07, 0.32, 0.07), g + Vector3(sx, 0, sz), "horse")
	_box(Vector3(0.24, 0.2, 0.2), g + Vector3(facing * 0.43, 0.48, 0), "horse")
	_box(Vector3(0.02, 0.1, 0.12), g + Vector3(facing * 0.55, 0.52, 0), "wool")
	for sz: float in [-0.09, 0.09]:
		_box(Vector3(0.03, 0.09, 0.03), g + Vector3(facing * 0.43, 0.68, sz), "wool")
	_box(Vector3(0.04, 0.24, 0.04), g + Vector3(-facing * 0.36, 0.22, 0), "timber")   # kuyruk


## Su yalağı (x boyunca).
func _water_trough(g: Vector3) -> void:
	_box(Vector3(0.8, 0.22, 0.3), g, "timber")
	_box(Vector3(0.7, 0.03, 0.2), g + Vector3(0, 0.2, 0), "water")


## Deri kurutma çerçevesi: iki direk, üst kiriş, gerili deri (z yüzü kameraya bakar).
func _hide_frame(g: Vector3) -> void:
	for dz: float in [-0.32, 0.32]:
		_box(Vector3(0.06, 0.95, 0.06), g + Vector3(0, 0, dz), "timber")
	_box(Vector3(0.06, 0.06, 0.74), g + Vector3(0, 0.9, 0), "timber")
	_box(Vector3(0.03, 0.62, 0.56), g + Vector3(0.02, 0.24, 0), "hide")


## Tabaklama küpü: alçak geniş fıçı, içinde koyu sıvı.
func _vat(g: Vector3) -> void:
	_cylinder(g, 0.28, 0.4, "timber", 10)
	_cylinder(g + Vector3(0, 0.38, 0), 0.23, 0.03, "earth", 10)


## Ocak: taş halka, kor, üç ayak üstünde kazan.
func _cauldron_hearth(g: Vector3) -> void:
	_cylinder(g, 0.32, 0.14, "stone_dark", 10)
	_cylinder(g + Vector3(0, 0.12, 0), 0.2, 0.04, "ember", 8)
	for k in 3:
		var a := TAU * k / 3.0
		_box(Vector3(0.04, 0.55, 0.04), g + Vector3(cos(a) * 0.25, 0, sin(a) * 0.25), "iron")
	_cylinder(g + Vector3(0, 0.3, 0), 0.22, 0.26, "iron", 10)
	_smoke(g + Vector3(0, 0.7, 0), 0.6)


# --- Kuşatma makineleri (Kuşatma Atölyesi; dört medeniyet) ---

## Koçbaşı: dört tekerlek, x boyunca kütük ve demir başı (+x), isteğe bağlı çatı.
func _ram(g: Vector3, roofed: bool) -> void:
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.33, 0.33]:
			_wheel(g + Vector3(x, 0, z), Vector3.BACK, 0.17)
	_box(Vector3(1.1, 0.08, 0.6), g + Vector3(0, 0.17, 0), "plank")
	var log := CylinderMesh.new()
	log.top_radius = 0.11
	log.bottom_radius = 0.11
	log.height = 1.35
	log.radial_segments = 6
	var beam := _mesh(_model, log, g + Vector3(0.1, 0.42, 0), _material("timber"))
	beam.rotation.z = PI / 2.0
	_box(Vector3(0.2, 0.24, 0.24), g + Vector3(0.82, 0.3, 0), "iron")
	if roofed:
		for x: float in [-0.5, 0.5]:
			for z: float in [-0.32, 0.32]:
				_box(Vector3(0.07, 0.65, 0.07), g + Vector3(x, 0.25, z), "timber")
		_roof(1.25, 0.85, 0.35, g.y + 0.9, Vector3(g.x, 0, g.z), "roof_dark")


## Kollu mancınık: kızaklı taban, iki dikme, eğik kol (uzun ucu −x yukarıda, kısa ucunda karşı ağırlık), taş.
func _catapult(g: Vector3) -> void:
	for z: float in [-0.32, 0.32]:
		_box(Vector3(1.5, 0.12, 0.12), g + Vector3(0, 0, z), "timber")
		_box(Vector3(0.1, 1.15, 0.1), g + Vector3(0, 0.12, z), "timber")
		var brace := BoxMesh.new()
		brace.size = Vector3(0.07, 0.95, 0.07)
		var b := _mesh(_model, brace, g + Vector3(0.28, 0.55, z), _material("timber"))
		b.rotation.z = 0.5
	_box(Vector3(0.12, 0.12, 0.78), g + Vector3(0, 0.06, 0), "timber")
	var axle := CylinderMesh.new()
	axle.top_radius = 0.05
	axle.bottom_radius = 0.05
	axle.height = 0.8
	axle.radial_segments = 6
	var pin := _mesh(_model, axle, g + Vector3(0, 1.25, 0), _material("iron"))
	pin.rotation.x = PI / 2.0
	var arm := BoxMesh.new()
	arm.size = Vector3(2.0, 0.09, 0.09)
	# Mil kolun 0,35 m sağında: kolun ortası milden kol yönünün tersine 0,35 m.
	var a := _mesh(_model, arm, g + Vector3(-0.35 * cos(0.45), 1.25 + 0.35 * sin(0.45), 0), _material("plank"))
	a.rotation.z = -0.45
	# Kısa uçta (+x, aşağıda) karşı ağırlık sandığı; uzun uçta sapan taşı.
	_box(Vector3(0.36, 0.34, 0.36), g + Vector3(0.58, 0.55, 0), "iron")
	_box(Vector3(0.16, 0.14, 0.16), g + Vector3(-1.25, 1.55, 0), "stone_dark")


## Tekerlek: `axis` yönünde dingilli silindir.
func _wheel(center_ground: Vector3, axis: Vector3, r: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = 0.07
	mesh.radial_segments = 8
	var wheel := _mesh(_model, mesh, center_ground + Vector3(0, r, 0), _material("timber"))
	if axis == Vector3.RIGHT:
		wheel.rotation.z = PI / 2.0
	else:
		wheel.rotation.x = PI / 2.0


static func _box_mesh_of(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


## Kırma çatı (dört yana eğimli): taban w × d, sırt yüksekliği `rise`. Taban `y` yüksekliğinde.
func _roof(w: float, d: float, rise: float, y: float, offset: Vector3 = Vector3.ZERO, material: String = "roof") -> void:
	_mesh(_model, _hip_roof_mesh(w, d, rise), offset + Vector3(0, y, 0), _material(material))
	# Saçak alnı: çatının altında ince koyu şerit.
	_box(Vector3(w, 0.08, d), offset + Vector3(0, y - 0.08, 0), "roof_dark")
	if _roof_detail and material.begins_with("roof"):
		var ridge := absf(w - d)
		var faces: Array[Vector3] = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]
		for face in faces:
			var along_eave_x := face.z != 0.0
			var eave := w if along_eave_x else d
			var top_len := ridge if along_eave_x == (w >= d) else 0.0
			_roof_courses(face, (d if along_eave_x else w) / 2.0, rise, eave, top_len, y, offset)


## Dam yüzünde saçağa paralel koyu sıralar (kiremit dizileri): `face` yamacın baktığı yatay yön, `span` saçaktan mahyaya
## yatay uzaklık, şerit boyu saçakta `eave_len`, mahyada `top_len` (kırma çatının uçlarında 0).
func _roof_courses(face: Vector3, span: float, rise: float, eave_len: float, top_len: float, y: float,
		offset: Vector3) -> void:
	var count := clampi(roundi(span / 0.24), 2, 7)
	var tilt := atan2(rise, span)
	var normal := (face * sin(tilt) + Vector3.UP * cos(tilt)) * 0.02
	for k in count:
		var t := (k + 0.5) / (count + 0.25)
		var length := (eave_len - t * (eave_len - top_len)) * 0.97 - 0.05
		if length < 0.15:
			continue
		var center := offset + face * span * (1.0 - t) + Vector3(0, y + rise * t, 0) + normal
		var size := Vector3(length, 0.03, 0.07) if face.z != 0.0 else Vector3(0.07, 0.03, length)
		var strip := _part(_model, size, center - Vector3(0, 0.015, 0), _material("roof_dark"))
		if face.z != 0.0:
			strip.rotation.x = face.z * tilt
		else:
			strip.rotation.z = -face.x * tilt


static func _hip_roof_mesh(w: float, d: float, rise: float) -> ArrayMesh:
	var hw := w / 2.0
	var hd := d / 2.0
	# Sırt uzun kenar boyunca; kare tabanda piramit olur.
	var along_x := w >= d
	var r := (w - d) / 2.0 if along_x else (d - w) / 2.0
	var a := Vector3(-r, rise, 0) if along_x else Vector3(0, rise, -r)
	var b := Vector3(r, rise, 0) if along_x else Vector3(0, rise, r)
	var p0 := Vector3(-hw, 0, -hd)
	var p1 := Vector3(hw, 0, -hd)
	var p2 := Vector3(hw, 0, hd)
	var p3 := Vector3(-hw, 0, hd)
	var tris: Array[PackedVector3Array] = []
	if along_x:
		tris.append_array([PackedVector3Array([p3, p2, b]), PackedVector3Array([p3, b, a]),
				PackedVector3Array([p1, p0, a]), PackedVector3Array([p1, a, b]),
				PackedVector3Array([p2, p1, b]), PackedVector3Array([p0, p3, a])])
	else:
		tris.append_array([PackedVector3Array([p2, p1, a]), PackedVector3Array([p2, a, b]),
				PackedVector3Array([p0, p3, b]), PackedVector3Array([p0, b, a]),
				PackedVector3Array([p3, p2, b]), PackedVector3Array([p1, p0, a])])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector3(0, rise * 0.3, 0)
	for tri in tris:
		var n := (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
		var mid := (tri[0] + tri[1] + tri[2]) / 3.0
		# Godot'da ön yüz saat yönünde dolanır: dışa bakan normalin tersine dolanan sıra (önceden ters dolanıyordu,
		# dışarıdan arka yüz görünüp çatılar koyu kalıyordu).
		var verts := PackedVector3Array([tri[0], tri[2], tri[1]])
		if n.dot(mid - center) < 0.0:
			n = -n
			verts = tri
		for v in verts:
			st.set_normal(n)
			st.add_vertex(v)
	# Alt yüz (saçağın altı), aşağı bakar.
	for tri: PackedVector3Array in [PackedVector3Array([p0, p2, p1]), PackedVector3Array([p0, p3, p2])]:
		for v in tri:
			st.set_normal(Vector3.DOWN)
			st.add_vertex(v)
	return st.commit()


## İnşaat iskelesi: dört köşe direği ve iki kat yatay kuşak.
func _build_scaffold(height: float) -> void:
	for child in _scaffold.get_children():
		child.queue_free()
	var half := plot_size / 2.0 - 0.25
	var mat := _material("timber")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_part(_scaffold, Vector3(0.08, height, 0.08), Vector3(sx * half, ground_height, sz * half), mat)
	for frac: float in [0.45, 0.85]:
		var ry := ground_height + height * frac
		_part(_scaffold, Vector3(half * 2.0, 0.06, 0.06), Vector3(0, ry, half), mat)
		_part(_scaffold, Vector3(0.06, 0.06, half * 2.0), Vector3(half, ry, 0), mat)


## Beşik çatı (Roma binaları ve harita kareleri): taban w × d, sırt yüksekliği `rise`; `ridge_along_z` ise sırt z boyunca (alınlık +z ve −z'de).
## Eğimli yüzler `material`, üçgen alınlıklar `gable_material`. Altında ince koyu saçak şeridi.
func _gable(w: float, d: float, rise: float, y: float, offset: Vector3 = Vector3.ZERO, ridge_along_z: bool = true,
		material: String = "roof", gable_material: String = "marble") -> void:
	var hw := w / 2.0
	var hd := d / 2.0
	var p0 := Vector3(-hw, 0, -hd)
	var p1 := Vector3(hw, 0, -hd)
	var p2 := Vector3(hw, 0, hd)
	var p3 := Vector3(-hw, 0, hd)
	var slopes: Array[PackedVector3Array] = []
	var ends: Array[PackedVector3Array] = []
	if ridge_along_z:
		var a := Vector3(0, rise, -hd)
		var b := Vector3(0, rise, hd)
		slopes = [PackedVector3Array([p0, p3, b]), PackedVector3Array([p0, b, a]),
				PackedVector3Array([p2, p1, a]), PackedVector3Array([p2, a, b])]
		ends = [PackedVector3Array([p3, p2, b]), PackedVector3Array([p1, p0, a])]
	else:
		var a := Vector3(-hw, rise, 0)
		var b := Vector3(hw, rise, 0)
		slopes = [PackedVector3Array([p3, p2, b]), PackedVector3Array([p3, b, a]),
				PackedVector3Array([p1, p0, a]), PackedVector3Array([p1, a, b])]
		ends = [PackedVector3Array([p0, p3, a]), PackedVector3Array([p2, p1, b])]
	var center := Vector3(0, rise * 0.3, 0)
	_mesh(_model, _tri_mesh(slopes, center, true), offset + Vector3(0, y, 0), _material(material))
	_mesh(_model, _tri_mesh(ends, center, false), offset + Vector3(0, y, 0), _material(gable_material))
	_box(Vector3(w, 0.08, d), offset + Vector3(0, y - 0.08, 0), "roof_dark")
	if _roof_detail and material.begins_with("roof"):
		for sgn: float in [-1.0, 1.0]:
			if ridge_along_z:
				_roof_courses(Vector3(sgn, 0, 0), hw, rise, d, d, y, offset)
			else:
				_roof_courses(Vector3(0, 0, sgn), hd, rise, w, w, y, offset)


static func _tri_mesh(tris: Array[PackedVector3Array], center: Vector3, with_bottom: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in tris:
		var n := (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
		# Godot'da ön yüz saat yönünde: dışa bakan normalin tersine dolanan sırayla yazılır.
		var verts := PackedVector3Array([tri[0], tri[2], tri[1]])
		if n.dot((tri[0] + tri[1] + tri[2]) / 3.0 - center) < 0.0:
			n = -n
			verts = tri
		for v in verts:
			st.set_normal(n)
			st.add_vertex(v)
	if with_bottom and not tris.is_empty():
		# Saçağın altı: eğimli yüzlerin alt köşelerinden düz yüz (aşağı bakar).
		var xs: Array[float] = []
		var zs: Array[float] = []
		for tri in tris:
			for v in tri:
				if v.y == 0.0:
					xs.append(v.x)
					zs.append(v.z)
		var q0 := Vector3(xs.min(), 0, zs.min())
		var q1 := Vector3(xs.max(), 0, zs.min())
		var q2 := Vector3(xs.max(), 0, zs.max())
		var q3 := Vector3(xs.min(), 0, zs.max())
		for v: Vector3 in [q0, q2, q1, q0, q3, q2]:
			st.set_normal(Vector3.DOWN)
			st.add_vertex(v)
	return st.commit()


## Sütun: kaide, gövde, başlık. `bottom` sütunun tabanı.
func _column(bottom: Vector3, height: float, radius: float = 0.09, material: String = "marble") -> void:
	_box(Vector3(radius * 2.6, 0.08, radius * 2.6), bottom, material)
	_cylinder(bottom + Vector3(0, 0.08, 0), radius, height - 0.18, material, 8)
	_box(Vector3(radius * 2.8, 0.1, radius * 2.8), bottom + Vector3(0, height - 0.1, 0), material)


## `from`→`to` arasında eşit aralıklı `count` sütun (uçlar dahil).
func _colonnade(from: Vector3, to: Vector3, count: int, height: float, radius: float = 0.09) -> void:
	for i in count:
		_column(from.lerp(to, i / float(maxi(count - 1, 1))), height, radius)


## Merdiven: `front` en alt basamağın ön ortası; basamaklar `facing` yönünden binaya doğru yükselir.
func _steps(front: Vector3, w: float, count: int, step_h: float = 0.1, step_d: float = 0.18,
		facing: Vector3 = Vector3.BACK, material: String = "marble") -> void:
	for i in count:
		var depth := step_d * (count - i)
		var center := front - facing * depth / 2.0 + Vector3(0, i * step_h, 0)
		var size := Vector3(w, step_h, depth) if facing == Vector3.BACK else Vector3(depth, step_h, w)
		_box(size, center, material)


# --- Ortak süs parçaları (Roma ve Osmanlı) ---

## Amfora (küp): gövde + boyun.
func _amphora(ground: Vector3) -> void:
	_cylinder(ground, 0.1, 0.22, "amphora", 6)
	_cone(ground + Vector3(0, 0.22, 0), 0.1, 0.1, "amphora", 6)
	_cylinder(ground + Vector3(0, 0.28, 0), 0.035, 0.08, "amphora", 6)


## Servi ağacı.
func _cypress(ground: Vector3, height: float = 1.4) -> void:
	_cylinder(ground, 0.05, 0.2, "timber", 5)
	_cone(ground + Vector3(0, 0.15, 0), 0.22, height, "cypress", 6)


## Döşeli zemin (avlu, meydan).
func _paving(size: Vector2, center: Vector3) -> void:
	_box(Vector3(size.x, 0.04, size.y), center, "paving")


## Piramit çatı (kare kule külahı): taban w × w, tepe `rise` yukarıda.
func _pyramid(w: float, rise: float, y: float, offset: Vector3, material: String = "roof") -> void:
	var h := w / 2.0
	var top := Vector3(0, rise, 0)
	var c := [Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h), Vector3(-h, 0, h)]
	var tris: Array[PackedVector3Array] = []
	for i in 4:
		tris.append(PackedVector3Array([c[i], c[(i + 1) % 4], top]))
	_mesh(_model, _tri_mesh(tris, Vector3(0, rise * 0.3, 0), true), offset + Vector3(0, y, 0), _material(material))


## Mazgallı duvar: `from`→`to` (zemin noktaları) arasında kutu duvar + üstünde dişler.
func _crenel_wall(from: Vector3, to: Vector3, h: float, t: float, material: String = "stone") -> void:
	var length := from.distance_to(to)
	var yaw := atan2(-(to.z - from.z), to.x - from.x)
	var wall := _part(_model, Vector3(length, h, t), (from + to) / 2.0, _material(material))
	wall.rotation.y = yaw
	_merlons(from + Vector3(0, 0, 0), to, from.y + h, material, 0.18, 0.36)


## Tuğla yığını (paletli).
func _bricks(ground: Vector3) -> void:
	_box(Vector3(0.42, 0.06, 0.42), ground, "timber")
	_box(Vector3(0.36, 0.24, 0.36), ground + Vector3(0, 0.06, 0), "brick")


## Demir külçe yığını.
func _ingots(ground: Vector3) -> void:
	for i in 3:
		_box(Vector3(0.36, 0.07, 0.12), ground + Vector3(0, i * 0.07, (i % 2) * 0.06 - 0.06), "iron")


## Tahıl çuvalları.
func _sacks(ground: Vector3, count: int = 3) -> void:
	for i in count:
		var p := ground + Vector3((i % 2) * 0.24 - 0.12, floori(i / 2.0) * 0.14, (i % 2) * 0.05)
		_box(Vector3(0.22, 0.14, 0.3), p, "sack")


## İki tekerlekli el arabası (yüklü).
func _cart(ground: Vector3, load_material: String = "canvas") -> void:
	_box(Vector3(0.7, 0.08, 0.45), ground + Vector3(0, 0.18, 0), "timber")
	_box(Vector3(0.55, 0.16, 0.4), ground + Vector3(0, 0.26, 0), load_material)
	for sz: float in [-1.0, 1.0]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.17
		wheel.bottom_radius = 0.17
		wheel.height = 0.05
		wheel.radial_segments = 8
		var w := _mesh(_model, wheel, ground + Vector3(0, 0.17, sz * 0.25), _material("timber"))
		w.rotation.x = PI / 2.0
	_box(Vector3(0.6, 0.04, 0.04), ground + Vector3(0.6, 0.2, 0.12), "timber")
	_box(Vector3(0.6, 0.04, 0.04), ground + Vector3(0.6, 0.2, -0.12), "timber")


## Ahşap direkler üstünde kiremit çatılı açık sundurma.
func _shed(c: Vector3, w: float, d: float, h: float, ridge_along_z: bool = false, rise: float = 0.4) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.1, h, 0.1), c + Vector3(sx * (w / 2.0 - 0.05), 0, sz * (d / 2.0 - 0.05)), "timber")
	_box(Vector3(w, 0.08, 0.1), c + Vector3(0, h - 0.08, d / 2.0 - 0.05), "timber")
	_box(Vector3(w, 0.08, 0.1), c + Vector3(0, h - 0.08, -d / 2.0 + 0.05), "timber")
	_gable(w + 0.25, d + 0.25, rise, c.y + h, Vector3(c.x, 0, c.z), ridge_along_z, "roof", "timber")


## Pazar tezgâhı: masa, mallar, dört direk ve kırmızı-krem çizgili, öne eğik tente.
func _stall(c: Vector3, w: float = 0.9, d: float = 0.6) -> void:
	_box(Vector3(w, 0.4, d), c, "timber")
	_box(Vector3(w - 0.1, 0.1, d - 0.1), c + Vector3(0, 0.4, 0), "goods")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.05, 0.95, 0.05), c + Vector3(sx * w / 2.0, 0, sz * d / 2.0), "timber")
	var stripes := 5
	for i in stripes:
		var x := -w / 2.0 + (i + 0.5) * w / stripes
		var part := _part(_model, Vector3(w / stripes + 0.01, 0.04, d + 0.25), c + Vector3(x, 0.98, 0.06),
				_material("trim" if i % 2 == 0 else "marble"))
		part.rotation.x = 0.25


## Kubbeli tuğla fırın, önünde korlu kemerli ağız (+z'ye bakar).
func _kiln(g: Vector3, r: float = 0.45) -> void:
	_cylinder(g, r, 0.12, "brick", 10)
	_dome(g + Vector3(0, 0.12, 0), r, "brick")
	_arch(g + Vector3(0, 0, r - 0.06), r * 0.6, r * 0.7, Vector3.BACK, "ember")


## Kütük üstünde örs.
func _anvil(g: Vector3) -> void:
	_box(Vector3(0.18, 0.22, 0.18), g, "timber")
	_box(Vector3(0.34, 0.1, 0.14), g + Vector3(0, 0.22, 0), "iron")


## Mızrak rafı (x boyunca): iki ayak, kiriş, demir uçlu mızraklar.
func _spear_rack(g: Vector3, count: int = 4, w: float = 0.8) -> void:
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.06, 0.6, 0.08), g + Vector3(sx * w / 2.0, 0, 0), "timber")
	_box(Vector3(w + 0.06, 0.06, 0.08), g + Vector3(0, 0.5, 0), "timber")
	for i in count:
		var x := -w / 2.0 + (i + 0.5) * w / count
		_box(Vector3(0.03, 1.05, 0.03), g + Vector3(x, 0, 0.06), "timber")
		_cone(g + Vector3(x, 1.05, 0.06), 0.035, 0.14, "iron", 4)


## Yuvarlak havuzlu çeşme.
func _fountain(g: Vector3, r: float = 0.35) -> void:
	_cylinder(g, r, 0.14, "marble", 10)
	_cylinder(g + Vector3(0, 0.1, 0), r - 0.05, 0.05, "water", 10)
	_cylinder(g, 0.06, 0.45, "marble", 6)
	_cylinder(g + Vector3(0, 0.45, 0), 0.13, 0.05, "marble", 8)


## Ahşap çit: `a`→`b` (zemin noktaları), dikmeler ve iki kuşak.
func _fence(a: Vector3, b: Vector3, h: float = 0.42) -> void:
	var length := a.distance_to(b)
	var n := maxi(2, ceili(length / 0.45) + 1)
	for i in n:
		_box(Vector3(0.06, h, 0.06), a.lerp(b, i / float(n - 1)), "timber")
	var yaw := atan2(-(b.z - a.z), b.x - a.x)
	for k: float in [0.45, 0.85]:
		var rail := _part(_model, Vector3(length, 0.05, 0.04), (a + b) / 2.0 + Vector3(0, h * k - 0.025, 0),
				_material("timber"))
		rail.rotation.y = yaw


## Saman yığını.
func _hay_pile(g: Vector3, r: float = 0.35) -> void:
	_mound(g, r, r * 0.8, "hay")


## Tahta yığını (x boyunca).
func _planks(g: Vector3, length: float = 0.8, rows: int = 4) -> void:
	for i in rows:
		_box(Vector3(length, 0.05, 0.42), g + Vector3(0, i * 0.055, 0), "plank" if i % 2 == 0 else "timber")


## z ekseni etrafında dönen su çarkı (düzlemi +z yüzüne paralel; kameradan yüzü görünür).
func _water_wheel_z(hub: Vector3, radius: float, width: float) -> void:
	var pivot := _spinner(hub, Vector3.BACK, -0.8)
	for i in 8:
		var spoke := Node3D.new()
		spoke.rotation.z = TAU * i / 8.0
		pivot.add_child(spoke)
		_part(spoke, Vector3(0.05, radius, 0.05), Vector3(0, 0, 0), _material("timber"))
		_part(spoke, Vector3(0.28, 0.08, width), Vector3(0, radius - 0.04, 0), _material("timber"))
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.12
	hub_mesh.bottom_radius = 0.12
	hub_mesh.height = width + 0.2
	hub_mesh.radial_segments = 6
	var hub_instance := _mesh(pivot, hub_mesh, Vector3.ZERO, _material("timber"))
	hub_instance.rotation.x = PI / 2.0


## Taş kenarlı su kanalı (x boyunca): `from_x`..`to_x`, z = `z`.
func _channel(y: float, from_x: float, to_x: float, z: float, w: float = 0.34) -> void:
	var length := to_x - from_x
	var cx := (from_x + to_x) / 2.0
	_box(Vector3(length, 0.1, w + 0.16), Vector3(cx, y, z), "stone")
	_box(Vector3(length, 0.04, w), Vector3(cx, y + 0.08, z), "water")


## Fıçı.
func _barrel(g: Vector3) -> void:
	_cylinder(g, 0.13, 0.3, "timber", 8)
	_cylinder(g + Vector3(0, 0.08, 0), 0.135, 0.04, "iron", 8)
	_cylinder(g + Vector3(0, 0.2, 0), 0.135, 0.04, "iron", 8)


# --- Renkler ---

## Roma görünümü için palet (köy karesi, köy minyatürü): taş krem, sıva aşı boyası, kiremit çatı, kırmızı kuşak.
const ROMAN_SKIN := {
	"stone": "#D8C9A3",
	"stone_dark": "#A8987A",
	"plaster": "#D9A65A",
	"roof": "#B5532E",
	"roof_dark": "#8E3F22",
	"marble": "#E8DFC8",
	"terracotta": "#B5532E",
	"roman_red": "#9B1B1B",
	"gold": "#C9A227",
}
var _skin_base := {}


## Viking görünümü (köy karesi, köy minyatürü): koyu ahşap duvarlar, saman ve çimen damlar, gri taş.
const VIKING_SKIN := {
	"stone": "#7E7568",
	"stone_dark": "#5E574D",
	"plaster": "#7A5A3C",
	"timber": "#4A3222",
	"roof": "#9C7A3C",
	"roof_dark": "#6F8F45",
	"trim": "#2F5E9E",
}
## Japon görünümü (köy karesi, köy minyatürü): gri ishigaki taşı, beyaz sıva, koyu ahşap, koyu gri kiremit.
const JAPAN_SKIN := {
	"stone": "#8C8579",
	"stone_dark": "#6E685E",
	"plaster": "#EFEBE2",
	"timber": "#3A2E28",
	"roof": "#4A525C",
	"roof_dark": "#3A4048",
	"trim": "#8E2424",
}
const CIV_SKINS := {"roma": ROMAN_SKIN, "viking": VIKING_SKIN, "japon": JAPAN_SKIN}

## Japon parçalarının renkleri (_jp_* yardımcıları; modelin paletinde yoksa eklenir).
const JAPAN_COLORS := {
	"jp_stone": "#8C8579",
	"jp_stone_dark": "#6E685E",
	"jp_plaster": "#EFEBE2",
	"jp_wood": "#3A2E28",
	"jp_roof": "#4A525C",
	"jp_red": "#B23A2A",
	"jp_gold": "#C9A24A",
}


## Roma paletini açar/kapatır (kapalıyken modelin kendi renkleri); malzemeler apply_visual'da yenilenir.
func _apply_roman_skin(on: bool) -> void:
	_apply_civ_skin("roma" if on else "")


## Medeniyetin paletini açar (CIV_SKINS; bilinmeyen veya boş medeniyette modelin kendi renkleri).
func _apply_civ_skin(civ: String) -> void:
	for skin: Dictionary in CIV_SKINS.values():
		for key: String in skin:
			if not _skin_base.has(key):
				_skin_base[key] = colors.get(key, skin[key])
			colors[key] = _skin_base[key]
	var chosen: Dictionary = CIV_SKINS.get(civ, {})
	for key: String in chosen:
		colors[key] = chosen[key]


func _apply_palette(overrides: Dictionary) -> void:
	for key: Variant in overrides:
		colors[str(key)] = str(overrides[key])
	for key: String in _materials:
		_materials[key].albedo_color = _color(key)
	for id: String in _wave_materials:
		_wave_materials[id].set_shader_parameter("color", _color(id.get_slice("|", 0)))
	if _water_material != null:
		_water_material.set_shader_parameter("color", _color("water"))


func _color(key: String) -> Color:
	return Color.from_string(str(colors.get(key, JAPAN_COLORS.get(key, ""))), Color.MAGENTA)


func _wave_material(key: String, hanging: bool = false) -> ShaderMaterial:
	var id := key + ("|asili" if hanging else "")
	if not _wave_materials.has(id):
		_wave_materials[id] = Ambience.flag_material(_color(key), hanging)
	return _wave_materials[id]


## Modeldeki "water" malzemeli parçaları hareketli su gölgelendiricisine geçirir (kurulumdan hemen sonra).
func _swap_water() -> void:
	if not _materials.has("water"):
		return
	var still := _materials["water"]
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.material_override == still:
			if _water_material == null:
				_water_material = Ambience.water_material(_color("water"))
			mi.material_override = _water_material


func _material(key: String) -> StandardMaterial3D:
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = _color(key)
		mat.roughness = 0.9
		if key.begins_with("roof"):
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = mat
		if key in NightLights.GLOW_KEYS:
			NightLights.register(mat)
	return _materials[key]


# --- Japon parçaları (harita karesi, köy minyatürü; Feodal Japonya, CLAUDE.md §4.43) ---

func _jp_colors() -> void:
	for key: String in JAPAN_COLORS:
		if not colors.has(key):
			colors[key] = JAPAN_COLORS[key]


## Geniş saçaklı koyu kiremit kırma çatı (altında ince koyu ahşap saçak şeridi).
func _jp_roof(w: float, d: float, rise: float, y: float, offset: Vector3 = Vector3.ZERO) -> void:
	_jp_colors()
	_mesh(_model, _hip_roof_mesh(w, d, rise), offset + Vector3(0, y, 0), _material("jp_roof"))
	_box(Vector3(w * 0.86, 0.035, d * 0.86), offset + Vector3(0, y - 0.035, 0), "jp_wood")


## Kalenin tenshu'su: basamaklı taş temel (ishigaki), üstünde küçülen beyaz sıvalı katlar (üst kuşağı koyu ahşap,
## +x/+z yüzlerinde pencereler), her katta geniş saçaklı çatı, tepede altın süs. `c` tabanın ortası. Tepe yüksekliğini döndürür.
func _jp_keep(c: Vector3, tiers: int, w: float, d: float) -> float:
	_jp_colors()
	var y := c.y
	var base_h := w * 0.32
	for k in 3:
		var f := 1.3 - k * 0.1
		_box(Vector3(w * f, base_h / 3.0, d * f), Vector3(c.x, y, c.z), "jp_stone" if k != 1 else "jp_stone_dark")
		y += base_h / 3.0
	var tw := w
	var td := d
	var th := w * 0.4
	for i in tiers:
		var top := i == tiers - 1
		_box(Vector3(tw, th, td), Vector3(c.x, y, c.z), "jp_plaster")
		_box(Vector3(tw + 0.012, th * 0.22, td + 0.012), Vector3(c.x, y + th * 0.78, c.z), "jp_wood")
		var win := Vector3(tw * 0.16, th * 0.24, 0.012)
		for sx: float in [-0.25, 0.25]:
			_box(win, Vector3(c.x + sx * tw, y + th * 0.38, c.z + td / 2.0), "jp_wood")
			_box(Vector3(0.012, win.y, td * 0.16), Vector3(c.x + tw / 2.0, y + th * 0.38, c.z + sx * td), "jp_wood")
		var rise := th * (0.75 if top else 0.42)
		_jp_roof(tw * 1.42, td * 1.42, rise, y + th, Vector3(c.x, 0, c.z))
		if top:
			var ridge := absf(tw - td) / 2.0 * 1.42
			var along_x := tw >= td
			for sgn: float in [-1.0, 1.0]:
				var off := Vector3(sgn * ridge, 0, 0) if along_x else Vector3(0, 0, sgn * ridge)
				_box(Vector3(0.035, 0.06, 0.035), Vector3(c.x, y + th + rise - 0.02, c.z) + off, "jp_gold")
			return y + th + rise
		y += th + rise * 0.35
		tw *= 0.74
		td *= 0.74
		th *= 0.9
	return y


## Köşe kulesi (yagura): taş temel, iki katlı beyaz kule, geniş saçaklı çatılar.
func _jp_yagura(p: Vector3, h: float, s: float) -> void:
	_jp_colors()
	_box(Vector3(s * 1.25, h * 0.25, s * 1.25), p, "jp_stone")
	var y := p.y + h * 0.25
	_box(Vector3(s, h * 0.42, s), Vector3(p.x, y, p.z), "jp_plaster")
	_box(Vector3(s + 0.01, h * 0.08, s + 0.01), Vector3(p.x, y + h * 0.34, p.z), "jp_wood")
	_jp_roof(s * 1.5, s * 1.5, s * 0.32, y + h * 0.42, Vector3(p.x, 0, p.z))
	var y2 := y + h * 0.42 + s * 0.12
	_box(Vector3(s * 0.62, h * 0.26, s * 0.62), Vector3(p.x, y2, p.z), "jp_plaster")
	_jp_roof(s * 1.0, s * 1.0, s * 0.42, y2 + h * 0.26, Vector3(p.x, 0, p.z))


## Kale suru parçası: eğimli görünen taş temel (ishigaki), üstünde beyaz sıvalı duvar ve koyu kiremit başlık.
func _jp_wall(p0: Vector3, p1: Vector3, stone_h: float, depth: float = 0.2) -> void:
	_jp_colors()
	var length := p0.distance_to(p1) + 0.04
	var yaw := atan2(-(p1.z - p0.z), p1.x - p0.x)
	var mid := (p0 + p1) / 2.0
	for piece: Array in [[Vector3(length, stone_h * 0.55, depth), mid, "jp_stone"],
			[Vector3(length, stone_h * 0.45, depth * 0.82), mid + Vector3(0, stone_h * 0.55, 0), "jp_stone_dark"],
			[Vector3(length, 0.12, depth * 0.45), mid + Vector3(0, stone_h, 0), "jp_plaster"],
			[Vector3(length, 0.035, depth * 0.7), mid + Vector3(0, stone_h + 0.12, 0), "jp_roof"]]:
		var part := _part(_model, piece[0], piece[1], _material(piece[2]))
		part.rotation.y = yaw


## Torii: iki kırmızı direk, üstte uçları taşan koyu kasagi ve kırmızı kiriş, aradaki nuki.
func _torii(p: Vector3, h: float, w: float, along_x: bool = true) -> void:
	_jp_colors()
	var axis := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var post := w * 0.08
	for sgn: float in [-1.0, 1.0]:
		_cylinder(p + axis * sgn * w / 2.0, post / 2.0, h, "jp_red", 6)
	var beam := Vector3(w * 1.35, post * 0.8, post * 1.2) if along_x else Vector3(post * 1.2, post * 0.8, w * 1.35)
	_box(beam, p + Vector3(0, h - post * 0.2, 0), "jp_red")
	var cap := Vector3(w * 1.5, post * 0.6, post * 1.4) if along_x else Vector3(post * 1.4, post * 0.6, w * 1.5)
	_box(cap, p + Vector3(0, h + post * 0.6, 0), "jp_wood")
	var nuki := Vector3(w * 1.12, post * 0.55, post) if along_x else Vector3(post, post * 0.55, w * 1.12)
	_box(nuki, p + Vector3(0, h * 0.72, 0), "jp_red")


## Pagoda: kırmızı ahşap katlar, her katta geniş çatı, tepede altın direk (sorin).
func _pagoda(p: Vector3, stories: int, s: float) -> float:
	_jp_colors()
	_box(Vector3(s * 1.3, s * 0.18, s * 1.3), p, "jp_stone")
	var y := p.y + s * 0.18
	var w := s
	for i in stories:
		var h := s * 0.55
		_box(Vector3(w, h, w), Vector3(p.x, y, p.z), "jp_red")
		_jp_roof(w * 1.7, w * 1.7, w * 0.3, y + h, Vector3(p.x, 0, p.z))
		y += h + w * 0.18
		w *= 0.86
	_cylinder(Vector3(p.x, y - s * 0.1, p.z), s * 0.05, s * 0.9, "jp_gold", 6)
	return y + s * 0.8


## Machiya (kasaba evi): alt kat koyu ahşap, üst kat beyaz sıva, koyu kiremit beşik çatı.
func _machiya(p: Vector3, w: float, d: float, h: float, along_x: bool) -> void:
	_jp_colors()
	_box(Vector3(w, h * 0.55, d), p, "jp_wood")
	_box(Vector3(w * 0.98, h * 0.45, d * 0.98), p + Vector3(0, h * 0.55, 0), "jp_plaster")
	_gable(w * 1.22, d * 1.22, h * 0.45, p.y + h, Vector3(p.x, 0, p.z), not along_x, "jp_roof", "jp_plaster")
