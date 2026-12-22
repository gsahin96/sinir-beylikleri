class_name EntityView
extends Node3D
## Seçilebilir varlıklardan (bina, alan) oluşan 3B görünümlerin ortak temeli:
## görsel sahneleri visuals.json'a göre yerleştirir, durum değişince apply_visual ile günceller,
## tıklamayla seçer, Space ile seçiliyi yükseltir, Esc ile seçimi kaldırır.
## Her görünümün kendi IsoCamera'sı vardır; etkin olmayan görünüm gizlenir ve devre dışı kalır
## (çarpışma kutuları da fizik uzayından çıkar).
##
## Alt sınıfların uyguladıkları:
##   _selection_kind() -> String            EventBus.selection_changed'deki tür ("building", "field")
##   _entity_ids() -> Array[String]
##   _entity_position(id) -> Vector3
##   _entity_rotation(id) -> float          y ekseni etrafında dönüş (radyan; isteğe bağlı, varsayılan 0)
##   _visual_entity(id) -> String           visuals.json'daki varlık kimliği
##   _entity_level(id) -> int
##   _entity_info(id) -> Dictionary         apply_visual'a eklenecek alanlar (name, max_level, ...)
##   _request_upgrade(id) -> void
##   _build_static() -> void                zemin, yollar vb. (isteğe bağlı)
##   _on_entity_clicked(id) -> void         varsayılan: seç (isteğe bağlı)

const RAY_LENGTH := 500.0
## İnşaat bitişi efektinin yarıçapı (m; arsa 4 × 4, alan altıgeni köşeden köşeye 4; EventFx.build_done).
const BUILD_FX_RADIUS := 2.0
const META_ENTITY_ID := &"entity_id"

var selected_id: String = ""
var camera: IsoCamera

## Varlık kimliği → konum düğümü (içinde görsel sahne).
var _slots: Dictionary[String, Node3D] = {}
## Varlık kimliği → şu an kullanılan sahne yolu.
var _scene_paths: Dictionary[String, String] = {}
var _static_root := Node3D.new()
var _sky: SkyFx = null
var _entities_root := Node3D.new()
var _pending_click: bool = false
## Her varlığa en son verilen görsel bilgisi: aynı bilgiyle apply_visual yeniden çağrılmaz.
var _applied: Dictionary[String, Dictionary] = {}
## Gizliyken gelen tümden yenileme isteği: görünüm ekrana gelince yapılır (×200 hızda vali sürekli inşaat
## başlatırken gizli Araziler görünümü her seferinde 18 araziyi ve köy minyatürünü güncelliyordu, ~50 ms).
var _stale := false
var _click_position: Vector2
## Gizliyken biriken yenilemeler yapılırken (görünüm yeni açıldı) inşaat bitişi efekti oynatılmaz.
var _quiet := false


func _ready() -> void:
	camera = $Camera
	_static_root.name = "Static"
	_entities_root.name = "Entities"
	add_child(_static_root)
	add_child(_entities_root)
	camera.clicked.connect(_on_camera_clicked)
	if GameData.is_valid():
		_sky = SkyFx.new()
		camera.add_child.call_deferred(_sky)   # gün ışığı, bulut gölgeleri, kuşlar (Ambience yapılandırıldıktan sonra)
	EventBus.state_loaded.connect(_on_state_loaded)
	EventBus.construction_changed.connect(_refresh_all)
	EventBus.selection_requested.connect(_on_selection_requested)
	if GameData.is_valid():
		Ambience.configure(GameData.db.visuals.params_for(Ambience.ENTITY_ID, 0))
		_build_static()
	if GameState.is_running():
		_rebuild()


## Görünümü etkinleştirir veya gizler. Gizlenirken seçim kaldırılır.
func set_active(active: bool) -> void:
	if not active:
		select("")
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	camera.current = active
	if active and _stale:
		_quiet = true
		_refresh_all()
		_quiet = false


## Görünümü görünür bırakıp girdiye kapatır (üstünde bir arayüz sayfası açıkken). Seçim kaldırılır.
func set_paused(paused: bool) -> void:
	if paused:
		select("")
	process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT


## Görünür ve girdi alıyor mu.
func is_active() -> bool:
	return visible and process_mode != Node.PROCESS_MODE_DISABLED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("clear_selection") and not selected_id.is_empty():
		select("")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("upgrade_selected") and not selected_id.is_empty():
		_request_upgrade(selected_id)
		get_viewport().set_input_as_handled()


## Bir varlığı seçer ("" seçimi kaldırır) ve EventBus.selection_changed yayınlar.
func select(id: String) -> void:
	if id == selected_id:
		return
	var previous := selected_id
	selected_id = id
	if not previous.is_empty():
		_refresh(previous)
	if not id.is_empty():
		_refresh(id)
	EventBus.selection_changed.emit(_selection_kind() if not id.is_empty() else "", id)


# --- Alt sınıfların uyguladıkları ---

func _selection_kind() -> String:
	return ""


func _entity_ids() -> Array[String]:
	return []


func _entity_position(_id: String) -> Vector3:
	return Vector3.ZERO


## Varlığın y ekseni etrafındaki dönüşü (radyan; köyde binalar sokağa döner).
func _entity_rotation(_id: String) -> float:
	return 0.0


func _visual_entity(id: String) -> String:
	return id


func _entity_level(_id: String) -> int:
	return 0


func _entity_info(_id: String) -> Dictionary:
	return {}


func _request_upgrade(_id: String) -> void:
	pass


func _build_static() -> void:
	pass


## Ortam efektleri (visuals.json › ambience; yalnızca görsel): `area` (x, z) üstünde rüzgârla uçuşan yapraklar.
## Duman binaların bacalarından, sallanma gölgelendiricilerden gelir (Ambience).
func _add_ambience(area: Rect2, ground_y: float) -> void:
	var scene := GameData.db.visuals.scene_for(Ambience.ENTITY_ID, 0)
	if scene.is_empty():
		return
	var ambience := (load(scene) as PackedScene).instantiate() as Ambience
	_static_root.add_child(ambience)
	ambience.setup(area, ground_y)


func _on_entity_clicked(id: String) -> void:
	select(id)


# --- Kurulum ve güncelleme ---

## Durum yüklendi (yeni oyun, kayıt, çevrimiçi görüntü veya köy geçişi). Varsayılan: tümüyle yeniden kur.
## Alt sınıf köy geçişinde değişmeyen içeriği korumak için geçersiz kılabilir (MapView).
func _on_state_loaded() -> void:
	_rebuild()


func _rebuild() -> void:
	for child in _entities_root.get_children():
		child.queue_free()
	_slots.clear()
	_scene_paths.clear()
	_applied.clear()
	for id in _entity_ids():
		var slot := Node3D.new()
		slot.name = id
		slot.set_meta(META_ENTITY_ID, id)
		slot.position = _entity_position(id)
		slot.rotation.y = _entity_rotation(id)
		_entities_root.add_child(slot)
		_slots[id] = slot
		_refresh(id)


func _refresh_all() -> void:
	if not visible:
		_stale = true
		return
	_stale = false
	for id: String in _slots:
		_refresh(id)


## Varlığın görselini durumla eşitler; seviye farklı bir sahne gerektiriyorsa sahneyi değiştirir.
func _refresh(id: String) -> void:
	if not _slots.has(id) or not GameState.is_running():
		return
	var db := GameState.db
	var visual_id := _visual_entity(id)
	var level := _entity_level(id)
	var scene_path := db.visuals.scene_for(visual_id, level)
	var slot := _slots[id]
	var level_before := int(_applied.get(id, {}).get("level", -1))

	if _scene_paths.get(id, "") != scene_path:
		for child in slot.get_children():
			child.queue_free()
		var packed := load(scene_path) as PackedScene
		if packed == null:
			push_error("[%s] Sahne yüklenemedi: %s" % [name, scene_path])
			return
		slot.add_child(packed.instantiate())
		_scene_paths[id] = scene_path
		_applied.erase(id)

	var visual := slot.get_child(slot.get_child_count() - 1)
	if visual.has_method("apply_visual"):
		var info := {
			"id": id,
			"level": level,
			"params": db.visuals.params_for(visual_id, level),
			"selected": id == selected_id,
			"under_construction": false,
			"target_level": level + 1,
		}
		info.merge(_entity_info(id), true)
		if _applied.get(id, {}) == info:
			return
		_applied[id] = info
		visual.call("apply_visual", info)
	# Seviye arttı (inşaat bitti) ve görünüm ekranda: toz, kıvılcım, bina yerine oturur (yalnızca görsel).
	if level_before >= 0 and level > level_before and not _quiet and is_visible_in_tree():
		EventFx.build_done(_entities_root, slot, BUILD_FX_RADIUS)
		EventBus.population_gained.emit(float(db.balance.population_at(level) - db.balance.population_at(level_before)),
				slot.global_position + Vector3(0, EventFx.SETTLE_DROP, 0))


## Zemine yatay bir levha ekler (tepe yüzeyi y = top_y).
## `layer`: yüzey dokusu katmanı (SurfaceTextures.LAYERS; §4.69); boşsa düz renk.
func _add_slab(center: Vector3, slab_size: Vector3, color: Color, top_y: float, layer: String = "") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = slab_size
	var material: Material
	if layer.is_empty():
		material = StandardMaterial3D.new()
		(material as StandardMaterial3D).albedo_color = color
	else:
		material = SurfaceTextures.material(layer)
		(material as ShaderMaterial).set_shader_parameter("base_color", color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = Vector3(center.x, top_y - slab_size.y / 2.0, center.z)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_static_root.add_child(instance)
	return instance


# --- Seçim ---

func _on_selection_requested(kind: String, id: String) -> void:
	if not is_active():
		return
	if kind.is_empty():
		select("")
	elif kind == _selection_kind() and _slots.has(id):
		select(id)


func _on_camera_clicked(screen_position: Vector2) -> void:
	# Fizik sorgusu güvenle _physics_process içinde yapılır.
	_pending_click = true
	_click_position = screen_position


func _physics_process(_delta: float) -> void:
	if not _pending_click:
		return
	_pending_click = false
	var from := camera.project_ray_origin(_click_position)
	var to := from + camera.project_ray_normal(_click_position) * RAY_LENGTH
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	var id := _entity_id_at(hit) if not hit.is_empty() else ""
	if id.is_empty():
		select("")
	else:
		_on_entity_clicked(id)


## Işının çarptığı yerin varlık kimliği (varsayılan: çarpan nesneden; MapView zemine çarpınca kareyi konumdan bulur).
func _entity_id_at(hit: Dictionary) -> String:
	return _entity_id_of(hit.get("collider"))


## Çarpan nesneden yukarı çıkarak ait olduğu varlığın kimliğini bulur.
func _entity_id_of(collider: Variant) -> String:
	var node := collider as Node
	while node != null and node != self:
		if node.has_meta(META_ENTITY_ID):
			return node.get_meta(META_ENTITY_ID)
		node = node.get_parent()
	return ""
