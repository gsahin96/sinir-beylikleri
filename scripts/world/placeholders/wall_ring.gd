extends Node3D
## Yer tutucu sur: köyün çevresinde elips biçiminde duvar parçaları ve kuleler.
## Seviye 0'da yalnızca alçak, kesikli bir temel çizgisi görünür; seviye arttıkça yükselir.
## Görsel sözleşme için building_block.gd'ye bakınız (apply_visual).
##
## params: color, radius_x, radius_z, segments, towers

@export var thickness: float = 0.6
@export var base_height: float = 0.9
@export var height_per_level: float = 0.25
@export var foundation_height: float = 0.15
@export var tower_size: float = 1.3
@export var tower_extra_height: float = 0.9
@export var selected_color: Color = Color("#F2C94C")
@export var default_color: Color = Color("#8E8778")

const LABEL_GAP := 1.0

var _material := StandardMaterial3D.new()
var _ghost_material := StandardMaterial3D.new()
var _pulse_time := 0.0
## Parçalar yalnızca biçim değişince yeniden kurulur.
var _built_key := ""

@onready var _parts: Node3D = $Parts
@onready var _label: Label3D = $Label


func _ready() -> void:
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	set_process(false)


func apply_visual(info: Dictionary) -> void:
	var level: int = info.get("level", 0)
	var params: Dictionary = info.get("params", {})
	var selected: bool = info.get("selected", false)
	var constructing: bool = info.get("under_construction", false)
	var radius_x := float(params.get("radius_x", 16.0))
	var radius_z := float(params.get("radius_z", 12.0))
	var segments := maxi(8, int(params.get("segments", 32)))
	var towers := maxi(0, int(params.get("towers", 8)))
	var height := foundation_height if level == 0 else base_height + height_per_level * (level - 1)

	var key := "%d|%s|%s|%d|%d|%s" % [level, radius_x, radius_z, segments, towers, constructing]
	if key != _built_key:
		_built_key = key
		_rebuild(level, radius_x, radius_z, segments, towers, height, constructing)

	var base_color := Color.from_string(str(params.get("color", "")), default_color)
	_material.albedo_color = selected_color if selected else (base_color if level > 0 else base_color.darkened(0.2))
	set_process(constructing)

	var status := "inşa edilmedi" if level == 0 else "Seviye %d" % level
	if constructing:
		status = "Seviye %d → %d" % [level, info.get("target_level", level + 1)]
	_label.text = "%s · %s" % [info.get("name", "Sur"), status]
	_label.position = Vector3(0, height + tower_extra_height + LABEL_GAP, -radius_z)
	_label.modulate = selected_color if selected else Color.WHITE


func _rebuild(level: int, radius_x: float, radius_z: float, segments: int, towers: int,
		height: float, constructing: bool) -> void:
	for child in _parts.get_children():
		child.queue_free()

	var points: Array[Vector3] = []
	for i in segments:
		var a := TAU * i / segments
		points.append(Vector3(radius_x * cos(a), 0.0, radius_z * sin(a)))

	for i in segments:
		# Seviye 0'da kesikli temel: her ikinci parça atlanır.
		if level == 0 and i % 2 == 1:
			continue
		var p0 := points[i]
		var p1 := points[(i + 1) % segments]
		var length := p0.distance_to(p1) + (thickness * 0.5 if level > 0 else 0.0)
		_add_box((p0 + p1) / 2.0, Vector3(length, height, thickness), atan2(-(p1.z - p0.z), p1.x - p0.x), _material)
		if constructing:
			var ghost_height := base_height + height_per_level * level
			_add_box((p0 + p1) / 2.0, Vector3(length + 0.05, ghost_height, thickness + 0.1),
					atan2(-(p1.z - p0.z), p1.x - p0.x), _ghost_material, false)

	if level > 0:
		for i in towers:
			var a := TAU * (i + 0.5) / towers
			var p := Vector3(radius_x * cos(a), 0.0, radius_z * sin(a))
			_add_box(p, Vector3(tower_size, height + tower_extra_height, tower_size), 0.0, _material)


## Zemine oturan bir kutu ekler; `pickable` ise tıklanabilir çarpışma şekli de ekler.
func _add_box(center: Vector3, size: Vector3, yaw: float, material: Material, pickable: bool = true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = Transform3D(Basis(Vector3.UP, yaw), center + Vector3(0, size.y / 2.0, 0))
	if not pickable:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parts.add_child(instance)
	if pickable:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		# Alçak temel de rahat tıklanabilsin diye çarpışma kutusu en az 1 m yüksek.
		box.size = Vector3(size.x, maxf(size.y, 1.0), size.z + 0.4)
		shape.shape = box
		body.add_child(shape)
		body.transform = Transform3D(Basis(Vector3.UP, yaw), center + Vector3(0, box.size.y / 2.0, 0))
		_parts.add_child(body)


func _process(delta: float) -> void:
	_pulse_time += delta
	_ghost_material.albedo_color = Color(1, 1, 1, 0.15 + 0.1 * sin(_pulse_time * 3.0))
