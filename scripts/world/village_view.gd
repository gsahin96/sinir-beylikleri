extends Node3D
## Köy içi görünüm: zemin, yollar, binalar ve seçim.
## Binaların sahneleri visuals.json'dan, konumları village_layout.json'dan gelir.
## Durumu yalnızca okur; yükseltme isteğini GameState komutuyla yapar.

const SELECTION_KIND := "building"
const RAY_LENGTH := 500.0
const META_BUILDING_ID := &"building_id"

@export var ground_color: Color = Color("#6E8B4E")
@export var ground_border_color: Color = Color("#4E6638")
@export var road_color: Color = Color("#B8A27A")
@export var ground_border: float = 3.0

var selected_id: String = ""

## Bina kimliği → konum düğümü (içinde görsel sahne).
var _slots: Dictionary[String, Node3D] = {}
## Bina kimliği → şu an kullanılan sahne yolu.
var _scene_paths: Dictionary[String, String] = {}
var _pending_click: bool = false
var _click_position: Vector2

@onready var _camera: IsoCamera = $Camera
@onready var _ground_root: Node3D = $Ground
@onready var _buildings_root: Node3D = $Buildings


func _ready() -> void:
	_camera.clicked.connect(_on_camera_clicked)
	EventBus.state_loaded.connect(_rebuild_buildings)
	EventBus.building_level_changed.connect(func(building_id: String, _level: int) -> void: _refresh(building_id))
	EventBus.construction_changed.connect(_refresh_all)
	EventBus.selection_requested.connect(_on_selection_requested)
	if GameData.is_valid():
		_build_ground()
	if GameState.is_running():
		_rebuild_buildings()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("clear_selection") and not selected_id.is_empty():
		select("")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("upgrade_selected") and not selected_id.is_empty():
		GameState.request_upgrade_building(selected_id)
		get_viewport().set_input_as_handled()


## Bir binayı seçer ("" seçimi kaldırır) ve EventBus.selection_changed yayınlar.
func select(building_id: String) -> void:
	if building_id == selected_id:
		return
	var previous := selected_id
	selected_id = building_id
	if not previous.is_empty():
		_refresh(previous)
	if not building_id.is_empty():
		_refresh(building_id)
	EventBus.selection_changed.emit(SELECTION_KIND if not building_id.is_empty() else "", building_id)


# --- Kurulum ---

func _build_ground() -> void:
	var layout := GameData.db.village_layout
	var border := layout.ground_size + Vector2.ONE * ground_border * 2.0
	_add_slab(_ground_root, Vector3.ZERO, Vector3(border.x, 0.2, border.y), ground_border_color, -0.2)
	_add_slab(_ground_root, Vector3.ZERO, Vector3(layout.ground_size.x, 0.2, layout.ground_size.y), ground_color, -0.18)
	for road in layout.roads:
		for i in road.size() - 1:
			var a := Vector3(road[i].x, 0.0, road[i].y)
			var b := Vector3(road[i + 1].x, 0.0, road[i + 1].y)
			var length := a.distance_to(b)
			var slab := _add_slab(_ground_root, (a + b) / 2.0, Vector3(length + layout.road_width, 0.04, layout.road_width),
					road_color, 0.02)
			slab.rotation.y = atan2(-(b.z - a.z), b.x - a.x)
	_camera.pan_bounds = Rect2(-border / 2.0, border)


## Zemine yatay bir levha ekler (tepe yüzeyi y = top_y).
func _add_slab(parent: Node3D, center: Vector3, slab_size: Vector3, color: Color, top_y: float) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = slab_size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = Vector3(center.x, top_y - slab_size.y / 2.0, center.z)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _rebuild_buildings() -> void:
	for child in _buildings_root.get_children():
		child.queue_free()
	_slots.clear()
	_scene_paths.clear()
	var layout := GameData.db.village_layout
	for building_id in GameData.db.building_ids:
		var slot := Node3D.new()
		slot.name = building_id
		slot.set_meta(META_BUILDING_ID, building_id)
		var plot: Vector2 = layout.plots.get(building_id, Vector2.ZERO)
		slot.position = Vector3(plot.x, 0.0, plot.y)
		_buildings_root.add_child(slot)
		_slots[building_id] = slot
		_refresh(building_id)


# --- Güncelleme ---

func _refresh_all() -> void:
	for building_id: String in _slots:
		_refresh(building_id)


## Binanın görselini durumla eşitler; seviye farklı bir sahne gerektiriyorsa sahneyi değiştirir.
func _refresh(building_id: String) -> void:
	if not _slots.has(building_id) or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var level := s.building_level(building_id)
	var scene_path := db.visuals.scene_for(building_id, level)
	var slot := _slots[building_id]

	if _scene_paths.get(building_id, "") != scene_path:
		for child in slot.get_children():
			child.queue_free()
		var packed := load(scene_path) as PackedScene
		if packed == null:
			push_error("[VillageView] Sahne yüklenemedi: %s" % scene_path)
			return
		slot.add_child(packed.instantiate())
		_scene_paths[building_id] = scene_path

	var job := s.job_in(GameStateData.SLOT_VILLAGE)
	var constructing := job != null and job.building_id == building_id
	var visual := slot.get_child(slot.get_child_count() - 1)
	if visual.has_method("apply_visual"):
		visual.call("apply_visual", {
			"id": building_id,
			"name": db.buildings[building_id].name,
			"level": level,
			"max_level": db.buildings[building_id].max_level,
			"params": db.visuals.params_for(building_id, level),
			"selected": building_id == selected_id,
			"under_construction": constructing,
			"target_level": job.to_level if constructing else level + 1,
		})


# --- Seçim ---

func _on_selection_requested(kind: String, id: String) -> void:
	if kind.is_empty():
		select("")
	elif kind == SELECTION_KIND and _slots.has(id):
		select(id)


func _on_camera_clicked(screen_position: Vector2) -> void:
	# Fizik sorgusu güvenle _physics_process içinde yapılır.
	_pending_click = true
	_click_position = screen_position


func _physics_process(_delta: float) -> void:
	if not _pending_click:
		return
	_pending_click = false
	var from := _camera.project_ray_origin(_click_position)
	var to := from + _camera.project_ray_normal(_click_position) * RAY_LENGTH
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	select(_building_id_of(hit.get("collider")) if not hit.is_empty() else "")


## Çarpan nesneden yukarı çıkarak ait olduğu binanın kimliğini bulur.
func _building_id_of(collider: Variant) -> String:
	var node := collider as Node
	while node != null and node != self:
		if node.has_meta(META_BUILDING_ID):
			return node.get_meta(META_BUILDING_ID)
		node = node.get_parent()
	return ""
