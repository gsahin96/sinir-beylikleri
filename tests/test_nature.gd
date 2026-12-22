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
	check((colors["ground"] as Color).is_equal_approx(Color("#8C9158")), "zemin yaz rengi")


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
