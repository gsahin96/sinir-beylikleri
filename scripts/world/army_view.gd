extends EntityView
## Ordu görünümü: talim alanında her oyuncu birimi için bir kürsü (köydeki adet kadar figür)
## ve dekor binalar (Kışla). Birliğe tıklamak seçer (eğitim seçim panelinden yapılır);
## dekor binaya tıklamak Köy görünümüne geçip o binayı seçer.
## Kimlikler: birlik kimliği ("mizrakci") veya "building:<bina kimliği>".

const BUILDING_PREFIX := "building:"

@export var ground_color: Color = Color("#6E8B4E")
@export var ground_border_color: Color = Color("#4E6638")
@export var parade_color: Color = Color("#C9B98F")
@export var ground_border: float = 3.0


func _ready() -> void:
	super()
	EventBus.troops_changed.connect(_refresh_all)
	EventBus.training_changed.connect(_refresh_all)
	EventBus.building_level_changed.connect(func(_building_id: String, _level: int) -> void: _refresh_all())


func _selection_kind() -> String:
	return "unit"


func _entity_ids() -> Array[String]:
	var ids: Array[String] = GameData.db.unit_ids.duplicate()
	for building_id: String in GameData.db.army_layout.buildings:
		ids.append(BUILDING_PREFIX + building_id)
	return ids


func _entity_position(id: String) -> Vector3:
	var layout := GameData.db.army_layout
	var p: Vector2 = layout.buildings.get(_building_of(id), Vector2.ZERO) if _is_building(id) \
			else layout.stations.get(id, Vector2.ZERO)
	return Vector3(p.x, 0.0, p.y)


func _visual_entity(id: String) -> String:
	return _building_of(id) if _is_building(id) else id


func _entity_level(id: String) -> int:
	return GameState.data.building_level(_building_of(id)) if _is_building(id) else 0


func _entity_info(id: String) -> Dictionary:
	var db := GameState.db
	var s := GameState.data
	if _is_building(id):
		var building := db.buildings[_building_of(id)]
		var job := s.job_in(GameStateData.SLOT_VILLAGE)
		var constructing := job != null and job.building_id == building.id
		var info := {"name": building.name, "max_level": building.max_level, "under_construction": constructing,
				"selected": false}
		if constructing:
			info["target_level"] = job.to_level
		return info
	var unmet := Training.unmet_requirements(db, s, id)
	return {
		"name": db.units[id].name,
		"count": s.troops.get(id, 0),
		"queued": Training.queued_count(s, id),
		"training": not s.training_queue.is_empty() and s.training_queue[0].unit_id == id,
		"locked": not unmet.is_empty(),
		"lock_text": UiText.requirements_text(db, unmet),
		"station_size": db.army_layout.station_size,
	}


func _on_entity_clicked(id: String) -> void:
	if _is_building(id):
		EventBus.view_requested.emit("village")
		EventBus.selection_requested.emit("building", _building_of(id))
	else:
		select(id)


func _build_static() -> void:
	var layout := GameData.db.army_layout
	var border := layout.ground_size + Vector2.ONE * ground_border * 2.0
	_add_slab(Vector3.ZERO, Vector3(border.x, 0.2, border.y), ground_border_color, -0.2)
	_add_slab(Vector3.ZERO, Vector3(layout.ground_size.x, 0.2, layout.ground_size.y), ground_color, -0.18)
	# Kürsülerin altındaki talim meydanı.
	var min_corner := Vector2(INF, INF)
	var max_corner := Vector2(-INF, -INF)
	for unit_id: String in layout.stations:
		min_corner = min_corner.min(layout.stations[unit_id] - layout.station_size / 2.0)
		max_corner = max_corner.max(layout.stations[unit_id] + layout.station_size / 2.0)
	if min_corner.x < INF:
		var pad := Vector2.ONE * 1.2
		var area := (max_corner - min_corner) + pad * 2.0
		var center := (min_corner + max_corner) / 2.0
		_add_slab(Vector3(center.x, 0, center.y), Vector3(area.x, 0.05, area.y), parade_color, 0.01)
	camera.pan_bounds = Rect2(-border / 2.0, border)


static func _is_building(id: String) -> bool:
	return id.begins_with(BUILDING_PREFIX)


static func _building_of(id: String) -> String:
	return id.trim_prefix(BUILDING_PREFIX)
