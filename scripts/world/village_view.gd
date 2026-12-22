extends EntityView
## Köy içi görünüm: zemin, yollar, binalar ve köy yaşamı (yürüyen köylüler, nöbetçiler; visuals.json › village_life).
## Binaların sahneleri visuals.json'dan, konumları village_layout.json'dan gelir.

## Köy çevresi (visuals.json › village_scenery).
const SCENERY_ID := "village_scenery"
## Şehir görünümü: sokaklar, meydan, sur içi (visuals.json › village_town).
const TOWN_ID := "village_town"

var _town: TownStreets = null
var _town_params: Dictionary = {}
## Şehir görünümünün kurulduğu medeniyet (görünüm, kayıt yüklenmeden önce kurulur: yüklenince değiştiyse yeniden).
var _town_civ := ""
## Zeminin üst yüzeyi (y).
const GROUND_TOP := -0.18

@export var ground_color: Color = Color("#6E8B4E")
@export var ground_border_color: Color = Color("#4E6638")
@export var road_color: Color = Color("#B8A27A")
@export var ground_border: float = 3.0


func _ready() -> void:
	super()
	if _sky != null:   # yeni doğa mevsim rengini malzemeden alır
		_sky.screen_foliage = not GameData.db.visuals.params_for(SCENERY_ID, 0).has("nature")
	EventBus.building_level_changed.connect(func(building_id: String, _level: int) -> void:
		_refresh(building_id)
		_refresh_houses())
	EventBus.field_level_changed.connect(func(_index: int, _level: int) -> void: _refresh_houses())


func _selection_kind() -> String:
	return "building"


func _entity_ids() -> Array[String]:
	# Yalnızca başkentte kurulan binalar (Saray, Medrese, İbadethane, Ağıl, Tabakhane, Aşhane; Görkem 2026-12-21)
	# diğer köylerde gösterilmez.
	if GameState.data == null or GameState.data.village.capital:
		return GameData.db.building_ids
	return GameData.db.building_ids.filter(func(id: String) -> bool: return not GameData.db.buildings[id].capital_only)


func _entity_position(id: String) -> Vector3:
	var plot: Vector2 = GameData.db.village_layout.plots.get(id, Vector2.ZERO)
	return Vector3(plot.x, 0.0, plot.y)


func _entity_level(id: String) -> int:
	return GameState.data.building_level(id)


## Binalar sokağa ya da meydana döner (VillagePlan.facing; Görkem, 2026-12-16). Sur dönmez.
func _entity_rotation(id: String) -> float:
	return 0.0 if id == _wall_id() else VillagePlan.facing(GameData.db.village_layout, id)


## Savunma etkili binanın (Sur) kimliği; yoksa "".
func _wall_id() -> String:
	var walls := GameData.db.buildings_with_effect("defense")
	return walls[0].id if not walls.is_empty() else ""


## Binaların arsa kenarı (döndürme dahil kapladığı kare; Sur hariç): şehir görünümü ve çevre ağaçları kaçınsın.
func _plot_extents() -> Dictionary:
	var layout := GameData.db.village_layout
	var extents := {}
	var wall := _wall_id()
	for id: String in layout.plots:
		if id != wall:
			extents[id] = VillagePlan.half_extent(layout, id) * 2.0
	return extents


## Oyuncunun medeniyetine özgü model varsa o (visuals.json › "roma:konak").
func _visual_entity(id: String) -> String:
	return GameData.db.visuals.entity_for(GameState.data.civilization, id) if GameState.is_running() else id


func _entity_info(id: String) -> Dictionary:
	var building := GameState.db.buildings[id]
	var job := GameState.data.job_in(GameStateData.SLOT_VILLAGE)
	var constructing := job != null and job.building_id == id
	var info := {"name": building.name, "max_level": building.max_level, "under_construction": constructing}
	if constructing:
		info["target_level"] = job.to_level
	if id != _wall_id():
		# Arsa binaya göre (village_layout.json › plot_sizes); model ölçeği arsaya uyar, dönünce arka yüzler de süslenir.
		var layout := GameData.db.village_layout
		var fit := layout.fit_of(id)
		info["plot_size"] = layout.size_of(id)
		info["plot_fit"] = [fit.x, fit.y]
		info["facing"] = roundi(rad_to_deg(_entity_rotation(id)))
	return info


func _request_upgrade(id: String) -> void:
	GameState.request_upgrade_building(id)


## Şehir görünümü (visuals.json › village_town, medeniyete özgü "roma:village_town"; yalnızca görsel): sur içinde
## toprak zemin, Arnavut kaldırımı sokaklar, meydan, ağaçlar. Kurulamazsa false (eski düz yollar çizilir).
func _build_town() -> bool:
	var db := GameData.db
	var civ := GameState.data.civilization if GameState.is_running() else ""
	_town_civ = civ
	var entity := db.visuals.entity_for(civ, TOWN_ID)
	var scene := db.visuals.scene_for(entity, 0)
	var params := db.visuals.params_for(entity, 0)
	if scene.is_empty() or not bool(params.get("enabled", true)):
		return false
	var plots := {}
	var extents := _plot_extents()
	for id: String in extents:
		plots[id] = db.village_layout.plots[id]
	var town := (load(scene) as PackedScene).instantiate() as TownStreets
	_static_root.add_child(town)
	var decor := _decor_rules(civ)
	town.build(params, db.village_layout.roads, db.village_layout.road_width, _wall_radii(), plots,
			db.village_layout.plot_size, GROUND_TOP, extents, _decor_circles(decor))
	_town = town
	_town_params = params
	_build_decor(decor, town)
	_refresh_houses()
	return true


## Meydan ve sokak dekorları (Görkem'in isteği, 2026-12-16; yalnızca görsel): medeniyetin şehir görünümündeki
## `decor` {enabled, scene, scale, items}; öğe listesi yazılmamışsa varsayılan `village_town`'ınki (yerler bütün
## medeniyetlerde aynı, parçalar medeniyetin dekor modelinden). Kapalıysa ya da sahne yoksa {}.
func _decor_rules(civ: String) -> Dictionary:
	var visuals := GameData.db.visuals
	var own: Dictionary = visuals.params_for(visuals.entity_for(civ, TOWN_ID), 0).get("decor", {})
	var base: Dictionary = visuals.params_for(TOWN_ID, 0).get("decor", {})
	if own.is_empty() and base.is_empty():
		return {}
	var rules := base.duplicate()
	rules.merge(own, true)
	if not bool(rules.get("enabled", true)) or str(rules.get("scene", "")).is_empty():
		return {}
	return rules


## Dekor öğelerinin kapladığı daireler (x, z, yarıçap × ölçek): ağaçlar ve tarlalar kaçınsın.
func _decor_circles(rules: Dictionary) -> Array[Vector3]:
	var circles: Array[Vector3] = []
	var scale_all := float(rules.get("scale", 1.0))
	for item: Dictionary in rules.get("items", []):
		var at: Array = item.get("at", [0, 0])
		circles.append(Vector3(float(at[0]), float(at[1]),
				float(item.get("r", 0.5)) * scale_all * float(item.get("scale", 1.0))))
	return circles


func _build_decor(rules: Dictionary, parent: Node3D) -> void:
	if rules.is_empty():
		return
	var packed := load(str(rules["scene"])) as PackedScene
	if packed == null:
		push_error("[VillageView] Dekor sahnesi yüklenemedi: %s" % rules["scene"])
		return
	var decor := packed.instantiate()
	decor.name = "Decor"
	parent.add_child(decor)
	decor.call("build_decor", rules.get("items", []), GROUND_TOP + TownStreets.EARTH_LIFT,
			float(rules.get("scale", 1.0)))


## Durum yüklenince binalar yeniden kurulur (EntityView); medeniyet değiştiyse (görünüm ilk kurulduğunda kayıt
## henüz yüklenmemişti; yeni oyun; çevrimiçi) şehir görünümü de: Roma'da bazalt, Vikinglerde tahta sokaklar.
func _on_state_loaded() -> void:
	super()
	var civ := GameState.data.civilization if GameState.is_running() else ""
	var visuals := GameData.db.visuals
	var same := visuals.entity_for(civ, TOWN_ID) == visuals.entity_for(_town_civ, TOWN_ID)
	if same or _town == null or not is_instance_valid(_town):
		_town_civ = civ
		return
	# Sur içi ağaçlar kareler arasında üretilir: yarıda kalan üretim güvenle durdurulur (Scenery.dispose).
	for child in _town.get_children():
		if child is Scenery:
			_town.remove_child(child)
			_static_root.add_child(child)
			(child as Scenery).dispose()
	_town.queue_free()
	_town = null
	_build_town()


## Mahalle evlerinin sayısı köyün nüfusuyla (TownStreets.house_count).
func _refresh_houses() -> void:
	if _town == null or not is_instance_valid(_town) or not GameState.is_running():
		return
	_town.set_house_count(TownStreets.house_count(_town_params, Economy.population(GameState.db, GameState.data)))


## Sur elipsinin yarıçapları (savunma etkili binanın görsel ayarlarından; sur yoksa sıfır).
func _wall_radii() -> Vector2:
	var walls := GameData.db.buildings_with_effect("defense")
	var wall_params := GameData.db.visuals.params_for(walls[0].id, 1) if not walls.is_empty() else {}
	return Vector2(float(wall_params.get("radius_x", 0.0)), float(wall_params.get("radius_z", 0.0)))


## Köyün çevresi (visuals.json › village_scenery; yalnızca görsel): surun dışında tarlalar, orman ve çayır. Sur
## elipsi savunma etkili binanın görsel ayarlarından (radius_x/z), yollar village_layout'tan; ikisi de boş kalır.
func _build_scenery(outer: Vector2) -> void:
	var db := GameData.db
	var scene := db.visuals.scene_for(SCENERY_ID, 0)
	if scene.is_empty():
		return
	var params := db.visuals.params_for(SCENERY_ID, 0)
	var radii := _wall_radii()
	var roads: Array = []
	for road in db.village_layout.roads:
		var points: Array[Vector2] = []
		points.assign(Array(road))
		roads.append(points)
	var road_half := db.village_layout.road_width / 2.0
	var wall_margin := float(params.get("wall_margin", 1.0))
	# Surun dışındaki arsalar (Ağıl, 2026-12-16): ağaçlar ve tarlalar arsanın üstüne düşmesin.
	var outer_plots: Array[Vector3] = []   # x, z, yarı kenar (döndürme dahil)
	var extents := _plot_extents()
	for building_id: String in extents:
		var at := db.village_layout.plots[building_id]
		if db.buildings.has(building_id) \
				and (radii.x <= 0.0 or Vector2(at.x / radii.x, at.y / radii.y).length() > 1.0):
			outer_plots.append(Vector3(at.x, at.y, float(extents[building_id]) / 2.0))
	var decor_circles := _decor_circles(_decor_rules(GameState.data.civilization if GameState.is_running() else ""))
	var occupied := func(p: Vector2) -> float:
		var best := INF
		if radii.x > 0.0 and radii.y > 0.0:
			var k := Vector2(p.x / radii.x, p.y / radii.y).length()
			best = (k - 1.0) * p.length() / maxf(k, 0.001) - wall_margin   # elipse ışın boyunca uzaklık
		for points: Array[Vector2] in roads:
			best = minf(best, Scenery.distance_to_polyline(p, points) - road_half)
		for at: Vector3 in outer_plots:
			var d := Vector2(maxf(absf(p.x - at.x) - at.z, 0.0), maxf(absf(p.y - at.y) - at.z, 0.0))
			best = minf(best, d.length() - wall_margin)
		for c: Vector3 in decor_circles:
			best = minf(best, p.distance_to(Vector2(c.x, c.y)) - c.z)
		return best
	var scenery := (load(scene) as PackedScene).instantiate() as Scenery
	_static_root.add_child(scenery)
	var half := outer / 2.0
	var area := Scenery.rect_polygon(half)
	var far := Scenery.far_params(params)
	var near_params := params.duplicate()
	if far.has("river"):   # nehri uzak katman çizer
		near_params["avoid_rivers"] = [far["river"]]
	if params.has("nature"):   # yol zemin shader'ında; ağaçlar yoldan yine kaçınır
		near_params["draw_roads"] = false
	scenery.build(near_params, area, GROUND_TOP, occupied, _farm_plots(params, radii, half, occupied))
	# Uzak katman: köy alanının dışında tarım kuşağı, sonra orman; kapı yolu ufka uzanır.
	if not far.is_empty():
		var far_half := float(far.get("half_size", 110.0))
		var outside := func(p: Vector2) -> float:
			return -1.0 if Geometry2D.is_point_in_polygon(p, area) else Scenery.distance_to_edge(p, area)
		var wilds := (load(scene) as PackedScene).instantiate() as Scenery
		wilds.name = "Wilds"
		_static_root.add_child(wilds)
		wilds.build(far, Scenery.rect_polygon(Vector2(far_half, far_half)), GROUND_TOP, outside)


## Surun çevresinde tohumlu ekin tarlaları: elipsin ring_min..ring_max katında, uzun kenarı sura teğet; yollardan,
## zemin kenarından ve birbirinden uzak (visuals.json › village_scenery.farms).
func _farm_plots(params: Dictionary, radii: Vector2, half: Vector2, occupied: Callable) -> Array[Dictionary]:
	var farms: Array[Dictionary] = []
	var rules: Dictionary = params.get("farms", {})
	if radii.x <= 0.0 or rules.is_empty():
		return farms
	var size_src: Array = rules.get("size", [5.0, 3.0])
	var size := Vector2(float(size_src[0]), float(size_src[1]))
	var diag := size.length() / 2.0
	var seed_value := int(params.get("seed", 7))
	for attempt in int(rules.get("attempts", 60)):
		if farms.size() >= int(rules.get("count", 6)):
			break
		var a := SeededRandom.hash2(attempt, 101, seed_value) * TAU
		var s := lerpf(float(rules.get("ring_min", 1.25)), float(rules.get("ring_max", 1.6)),
				SeededRandom.hash2(attempt, 102, seed_value))
		var center := Vector2(cos(a) * radii.x * s, sin(a) * radii.y * s)
		if absf(center.x) > half.x - diag or absf(center.y) > half.y - diag:
			continue
		if float(occupied.call(center)) < diag + float(rules.get("clearance", 0.8)):
			continue
		var crowded := false
		for other in farms:
			crowded = crowded or (other["center"] as Vector2).distance_to(center) < size.length() + 0.6
		if crowded:
			continue
		var tangent := Vector2(-sin(a) * radii.x, cos(a) * radii.y)
		farms.append({"center": center, "size": size, "angle": atan2(-tangent.y, tangent.x)})
	return farms


func _build_static() -> void:
	var layout := GameData.db.village_layout
	var outer := layout.ground_size + Vector2.ONE * layout.surroundings * 2.0
	var border := outer + Vector2.ONE * ground_border * 2.0
	var far_half := float(Scenery.far_params(GameData.db.visuals.params_for(SCENERY_ID, 0)).get("half_size", 0.0))
	if far_half > 0.0:
		# Uzak katman varsa zemin ekranın kenarına kadar sürer (kenarlık yok).
		var slab := _add_slab(Vector3.ZERO, Vector3(far_half * 2.0, 0.2, far_half * 2.0), ground_color, GROUND_TOP, "ground")
		var scenery := GameData.db.visuals.params_for(SCENERY_ID, 0)
		if scenery.has("nature"):
			slab.material_override = NatureSet.ground_material(scenery, far_half)
	else:
		_add_slab(Vector3.ZERO, Vector3(border.x, 0.2, border.y), ground_border_color, -0.2)
		_add_slab(Vector3.ZERO, Vector3(outer.x, 0.2, outer.y), ground_color, GROUND_TOP, "ground")
	if not _build_town():
		for road in layout.roads:
			for i in road.size() - 1:
				var a := Vector3(road[i].x, 0.0, road[i].y)
				var b := Vector3(road[i + 1].x, 0.0, road[i + 1].y)
				var slab := _add_slab((a + b) / 2.0, Vector3(a.distance_to(b) + layout.road_width, 0.04, layout.road_width),
						road_color, 0.02)
				slab.rotation.y = atan2(-(b.z - a.z), b.x - a.x)
	camera.pan_bounds = Rect2(-border / 2.0, border)
	_build_scenery(outer)
	_add_ambience(Rect2(-border / 2.0, border), GROUND_TOP)
	# Köy yaşamı (visuals.json › village_life); params.enabled false ise hiç kurulmaz (Onur, 2026-09-30: şimdilik kapalı).
	var life_scene := GameData.db.visuals.scene_for("village_life", 0)
	var life_on := bool(GameData.db.visuals.params_for("village_life", 0).get("enabled", true))
	if life_on and not life_scene.is_empty():
		add_child((load(life_scene) as PackedScene).instantiate())
