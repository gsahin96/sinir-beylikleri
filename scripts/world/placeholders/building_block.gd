extends Node3D
## Yer tutucu bina: arsa + seviyeye göre yüksekliği ve rengi değişen blok + etiket.
##
## Görsel sözleşme (tüm bina sahneleri bunu uygular, gerçek modeller dahil):
##   apply_visual(info: Dictionary) -> void
##   info: {id, name, level, max_level, params, selected, under_construction, target_level}
## Seçilebilmek için sahnede bir CollisionObject3D (ör. StaticBody3D) bulunmalıdır.

@export var plot_size: float = 4.0
@export var block_size: float = 3.0
@export var base_height: float = 0.8
@export var height_per_level: float = 0.45
@export var plot_color: Color = Color("#8A7F66")
@export var selected_color: Color = Color("#F2C94C")
@export var default_color: Color = Color("#9A8F7A")

const PLOT_THICKNESS := 0.12
const LABEL_GAP := 0.9

var _plot_material := StandardMaterial3D.new()
var _block_material := StandardMaterial3D.new()
var _ghost_material := StandardMaterial3D.new()
var _block_mesh := BoxMesh.new()
var _ghost_mesh := BoxMesh.new()
var _pulse_time := 0.0

@onready var _plot: MeshInstance3D = $Plot
@onready var _block: MeshInstance3D = $Block
@onready var _ghost: MeshInstance3D = $Ghost
@onready var _label: Label3D = $Label
@onready var _shape: CollisionShape3D = $Body/Shape


func _ready() -> void:
	var plot_mesh := BoxMesh.new()
	plot_mesh.size = Vector3(plot_size, PLOT_THICKNESS, plot_size)
	_plot.mesh = plot_mesh
	_plot.position.y = PLOT_THICKNESS / 2.0
	_plot.material_override = _plot_material
	_block.mesh = _block_mesh
	_block.material_override = _block_material
	_ghost.mesh = _ghost_mesh
	_ghost.material_override = _ghost_material
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shape.shape = BoxShape3D.new()
	set_process(false)


func apply_visual(info: Dictionary) -> void:
	var level: int = info.get("level", 0)
	var max_level: int = maxi(1, info.get("max_level", 10))
	var params: Dictionary = info.get("params", {})
	var selected: bool = info.get("selected", false)
	var constructing := bool(info.get("under_construction", false))
	var base_color := Color.from_string(str(params.get("color", "")), default_color)

	# Blok: seviye 0'da yok (boş arsa); seviye arttıkça yükselir ve rengi koyulaşır.
	var height := _height_for(level)
	_block.visible = level > 0
	_block_mesh.size = Vector3(block_size, height, block_size)
	_block.position.y = PLOT_THICKNESS + height / 2.0
	_block_material.albedo_color = base_color.lerp(Color.WHITE, 0.45 * (1.0 - float(level) / max_level))
	_block_material.emission_enabled = selected
	_block_material.emission = selected_color
	_block_material.emission_energy_multiplier = 0.25

	_plot_material.albedo_color = selected_color if selected else (plot_color if level > 0 else plot_color.lightened(0.25))

	# İnşaat: bir sonraki seviyenin yarı saydam hayaleti.
	var target_height := _height_for(int(info.get("target_level", level + 1)))
	_ghost.visible = constructing
	_ghost_mesh.size = Vector3(block_size + 0.1, target_height, block_size + 0.1)
	_ghost.position.y = PLOT_THICKNESS + target_height / 2.0
	set_process(constructing)

	var top := maxf(height if level > 0 else 0.0, target_height if constructing else 0.0)
	(_shape.shape as BoxShape3D).size = Vector3(plot_size, PLOT_THICKNESS + top, plot_size)
	_shape.position.y = (PLOT_THICKNESS + top) / 2.0

	var status := "Boş arsa" if level == 0 else "Seviye %d" % level
	if constructing:
		status = "Seviye %d → %d" % [level, info.get("target_level", level + 1)]
	_label.text = "%s\n%s" % [info.get("name", ""), status]
	_label.position.y = PLOT_THICKNESS + top + LABEL_GAP
	_label.modulate = selected_color if selected else Color.WHITE


func _height_for(level: int) -> float:
	return base_height + height_per_level * maxi(level - 1, 0)


func _process(delta: float) -> void:
	_pulse_time += delta
	_ghost_material.albedo_color = Color(1, 1, 1, 0.18 + 0.12 * sin(_pulse_time * 3.0))
