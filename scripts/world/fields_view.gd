extends EntityView
## Araziler görünümü: köy altıgeninin çevresinde halka halinde kaynak alanları.
## Alanların sahneleri visuals.json'dan (alan türü kimliğiyle), yerleşim fields_layout.json'dan gelir.
## Ortadaki köy altıgenine tıklamak Köy görünümüne geçer. Varlık kimliği alan sırasıdır ("0".."17").

const VILLAGE_HEX_ID := "village"

@export var ground_color: Color = Color("#6E8B4E")
@export var ground_border_color: Color = Color("#4E6638")
@export var village_hex_color: Color = Color("#1F4E9C")

var _village_label: Label3D


func _ready() -> void:
	super()
	EventBus.field_level_changed.connect(func(index: int, _level: int) -> void: _refresh(str(index)))
	EventBus.village_renamed.connect(_update_village_label)


func _selection_kind() -> String:
	return "field"


func _entity_ids() -> Array[String]:
	var ids: Array[String] = []
	for i in GameData.db.fields.layout.size():
		ids.append(str(i))
	return ids


func _entity_position(id: String) -> Vector3:
	var layout := GameData.db.fields_layout
	var hexes := HexLayout.rings(layout.rings)
	var p := HexLayout.to_world(hexes[int(id)], layout.hex_radius() * layout.spacing)
	return Vector3(p.x, 0.0, p.y)


func _visual_entity(id: String) -> String:
	return GameData.db.fields.layout[int(id)]


func _entity_level(id: String) -> int:
	return GameState.data.field_levels[int(id)]


func _entity_info(id: String) -> Dictionary:
	var index := int(id)
	var db := GameState.db
	var job := GameState.data.job_in(GameStateData.SLOT_FIELD)
	var constructing := job != null and job.field_index == index
	var info := {
		"name": Construction.field_type(db, index).name,
		"max_level": db.fields.max_level,
		"hex_radius": db.fields_layout.hex_radius(),
		"under_construction": constructing,
	}
	if constructing:
		info["target_level"] = job.to_level
	return info


func _request_upgrade(id: String) -> void:
	GameState.request_upgrade_field(int(id))


func _on_entity_clicked(id: String) -> void:
	if id == VILLAGE_HEX_ID:
		EventBus.view_requested.emit("village")
	else:
		select(id)


func _rebuild() -> void:
	super()
	_update_village_label()


func _update_village_label() -> void:
	if _village_label != null and GameState.is_running():
		_village_label.text = "%s\nKöye gir" % GameState.data.village_name


func _build_static() -> void:
	var layout := GameData.db.fields_layout
	var radius := layout.hex_radius()
	var cell := radius * layout.spacing
	# Zemin: tüm halkaları ve payı kapsayan büyük altıgen.
	var ground_radius := cell * sqrt(3.0) * layout.rings + radius + layout.ground_margin
	_add_hex(Vector3.ZERO, ground_radius + 2.0, 0.2, ground_border_color, -0.2)
	_add_hex(Vector3.ZERO, ground_radius, 0.2, ground_color, -0.18)
	camera.pan_bounds = Rect2(-ground_radius, -ground_radius, ground_radius * 2.0, ground_radius * 2.0)

	# Ortadaki köy altıgeni (tıklanınca Köy görünümüne geçer).
	var village := Node3D.new()
	village.name = "VillageHex"
	village.set_meta(META_ENTITY_ID, VILLAGE_HEX_ID)
	_static_root.add_child(village)
	var hex := _add_hex(Vector3.ZERO, radius, 0.6, village_hex_color, 0.6)
	hex.reparent(village)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = (hex.mesh as CylinderMesh).create_convex_shape()
	shape.position = hex.position
	body.add_child(shape)
	village.add_child(body)
	_village_label = Label3D.new()
	_village_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_village_label.no_depth_test = true
	_village_label.pixel_size = 0.008
	_village_label.font_size = 56
	_village_label.outline_size = 14
	_village_label.render_priority = 10
	_village_label.outline_render_priority = 9
	_village_label.outline_modulate = Color(0.08, 0.1, 0.16, 0.9)
	_village_label.position.y = 1.4
	_village_label.text = "Köy"
	village.add_child(_village_label)


## Sivri tepeli bir altıgen prizma ekler (tepe yüzeyi y = top_y).
func _add_hex(center: Vector3, radius: float, height: float, color: Color, top_y: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 1
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = Vector3(center.x, top_y - height / 2.0, center.z)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_static_root.add_child(instance)
	return instance
