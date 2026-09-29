extends Node3D
## Yer tutucu harita karesi: arazi levhası (türüne göre renk ve yükseklik; ormanda ağaçlar)
## ve varsa üzerindeki yerin işareti (köy, eşkıya obası, vaha, ilhaklı vaha) + etiket.
## Görsel sözleşme için building_block.gd'ye bakınız (apply_visual).
## info'da ek olarak: x, y, terrain, tile_size, site_kind ("camp" | "oasis" | "home" | "adventure" | ""),
## site_level, site_color, annexed, label. params: terrain_colors, terrain_heights, camp_color,
## home_color, annexed_color, tree_color, adventure_color

const GAP := 0.12
const LABEL_GAP := 1.1

@export var selected_color: Color = Color("#F2C94C")

var _tile_material := StandardMaterial3D.new()
var _marker_material := StandardMaterial3D.new()
var _accent_material := StandardMaterial3D.new()
var _tree_material := StandardMaterial3D.new()
var _built_key := ""
var _top := 0.3
var _base_color: Color

@onready var _tile: MeshInstance3D = $Tile
@onready var _decor: Node3D = $Decor
@onready var _label: Label3D = $Label
@onready var _shape: CollisionShape3D = $Body/Shape


func _ready() -> void:
	_tile.material_override = _tile_material
	_shape.shape = BoxShape3D.new()


func apply_visual(info: Dictionary) -> void:
	var params: Dictionary = info.get("params", {})
	var terrain := str(info.get("terrain", ""))
	var size := float(info.get("tile_size", 4.0))
	var kind := str(info.get("site_kind", ""))
	var colors: Dictionary = params.get("terrain_colors", {})
	var heights: Dictionary = params.get("terrain_heights", {})
	_base_color = Color.from_string(str(colors.get(terrain, "")), Color("#A9C28A"))
	_top = float(heights.get(terrain, 0.3))

	var key := "%s|%s|%s|%s|%s|%s" % [terrain, size, kind, info.get("site_level", 0), info.get("annexed", false),
			info.get("site_color", "")]
	if key != _built_key:
		_built_key = key
		_rebuild(info, params, terrain, size, kind)

	var selected: bool = info.get("selected", false)
	_tile_material.albedo_color = selected_color if selected else _base_color
	var text := str(info.get("label", ""))
	_label.visible = not text.is_empty()
	_label.text = text
	_label.modulate = selected_color if selected else Color.WHITE


func _rebuild(info: Dictionary, params: Dictionary, terrain: String, size: float, kind: String) -> void:
	for child in _decor.get_children():
		child.queue_free()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size - GAP, _top, size - GAP)
	_tile.mesh = mesh
	_tile.position.y = _top / 2.0
	var marker_top := _top

	if terrain == "forest":
		_tree_material.albedo_color = Color.from_string(str(params.get("tree_color", "")), Color("#3F6B45"))
		var x: int = info.get("x", 0)
		var y: int = info.get("y", 0)
		for i in 3:
			var ox := (SeededRandom.hash2(x, y, 11 + i) - 0.5) * size * 0.6
			var oz := (SeededRandom.hash2(x, y, 23 + i) - 0.5) * size * 0.6
			var h := 0.9 + SeededRandom.hash2(x, y, 37 + i) * 0.6
			_add_cone(Vector3(ox, _top, oz), 0.45, h, _tree_material)

	match kind:
		"home":
			_marker_material.albedo_color = Color.from_string(str(params.get("home_color", "")), Color("#1F4E9C"))
			_add_box(Vector3(-0.5, _top, -0.4), Vector3(1.0, 1.1, 1.0), _marker_material)
			_add_box(Vector3(0.6, _top, 0.3), Vector3(0.9, 0.8, 0.9), _marker_material)
			_add_box(Vector3(-0.3, _top, 0.8), Vector3(0.8, 0.6, 0.8), _marker_material)
			marker_top = _top + 1.1
		"camp":
			_marker_material.albedo_color = Color.from_string(str(params.get("camp_color", "")), Color("#B8332E"))
			var level: int = info.get("site_level", 1)
			_add_cone(Vector3(0, _top, 0), 0.9 + 0.12 * level, 0.9 + 0.25 * level, _marker_material)
			marker_top = _top + 0.9 + 0.25 * level
		"oasis":
			_marker_material.albedo_color = Color.from_string(str(info.get("site_color", "")), Color("#178A8A"))
			var pond := CylinderMesh.new()
			pond.top_radius = 1.1
			pond.bottom_radius = 1.1
			pond.height = 0.12
			_add_mesh(pond, Vector3(0, _top + 0.06, 0), _marker_material)
			if info.get("annexed", false):
				_accent_material.albedo_color = Color.from_string(str(params.get("annexed_color", "")), Color("#2F7D4E"))
				_add_box(Vector3(1.2, _top, -1.2), Vector3(0.08, 1.4, 0.08), _accent_material)
				_add_box(Vector3(1.45, _top + 1.0, -1.2), Vector3(0.5, 0.35, 0.05), _accent_material)
				marker_top = _top + 1.4
			else:
				marker_top = _top + 0.3
		"adventure":
			# Sandık + işaret direği.
			_marker_material.albedo_color = Color.from_string(str(params.get("adventure_color", "")), Color("#D98E04"))
			_add_box(Vector3(0, _top, 0), Vector3(1.0, 0.6, 0.7), _marker_material)
			_add_box(Vector3(0.9, _top, -0.6), Vector3(0.08, 1.5, 0.08), _marker_material)
			_add_box(Vector3(1.15, _top + 1.1, -0.6), Vector3(0.5, 0.35, 0.05), _marker_material)
			marker_top = _top + 1.5

	(_shape.shape as BoxShape3D).size = Vector3(size, marker_top + 0.2, size)
	_shape.position.y = (marker_top + 0.2) / 2.0
	_label.position.y = marker_top + LABEL_GAP


func _add_box(bottom_center: Vector3, box_size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	_add_mesh(mesh, bottom_center + Vector3(0, box_size.y / 2.0, 0), material)


func _add_cone(bottom_center: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	_add_mesh(mesh, bottom_center + Vector3(0, height / 2.0, 0), material)


func _add_mesh(mesh: Mesh, center: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = center
	_decor.add_child(instance)
