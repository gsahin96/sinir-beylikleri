extends EntityView
## Harita görünümü: 15×15 kare (her biri 4×4 m), köy (0,0) ortada. Her kare bir varlıktır
## (kimlik "x,y"); görseli visuals.json › map_tile. Yoldaki seferler köy ile hedef arasında
## ilerleyen sancaklar olarak çizilir (seçilemez).
## Harita koordinatı (x, y) dünyada (x × kare, 0, y × kare) konumudur.

const HOME_ID := "0,0"
const VISUAL_ID := "map_tile"
const MARKER_HEIGHT := 1.6

@export var ground_color: Color = Color("#4E6638")

var _markers: Dictionary[int, Node3D] = {}
var _markers_root := Node3D.new()
var _raid_marker: Node3D = null
## Köye yürüyen rakip orduları: ordu kimliği → sancak (beyliğin renginde).
var _rival_markers: Dictionary[int, Node3D] = {}
var _tile_size := 4.0


func _ready() -> void:
	_tile_size = float(GameData.db.visuals.params_for(VISUAL_ID, 0).get("tile_size", 4.0)) if GameData.is_valid() else 4.0
	super()
	_markers_root.name = "Markers"
	add_child(_markers_root)
	EventBus.sites_changed.connect(_refresh_all)
	EventBus.adventures_changed.connect(_refresh_all)
	EventBus.moves_changed.connect(_rebuild_markers)
	EventBus.raid_changed.connect(_rebuild_markers)
	EventBus.state_loaded.connect(_rebuild_markers)
	EventBus.building_level_changed.connect(func(_building_id: String, _level: int) -> void: _refresh_villages())
	EventBus.village_renamed.connect(_refresh_villages)
	EventBus.villages_changed.connect(_refresh_all)
	if GameState.is_running():
		_rebuild_markers()


func _selection_kind() -> String:
	return "tile"


func _entity_ids() -> Array[String]:
	var ids: Array[String] = []
	var r := GameData.db.world.radius
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			ids.append(MapSite.key_of(x, y))
	return ids


func _entity_position(id: String) -> Vector3:
	var xy := id.split(",")
	return Vector3(int(xy[0]) * _tile_size, 0.0, int(xy[1]) * _tile_size)


func _visual_entity(_id: String) -> String:
	return VISUAL_ID


func _entity_info(id: String) -> Dictionary:
	var db := GameState.db
	var s := GameState.data
	var xy := id.split(",")
	var x := int(xy[0])
	var y := int(xy[1])
	var info := {"x": x, "y": y, "terrain": World.terrain(db, s.map_seed, x, y), "tile_size": _tile_size,
			"site_kind": "", "label": ""}
	var own := s.village_at(x, y)
	if own != null:
		info["site_kind"] = "home"
		info["label"] = own.name
		return info
	var site := s.site_at(x, y)
	if site == null:
		if Adventures.at(s, x, y) != null:
			info["site_kind"] = "adventure"
			info["label"] = "Macera"
		return info
	info["site_kind"] = site.kind
	info["site_level"] = site.level
	info["annexed"] = site.annexed
	if site.is_oasis():
		info["site_color"] = db.resources[site.resource].color.to_html(false)
	elif site.is_rival():
		info["site_color"] = site.color
		info["annexed"] = site.vassal   # tabi beylik: kulelerde oyuncunun bayrağı
	info["label"] = "%s\n%sSv %d" % ["Oba" if site.is_camp() else UiText.site_name(db, site),
			"Tabi · " if site.is_rival() and site.vassal else "", site.level]
	return info


func _on_entity_clicked(id: String) -> void:
	select(id)


## Oyuncu köylerinin karelerini yeniler (ad, bina değişince).
func _refresh_villages() -> void:
	if not GameState.is_running():
		return
	for v in GameState.data.villages:
		_refresh(MapSite.key_of(v.x, v.y))


func _village_position(v: VillageState) -> Vector3:
	return Vector3(v.x * _tile_size, 0.0, v.y * _tile_size)


func _build_static() -> void:
	var r := GameData.db.world.radius
	var extent := (2 * r + 1) * _tile_size
	_add_slab(Vector3.ZERO, Vector3(extent + 4.0, 0.2, extent + 4.0), ground_color, -0.05)
	camera.pan_bounds = Rect2(-extent / 2.0, -extent / 2.0, extent, extent)


# --- Sefer işaretleri ---

func _rebuild_markers() -> void:
	if not GameState.is_running():
		return
	var live := {}
	for move in GameState.data.moves:
		live[move.id] = true
		if not _markers.has(move.id):
			var marker := _make_marker(move.type)
			_markers_root.add_child(marker)
			_markers[move.id] = marker
	for id: int in _markers.keys():
		if not live.has(id):
			_markers[id].queue_free()
			_markers.erase(id)
	var rival_live := {}
	for army in GameState.data.rival_attacks:
		rival_live[army.id] = true
		if not _rival_markers.has(army.id):
			var site := Rivals.site_of(GameState.data, army)
			var marker := _make_marker("raid", Color.from_string(site.color if site != null else "", Color.BLACK))
			marker.scale = Vector3.ONE * 1.3
			_markers_root.add_child(marker)
			_rival_markers[army.id] = marker
	for id: int in _rival_markers.keys():
		if not rival_live.has(id):
			_rival_markers[id].queue_free()
			_rival_markers.erase(id)
	_update_markers(GameClock.now())


func _process(_delta: float) -> void:
	var now := GameClock.now()
	if not _markers.is_empty() or not _rival_markers.is_empty():
		_update_markers(now)
	_update_raid_marker(now)


## Baskın uyarısı süresince harita kenarından köye yaklaşan eşkıya sancağı.
func _update_raid_marker(now: float) -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var active := Raids.warning_active(db, s, now)
	if _raid_marker == null:
		if not active:
			return
		_raid_marker = _make_marker("raid")
		_raid_marker.scale = Vector3.ONE * 1.3
		_markers_root.add_child(_raid_marker)
	_raid_marker.visible = active
	if not active:
		return
	var angle := SeededRandom.hash2(s.raid_count, 0, s.map_seed) * TAU
	var edge := Vector3(cos(angle), 0.0, sin(angle)) * (db.world.radius + 0.5) * _tile_size
	var t := 1.0 - clampf((s.raid_next - now) / db.raids.warning_seconds, 0.0, 1.0)
	var home := _village_position(Raids.target(s))
	_raid_marker.position = (home + edge).lerp(home, t) + Vector3(0, 0.35, 0)


func _update_markers(now: float) -> void:
	for move in GameState.data.moves:
		var marker: Node3D = _markers.get(move.id)
		if marker == null:
			continue
		var target := Vector3(move.x * _tile_size, 0.0, move.y * _tile_size)
		var t := move.progress(now)
		var home := _village_position(GameState.data.village_or_capital(move.from_village))
		var from := target if move.is_return() else home
		var to := home if move.is_return() else target
		marker.position = from.lerp(to, t) + Vector3(0, 0.35, 0)
	# Rakip orduları: rakibin karesinden köye.
	for army in GameState.data.rival_attacks:
		var rival_marker: Node3D = _rival_markers.get(army.id)
		if rival_marker != null:
			var start := Vector3(army.x * _tile_size, 0.0, army.y * _tile_size)
			var goal := _village_position(GameState.data.village_or_capital(army.target_id))
			rival_marker.position = start.lerp(goal, army.progress(now)) + Vector3(0, 0.35, 0)


## Sefer sancağı; renk `move_colors[type]`'tan, `color` verilirse (a > 0) o renk.
func _make_marker(type: String, color: Color = Color(0, 0, 0, 0)) -> Node3D:
	var colors: Dictionary = GameData.db.visuals.params_for(VISUAL_ID, 0).get("move_colors", {})
	var material := StandardMaterial3D.new()
	material.albedo_color = color if color.a > 0.0 else Color.from_string(str(colors.get(type, "")), Color.WHITE)
	var root := Node3D.new()
	var pole := BoxMesh.new()
	pole.size = Vector3(0.1, MARKER_HEIGHT, 0.1)
	var flag := BoxMesh.new()
	flag.size = Vector3(0.7, 0.45, 0.06)
	for part: Array in [[pole, Vector3(0, MARKER_HEIGHT / 2.0, 0)], [flag, Vector3(0.38, MARKER_HEIGHT - 0.25, 0)]]:
		var instance := MeshInstance3D.new()
		instance.mesh = part[0]
		instance.position = part[1]
		instance.material_override = material
		root.add_child(instance)
	return root
