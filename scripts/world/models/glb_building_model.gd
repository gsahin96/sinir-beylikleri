class_name GlbBuildingModel
extends BuildingModel
## Blender .glb bina modellerinin BuildingModel uyumlu genel sarmalayıcısı.
## visuals.json › params üzerinden okudukları:
##   - glb: sahne yolu (ör. "res://assets/models/osmanli/konak_1.glb")
##   - textures: paylaşımlı doku klasörü (ör. "res://assets/models/osmanli/textures")
##   - smoke_strength: isteğe bağlı baca dumanı çarpanı (varsayılan 0.95)
##   - night_light_at / night_light_range: isteğe bağlı gece ışığı konumu/erimi
##
## .glb içindeki özel düğüm ve malzeme adları:
##   - Chimney_* : baca ağzına Ambience.smoke bağlar
##   - NightLight_* : params.night_light_at verilmemişse gece nokta ışığını buraya koyar
##   - SpinX_ / SpinY_ / SpinZ_* : dönen parçalar (değirmen, su çarkı)
##   - WindowGlass / Glass / Lamp / Lantern / Ember : NightLights ile geceleri parlar

const DEFAULT_NIGHT_LIGHT_AT := Vector3(1.25, 1.0, 1.25)
const DEFAULT_NIGHT_LIGHT_RANGE := 3.4

const GLOW_MATERIAL_KEYS: PackedStringArray = ["windowglass", "glass", "lamp", "lantern", "ember"]
const MATERIAL_TEXTURES := {
	"stonewall": {"albedo": "stone_wall.png", "normal": "stone_normal.png", "normal_scale": 0.65, "roughness": 0.90},
	"cobble": {"albedo": "cobble.png", "normal": "cobble_normal.png", "normal_scale": 0.55, "roughness": 0.92},
	"plaster": {"albedo": "plaster.png", "normal": "plaster_normal.png", "normal_scale": 0.30, "roughness": 0.92},
	"timber": {"albedo": "timber.png", "normal": "timber_normal.png", "normal_scale": 0.45, "roughness": 0.85},
	"izniktile": {"albedo": "iznik_tile.png", "roughness": 0.42},
	"rooftile": {"albedo": "roof_tiles.png", "normal": "roof_normal.png", "normal_scale": 0.72, "roughness": 0.84},
}

## Aynı klasördeki dokular tüm bina örnekleri arasında bellekte paylaşılır.
static var _texture_cache: Dictionary[String, Texture2D] = {}

var _glb_path := ""
var _loaded_glb_path := ""
var _textures_dir := ""
var _smoke_strength := 0.95
var _has_explicit_night_light_at := false
var _glb_root: Node3D = null
## Seçim parıltısı alacak örneğe özgü malzemeler (BuildingModel._materials paletine karışmaz).
var _glb_materials: Array[StandardMaterial3D] = []


func _init() -> void:
	# Dokulu .glb mesh'lerini vertex-color tek meshe birleştirmeyi ve 2 yüz aynalamayı kapat.
	_bake_static = false
	_mirror_facades = false
	_animated_water = false
	_night_light_at = DEFAULT_NIGHT_LIGHT_AT
	_night_light_range = DEFAULT_NIGHT_LIGHT_RANGE


func _ensure_nodes() -> void:
	if _model != null:
		return
	_plot = get_node("Plot") as MeshInstance3D
	_model = get_node("Model") as Node3D
	_scaffold = get_node("Scaffold") as Node3D
	_label = get_node("Label") as Label3D
	_shape = get_node("Body/Shape") as CollisionShape3D
	if _plot != null:
		_attach_plot()   # dokulu arsa (§4.69); önceden katmansız kalıyor, koyu lekeli görünüyordu
		_rebuild_plot()


func glb_materials() -> Array[StandardMaterial3D]:
	return _glb_materials


func glb_root() -> Node3D:
	return _glb_root


func apply_visual(info: Dictionary) -> void:
	_ensure_nodes()
	var params: Dictionary = info.get("params", {})
	var next_glb := str(params.get("glb", ""))
	var next_textures := str(params.get("textures", ""))
	_smoke_strength = float(params.get("smoke_strength", 0.95))

	_night_light_range = float(params.get("night_light_range", DEFAULT_NIGHT_LIGHT_RANGE))
	_has_explicit_night_light_at = false
	var nl_at: Variant = params.get("night_light_at", null)
	if nl_at is Array and (nl_at as Array).size() >= 3:
		var arr := nl_at as Array
		_night_light_at = Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
		_has_explicit_night_light_at = true

	if next_glb != _glb_path or next_textures != _textures_dir:
		_glb_path = next_glb
		_textures_dir = next_textures
		_built_stage = -1

	super.apply_visual(info)

	var selected := bool(info.get("selected", false))
	for mat: StandardMaterial3D in _glb_materials:
		mat.emission_enabled = selected
		mat.emission = selected_color
		mat.emission_energy_multiplier = EMISSION_ENERGY


func _build_stage(_stage: int, y: float) -> void:
	_glb_materials.clear()
	_glb_root = null
	_loaded_glb_path = _glb_path
	if not _has_explicit_night_light_at:
		_night_light_at = DEFAULT_NIGHT_LIGHT_AT

	if _glb_path.is_empty() or not ResourceLoader.exists(_glb_path):
		push_error("[GlbBuildingModel] .glb bulunamadı: %s" % _glb_path)
		_top = 2.0
		return

	var packed := load(_glb_path) as PackedScene
	if packed == null:
		push_error("[GlbBuildingModel] .glb PackedScene yüklenemedi: %s" % _glb_path)
		_top = 2.0
		return

	var glb_root := packed.instantiate() as Node3D
	if glb_root == null:
		push_error("[GlbBuildingModel] .glb Node3D değil: %s" % _glb_path)
		_top = 2.0
		return

	glb_root.name = "GlbRoot"
	glb_root.position.y = y
	_model.add_child(glb_root)
	_glb_root = glb_root

	var bounds := {"max_y": 0.0}
	_setup_subtree(glb_root, glb_root, Transform3D.IDENTITY, y, bounds)
	_top = maxf(float(bounds["max_y"]), 1.0)


func _setup_subtree(node: Node, glb_root: Node3D, xf_from_root: Transform3D, ground_y: float, bounds: Dictionary) -> void:
	var n3d := node as Node3D
	var cur_xf := xf_from_root
	if n3d != null and node != glb_root:
		cur_xf = xf_from_root * n3d.transform

	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		_configure_mesh(mi, cur_xf, bounds)
	elif n3d != null and node != glb_root:
		var lower_name := n3d.name.to_lower()
		if lower_name.begins_with("chimney"):
			_smoke(Vector3(0.0, ground_y, 0.0) + cur_xf.origin, _smoke_strength)
		elif lower_name.begins_with("nightlight") and not _has_explicit_night_light_at:
			_night_light_at = cur_xf.origin
		elif n3d.name.begins_with("SpinX_"):
			_spinners.append([n3d, Vector3.RIGHT, 0.7])
		elif n3d.name.begins_with("SpinY_"):
			_spinners.append([n3d, Vector3.UP, 0.7])
		elif n3d.name.begins_with("SpinZ_"):
			_spinners.append([n3d, Vector3.BACK, 0.7])

	for child: Node in node.get_children():
		_setup_subtree(child, glb_root, cur_xf, ground_y, bounds)


func _configure_mesh(mi: MeshInstance3D, xf_from_root: Transform3D, bounds: Dictionary) -> void:
	var mesh := mi.mesh
	var aabb := mesh.get_aabb()
	for corner_idx: int in 8:
		var pt := xf_from_root * aabb.get_endpoint(corner_idx)
		if pt.y > float(bounds["max_y"]):
			bounds["max_y"] = pt.y

	for surface: int in mesh.get_surface_count():
		var src := mi.get_active_material(surface)
		var mat := (src.duplicate() as StandardMaterial3D) if src is StandardMaterial3D else StandardMaterial3D.new()
		if (mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR) != 0:
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = false

		var base_name := mat.resource_name.get_slice(".", 0).to_lower()
		if base_name.is_empty():
			base_name = mi.name.get_slice(".", 0).to_lower()

		if base_name in GLOW_MATERIAL_KEYS:
			NightLights.register(mat)
		else:
			_apply_shared_textures(mat, base_name)
			_glb_materials.append(mat)

		mi.set_surface_override_material(surface, mat)


func _apply_shared_textures(mat: StandardMaterial3D, base_name: String) -> void:
	if _textures_dir.is_empty() or not MATERIAL_TEXTURES.has(base_name):
		return
	var spec: Dictionary = MATERIAL_TEXTURES[base_name]
	var albedo_tex := _load_shared_texture(str(spec.get("albedo", "")))
	if albedo_tex != null:
		mat.albedo_texture = albedo_tex
		mat.albedo_color = Color.WHITE
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var normal_file := str(spec.get("normal", ""))
	if not normal_file.is_empty():
		var normal_tex := _load_shared_texture(normal_file)
		if normal_tex != null:
			mat.normal_enabled = true
			mat.normal_texture = normal_tex
			mat.normal_scale = float(spec.get("normal_scale", 0.6))
	if spec.has("roughness"):
		mat.roughness = float(spec["roughness"])


func _load_shared_texture(filename: String) -> Texture2D:
	if filename.is_empty() or _textures_dir.is_empty():
		return null
	var full_path := _textures_dir.path_join(filename)
	if _texture_cache.has(full_path):
		return _texture_cache[full_path]
	if not ResourceLoader.exists(full_path):
		push_warning("[GlbBuildingModel] Paylaşımlı doku yok: %s" % full_path)
		return null
	var tex := load(full_path) as Texture2D
	if tex != null:
		_texture_cache[full_path] = tex
	return tex
