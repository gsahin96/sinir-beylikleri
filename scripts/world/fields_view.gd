extends EntityView
## Araziler görünümü: köy altıgeninin çevresinde halka halinde kaynak alanları.
## Alanların sahneleri visuals.json'dan (alan türü kimliğiyle), yerleşim fields_layout.json'dan gelir.
## Ortadaki köy altıgeni köyün minyatürüdür (visuals.json › village_hex; Konak ve Sur aşamasına, inşa
## edilmiş bina sayısına göre değişir); tıklamak Köy görünümüne geçer. Varlık kimliği alan sırasıdır ("0".."17").

const VILLAGE_HEX_ID := "village"
## visuals.json'daki görsel varlık kimliği (GameDb.VIEW_ENTITY_IDS).
const VILLAGE_HEX_ID_VISUAL := "village_hex"
## Çevre ormanı (visuals.json › fields_scenery; Scenery).
const SCENERY_ID := "fields_scenery"
## Zemin altıgeninin üst yüzeyi (y).
const GROUND_TOP := -0.18

@export var ground_color: Color = Color("#6E8B4E")
@export var ground_border_color: Color = Color("#4E6638")

## Üretim sayıları (Görkem'in isteği, 2026-12-14 "olaylar canlansın"; EventFx.float_gain): her alan ürettiğini
## biriktirir; en az 1 birim olunca ve son gösterimden POP_INTERVAL aralığında bir süre geçince alanın üstünden
## kaynak simgesi ve "+N" yükselir. Depo doluysa (üretim boşa gidiyor) gösterilmez.
const POP_INTERVAL := Vector2(4.0, 9.0)
const POP_HEIGHT := 1.8
## Alanların üretim hızı bu aralıkla (sn) yeniden hesaplanır.
const POP_RATE_REFRESH := 1.0

var _village_model: Node3D
var _hex_stale := false
## Alan sırası → altıgen yuvası (fields_layout.json › group_angles; boşsa sıra = yuva) ve tür dilimleri
## ({tür: [merkez açı, yarı genişlik]} derece; çevre bu dilimlerin arkasını türüne göre süsler).
var _slot_of: Array[int] = []
var _sectors: Dictionary = {}
var _pop_acc: Array[float] = []
var _pop_wait: Array[float] = []
var _pop_rates: Array[float] = []
var _pop_refresh := 0.0


func _ready() -> void:
	super()
	EventBus.field_level_changed.connect(func(index: int, _level: int) -> void: _refresh(str(index)))
	EventBus.village_renamed.connect(_update_village_hex)
	EventBus.building_level_changed.connect(func(_id: String, _level: int) -> void: _update_village_hex())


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
	if _slot_of.is_empty():
		_group_fields()
	var p := HexLayout.to_world(hexes[_slot_of[int(id)]], layout.hex_radius() * layout.spacing)
	return Vector3(p.x, 0.0, p.y)


## Aynı türden alanlar yan yana (Görkem, 2026-12-15): yuvalar açıya göre sıralanır, her tür ardışık bir dilim alır;
## dilimlerin başlangıcı türlerin hedef açılarına (group_angles) en yakın olacak biçimde seçilir. Alanın türü,
## seviyesi ve kayıttaki sırası değişmez; yalnızca ekrandaki yeri.
func _group_fields() -> void:
	var db := GameData.db
	var layout := db.fields_layout
	var hexes := HexLayout.rings(layout.rings)
	var count := db.fields.layout.size()
	_slot_of.clear()
	for i in count:
		_slot_of.append(i)
	_sectors.clear()
	if layout.group_angles.is_empty():
		return
	var angles: Array[float] = []
	for k in count:
		var p := HexLayout.to_world(hexes[k], 1.0)
		angles.append(fposmod(rad_to_deg(atan2(p.y, p.x)), 360.0))
	var by_angle: Array[int] = []
	for k in count:
		by_angle.append(k)
	by_angle.sort_custom(func(a: int, b: int) -> bool: return angles[a] < angles[b])
	var types: Array[String] = []
	for type_id: String in layout.group_angles:
		if db.fields.layout.has(type_id):
			types.append(type_id)
	types.sort_custom(func(a: String, b: String) -> bool:
		return layout.group_angles[a] < layout.group_angles[b])
	var best_start := 0
	var best_error := INF
	for start in count:
		var error := 0.0
		var at := start
		for type_id in types:
			var n := db.fields.layout.count(type_id)
			error += absf(angle_difference(deg_to_rad(_mean_angle(angles, by_angle, at, n)),
					deg_to_rad(layout.group_angles[type_id])))
			at += n
		if error < best_error:
			best_error = error
			best_start = start
	var at := best_start
	for type_id in types:
		var n := db.fields.layout.count(type_id)
		var slots: Array[int] = []
		for k in n:
			slots.append(by_angle[(at + k) % count])
		var mean := _mean_angle(angles, by_angle, at, n)
		var half := 0.0
		for slot in slots:
			half = maxf(half, absf(rad_to_deg(angle_difference(deg_to_rad(mean), deg_to_rad(angles[slot])))))
		_sectors[type_id] = [mean, half]
		var k := 0
		for i in count:
			if db.fields.layout[i] == type_id:
				_slot_of[i] = slots[k]
				k += 1
		at += n


## Açıya göre sıralı yuvalardan `from`'dan başlayan `n` tanesinin ortalama açısı (derece, çember üstünde).
static func _mean_angle(angles: Array[float], by_angle: Array[int], from: int, n: int) -> float:
	var v := Vector2.ZERO
	for k in n:
		var a := deg_to_rad(angles[by_angle[(from + k) % by_angle.size()]])
		v += Vector2(cos(a), sin(a))
	return fposmod(rad_to_deg(v.angle()), 360.0)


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
	_update_village_hex()


func set_active(active: bool) -> void:
	super.set_active(active)
	if active and _hex_stale:
		_update_village_hex()


## Köy minyatürünü durumdan günceller: köy adı, Konak aşaması (inşaat süresi etkili bina), Sur aşaması
## (savunma etkili bina; inşa edilmediyse 0), inşa edilmiş bina sayısı. Bina kimlikleri kodda yazılmaz.
func _update_village_hex() -> void:
	if _village_model == null or not GameState.is_running() or not _village_model.has_method("apply_visual"):
		return
	if not visible:
		_hex_stale = true   # Araziler açılınca güncellenir (gizliyken her bina yükseltmesinde ~8 ms)
		return
	_hex_stale = false
	var db := GameState.db
	var s := GameState.data
	var built := 0
	for building in db.buildings.values():
		if s.building_level(building.id) > 0:
			built += 1
	_village_model.apply_visual({
		"id": VILLAGE_HEX_ID,
		"name": s.village_name,
		"level": _effect_building_level("construction_time_factor"),
		"params": db.visuals.params_for(VILLAGE_HEX_ID_VISUAL, 0),
		"selected": false,
		"under_construction": false,
		"hex_radius": db.fields_layout.hex_radius(),
		"konak_stage": _effect_building_stage("construction_time_factor"),
		"wall_stage": _effect_building_stage("defense"),
		"buildings_built": built,
		"civ": s.civilization,
	})


func _effect_building_level(effect: String) -> int:
	var found := GameState.db.buildings_with_effect(effect)
	return GameState.data.building_level(found[0].id) if not found.is_empty() else 0


## Etkiyi taşıyan binanın modelindeki aşama (visuals.json › params.stage); inşa edilmediyse 0.
func _effect_building_stage(effect: String) -> int:
	var found := GameState.db.buildings_with_effect(effect)
	if found.is_empty():
		return 0
	var level := GameState.data.building_level(found[0].id)
	if level <= 0:
		return 0
	return int(GameState.db.visuals.params_for(found[0].id, level).get("stage", 1))


func _build_static() -> void:
	var layout := GameData.db.fields_layout
	var radius := layout.hex_radius()
	var cell := radius * layout.spacing
	# Zemin: tüm halkaları ve payı kapsayan büyük altıgen.
	var ground_radius := cell * sqrt(3.0) * layout.rings + radius + layout.ground_margin
	camera.pan_bounds = Rect2(-ground_radius, -ground_radius, ground_radius * 2.0, ground_radius * 2.0)
	_add_ambience(camera.pan_bounds, GROUND_TOP)

	# Çevre ormanı (visuals.json › fields_scenery; yalnızca görsel).
	var scenery_scene := GameData.db.visuals.scene_for(SCENERY_ID, 0)
	if not scenery_scene.is_empty():
		var scenery := (load(scenery_scene) as PackedScene).instantiate() as Scenery
		_static_root.add_child(scenery)
		var centers: Array[Vector2] = [Vector2.ZERO]
		for id in _entity_ids():
			var c := _entity_position(id)
			centers.append(Vector2(c.x, c.z))
		var occupied := func(p: Vector2) -> float:
			var best := INF
			for c in centers:
				best = minf(best, p.distance_to(c) - radius)
			return best
		var params := GameData.db.visuals.params_for(SCENERY_ID, 0).duplicate(true)
		# Tür dilimlerinin arkası türüne göre (orman, dağ, ova, kızıl toprak; params.sector_kinds).
		var kinds: Dictionary = params.get("sector_kinds", {})
		var sectors: Array = []
		for type_id: String in _sectors:
			if kinds.has(type_id):
				sectors.append({"angle": _sectors[type_id][0],
						"half": float(_sectors[type_id][1]) + float(params.get("sector_margin", 12.0)),
						"kind": str(kinds[type_id])})
		params["sectors"] = sectors
		var hex := Scenery.hex_polygon(ground_radius)
		scenery.build(params, hex, GROUND_TOP, occupied)
		# Uzak katman: zemin ekranın kenarına kadar sürer, alanların çevresinin dışı orman (sade ağaçlar).
		var far := Scenery.far_params(params)
		if not far.is_empty():
			var half := float(far.get("half_size", 80.0))
			_add_slab(Vector3.ZERO, Vector3(half * 2.0, 0.2, half * 2.0), ground_color, GROUND_TOP, "ground")
			var outside := func(p: Vector2) -> float:
				return -1.0 if Geometry2D.is_point_in_polygon(p, hex) else Scenery.distance_to_edge(p, hex)
			var wilds := (load(scenery_scene) as PackedScene).instantiate() as Scenery
			wilds.name = "Wilds"
			_static_root.add_child(wilds)
			wilds.build(far, Scenery.rect_polygon(Vector2(half, half)), GROUND_TOP, outside)
		else:
			_add_hex(Vector3.ZERO, ground_radius + 2.0, 0.2, ground_border_color, -0.2)
			_add_hex(Vector3.ZERO, ground_radius, 0.2, ground_color, GROUND_TOP)

	# Ortadaki köy altıgeni (tıklanınca Köy görünümüne geçer).
	var village := Node3D.new()
	village.name = "VillageHex"
	village.set_meta(META_ENTITY_ID, VILLAGE_HEX_ID)
	_static_root.add_child(village)
	var scene := GameData.db.visuals.scene_for(VILLAGE_HEX_ID_VISUAL, 0)
	if not scene.is_empty():
		_village_model = (load(scene) as PackedScene).instantiate()
		village.add_child(_village_model)
		# Araziler 2B çizimse çizimler kameraya doğru kaydırılır; köy altıgeni de aynı miktarda kaydırılsın ki
		# arkasındaki arazilerin çizimleri onun önüne geçmesin (ortografik kamera: ekrandaki yeri değişmez).
		if _uses_sprite_fields():
			_village_model.position = SpriteBuildingModel.CAMERA_BACK * SpriteFieldModel.DEPTH_SHIFT
	_update_village_hex()


## Arazilerden biri 2B çizimle mi gösteriliyor (visuals.json › SpriteFieldModel sahnesi).
func _uses_sprite_fields() -> bool:
	for type_id: String in GameData.db.fields.type_ids:
		if GameData.db.visuals.scene_for(type_id, 0).ends_with("sprite_field_model.tscn"):
			return true
	return false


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


func _process(delta: float) -> void:
	if not GameState.is_running() or GameState.is_paused() or not is_visible_in_tree():
		return
	var db := GameState.db
	var s := GameState.data
	var count := s.field_levels.size()
	if _pop_acc.size() != count:
		_pop_acc.resize(count)
		_pop_rates.resize(count)
		_pop_wait.resize(count)
		for i in count:
			_pop_acc[i] = 0.0
			_pop_wait[i] = randf_range(0.0, POP_INTERVAL.y)
		_pop_refresh = 0.0
	_pop_refresh -= delta
	if _pop_refresh <= 0.0:
		_pop_refresh = POP_RATE_REFRESH
		var bonuses := Economy.production_bonus(db, s)
		for i in count:
			var resource := db.fields.types[db.fields.layout[i]].resource
			var full := s.resources[resource] >= Economy.capacity(db, s, resource)
			_pop_rates[i] = 0.0 if full else Economy.field_production_per_hour(db, s, i, -1, bonuses) / 3600.0
	for i in count:
		_pop_acc[i] += _pop_rates[i] * delta
		_pop_wait[i] -= delta
		if _pop_wait[i] > 0.0 or _pop_acc[i] < 1.0 or not _slots.has(str(i)):
			continue
		var amount := floori(_pop_acc[i])
		_pop_acc[i] -= amount
		_pop_wait[i] = randf_range(POP_INTERVAL.x, POP_INTERVAL.y)
		var resource := db.fields.types[db.fields.layout[i]].resource
		EventFx.float_gain(_entities_root, _slots[str(i)].position + Vector3(0, POP_HEIGHT, 0),
				Icons.texture(db, resource, EventFx.GAIN_ICON), "+%s" % UiText.number(amount),
				db.resources[resource].color.lightened(0.55))
