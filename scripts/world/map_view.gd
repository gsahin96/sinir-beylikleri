extends EntityView
## Harita görünümü: (2 × yarıçap + 1)² kare (her biri 4×4 m; tek oyunculuda 15×15, köy (0,0) ortada; çok
## oyunculuda World.radius, durum yüklenince zemin yeniden kurulur). Her kare bir varlıktır
## (kimlik "x,y"); görseli visuals.json › map_tile. Yoldaki seferler köy ile hedef arasında
## ilerleyen sancaklar olarak çizilir (seçilemez).
## Harita koordinatı (x, y) dünyada (x × kare, 0, y × kare) konumudur.

const HOME_ID := "0,0"
const VISUAL_ID := "map_tile"
## Haritanın dışı (visuals.json › map_scenery).
const SCENERY_ID := "map_scenery"
const MARKER_HEIGHT := 1.6
## Sancağın altında yürüyen bölük: asker sayısı seferdeki birlik sayısından (log2), en az/en çok.
const ARMY_MIN := 1
const ARMY_MAX := 9
const ARMY_COLUMNS := 3
const ARMY_SPACING := 0.34
const ARMY_SCALE := 1.6
## Sancak ve bölük, bulunduğu karenin arazi yüksekliğinin (terrain_heights) bu kadar üstünde.
const MARKER_LIFT := 0.03
const MARCH_RATE := 9.0
const MARCH_BOB := 0.035
const SKIN := Color("#E2A57C")
const SPEAR := Color("#8C959E")

@export var ground_color: Color = Color("#4E6638")

## Haritanın en son kurulduğu dünyanın imzası (tohum + kip; köy geçişinde ve çevrimiçi görüntülerde aynı kalır).
var _built_for := ""
var _markers: Dictionary[int, Node3D] = {}
var _markers_root := Node3D.new()
var _raid_marker: Node3D = null
## Köye yürüyen rakip orduları: ordu kimliği → sancak (beyliğin renginde).
var _rival_markers: Dictionary[int, Node3D] = {}
## Köylerine yürüyen başka oyuncu saldırıları (çok oyunculu): sefer kimliği → sancak (saldıranın renginde).
var _incoming_markers: Dictionary[int, Node3D] = {}
var _tile_size := 4.0
## Bölge sınırları (tek mesh; merkezi tutanın renginde).
var _regions_mesh := MeshInstance3D.new()
## Zeminin kurulduğu harita yarıçapı (kip değişince zemin yeniden kurulur).
var _built_radius := -1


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
	_regions_mesh.name = "RegionBorders"
	add_child(_regions_mesh)
	EventBus.sites_changed.connect(_rebuild_regions)
	EventBus.villages_changed.connect(_rebuild_regions)
	EventBus.state_loaded.connect(_rebuild_regions)
	EventBus.state_loaded.connect(_rebuild_static_if_resized)
	if GameState.is_running():
		_rebuild_markers()
		_rebuild_regions()


func _selection_kind() -> String:
	return "tile"


## Haritanın yarıçapı: durum varsa dünyanın boyutundan, yoksa varsayılan tek oyunculu harita.
func _map_radius() -> int:
	return World.radius(GameState.db, GameState.data) if GameState.is_running() 			else (GameData.db.world.default_single_size - 1) / 2


func _entity_ids() -> Array[String]:
	var ids: Array[String] = []
	var r := _map_radius()
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			ids.append(MapSite.key_of(x, y))
	return ids


func _entity_position(id: String) -> Vector3:
	var xy := id.split(",")
	return Vector3(int(xy[0]) * _tile_size, 0.0, int(xy[1]) * _tile_size)


func _visual_entity(_id: String) -> String:
	return VISUAL_ID


## Kasabada (Towns) bitişik köylerin yönleri "dx,dy" metni olarak (model suru bu kenarlarda açar).
static func _town_dirs(s: GameStateData, v: VillageState) -> Array:
	var dirs: Array = []
	for d in Towns.neighbor_directions(s, v):
		dirs.append("%d,%d" % [d.x, d.y])
	dirs.sort()
	return dirs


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
		info["town"] = _town_dirs(s, own)
		return info
	var other := s.any_village_at(x, y)
	if other != null:
		var owner := s.owner_of(other)
		info["town"] = _town_dirs(s, other)
		info["site_kind"] = "player"
		info["site_color"] = PlayerColors.of(db, s, owner.id).to_html(false)
		info["label"] = "%s\n%s" % [other.name,
				(PlayerColors.display_name(owner) + " " + UiText.alliance_tag(s, owner.id)).strip_edges()]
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
	var r := _map_radius()
	_built_radius = r
	var extent := (2 * r + 1) * _tile_size
	_add_slab(Vector3.ZERO, Vector3(extent + 4.0, 0.2, extent + 4.0), ground_color, -0.05)
	camera.pan_bounds = Rect2(-extent / 2.0, -extent / 2.0, extent, extent)
	_build_scenery(extent)


## Haritanın dışı (visuals.json › map_scenery; yalnızca görsel): harita kenarından outer_margin m'ye kadar çayır
## zemin ve orman, uzak tarla açıklıkları (Scenery); ekranın kenarları boş kalmasın.
func _build_scenery(extent: float) -> void:
	var db := GameData.db
	var scene := db.visuals.scene_for(SCENERY_ID, 0)
	if scene.is_empty():
		return
	var params := db.visuals.params_for(SCENERY_ID, 0)
	if not bool(params.get("enabled", true)):
		return
	var y := float(params.get("ground_y", 0.25))
	var half := extent / 2.0 + float(params.get("outer_margin", 110.0))
	_add_slab(Vector3.ZERO, Vector3(half * 2.0, 0.2, half * 2.0),
			Color.from_string(str(params.get("ground_color", "#9DB97E")), ground_color), y - 0.01)
	var map_area := Scenery.rect_polygon(Vector2.ONE * (extent / 2.0 + float(params.get("map_gap", 0.6))))
	var outside := func(p: Vector2) -> float:
		return -1.0 if Geometry2D.is_point_in_polygon(p, map_area) else Scenery.distance_to_edge(p, map_area)
	var scenery := (load(scene) as PackedScene).instantiate() as Scenery
	_static_root.add_child(scenery)
	scenery.build(params, Scenery.rect_polygon(Vector2(half, half)), y, outside)


## Durum yüklenince (açılış, köy değişimi, çevrimiçi ilk görüntü): harita başka boyuttaysa (tek oyunculu ↔ çok
## oyunculu) zemin yeniden kurulur; kamera etkin köye ortalanır.
## Aynı dünyada (köy geçişi, çevrimiçi görüntü) harita yeniden kurulmaz: 225 karenin sıfırdan kurulması
## saniyeler sürüyordu; yalnızca görseller eşitlenir (değişmeyen kare modelleri yeniden kurulmaz).
func _on_state_loaded() -> void:
	if GameState.data == null:
		return
	var signature := "%d|%s" % [GameState.data.map_seed, GameState.data.mode]
	if signature == _built_for and _slots.size() == _entity_ids().size():
		_refresh_all()
		return
	_built_for = signature
	_rebuild()


func _rebuild_static_if_resized() -> void:
	if _map_radius() != _built_radius:
		for child in _static_root.get_children():
			if child is Scenery:
				(child as Scenery).dispose()
			else:
				child.queue_free()
		_build_static()
	if GameState.is_running():
		camera.focus_on(_village_position(GameState.data.village))


# --- Bölge sınırları ---

## Komşusu başka bölgede olan her kare kenarına, karenin içinde, merkezi tutanın renginde ince bir şerit
## çizer (kendi köyün: home_color, başka oyuncu: player_colors, beylik: kendi rengi). Tüm şeritler tek mesh (köşe renkleri).
func _rebuild_regions() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var params := db.visuals.params_for(VISUAL_ID, 0)
	var width := float(params.get("region_border_width", 0.24))
	var lift := float(params.get("region_border_lift", 0.04))
	var heights: Dictionary = params.get("terrain_heights", {})
	var r := World.radius(db, s)
	var half := _tile_size / 2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var region := Victory.region_at(s, x, y)
			if region == null:
				continue
			var holder := Victory.holder(s, region)
			if holder == null:
				continue
			var color := PlayerColors.of(db, s, s.owner_of(holder as VillageState).id) if holder is VillageState \
					else Color((holder as MapSite).color)
			var h := float(heights.get(World.terrain(db, s.map_seed, x, y), 0.3)) + lift
			var c := Vector3(x * _tile_size, h, y * _tile_size)
			for dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + dir.x
				var ny := y + dir.y
				if absi(nx) > r or absi(ny) > r or Victory.region_at(s, nx, ny) == region:
					continue
				# Kenar boyunca şerit: dış kenar half, iç kenar half - width.
				var along := Vector3(dir.y, 0.0, dir.x) * half
				var out := Vector3(dir.x, 0.0, dir.y)
				var a := c + out * half - along
				var b := c + out * half + along
				var a_in := c + out * (half - width) - along
				var b_in := c + out * (half - width) + along
				st.set_color(color)
				for p: Vector3 in [a, b, b_in, a, b_in, a_in]:
					st.add_vertex(p)
				count += 1
	if count == 0:
		_regions_mesh.mesh = null
		return
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(material)
	_regions_mesh.mesh = st.commit()


# --- Sefer işaretleri ---

func _rebuild_markers() -> void:
	if not GameState.is_running():
		return
	var live := {}
	for move in GameState.data.moves:
		live[move.id] = true
		if not _markers.has(move.id):
			var soldiers := _army_size(move.troops, false) if Combat.total(move.troops) > 0 else 0
			var marker := _make_marker(move.type, Color(0, 0, 0, 0), soldiers)
			if move.hero:
				_add_hero(marker)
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
			var marker := _make_marker("raid", Color.from_string(site.color if site != null else "", Color.BLACK),
					_army_size(army.troops, false))
			marker.scale = Vector3.ONE * 1.3
			_markers_root.add_child(marker)
			_rival_markers[army.id] = marker
	for id: int in _rival_markers.keys():
		if not rival_live.has(id):
			_rival_markers[id].queue_free()
			_rival_markers.erase(id)
	var incoming_live := {}
	for attack in Pvp.incoming(GameState.data):
		var attack_id := int(attack["id"])
		incoming_live[attack_id] = true
		if not _incoming_markers.has(attack_id):
			var marker := _make_marker("raid", PlayerColors.of(GameState.db, GameState.data, int(attack["player_id"])), 5)
			marker.scale = Vector3.ONE * 1.3
			_markers_root.add_child(marker)
			_incoming_markers[attack_id] = marker
	for id: int in _incoming_markers.keys():
		if not incoming_live.has(id):
			_incoming_markers[id].queue_free()
			_incoming_markers.erase(id)
	_update_markers(GameClock.now())


func _process(_delta: float) -> void:
	var now := GameClock.now()
	if not _markers.is_empty() or not _rival_markers.is_empty() or not _incoming_markers.is_empty():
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
		_raid_marker = _make_marker("raid", Color(0, 0, 0, 0), 6)
		_raid_marker.scale = Vector3.ONE * 1.3
		_markers_root.add_child(_raid_marker)
	_raid_marker.visible = active
	if not active:
		return
	# Eşkıyalar baskının çıktığı obadan köye yürür (Raids.source).
	var camp := Raids.source(db, s, s.raid_next)
	var t := 1.0 - clampf((s.raid_next - now) / db.raids.warning_seconds, 0.0, 1.0)
	var home := _village_position(Raids.target(s))
	var from := Vector3(camp.x * _tile_size, 0.0, camp.y * _tile_size) if camp != null else home
	_place_marker(_raid_marker, from, home, t)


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
		_place_marker(marker, from, to, t)
	# Rakip orduları: rakibin karesinden köye.
	for army in GameState.data.rival_attacks:
		var rival_marker: Node3D = _rival_markers.get(army.id)
		if rival_marker != null:
			var start := Vector3(army.x * _tile_size, 0.0, army.y * _tile_size)
			var target_village := GameState.data.any_village_by_id(army.target_id)
			var goal := _village_position(target_village if target_village != null else GameState.data.capital())
			_place_marker(rival_marker, start, goal, army.progress(now))
	# Başka oyuncuların köylerine yürüyen ordusu: çıkış köyünden hedefe (varınca, görüntü gelene kadar hedefte).
	for attack in Pvp.incoming(GameState.data):
		var incoming_marker: Node3D = _incoming_markers.get(int(attack["id"]))
		if incoming_marker == null:
			continue
		var from := Vector3(int(attack["from_x"]) * _tile_size, 0.0, int(attack["from_y"]) * _tile_size)
		var to := Vector3(int(attack["x"]) * _tile_size, 0.0, int(attack["y"]) * _tile_size)
		var span := maxf(0.001, float(attack["end_time"]) - float(attack["start_time"]))
		_place_marker(incoming_marker, from, to, clampf((now - float(attack["start_time"])) / span, 0.0, 1.0))


## Sefer sancağı ve altında yürüyen bölük; renk `move_colors[type]`'tan, `color` verilirse (a > 0) o renk.
## `soldiers`: bölükteki figür sayısı (0 = yalnızca sancak).
func _make_marker(type: String, color: Color = Color(0, 0, 0, 0), soldiers: int = 0) -> Node3D:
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
	_add_army(root, material.albedo_color, soldiers)
	return root


## Sancağın arkasında sıra sıra yürüyen low-poly askerler (gövde sancak renginin koyusu, ten rengi baş, mızrak).
## Figürler kökün "soldiers" metasında (yürüme sallantısı için).
func _add_army(root: Node3D, color: Color, count: int) -> void:
	var figures: Array[Node3D] = []
	if count <= 0:
		root.set_meta("soldiers", figures)
		return
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = color.darkened(0.25)
	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = SKIN
	var spear_mat := StandardMaterial3D.new()
	spear_mat.albedo_color = SPEAR
	var body := BoxMesh.new()
	body.size = Vector3(0.11, 0.17, 0.09)
	var legs := BoxMesh.new()
	legs.size = Vector3(0.09, 0.1, 0.07)
	var head := SphereMesh.new()
	head.radius = 0.05
	head.height = 0.1
	head.radial_segments = 8
	head.rings = 4
	var spear := BoxMesh.new()
	spear.size = Vector3(0.018, 0.36, 0.018)
	for i in count:
		var row := i / ARMY_COLUMNS
		var column := i % ARMY_COLUMNS
		var in_row := mini(ARMY_COLUMNS, count - row * ARMY_COLUMNS)
		var figure := Node3D.new()
		figure.position = Vector3((column - (in_row - 1) / 2.0) * ARMY_SPACING, 0.0, -0.4 - row * ARMY_SPACING)
		figure.scale = Vector3.ONE * ARMY_SCALE
		for part: Array in [[legs, Vector3(0, 0.05, 0), body_mat], [body, Vector3(0, 0.185, 0), body_mat],
				[head, Vector3(0, 0.32, 0), skin_mat], [spear, Vector3(0.08, 0.24, 0.02), spear_mat]]:
			var mesh := MeshInstance3D.new()
			mesh.mesh = part[0]
			mesh.position = part[1]
			mesh.material_override = part[2]
			figure.add_child(mesh)
		figure.set_meta("phase", float(i) * 1.7)
		root.add_child(figure)
		figures.append(figure)
	root.set_meta("soldiers", figures)


## Kahraman: bölüğün önünde, altın renkli; binek takılıysa (HeroItems) bineğin renginde low-poly atın üstünde
## (Görkem'in isteği, 2026-12-07). Renkler visuals.json › map_tile.params.hero_color / hero_mount_colors (derece
## sırasıyla). Figür "soldiers" metasına eklenir (yürüyüş sallantısı).
func _add_hero(root: Node3D) -> void:
	var params: Dictionary = GameData.db.visuals.params_for(VISUAL_ID, 0)
	var hero_mat := StandardMaterial3D.new()
	hero_mat.albedo_color = Color.from_string(str(params.get("hero_color", "#D9A441")), Color.GOLD)
	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = SKIN
	var figure := Node3D.new()
	figure.position = Vector3(0.0, 0.0, -0.15)
	figure.scale = Vector3.ONE * ARMY_SCALE * 1.15
	var parts: Array = []
	var mount := HeroItems.item(GameState.db, HeroItems.equipped(GameState.data, "mount"))
	var rider_y := 0.0
	if not mount.is_empty():
		var colors: Array = params.get("hero_mount_colors", [])
		var tier := int(mount["tier"])
		var horse_mat := StandardMaterial3D.new()
		horse_mat.albedo_color = Color.from_string(str(colors[tier]) if tier < colors.size() else "#8A5A38", Color.SADDLE_BROWN)
		parts.append([_box(Vector3(0.12, 0.13, 0.32)), Vector3(0, 0.2, 0), horse_mat])          # gövde
		parts.append([_box(Vector3(0.08, 0.16, 0.08)), Vector3(0, 0.3, 0.16), horse_mat])       # boyun
		parts.append([_box(Vector3(0.07, 0.07, 0.14)), Vector3(0, 0.37, 0.22), horse_mat])      # baş
		for leg: Vector3 in [Vector3(0.04, 0.07, 0.12), Vector3(-0.04, 0.07, 0.12), Vector3(0.04, 0.07, -0.12),
				Vector3(-0.04, 0.07, -0.12)]:
			parts.append([_box(Vector3(0.035, 0.14, 0.035)), leg, horse_mat])
		rider_y = 0.2
	else:
		parts.append([_box(Vector3(0.09, 0.1, 0.07)), Vector3(0, 0.05, 0), hero_mat])          # bacaklar
	parts.append([_box(Vector3(0.12, 0.18, 0.1)), Vector3(0, 0.19 + rider_y, 0), hero_mat])     # gövde
	var head := SphereMesh.new()
	head.radius = 0.055
	head.height = 0.11
	head.radial_segments = 8
	head.rings = 4
	parts.append([head, Vector3(0, 0.33 + rider_y, 0), skin_mat])
	parts.append([_box(Vector3(0.13, 0.04, 0.13)), Vector3(0, 0.38 + rider_y, 0), hero_mat])   # miğfer
	for part: Array in parts:
		var mesh := MeshInstance3D.new()
		mesh.mesh = part[0]
		mesh.position = part[1]
		mesh.material_override = part[2]
		figure.add_child(mesh)
	figure.set_meta("phase", 0.4)
	root.add_child(figure)
	var figures: Array = root.get_meta("soldiers", [])
	figures.append(figure)
	root.set_meta("soldiers", figures)


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


## Bölük büyüklüğü: birlik sayısının log2'si (sınırlı); kahraman tek başınaysa bir figür.
static func _army_size(troops: Dictionary, with_hero: bool) -> int:
	var total := 0
	for unit_id: Variant in troops:
		total += int(troops[unit_id])
	if total <= 0:
		return 1 if with_hero else ARMY_MIN
	return clampi(int(round(log(float(total) + 1.0) / log(2.0))), ARMY_MIN, ARMY_MAX)


## Sancağı yolun `t` noktasına koyar, gittiği yöne çevirir ve bölüğü yürütür.
func _place_marker(marker: Node3D, from: Vector3, to: Vector3, t: float) -> void:
	var at := from.lerp(to, t)
	marker.position = at + Vector3(0, _ground_height(at) + MARKER_LIFT, 0)
	var dir := to - from
	if dir.length_squared() > 0.0001:
		marker.rotation.y = atan2(dir.x, dir.z)
	var moving := t > 0.0 and t < 1.0
	var clock := Time.get_ticks_msec() / 1000.0
	var figures: Array = marker.get_meta("soldiers", [])
	for figure: Node3D in figures:
		figure.position.y = (absf(sin(clock * MARCH_RATE + float(figure.get_meta("phase")))) * MARCH_BOB
				if moving else 0.0)


## Dünya konumundaki karenin arazi yüksekliği (visuals.json › map_tile.params.terrain_heights).
func _ground_height(at: Vector3) -> float:
	if not GameState.is_running():
		return 0.0
	var x := roundi(at.x / _tile_size)
	var y := roundi(at.z / _tile_size)
	var heights: Dictionary = GameState.db.visuals.params_for(VISUAL_ID, 0).get("terrain_heights", {})
	return float(heights.get(World.terrain(GameState.db, GameState.data.map_seed, x, y), 0.3))

