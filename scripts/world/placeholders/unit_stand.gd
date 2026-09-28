extends Node3D
## Yer tutucu birlik kürsüsü: platform + köydeki adet kadar figür (en fazla MAX_FIGURES) + etiket.
## Görsel sözleşme için building_block.gd'ye bakınız (apply_visual).
## info'da ek olarak: count, queued, training (şu an bu tür eğitiliyor), locked, lock_text,
## station_size (Vector2). params: color, figure ("infantry" | "cavalry" | "scout")

const MAX_FIGURES := 20
const COLUMNS := 5
const PLATFORM_HEIGHT := 0.2
const LABEL_GAP := 1.4

@export var platform_color: Color = Color("#8A7F66")
@export var locked_color: Color = Color("#8F8F8F")
@export var selected_color: Color = Color("#F2C94C")
@export var default_color: Color = Color("#2E5FA8")

var _platform_material := StandardMaterial3D.new()
var _figure_material := StandardMaterial3D.new()
var _dark_material := StandardMaterial3D.new()
var _ghost_material := StandardMaterial3D.new()
var _platform_mesh := BoxMesh.new()
var _figures_key := ""
var _pulse_time := 0.0

@onready var _platform: MeshInstance3D = $Platform
@onready var _figures: Node3D = $Figures
@onready var _label: Label3D = $Label
@onready var _shape: CollisionShape3D = $Body/Shape


func _ready() -> void:
	_platform.mesh = _platform_mesh
	_platform.material_override = _platform_material
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shape.shape = BoxShape3D.new()
	set_process(false)


func apply_visual(info: Dictionary) -> void:
	var size: Vector2 = info.get("station_size", Vector2(4, 3))
	var count: int = info.get("count", 0)
	var queued: int = info.get("queued", 0)
	var locked: bool = info.get("locked", false)
	var training: bool = info.get("training", false)
	var selected: bool = info.get("selected", false)
	var params: Dictionary = info.get("params", {})
	var color := Color.from_string(str(params.get("color", "")), default_color)
	var figure := str(params.get("figure", "infantry"))

	_platform_mesh.size = Vector3(size.x, PLATFORM_HEIGHT, size.y)
	_platform.position.y = PLATFORM_HEIGHT / 2.0
	_platform_material.albedo_color = selected_color if selected else (locked_color if locked else platform_color)
	_figure_material.albedo_color = color
	_dark_material.albedo_color = color.darkened(0.45)

	# Figürler yalnızca adet, tür veya kilit değişince yeniden kurulur.
	var shown := 0 if locked else mini(count, MAX_FIGURES)
	var key := "%d|%s|%s|%s|%s" % [shown, figure, locked, training, size]
	if key != _figures_key:
		_figures_key = key
		_rebuild_figures(shown, figure, size, locked, training)
	set_process(training)

	(_shape.shape as BoxShape3D).size = Vector3(size.x, 1.4, size.y)
	_shape.position.y = 0.7

	var status := str(count)
	if queued > 0:
		status += "  (+%d)" % queued
	if locked:
		status = "%s gerekli" % info.get("lock_text", "")
	_label.text = "%s · %s" % [info.get("name", ""), status]
	_label.position.y = PLATFORM_HEIGHT + LABEL_GAP
	_label.modulate = selected_color if selected else (Color(0.85, 0.85, 0.85) if locked else Color.WHITE)


func _rebuild_figures(shown: int, figure: String, size: Vector2, locked: bool, training: bool) -> void:
	for child in _figures.get_children():
		child.queue_free()
	var rows := ceili(MAX_FIGURES / float(COLUMNS))
	var step := Vector2(size.x / (COLUMNS + 0.5), size.y / (rows + 0.5))
	var slots := shown
	if locked or training:
		slots += 1  # kilitliyken örnek siluet, eğitimdeyken sıradaki birliğin hayaleti
	for i in mini(slots, MAX_FIGURES):
		var col := i % COLUMNS
		var row := floori(i / float(COLUMNS))
		var pos := Vector3((col - (COLUMNS - 1) / 2.0) * step.x, PLATFORM_HEIGHT, (row - (rows - 1) / 2.0) * step.y)
		var ghost := i >= shown
		_add_figure(pos, figure, _ghost_material if ghost else _figure_material, ghost)


## Tek bir figür: piyade kapsül; atlı = at gövdesi + binici; gözcü = ince kapsül.
func _add_figure(pos: Vector3, figure: String, material: Material, ghost: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	_figures.add_child(root)
	match figure:
		"cavalry":
			var horse := BoxMesh.new()
			horse.size = Vector3(0.28, 0.32, 0.62)
			_add_part(root, horse, Vector3(0, 0.26, 0), _ghost_material if ghost else _dark_material)
			var rider := CapsuleMesh.new()
			rider.radius = 0.11
			rider.height = 0.45
			_add_part(root, rider, Vector3(0, 0.62, 0), material)
		"scout":
			var body := CapsuleMesh.new()
			body.radius = 0.1
			body.height = 0.62
			_add_part(root, body, Vector3(0, 0.31, 0), material)
		_:
			var body := CapsuleMesh.new()
			body.radius = 0.15
			body.height = 0.7
			_add_part(root, body, Vector3(0, 0.35, 0), material)


func _add_part(parent: Node3D, mesh: Mesh, offset: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = offset
	parent.add_child(part)


func _process(delta: float) -> void:
	_pulse_time += delta
	_ghost_material.albedo_color = Color(1, 1, 1, 0.2 + 0.15 * sin(_pulse_time * 3.0))
