extends TestCase
## Görsel yenileme (docs/mimari/gorseller.md §4.72): ağaç seti, mevsim renkleri, MultiMesh orman, zemin maskesi.


func test_season_start_days() -> void:
	var tool: GDScript = load("res://tools/koy_onizle.gd")
	var db := real_db()
	check_eq(tool.season_start_days(db, "ilkbahar"), 0.0)
	var s := new_state()
	for season: Dictionary in db.seasons.seasons:
		s.round_elapsed_days = float(tool.season_start_days(db, str(season["id"]))) + 0.01
		check_eq(Seasons.current(db, s)["id"], season["id"])


## Set yalnızca lisanslı parçalardan (assets/nature/KAYNAK.md): boyları 1, tabanları (0,0,0)'da, tek yüzey.
func test_nature_meshes() -> void:
	var packed := load("res://assets/nature/nature.glb") as PackedScene
	check(packed != null, "nature.glb yok")
	if packed == null:
		return
	var root := packed.instantiate()
	for mesh_name: String in ["conifer_a", "conifer_b", "broadleaf_a", "broadleaf_b", "bush_a"]:
		var node := root.find_child(mesh_name, true, false) as MeshInstance3D
		check(node != null, mesh_name + " yok")
		if node == null:
			continue
		var box := node.mesh.get_aabb()
		check_approx(box.position.y, 0.0, 0.01, mesh_name + " tabanı")
		check_approx(box.size.y, 1.0, 0.01, mesh_name + " boyu")
		check_eq(node.mesh.get_surface_count(), 1, mesh_name + " yüzeyi")
		check(node.mesh.get_faces().size() / 3 <= 130, mesh_name + " çok üçgenli")
		check(node.transform.is_equal_approx(Transform3D.IDENTITY), mesh_name + " dönüşümü uygulanmamış")
	root.free()


const LOOKS := {"a": {"leaf": "#200000", "ground": "#002000"}, "b": {"leaf": "#400000", "ground": "#004000"}}


func test_season_colors_blend() -> void:
	var start := SkyFx.season_colors(LOOKS, "a", "b", 0.0)
	var end := SkyFx.season_colors(LOOKS, "a", "b", 1.0)
	var middle := SkyFx.season_colors(LOOKS, "a", "b", 0.5)
	check((start["leaf"] as Color).is_equal_approx(Color("#200000")), "t=0 ilk mevsim")
	check((end["ground"] as Color).is_equal_approx(Color("#004000")), "t=1 sıradaki mevsim")
	check((middle["leaf"] as Color).is_equal_approx(Color("#200000").lerp(Color("#400000"), 0.5)), "t=0,5 ortası")


## Gök efektleri kapalıyken ya da ayar yokken yapraklar yaz yeşili (turuncu ya da beyaz değil).
func test_season_colors_default() -> void:
	var colors := SkyFx.season_colors({}, "sonbahar", "kis", 0.3)
	check((colors["leaf"] as Color).is_equal_approx(Color("#6B7F42")), "yaprak yaz rengi")
	check((colors["ground"] as Color).is_equal_approx(Color("#7A8348")), "zemin yaz rengi")


func test_season_globals_default() -> void:
	var summer := SkyFx.season_colors({}, "", "", 0.0)
	for key: String in ["leaf", "ground"]:
		var global: Dictionary = ProjectSettings.get_setting("shader_globals/season_" + key, {})
		check_eq(global.get("type"), "color", "season_%s türü" % key)
		check(global.has("value") and (global["value"] as Color).is_equal_approx(summer[key]), "season_%s yaz rengi" % key)


## Her mevsimin rengi visuals.json'da; sonbahar yaprağı kızıl, yaz yeşil.
func test_season_colors_in_data() -> void:
	var looks: Dictionary = real_db().visuals.params_for("ambience", 0)["sky"]["seasons"]
	for season: Dictionary in real_db().seasons.seasons:
		check((looks[season["id"]] as Dictionary).has_all(["leaf", "ground"]), str(season["id"]) + " renkleri")
	var autumn: Color = SkyFx.season_colors(looks, "sonbahar", "kis", 0.0)["leaf"]
	var summer: Color = SkyFx.season_colors(looks, "yaz", "sonbahar", 0.0)["leaf"]
	check(autumn.r > autumn.g and summer.g > summer.r, "sonbahar kızıl, yaz yeşil")


const GROUND := 20.0


func _scenery(params: Dictionary) -> Scenery:
	var scenery := Scenery.new()
	var all := {"seed": 5, "spacing": 1.5, "density_base": 1.0, "density_noise": 0.0, "density_edge": 0.0}
	all.merge(params, true)
	scenery.build(all, Scenery.rect_polygon(Vector2(GROUND, GROUND)), 0.0, func(_p: Vector2) -> float: return INF)
	return scenery


func _forest(scenery: Scenery) -> Array[MultiMeshInstance3D]:
	var result: Array[MultiMeshInstance3D] = []
	for child in scenery.get_children():
		if child is MultiMeshInstance3D:
			result.append(child)
	return result


const NATURE := {"chunk": 40, "tree_height": [3.2, 6.0], "bush_height": [0.4, 0.8], "shadows": true}


func test_chunk_key() -> void:
	check(NatureSet.chunk_key(Vector3(39, 0, 0), 40.0) != NatureSet.chunk_key(Vector3(41, 0, 0), 40.0), "39 ve 41 ayrı")
	check_eq(NatureSet.chunk_key(Vector3(-1, 0, 0), 40.0), Vector2i(-1, 0))


func test_same_seed_same_trees() -> void:
	var a := _scenery({"nature": NATURE})
	var b := _scenery({"nature": NATURE})
	check(_forest(a).size() > 4, "tür ve parça başına düğüm")
	check_eq(_forest(a).size(), _forest(b).size())
	# Başsız çalıştırmada MultiMesh dönüşümleri saklanmaz: yerleşim listesine bakılır.
	check_eq(a._nature._placed, b._nature._placed)
	a.free()
	b.free()


## Boylar verideki aralıkta: uzun ağaç suru ve binaları örtmesin.
func test_tree_heights_in_range() -> void:
	var scenery := _scenery({"nature": NATURE, "bush_share": 0.0, "rock_share": 0.0})
	var total := 0
	for kind: String in scenery._nature._placed:
		for entry: Array in scenery._nature._placed[kind]:
			var height := (entry[0] as Transform3D).basis.y.length()
			check(height > 3.19 and height < 6.01, "%s boyu %.2f" % [kind, height])
			total += 1
	check(total > 100, "ağaç var")
	scenery.free()


func test_no_nature_keeps_old_mesh() -> void:
	var scenery := _scenery({})
	check(_forest(scenery).is_empty(), "nature yokken MultiMesh yok")
	check(scenery.get_node_or_null("Scenery") is MeshInstance3D, "eski mesh var")
	scenery.free()


## Sura yakın ağaç kısa kalır (arkasındaki suru örtmesin).
func test_near_trees_are_short() -> void:
	var scenery := Scenery.new()
	scenery.build({"seed": 5, "spacing": 1.5, "density_base": 5.0, "bush_share": 0.0, "rock_share": 0.0, "field_clearance": 0.0,
			"tree_near_height": [1.8, 0.5], "nature": NATURE}, Scenery.rect_polygon(Vector2(GROUND, GROUND)), 0.0,
			func(_p: Vector2) -> float: return 1.0)
	check(not scenery._nature._placed.is_empty(), "ağaç var")
	for kind: String in scenery._nature._placed:
		for entry: Array in scenery._nature._placed[kind]:
			check((entry[0] as Transform3D).basis.y.length() < 2.31, "%s kısa" % kind)
	scenery.free()


## Köy görünümünün kuralları: yeni doğa açık, iki katmanda da.
func test_village_nature_enabled() -> void:
	var params := real_db().visuals.params_for("village_scenery", 0)
	check((params.get("nature", {}) as Dictionary).has_all(["chunk", "tree_height", "bush_height", "shadows", "road_feather", "mask_pixels"]), "nature")
	check(Scenery.far_params(params).has("nature"), "uzak katman da")
	for id: String in ["fields_scenery", "map_scenery"]:
		check(not real_db().visuals.params_for(id, 0).has("nature"), id + " bugünkü gibi")


const MASK_HALF := 32.0
const MASK_PIXELS := 256
const ROAD: Array[Vector2] = [Vector2(0, -10), Vector2(0, 10)]


## Maskenin (x, z) noktasındaki değeri (0..1).
func _mask_at(mask: Image, x: float, z: float) -> float:
	return mask.get_pixel(int((x + MASK_HALF) / (2.0 * MASK_HALF) * MASK_PIXELS),
			int((z + MASK_HALF) / (2.0 * MASK_HALF) * MASK_PIXELS)).r


func test_mask_road() -> void:
	var mask := GroundMask.build([ROAD], 0.7, 0.8, MASK_HALF, MASK_PIXELS)
	check_eq(mask.get_format(), Image.FORMAT_R8)
	check(_mask_at(mask, 0.0, 0.0) >= 0.99, "yol ortası")
	var beyond := 0.7 + 0.8 + 2.0 * MASK_HALF / MASK_PIXELS
	check_eq(_mask_at(mask, beyond + 0.13, 0.0), 0.0, "tüyün ötesi")
	var edge := _mask_at(mask, 1.1, 0.0)
	check(edge > 0.0 and edge < 1.0, "yumuşak kenar %.2f" % edge)


func test_mask_no_roads() -> void:
	var single: Array[Vector2] = [Vector2.ZERO]
	for roads: Array in [[], [single]]:
		var mask := GroundMask.build(roads, 0.7, 0.8, MASK_HALF, MASK_PIXELS)
		check_eq(mask.get_data().count(0), MASK_PIXELS * MASK_PIXELS, "boş maske")


func test_mask_outside() -> void:
	var long: Array[Vector2] = [Vector2(-100, 5), Vector2(100, 5)]
	var mask := GroundMask.build([long], 0.7, 0.8, MASK_HALF, MASK_PIXELS)
	check(_mask_at(mask, -31.9, 5.0) > 0.99 and _mask_at(mask, 31.9, 5.0) > 0.99, "yol kenara kadar")


## Başka katmanın çizdiği nehirde ağaç bitmez (köyün yakın katmanı uzak katmanın nehrini bilmiyordu).
func test_no_trees_in_river() -> void:
	var river := {"points": [[-30, 0], [30, 0]], "width": 4.0, "bank": 0.5, "smooth": 0}
	var scenery := _scenery({"nature": NATURE, "avoid_rivers": [river]})
	check(scenery.get_node_or_null("River") == null, "nehir burada çizilmez")
	for kind: String in scenery._nature._placed:
		for entry: Array in scenery._nature._placed[kind]:
			check(absf((entry[0] as Transform3D).origin.z) > 2.5, "%s nehirde" % kind)
	scenery.free()
