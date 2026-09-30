extends EntityView
## Köy içi görünüm: zemin, yollar, binalar ve köy yaşamı (yürüyen köylüler, nöbetçiler; visuals.json › village_life).
## Binaların sahneleri visuals.json'dan, konumları village_layout.json'dan gelir.

@export var ground_color: Color = Color("#6E8B4E")
@export var ground_border_color: Color = Color("#4E6638")
@export var road_color: Color = Color("#B8A27A")
@export var ground_border: float = 3.0


func _ready() -> void:
	super()
	EventBus.building_level_changed.connect(func(building_id: String, _level: int) -> void: _refresh(building_id))


func _selection_kind() -> String:
	return "building"


func _entity_ids() -> Array[String]:
	return GameData.db.building_ids


func _entity_position(id: String) -> Vector3:
	var plot: Vector2 = GameData.db.village_layout.plots.get(id, Vector2.ZERO)
	return Vector3(plot.x, 0.0, plot.y)


func _entity_level(id: String) -> int:
	return GameState.data.building_level(id)


func _entity_info(id: String) -> Dictionary:
	var building := GameState.db.buildings[id]
	var job := GameState.data.job_in(GameStateData.SLOT_VILLAGE)
	var constructing := job != null and job.building_id == id
	var info := {"name": building.name, "max_level": building.max_level, "under_construction": constructing}
	if constructing:
		info["target_level"] = job.to_level
	return info


func _request_upgrade(id: String) -> void:
	GameState.request_upgrade_building(id)


func _build_static() -> void:
	var layout := GameData.db.village_layout
	var border := layout.ground_size + Vector2.ONE * ground_border * 2.0
	_add_slab(Vector3.ZERO, Vector3(border.x, 0.2, border.y), ground_border_color, -0.2)
	_add_slab(Vector3.ZERO, Vector3(layout.ground_size.x, 0.2, layout.ground_size.y), ground_color, -0.18)
	for road in layout.roads:
		for i in road.size() - 1:
			var a := Vector3(road[i].x, 0.0, road[i].y)
			var b := Vector3(road[i + 1].x, 0.0, road[i + 1].y)
			var slab := _add_slab((a + b) / 2.0, Vector3(a.distance_to(b) + layout.road_width, 0.04, layout.road_width),
					road_color, 0.02)
			slab.rotation.y = atan2(-(b.z - a.z), b.x - a.x)
	camera.pan_bounds = Rect2(-border / 2.0, border)
	# Köy yaşamı (visuals.json › village_life); params.enabled false ise hiç kurulmaz (Onur, 2026-09-30: şimdilik kapalı).
	var life_scene := GameData.db.visuals.scene_for("village_life", 0)
	var life_on := bool(GameData.db.visuals.params_for("village_life", 0).get("enabled", true))
	if life_on and not life_scene.is_empty():
		add_child((load(life_scene) as PackedScene).instantiate())
