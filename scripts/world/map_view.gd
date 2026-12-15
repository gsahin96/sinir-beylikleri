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
const MARKER_HEIGHT := 2.0
## Sancak bezinin boyutu (m; Görkem'in isteği, 2026-12-11: büyütüldü, önceden 0,7 × 0,45).
const FLAG_SIZE := Vector2(1.15, 0.77)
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
## Ortak saldırılar (kimlik → sancak; kampta çadırlarla durur, takımınki yürürken kamptan hedefe ilerler).
var _joint_markers: Dictionary[int, Node3D] = {}
## Yürüyen ordu / kahraman işaretine tıklayınca bilgi kartı (Görkem, 2026-12-15). İşaretlerin çarpışma şekli yok:
## tıklanan noktaya ekranda en yakın işaret (MARKER_PICK_PX içinde) seçilir.
const MARKER_PICK_PX := 38.0
const MARKER_INFO_SEC := 8.0
var _marker_card_layer := CanvasLayer.new()
var _marker_card := PanelContainer.new()
var _marker_text := RichTextLabel.new()
var _marker_card_until := 0.0
var _tile_size := 4.0
## Bölge sınırları (tek mesh; merkezi tutanın renginde).
var _regions_mesh := MeshInstance3D.new()
## Son kurulan bölge boyamasının imzası (bölge sahipleri ve renkleri); aynıysa yeniden kurulmaz. Gizliyken istenen
## kurulum harita açılınca yapılır.
var _regions_sig := ""
var _regions_stale := false
## Zeminin kurulduğu harita yarıçapı (boyut değişince zemin yeniden kurulur).
var _built_radius := -1
## Çevre katmanının nehir uzantılarının imzası (başka dünya yüklenince değişir, zemin yeniden kurulur).
var _built_river_sig := ""
## Nehir karelerinin görsel bilgisi (_river_info) ve geçerli olduğu dünya.
var _river_cache: Dictionary[String, Dictionary] = {}
var _river_cache_key := ""

## Düz kareler (yer, köy, macera taşımayan ve seçili olmayan) tek tek düğüm değildir: arazi × çeşit başına bir
## MultiMesh (PLAIN_VARIANTS çeşit, karenin kimliğinden; 4 yöne döndürülür). Çeşidin meshi bir kez kurulur
## (map_tile_model, kimlik "plain:N"). Yer taşıyan veya seçilen kare ayrıntılı düğüm olur (eski yol), düz örneği
## gizlenir. Düz karelere tıklama haritayı kaplayan zemin gövdesinden, konumdan bulunur. 51×51 haritada 2.601
## düğüm yerine ~210 (kurulum ~1 dakikadan ~2 saniyeye, çizim çağrısı ~27.000'den ~2.000'e).
const PLAIN_VARIANTS := 6
const GROUND_META := &"map_ground"
var _plain_root := Node3D.new()
## Kare kimliği → [MultiMesh, örnek sırası, dönüşüm].
var _plain_slots: Dictionary[String, Array] = {}
## Düz örneği gizlenmiş kareler (ayrıntılı düğümü var).
var _plain_hidden: Dictionary[String, bool] = {}
## "arazi|çeşit|kare boyu" → mesh (görünümler arasında ortak; arazi süsü veriden ve kimlikten).
static var _variant_meshes: Dictionary[String, Mesh] = {}
## Kurulmayı bekleyen ayrıntılı kareler: yer taşıyan bir kare ~35 ms'de kurulur (51×51'de ~210 yer); kameraya
## yakın olandan başlayarak kare başına DETAIL_BUDGET_MS kadar kurulur, kurulana dek düz görünür.
const DETAIL_BUDGET_MS := 8
var _pending_details: Dictionary[String, bool] = {}


func _ready() -> void:
	_tile_size = float(GameData.db.visuals.params_for(VISUAL_ID, 0).get("tile_size", 4.0)) if GameData.is_valid() else 4.0
	_plain_root.name = "PlainTiles"
	add_child(_plain_root)
	super()
	# Haritada kendi köylerinin inşaatı görünmez: EntityView'ın construction_changed → _refresh_all bağlantısı
	# kaldırılır (çevrimiçide neredeyse her sunucu görüntüsünde 51×51'de ~20 ms'lik yenileme yapıyordu).
	EventBus.construction_changed.disconnect(_refresh_all)
	_markers_root.name = "Markers"
	add_child(_markers_root)
	EventBus.sites_changed.connect(_refresh_all)
	EventBus.adventures_changed.connect(_refresh_all)
	EventBus.moves_changed.connect(_rebuild_markers)
	EventBus.raid_changed.connect(_rebuild_markers)
	EventBus.joint_attacks_changed.connect(_rebuild_markers)
	EventBus.battles_changed.connect(_refresh_all)   # savaşılan köyün karesinde çapraz kılıçlar
	EventBus.state_loaded.connect(_rebuild_markers)
	EventBus.building_level_changed.connect(func(_building_id: String, _level: int) -> void: _refresh_villages())
	EventBus.village_renamed.connect(_refresh_villages)
	EventBus.villages_changed.connect(_refresh_all)
	_regions_mesh.name = "RegionBorders"
	add_child(_regions_mesh)
	EventBus.sites_changed.connect(_rebuild_regions)
	EventBus.villages_changed.connect(_rebuild_regions)
	EventBus.state_loaded.connect(_rebuild_regions)
	EventBus.map_regions_toggled.connect(func(shown: bool) -> void: _regions_mesh.visible = shown)
	EventBus.state_loaded.connect(_rebuild_static_if_resized)
	if GameState.is_running():
		_rebuild_markers()
		_rebuild_regions()


func _selection_kind() -> String:
	return "tile"


## Köyde turlu savaş sürüyorsa (Battles): karede çapraz kılıçlar, etikette tur.
static func _add_battle(s: GameStateData, v: VillageState, info: Dictionary) -> void:
	var b := Battles.at_village(s, v.id)
	if b == null:
		return
	info["battle"] = true
	info["label"] = "%s\n⚔ Savaş · tur %d / %d" % [info["label"], b.done, b.rounds]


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
	var info := {"x": x, "y": y, "terrain": World.tile_terrain(db, s, x, y), "tile_size": _tile_size,
			"site_kind": "", "label": ""}
	if _is_empty_tile(id):
		info["id"] = "plain:%d" % _plain_variant(id)   # düz örnekle aynı süs (bkz. _variant_mesh)
	if Rivers.is_river(s, x, y):
		info.merge(_river_info(db, s, id, x, y), true)
	var own := s.village_at(x, y)
	if own != null:
		info["site_kind"] = "home"
		info["site_civ"] = s.civilization
		info["label"] = own.name
		info["town"] = _town_dirs(s, own)
		_add_battle(s, own, info)
		return info
	var other := s.any_village_at(x, y)
	if other != null:
		var owner := s.owner_of(other)
		info["town"] = _town_dirs(s, other)
		info["site_kind"] = "player"
		info["site_civ"] = owner.civilization
		info["site_color"] = PlayerColors.of(db, s, owner.id).to_html(false)
		info["label"] = "%s\n%s" % [other.name,
				(PlayerColors.display_name(owner) + " " + UiText.alliance_tag(s, owner.id)).strip_edges()]
		_add_battle(s, other, info)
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
	if Gold.is_vein(site):
		info["gold_vein"] = true   # altın damarı: kayalık ve altın parıltısı (MapTileModel._gold_vein)
		info["site_color"] = db.gold.color.to_html(false)
	elif site.is_oasis():
		info["site_color"] = db.resources[site.resource].color.to_html(false)
	elif site.is_rival():
		info["site_color"] = site.color
		info["site_civ"] = site.civ     # Roma şehri: taş, kiremit ve tapınak
		info["annexed"] = site.vassal   # tabi beylik: kulelerde oyuncunun bayrağı
	info["label"] = "%s\n%sSv %d" % ["Oba" if site.is_camp() else UiText.site_name(db, site),
			"Tabi · " if site.is_rival() and site.vassal else "", site.level]
	return info


## Nehir karesinin görsel bilgisi (yönler, akış, köprü). Nehirler dünya kurulunca değişmediği için kare başına bir kez
## hesaplanır: her _refresh_all'da 51×51'de 124 nehir karesinin akışı yeniden hesaplanıyordu (~7 ms).
func _river_info(db: GameDb, s: GameStateData, id: String, x: int, y: int) -> Dictionary:
	var key := "%d|%d|%d|%d" % [s.map_seed, s.map_size, s.river_tiles.size(), s.bridge_tiles.size()]
	if key != _river_cache_key:
		_river_cache.clear()
		_river_cache_key = key
	if _river_cache.has(id):
		return _river_cache[id]
	var info := {}
	var dirs := PackedStringArray()
	for d in Rivers.connections(db, s, x, y):
		dirs.append("%d,%d" % [d.x, d.y])
	dirs.sort()
	info["river"] = Array(dirs)
	var flow := Rivers.flow(db, s, x, y)
	info["river_up"] = "%d,%d" % [flow["up"].x, flow["up"].y]
	info["river_down"] = "%d,%d" % [flow["down"].x, flow["down"].y]
	info["river_order"] = int(flow["order"])
	info["bridge"] = Rivers.is_bridge(s, x, y)
	if info["bridge"]:
		info["label"] = "Köprü"
	_river_cache[id] = info
	return info


func _on_entity_clicked(id: String) -> void:
	select(id)


# --- Düz kareler (MultiMesh) ve ayrıntılı kareler ---

## Tüm haritayı kurar: düz karelerin MultiMesh'leri, sonra yer/köy/macera taşıyan (ve seçili) karelerin düğümleri.
func _rebuild() -> void:
	for child in _entities_root.get_children():
		child.queue_free()
	_slots.clear()
	_scene_paths.clear()
	_applied.clear()
	_pending_details.clear()
	_rebuild_plain()
	for id in _detail_candidates():
		_refresh(id)


func _refresh_all() -> void:
	if not visible:
		_stale = true
		return
	_stale = false
	for id in _detail_candidates():
		_refresh(id)


func set_active(active: bool) -> void:
	super.set_active(active)
	if active and _regions_stale:
		_rebuild_regions()


## Bölge boyamasını belirleyenler: harita, bölge başına merkezi tutan ve rengi.
func _regions_signature() -> String:
	var db := GameState.db
	var s := GameState.data
	var parts := PackedStringArray([str(s.map_seed), str(World.radius(db, s))])
	for region in s.regions:
		var holder := Victory.holder(s, region)
		if holder is VillageState:
			parts.append("%d:v%d:%s" % [region.id, (holder as VillageState).id,
					PlayerColors.of(db, s, s.owner_of(holder as VillageState).id).to_html()])
		elif holder is MapSite:
			parts.append("%d:s%s:%s" % [region.id, MapSite.key_of((holder as MapSite).x, (holder as MapSite).y),
					(holder as MapSite).color])
		else:
			parts.append("%d:-" % region.id)
	return ",".join(parts)


## Ayrıntılı olabilecek kareler: şu an düğümü olanlar, yerler, köyler, maceralar, seçili kare.
func _detail_candidates() -> Array[String]:
	var ids: Dictionary[String, bool] = {}
	for id: String in _slots:
		ids[id] = true
	if GameState.is_running():
		var s := GameState.data
		for k: String in s.sites:
			ids[k] = true
		for v in s.all_villages():
			ids[MapSite.key_of(v.x, v.y)] = true
		for a in s.adventures:
			ids[MapSite.key_of(a.x, a.y)] = true
		for pos: Vector2i in s.river_tiles:   # nehir kareleri: yönleri kareye göre (düz örnek değil)
			ids[MapSite.key_of(pos.x, pos.y)] = true
	if not selected_id.is_empty():
		ids[selected_id] = true
	return ids.keys()


func _is_plain(id: String) -> bool:
	if id == selected_id:
		return false
	return _is_empty_tile(id)


## Karenin düz örneği ya da ayrıntılı düğümü; düz kare olunca düğüm kaldırılır.
func _refresh(id: String) -> void:
	if not GameState.is_running() or not _plain_slots.has(id):
		return
	var plain := _is_plain(id)
	if plain:
		_pending_details.erase(id)
		_set_plain_visible(id, true)
		if _slots.has(id):
			_slots[id].queue_free()
			_slots.erase(id)
			_scene_paths.erase(id)
		return
	if not _slots.has(id) and id != selected_id:
		_pending_details[id] = true
		return
	_build_detail(id)


## Karenin ayrıntılı düğümünü kurar (yoksa) ve görselini eşitler; düz örneği gizlenir.
func _build_detail(id: String) -> void:
	_pending_details.erase(id)
	_set_plain_visible(id, false)
	if not _slots.has(id):
		var slot := Node3D.new()
		slot.name = id
		slot.set_meta(META_ENTITY_ID, id)
		slot.position = _entity_position(id)
		_entities_root.add_child(slot)
		_slots[id] = slot
	# Seçilen boş kare: düz örneğiyle aynı yön (süsün çeşidi _entity_info'da).
	_slots[id].basis = _plain_basis(id) if _is_empty_tile(id) else Basis.IDENTITY
	super._refresh(id)


## Bekleyen ayrıntılı kareleri kameraya yakın olandan başlayarak süre bütçesi kadar kurar.
func _build_pending_details() -> void:
	var start := Time.get_ticks_msec()
	var ids: Array = _pending_details.keys()
	var focus := camera.target
	ids.sort_custom(func(a: String, b: String) -> bool:
		return _entity_position(a).distance_squared_to(focus) < _entity_position(b).distance_squared_to(focus))
	for id: String in ids:
		if _is_plain(id):
			_pending_details.erase(id)
			continue
		_build_detail(id)
		if Time.get_ticks_msec() - start >= DETAIL_BUDGET_MS:
			break


func _set_plain_visible(id: String, shown: bool) -> void:
	if _plain_hidden.has(id) != shown:
		return
	var entry: Array = _plain_slots[id]
	var mm: MultiMesh = entry[0]
	var xf: Transform3D = entry[2]
	if shown:
		_plain_hidden.erase(id)
		mm.set_instance_transform(entry[1], xf)
	else:
		_plain_hidden[id] = true
		mm.set_instance_transform(entry[1], Transform3D(Basis.from_scale(Vector3.ZERO), xf.origin))


## Düz karenin çeşidi ve yönü (kimliğinden). Seçilen boş kare de aynı çeşit ve yönle ayrıntılı çizilir (Görkem,
## 2026-12-13: boş kareye tıklayınca süsü kimlikten yeniden üretiliyor, kare başka bir kareye dönüşüyordu).
static func _plain_variant(id: String) -> int:
	return id.hash() % PLAIN_VARIANTS


static func _plain_basis(id: String) -> Basis:
	return Basis(Vector3.UP, ((id.hash() >> 8) % 4) * PI / 2.0)


## Kare boş mu (yer, köy, macera, nehir yok): seçilmese düz örnek olarak çizilirdi.
func _is_empty_tile(id: String) -> bool:
	var s := GameState.data
	var xy := id.split(",")
	var x := int(xy[0])
	var y := int(xy[1])
	return s.site_at(x, y) == null and s.any_village_at(x, y) == null and Adventures.at(s, x, y) == null \
			and not Rivers.is_river(s, x, y)


func _rebuild_plain() -> void:
	for child in _plain_root.get_children():
		child.queue_free()
	_plain_slots.clear()
	_plain_hidden.clear()
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var groups: Dictionary[String, Array] = {}
	for id in _entity_ids():
		var xy := id.split(",")
		var key := "%s|%d" % [World.terrain(db, s.map_seed, int(xy[0]), int(xy[1])), _plain_variant(id)]
		var xf := Transform3D(_plain_basis(id), _entity_position(id))
		if not groups.has(key):
			groups[key] = []
		groups[key].append([id, xf])
	for key: String in groups:
		var list: Array = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _variant_mesh(key)
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][1])
			_plain_slots[list[i][0]] = [mm, i, list[i][1]]
		var instance := MultiMeshInstance3D.new()
		instance.name = key.replace("|", "_")
		instance.multimesh = mm
		_plain_root.add_child(instance)


## Bir arazi çeşidinin meshi: kare modeli bir kez kurulur, levhası ve birleştirilmiş süsü tek meshe alınır.
func _variant_mesh(key: String) -> Mesh:
	var cache_key := "%s|%s" % [key, _tile_size]
	if _variant_meshes.has(cache_key):
		return _variant_meshes[cache_key]
	var parts := key.split("|")
	var db := GameData.db
	var tile := (load(db.visuals.scene_for(VISUAL_ID, 0)) as PackedScene).instantiate() as Node3D
	add_child(tile)
	tile.call("apply_visual", {"id": "plain:" + parts[1], "level": 0, "params": db.visuals.params_for(VISUAL_ID, 0),
			"selected": false, "under_construction": false, "target_level": 1, "terrain": parts[0],
			"tile_size": _tile_size, "site_kind": "", "label": ""})
	var mesh := ArrayMesh.new()
	for node in tile.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not _shown_within(mi, tile):
			continue
		var xf := tile.global_transform.affine_inverse() * mi.global_transform
		for surface in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(surface)
			arrays[Mesh.ARRAY_VERTEX] = xf * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			if arrays[Mesh.ARRAY_NORMAL] != null:
				var normals := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) \
						* (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
				for i in normals.size():
					normals[i] = normals[i].normalized()
				arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_TANGENT] = null
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var material := mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(surface)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	remove_child(tile)
	tile.queue_free()
	_variant_meshes[cache_key] = mesh
	return mesh


## Düğüm ve `root`'a kadar ataları görünür ve silinmeyi beklemiyor mu (birleştirilen parçalar sırada bekler).
static func _shown_within(node: Node, root: Node) -> bool:
	var n := node
	while n != null and n != root:
		if n.is_queued_for_deletion() or (n is Node3D and not (n as Node3D).visible):
			return false
		n = n.get_parent()
	return true


func _on_selection_requested(kind: String, id: String) -> void:
	if is_active() and kind == _selection_kind() and _plain_slots.has(id):
		select(id)
		camera.focus_on(_entity_position(id))   # arayüzden istenen kare (rapor, rehber): kamera oraya gider
		return
	super(kind, id)


## Zemin gövdesine (düz kareler) çarpan ışın: kare konumdan.
func _entity_id_at(hit: Dictionary) -> String:
	var collider := hit.get("collider") as Node
	if collider != null and collider.has_meta(GROUND_META):
		var p: Vector3 = hit["position"]
		var id := MapSite.key_of(roundi(p.x / _tile_size), roundi(p.z / _tile_size))
		return id if _plain_slots.has(id) else ""
	return super(hit)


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
	# Düz karelerin tıklama alanı: haritayı kaplayan tek alçak gövde (kare konumdan bulunur).
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.set_meta(GROUND_META, true)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(extent, 0.3, extent)
	shape.shape = box
	shape.position.y = 0.15
	body.add_child(shape)
	_static_root.add_child(body)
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
	# Çayır zemini harita alanının dışında bir çerçeve: harita karelerinden yüksekte durduğu için tek levha olunca
	# alçak kareleri (göller, 0,1 m) örtüyordu. Karelerin altında _build_static'in alçak levhası var.
	var color := Color.from_string(str(params.get("ground_color", "#9DB97E")), ground_color)
	var inner := extent / 2.0
	var band := half - inner
	for side: float in [-1.0, 1.0]:
		_add_slab(Vector3(0, 0, side * (inner + band / 2.0)), Vector3(half * 2.0, 0.2, band), color, y - 0.01)
		_add_slab(Vector3(side * (inner + band / 2.0), 0, 0), Vector3(band, 0.2, inner * 2.0), color, y - 0.01)
	# Kareler arasındaki aralıklar aynı renkte, en alçak karenin (göl) hemen altında.
	_add_slab(Vector3.ZERO, Vector3(inner * 2.0, 0.2, inner * 2.0), color, float(params.get("map_floor_y", 0.08)))
	var map_area := Scenery.rect_polygon(Vector2.ONE * (extent / 2.0 + float(params.get("map_gap", 0.6))))
	var outside := func(p: Vector2) -> float:
		return -1.0 if Geometry2D.is_point_in_polygon(p, map_area) else Scenery.distance_to_edge(p, map_area)
	var scenery := (load(scene) as PackedScene).instantiate() as Scenery
	_static_root.add_child(scenery)
	_built_river_sig = _river_signature()
	var extension: Dictionary = params.get("river_extension", {})
	if not extension.is_empty() and GameState.is_running():
		params = params.duplicate()
		params["rivers"] = _river_extensions(extension, extent / 2.0, half)
	scenery.build(params, Scenery.rect_polygon(Vector2(half, half)), y, outside)


## Haritanın nehirleri harita kenarında bitmesin: her nehrin girdiği ve çıktığı kenardan çevre katmanının sonuna kadar
## kıvrılan görsel uzantı (Scenery nehri; map_scenery.params.river_extension). Akış yönünde çizilir; desen haritanın
## nehir kareleriyle (UV.x = sıra × kare boyu, Rivers.flow) aynı yerden sürer.
func _river_extensions(rules: Dictionary, inner: float, half: float) -> Array:
	var db := GameState.db
	var s := GameState.data
	var result := []
	var step := float(rules.get("step", 8.0))
	var meander := float(rules.get("meander", 0.35))
	for i in s.rivers.size():
		var tiles: Array = s.rivers[i]["tiles"]
		if tiles.is_empty():
			continue
		var ends := [[tiles[0], "up", true], [tiles[tiles.size() - 1], "down", false]]
		for e: Array in ends:
			var pos: Vector2i = e[0]
			var dir := Vector2(Rivers.flow(db, s, pos.x, pos.y)[e[1]] as Vector2i)
			if dir == Vector2.ZERO or not _is_edge(pos, dir):
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([s.map_seed, i, e[1]])
			var start := Vector2(pos) * _tile_size + dir * (_tile_size / 2.0)
			var side := dir.orthogonal()
			var points: Array[Vector2] = [start, start + dir * 2.0]
			var lateral := 0.0
			var p := start + dir * 2.0
			while absf(p.x) < half and absf(p.y) < half:
				lateral = clampf(lateral + rng.randf_range(-1.0, 1.0) * meander * step, -step * 1.5, step * 1.5)
				p += dir * step
				points.append(p + side * lateral)
			var river := rules.duplicate()
			var raw := []
			if e[2]:   # gelen uç: uzaktan harita kenarına akar
				points.reverse()
				river["along_end"] = 0.0
			else:
				river["along_start"] = float(tiles.size()) * _tile_size
			for q in points:
				raw.append([q.x, q.y])
			river["points"] = raw
			result.append(river)
	return result


func _is_edge(pos: Vector2i, dir: Vector2) -> bool:
	var r := _map_radius()
	var n := Vector2(pos) + dir
	return absf(n.x) > r or absf(n.y) > r


func _river_signature() -> String:
	if not GameState.is_running():
		return ""
	return "%d|%s" % [GameState.data.map_seed, str(Rivers.to_list(GameState.data))]


## Durum yüklenince (açılış, köy değişimi, çevrimiçi ilk görüntü): harita başka boyuttaysa (tek oyunculu ↔ çok
## oyunculu) zemin yeniden kurulur; kamera etkin köye ortalanır.
## Aynı dünyada (köy geçişi, çevrimiçi görüntü) harita yeniden kurulmaz: 225 karenin sıfırdan kurulması
## saniyeler sürüyordu; yalnızca görseller eşitlenir (değişmeyen kare modelleri yeniden kurulmaz).
func _on_state_loaded() -> void:
	if GameState.data == null:
		return
	var signature := "%d|%s" % [GameState.data.map_seed, GameState.data.mode]
	if signature == _built_for and _plain_slots.size() == _entity_ids().size():
		_refresh_all()
		return
	_built_for = signature
	_rebuild()


func _rebuild_static_if_resized() -> void:
	if _map_radius() != _built_radius or _river_signature() != _built_river_sig:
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
## Bölgeler: her karenin zemini merkezini tutanın renginde yarı saydam (region_fill_alpha), komşusu başka bölgede olan
## kenarlarda kalın şerit (region_border_width; dış kenarı region_border_edge kadar koyu, sınır iki bölgenin
## renginden çift şerit olur).
func _rebuild_regions() -> void:
	if not GameState.is_running():
		return
	if not visible:
		_regions_stale = true
		return
	_regions_stale = false
	var sig := _regions_signature()
	if sig == _regions_sig:
		return
	_regions_sig = sig
	var db := GameState.db
	var s := GameState.data
	var params := db.visuals.params_for(VISUAL_ID, 0)
	var width := float(params.get("region_border_width", 0.24))
	var edge := minf(float(params.get("region_border_edge", 0.0)), width)
	var darken := float(params.get("region_border_edge_darken", 0.4))
	var fill_alpha := float(params.get("region_fill_alpha", 0.0))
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
			var h := float(heights.get(World.tile_terrain(db, s, x, y), 0.3)) + lift
			var c := Vector3(x * _tile_size, h, y * _tile_size)
			if fill_alpha > 0.0:
				var fill := Color(color, fill_alpha)
				var f := c - Vector3(0, 0.01, 0)
				var corners := [f + Vector3(-half, 0, -half), f + Vector3(half, 0, -half), f + Vector3(half, 0, half),
						f + Vector3(-half, 0, half)]
				st.set_color(fill)
				for i: int in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(corners[i])
				count += 1
			for dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + dir.x
				var ny := y + dir.y
				if absi(nx) > r or absi(ny) > r or Victory.region_at(s, nx, ny) == region:
					continue
				var along := Vector3(dir.y, 0.0, dir.x) * half
				var out := Vector3(dir.x, 0.0, dir.y)
				# Dış kenarda koyu şerit, içinde rengin kendisi.
				for band: Array in [[half, half - edge, color.darkened(darken)], [half - edge, half - width, color]]:
					if float(band[0]) <= float(band[1]):
						continue
					var a := c + out * float(band[0]) - along
					var b := c + out * float(band[0]) + along
					var a_in := c + out * float(band[1]) - along
					var b_in := c + out * float(band[1]) + along
					st.set_color(band[2])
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
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	st.set_material(material)
	_regions_mesh.mesh = st.commit()
	_regions_mesh.visible = Ambience.regions_shown()


# --- Sefer işaretleri ---

func _rebuild_markers() -> void:
	if not GameState.is_running():
		return
	var live := {}
	for move in GameState.data.moves:
		live[move.id] = true
		if not _markers.has(move.id):
			var soldiers := _army_size(move.troops, false) if Combat.total(move.troops) > 0 else 0
			var marker := _make_marker(move.type, Color(0, 0, 0, 0), soldiers,
					GameState.data.civilization if move.type != Expedition.TYPE_CARAVAN else "")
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
					_army_size(army.troops, false), site.civ if site != null else "")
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
			var attacker := GameState.data.player_by_id(int(attack["player_id"]))
			var marker := _make_marker("raid", PlayerColors.of(GameState.db, GameState.data, int(attack["player_id"])), 5,
					attacker.civilization if attacker != null else "")
			marker.scale = Vector3.ONE * 1.3
			_markers_root.add_child(marker)
			_incoming_markers[attack_id] = marker
	for id: int in _incoming_markers.keys():
		if not incoming_live.has(id):
			_incoming_markers[id].queue_free()
			_incoming_markers.erase(id)
	# Ortak saldırılar: görüntüdeki her kamp (rakibinki de) ve takımın yürüyen ordusu (rakibe yürüyen ordu
	# yaklaşan ordular listesinden çizilir).
	var joint_live := {}
	for joint in GameState.data.joint_attacks:
		if joint.is_marching() and joint.hidden:
			continue
		joint_live[joint.id] = true
		var existing: Node3D = _joint_markers.get(joint.id)
		if existing != null and existing.get_meta("marching", false) != joint.is_marching():
			existing.queue_free()   # kamp yürüyüşe geçti: çadırsız sancak
			_joint_markers.erase(joint.id)
		if not _joint_markers.has(joint.id):
			var opener := GameState.data.player_by_id(joint.owner)
			var soldiers := 6 if joint.hidden else clampi(_army_size(joint.troops(), false), ARMY_MIN, ARMY_MAX)
			var marker := _make_marker("raid", PlayerColors.of(GameState.db, GameState.data, joint.owner), soldiers,
					opener.civilization if opener != null else "")
			marker.scale = Vector3.ONE * 1.3
			marker.set_meta("marching", joint.is_marching())
			if joint.is_gathering():
				_add_tents(marker, PlayerColors.of(GameState.db, GameState.data, joint.owner))
			_markers_root.add_child(marker)
			_joint_markers[joint.id] = marker
	for id: int in _joint_markers.keys():
		if not joint_live.has(id):
			_joint_markers[id].queue_free()
			_joint_markers.erase(id)
	_update_markers(GameClock.now())


func _process(_delta: float) -> void:
	if _marker_card.visible and Time.get_ticks_msec() / 1000.0 > _marker_card_until:
		_marker_card.hide()
	if not _pending_details.is_empty():
		_build_pending_details()
	var now := GameClock.now()
	if not _markers.is_empty() or not _rival_markers.is_empty() or not _incoming_markers.is_empty() \
			or not _joint_markers.is_empty():
		_update_markers(now)
	_update_raid_marker(now)


## Tıklama yürüyen bir işaretin üstündeyse onun bilgisini gösterir, değilse kareyi seçer.
func _on_camera_clicked(screen_position: Vector2) -> void:
	var picked := _marker_at(screen_position)
	if picked.is_empty():
		_marker_card.hide()
		super(screen_position)
		return
	_show_marker_card(picked, screen_position)


## Ekranda tıklanan noktaya en yakın görünür işaret: {"kind": "move" | "rival" | "incoming" | "joint" | "raid", "id"}.
func _marker_at(screen_position: Vector2) -> Dictionary:
	var best := {}
	var best_d := MARKER_PICK_PX
	var groups := [["move", _markers], ["rival", _rival_markers], ["incoming", _incoming_markers], ["joint", _joint_markers]]
	if _raid_marker != null:
		groups.append(["raid", {0: _raid_marker}])
	for group: Array in groups:
		var markers: Dictionary = group[1]
		for id: Variant in markers:
			var marker: Node3D = markers[id]
			if marker == null or not marker.is_visible_in_tree():
				continue
			var point: Vector3 = marker.global_position + Vector3(0, 0.6, 0)
			if camera.is_position_behind(point):
				continue
			var d := camera.unproject_position(point).distance_to(screen_position)
			if d < best_d:
				best_d = d
				best = {"kind": group[0], "id": int(id)}
	return best


func _build_marker_card() -> void:
	_marker_card_layer.layer = 5
	add_child(_marker_card_layer)
	_marker_card.theme_type_variation = &"CardPanel"
	_marker_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker_card.hide()
	_marker_card_layer.add_child(_marker_card)
	_marker_text.bbcode_enabled = true
	_marker_text.fit_content = true
	_marker_text.scroll_active = false
	_marker_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_marker_text.add_theme_color_override("default_color", Color("#3A2A1E"))
	_marker_text.add_theme_font_size_override("normal_font_size", 16)
	_marker_text.add_theme_font_size_override("bold_font_size", 17)
	_marker_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker_card.add_child(_marker_text)


func _show_marker_card(picked: Dictionary, screen_position: Vector2) -> void:
	if _marker_card.get_parent() == null:
		_build_marker_card()
	var text := _marker_info(str(picked["kind"]), int(picked["id"]))
	if text.is_empty():
		return
	_marker_text.text = text
	_marker_card.reset_size()
	_marker_card.show()
	EventBus.sound_requested.emit("select")
	var size := _marker_card.get_combined_minimum_size()
	var view := get_viewport().get_visible_rect().size
	_marker_card.position = Vector2(clampf(screen_position.x + 18.0, 8.0, view.x - size.x - 8.0),
			clampf(screen_position.y - size.y - 12.0, 8.0, view.y - size.y - 8.0))
	_marker_card_until = Time.get_ticks_msec() / 1000.0 + MARKER_INFO_SEC


## İşaretin bilgisi (BBCode): kim, nereye, birlikler (kendi seferlerinde ve görülebilenlerde), kahraman, varış.
func _marker_info(kind: String, id: int) -> String:
	var db := GameState.db
	var s := GameState.data
	var now := GameClock.now()
	var lines := PackedStringArray()
	match kind:
		"move":
			var move: Expedition = null
			for m in s.moves:
				if m.id == id:
					move = m
			if move == null:
				return ""
			var site := s.site_at(move.x, move.y)
			var place := UiText.site_name(db, site) if site != null else (s.any_village_at(move.x, move.y).name
					if s.any_village_at(move.x, move.y) != null else "kare")
			if move.type == Expedition.TYPE_ADVENTURE:
				place = "Macera"
			var from := s.village_or_capital(move.from_village)
			lines.append("[b]%s[/b] %s %s %s" % [UiText.move_type_name(move.type), "←" if move.is_return() else "→",
					place, UiText.coord(move.x, move.y)])
			lines.append("%s köyünden" % from.name if not move.is_return() else "%s köyüne dönüyor" % from.name)
			if Combat.total(move.troops) > 0:
				lines.append("Birlikler: %s" % UiText.troops_text(db, move.troops))
			if move.hero:
				lines.append("Kahraman: %s · seviye %d · can %d / %d · taşıma %s" % [s.hero_name, Hero.level(db, s),
						roundi(s.hero_health), roundi(db.hero.max_health), UiText.number(Hero.carry(db, s))])
			if not move.rulers.is_empty():
				var names := PackedStringArray()
				for ruler_id in move.rulers:
					names.append(Rulers.name_of(db, ruler_id))
				lines.append("Hükümdar: %s" % ", ".join(names))
			if Combat.total(move.loot) > 0:
				lines.append("Ganimet: %s" % UiText.resources_text(db, move.loot))
			lines.append("Varış: %s" % UiText.duration(maxf(0.0, move.end_time - now)))
		"rival":
			for army in s.rival_attacks:
				if army.id == id:
					var rival := Rivals.site_of(s, army)
					var target := s.village_or_capital(army.target_id)
					lines.append("[b]%s ordusu[/b] → %s" % [rival.name if rival != null else "Rakip", target.name])
					lines.append("Birlikler: %s" % UiText.troops_text(db, army.troops))
					lines.append("Varış: %s" % UiText.duration(maxf(0.0, army.end_time - now)))
		"incoming":
			for attack in Pvp.incoming(s):
				if int(attack["id"]) == id:
					lines.append("[b]%s ordusu[/b] → %s" % [attack["attacker"], attack["village_name"]])
					lines.append("Birlikleri bilinmiyor (keşif gönder)")
					lines.append("Varış: %s" % UiText.duration(maxf(0.0, float(attack["end_time"]) - now)))
		"joint":
			var joint := JointAttacks.by_id(s, id)
			if joint != null:
				var opener := s.player_by_id(joint.owner)
				var target := s.any_village_by_id(joint.target_village)
				lines.append("[b]Ortak saldırı[/b] · %s" % (Pvp.display_name(opener) if opener != null else ""))
				if not joint.hidden:
					lines.append("Hedef: %s" % (target.name if target != null else "?"))
					lines.append("Birlikler: %s (%d grup)" % [UiText.troops_text(db, joint.troops()), joint.groups.size()])
				lines.append(("Kamp: dağılmasına %s" % UiText.duration(maxf(0.0, joint.expires_time - now))) if joint.is_gathering()
						else "Varış: %s" % UiText.duration(maxf(0.0, joint.march_end - now)))
		"raid":
			var march := s.raid_march
			if march != null:
				lines.append("[b]Eşkıya baskını[/b] → %s" % s.village_or_capital(march.target_id).name)
				lines.append("Birlikler: %s" % UiText.troops_text(db, march.troops))
				lines.append("Varış: %s" % UiText.duration(maxf(0.0, march.end_time - now)))
	return "\n".join(lines)


## Baskın ordusu yoldayken obadan köye yaklaşan eşkıya sancağı.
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
	# Eşkıyalar kalkış obasından hedef köye yürür (raid_march; oba sonradan temizlense de aynı yol).
	var march := s.raid_march
	var home := _village_position(s.village_or_capital(march.target_id))
	var from := Vector3(march.x * _tile_size, 0.0, march.y * _tile_size)
	_place_marker(_raid_marker, from, home, march.progress(now))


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
	# Ortak saldırılar: kampta duran sancak; yürüyen ordu kamptan hedefe.
	for joint in GameState.data.joint_attacks:
		var joint_marker: Node3D = _joint_markers.get(joint.id)
		if joint_marker == null:
			continue
		var camp := Vector3(joint.x * _tile_size, 0.0, joint.y * _tile_size)
		var target_village := GameState.data.any_village_by_id(joint.target_village)
		if joint.is_marching() and target_village != null:
			var span := maxf(0.001, joint.march_end - joint.march_start)
			_place_marker(joint_marker, camp, _village_position(target_village),
					clampf((now - joint.march_start) / span, 0.0, 1.0))
		else:
			_place_marker(joint_marker, camp, camp, 0.0)


## Sefer sancağı ve altında yürüyen bölük; renk `move_colors[type]`'tan, `color` verilirse (a > 0) o renk.
## `soldiers`: bölükteki figür sayısı (0 = yalnızca sancak). `civ` verilirse ve medeniyetin bayrağı varsa
## (civilizations.json › flag) bez o bayrağın resmi (Görkem'in isteği, 2026-12-11), yoksa düz renk.
func _make_marker(type: String, color: Color = Color(0, 0, 0, 0), soldiers: int = 0, civ: String = "") -> Node3D:
	var colors: Dictionary = GameData.db.visuals.params_for(VISUAL_ID, 0).get("move_colors", {})
	var material := StandardMaterial3D.new()
	material.albedo_color = color if color.a > 0.0 else Color.from_string(str(colors.get(type, "")), Color.WHITE)
	var root := Node3D.new()
	var pole := BoxMesh.new()
	pole.size = Vector3(0.1, MARKER_HEIGHT, 0.1)
	var pole_instance := MeshInstance3D.new()
	pole_instance.mesh = pole
	pole_instance.position = Vector3(0, MARKER_HEIGHT / 2.0, 0)
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color("#5A3E28")
	pole_instance.material_override = pole_material
	root.add_child(pole_instance)
	var flag_center := Vector3(FLAG_SIZE.x / 2.0 + 0.04, MARKER_HEIGHT - FLAG_SIZE.y / 2.0 - 0.05, 0)
	var texture := flag_texture(civ)
	if texture != null:
		# Rüzgârda dalgalanan medeniyet bayrağı (Görkem, 2026-12-13: düz dörtgendi, kıpırdamıyordu).
		var cloth := PlaneMesh.new()
		cloth.size = FLAG_SIZE
		cloth.orientation = PlaneMesh.FACE_Z
		cloth.subdivide_width = 7
		cloth.subdivide_depth = 2
		var flag_instance := MeshInstance3D.new()
		flag_instance.mesh = cloth
		flag_instance.position = flag_center
		flag_instance.material_override = Ambience.flag_material(material.albedo_color, false, texture)
		root.add_child(flag_instance)
	else:
		var flag := BoxMesh.new()
		flag.size = Vector3(FLAG_SIZE.x, FLAG_SIZE.y, 0.06)
		var flag_instance := MeshInstance3D.new()
		flag_instance.mesh = flag
		flag_instance.position = flag_center
		flag_instance.material_override = material
		root.add_child(flag_instance)
	# Bayraklı seferde askerler medeniyetin renginde (civilizations.json › color).
	var army_color := material.albedo_color
	if texture != null and GameData.db.civilizations.colors.has(civ):
		army_color = GameData.db.civilizations.colors[civ]
	_add_army(root, army_color, soldiers)
	return root


## Ortak saldırı kampının çadırları: sancağın çevresinde üç küçük dört yüzlü çadır (açanın renginde, açık tonda).
func _add_tents(root: Node3D, color: Color) -> void:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = color.lerp(Color("#F2E6CF"), 0.55)
	cloth.roughness = 1.0
	for spot: Vector3 in [Vector3(-0.75, 0, 0.35), Vector3(0.7, 0, 0.45), Vector3(0.05, 0, -0.75)]:
		var tent := CylinderMesh.new()
		tent.top_radius = 0.0
		tent.bottom_radius = 0.42
		tent.height = 0.55
		tent.radial_segments = 4
		tent.rings = 1
		var instance := MeshInstance3D.new()
		instance.mesh = tent
		instance.material_override = cloth
		instance.position = spot + Vector3(0, 0.275, 0)
		instance.rotation.y = PI / 4.0
		root.add_child(instance)


## Medeniyetin bayrak dokusu (Ambience.flag_texture; bayrağı yoksa null).
static func flag_texture(civ: String) -> Texture2D:
	return Ambience.flag_texture(GameData.db, civ)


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


## Sancağı yolun `t` noktasına koyar, gittiği yöne çevirir ve bölüğü yürütür. Yol nehri köprüden geçiyorsa
## (Rivers.route) sancak köprüye uğrayarak yürür.
func _place_marker(marker: Node3D, from: Vector3, to: Vector3, t: float) -> void:
	var path := _march_path(from, to)
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var along := clampf(t, 0.0, 1.0) * total
	var seg_from := from
	var seg_to := to
	var at := from.lerp(to, t)
	for i in path.size() - 1:
		var length := path[i].distance_to(path[i + 1])
		if along <= length or i == path.size() - 2:
			seg_from = path[i]
			seg_to = path[i + 1]
			at = seg_from.lerp(seg_to, clampf(along / maxf(length, 0.0001), 0.0, 1.0))
			break
		along -= length
	marker.position = at + Vector3(0, _ground_height(at) + MARKER_LIFT, 0)
	var dir := seg_to - seg_from
	if dir.length_squared() > 0.0001:
		marker.rotation.y = atan2(dir.x, dir.z)
	var moving := t > 0.0 and t < 1.0
	var clock := Time.get_ticks_msec() / 1000.0
	var figures: Array = marker.get_meta("soldiers", [])
	for figure: Node3D in figures:
		figure.position.y = (absf(sin(clock * MARCH_RATE + float(figure.get_meta("phase")))) * MARCH_BOB
				if moving else 0.0)


## Yürüyüşün dünyadaki yolu: kareler arası nehir yolu (köprüden dolanma) dünya konumuna çevrilir.
func _march_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var path: Array[Vector3] = [from, to]
	if not GameState.is_running() or GameState.data.river_tiles.is_empty():
		return path
	var a := Vector2i(roundi(from.x / _tile_size), roundi(from.z / _tile_size))
	var b := Vector2i(roundi(to.x / _tile_size), roundi(to.z / _tile_size))
	var route := Rivers.route(GameState.db, GameState.data, a, b)
	if route.size() <= 2:
		return path
	path = [from]
	for i in range(1, route.size() - 1):
		path.append(Vector3(route[i].x * _tile_size, 0.0, route[i].y * _tile_size))
	path.append(to)
	return path


## Dünya konumundaki karenin arazi yüksekliği (visuals.json › map_tile.params.terrain_heights).
func _ground_height(at: Vector3) -> float:
	if not GameState.is_running():
		return 0.0
	var x := roundi(at.x / _tile_size)
	var y := roundi(at.z / _tile_size)
	var heights: Dictionary = GameState.db.visuals.params_for(VISUAL_ID, 0).get("terrain_heights", {})
	return float(heights.get(World.tile_terrain(GameState.db, GameState.data, x, y), 0.3))

