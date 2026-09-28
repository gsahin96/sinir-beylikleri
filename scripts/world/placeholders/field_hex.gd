extends Node3D
## Yer tutucu kaynak alanı: kaynak renginde altıgen taban + seviyeye göre yükselen iç altıgen + etiket.
## Görsel sözleşme için building_block.gd'ye bakınız (apply_visual).
## info'da ek olarak `hex_radius` (merkezden köşeye, metre) gelir. params: color

@export var base_height: float = 0.3
@export var core_ratio: float = 0.55
@export var core_base_height: float = 0.2
@export var core_height_per_level: float = 0.22
@export var selected_color: Color = Color("#F2C94C")
@export var default_color: Color = Color("#9A8F7A")

const LABEL_GAP := 0.7

var _base_material := StandardMaterial3D.new()
var _core_material := StandardMaterial3D.new()
var _ghost_material := StandardMaterial3D.new()
var _base_mesh := CylinderMesh.new()
var _core_mesh := CylinderMesh.new()
var _ghost_mesh := CylinderMesh.new()
var _pulse_time := 0.0
var _shape_key := ""

@onready var _base: MeshInstance3D = $Base
@onready var _core: MeshInstance3D = $Core
@onready var _ghost: MeshInstance3D = $Ghost
@onready var _label: Label3D = $Label
@onready var _shape: CollisionShape3D = $Body/Shape


func _ready() -> void:
	for mesh: CylinderMesh in [_base_mesh, _core_mesh, _ghost_mesh]:
		mesh.radial_segments = 6
		mesh.rings = 1
	_base.mesh = _base_mesh
	_base.material_override = _base_material
	_core.mesh = _core_mesh
	_core.material_override = _core_material
	_ghost.mesh = _ghost_mesh
	_ghost.material_override = _ghost_material
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	set_process(false)


func apply_visual(info: Dictionary) -> void:
	var level: int = info.get("level", 0)
	var max_level: int = maxi(1, info.get("max_level", 10))
	var radius := float(info.get("hex_radius", 2.0))
	var selected: bool = info.get("selected", false)
	var constructing: bool = info.get("under_construction", false)
	var target_level: int = info.get("target_level", level + 1)
	var params: Dictionary = info.get("params", {})
	var color := Color.from_string(str(params.get("color", "")), default_color)

	# Taban: seviye 0'da soluk, seviye arttıkça kaynağın kendi rengine yaklaşır.
	_set_prism(_base, _base_mesh, radius, base_height, 0.0)
	_base_material.albedo_color = selected_color if selected \
			else color.lerp(Color.WHITE, 0.55 * (1.0 - float(level) / max_level))

	# İç altıgen: üretimin "yüksekliği".
	var core_height := _core_height(level)
	_core.visible = level > 0
	_set_prism(_core, _core_mesh, radius * core_ratio, core_height, base_height)
	_core_material.albedo_color = color.darkened(0.15)

	var target_height := _core_height(target_level)
	_ghost.visible = constructing
	_set_prism(_ghost, _ghost_mesh, radius * core_ratio + 0.08, target_height, base_height)
	set_process(constructing)

	var top := base_height + maxf(core_height if level > 0 else 0.0, target_height if constructing else 0.0)
	var key := "%s|%s" % [radius, top]
	if key != _shape_key:
		_shape_key = key
		var shape_mesh := CylinderMesh.new()
		shape_mesh.radial_segments = 6
		shape_mesh.rings = 1
		shape_mesh.top_radius = radius
		shape_mesh.bottom_radius = radius
		shape_mesh.height = top
		_shape.shape = shape_mesh.create_convex_shape()
		_shape.position.y = top / 2.0

	var status := "Seviye %d" % level
	if constructing:
		status = "Seviye %d → %d" % [level, target_level]
	_label.text = "%s\n%s" % [info.get("name", ""), status]
	_label.position.y = top + LABEL_GAP
	_label.modulate = selected_color if selected else Color.WHITE


func _core_height(level: int) -> float:
	return core_base_height + core_height_per_level * maxi(level - 1, 0)


## Altıgen prizmayı boyutlandırır; tabanı `bottom_y` yüksekliğinde oturur.
func _set_prism(node: MeshInstance3D, mesh: CylinderMesh, radius: float, height: float, bottom_y: float) -> void:
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	node.position.y = bottom_y + height / 2.0


func _process(delta: float) -> void:
	_pulse_time += delta
	_ghost_material.albedo_color = Color(1, 1, 1, 0.18 + 0.12 * sin(_pulse_time * 3.0))
