extends TestCase
## Köy yerleşimi (village_layout.json; 2026-12-16): binaya göre arsa boyutları, binaların sokağa dönmesi, arsaların
## birbiriyle, yollarla ve surla çakışmaması (VillagePlan).

const DATA_DIR := "res://data"
## Arsalar arası ve arsa ile yol kenarı arası en az boşluk (m).
const GAP := 0.3


func _db() -> GameDb:
	return GameDb.load_from_dir(DATA_DIR)


## Sur dışındaki binalar (savunma etkili bina hariç).
func _ids(db: GameDb) -> Array[String]:
	var wall := db.buildings_with_effect("defense")[0].id
	var ids: Array[String] = []
	for id: String in db.village_layout.plots:
		if id != wall:
			ids.append(id)
	return ids


func _wall_radii(db: GameDb) -> Vector2:
	var params := db.visuals.params_for(db.buildings_with_effect("defense")[0].id, 1)
	return Vector2(float(params["radius_x"]), float(params["radius_z"]))


func test_plot_sizes_differ() -> void:
	var layout := _db().village_layout
	check(layout.size_of("siginak") < layout.plot_size, "Sığınak küçük")
	check(layout.size_of("konak") >= layout.plot_size + 2.0, "Merkez Konak çok daha büyük")
	check(layout.size_of("saray") >= layout.plot_size + 2.0, "Saray çok daha büyük")
	check_eq(layout.size_of("ambar"), layout.plot_size, "yazılmayan bina varsayılan arsada")
	var fit := layout.fit_of("konak")
	check_approx(fit.x, layout.size_of("konak") / 4.0, 0.001, "taban arsaya uyar")
	check(fit.y > 1.0 and fit.y < fit.x, "yükseklik tabandan az büyür")
	check(layout.fit_of("siginak").y >= layout.fit_min_height - 0.001, "küçük binanın yüksekliği en az min_height")


func test_plots_do_not_overlap() -> void:
	var db := _db()
	var ids := _ids(db)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a := VillagePlan.plot_rect(db.village_layout, ids[i]).grow(GAP / 2.0)
			var b := VillagePlan.plot_rect(db.village_layout, ids[j]).grow(GAP / 2.0)
			check(not a.intersects(b), "%s ile %s arsaları çakışıyor" % [ids[i], ids[j]])


func test_plots_clear_of_roads() -> void:
	var db := _db()
	var layout := db.village_layout
	for id in _ids(db):
		var rect := VillagePlan.plot_rect(layout, id)
		var inner := rect.grow(layout.road_width / 2.0 + GAP / 2.0)
		for index in layout.roads.size():
			var road := layout.roads[index]
			if rect.has_point(road[0]) or rect.has_point(road[road.size() - 1]):
				continue   # binanın kendi sokağı
			var hit := false
			for k in road.size() - 1:
				var n := maxi(1, ceili(road[k].distance_to(road[k + 1]) / 0.2))
				for s in n + 1:
					hit = hit or inner.has_point(road[k].lerp(road[k + 1], float(s) / n))
			check(not hit, "%s arsası %d. yolun üstünde" % [id, index])


func test_plots_clear_of_wall() -> void:
	var db := _db()
	var radii := _wall_radii(db)
	for id in _ids(db):
		var rect := VillagePlan.plot_rect(db.village_layout, id)
		var center := rect.get_center()
		var inside := Vector2(center.x / radii.x, center.y / radii.y).length() < 1.0
		var corners: Array[Vector2] = [rect.position, rect.end, Vector2(rect.position.x, rect.end.y),
				Vector2(rect.end.x, rect.position.y)]
		for c in corners:
			if inside:
				check(Vector2(c.x / (radii.x - 1.0), c.y / (radii.y - 1.0)).length() < 1.0, "%s sura dayanıyor" % id)
			else:
				check(Vector2(c.x / (radii.x + 1.0), c.y / (radii.y + 1.0)).length() > 1.0, "%s sura dayanıyor" % id)


func test_buildings_face_streets() -> void:
	var layout := _db().village_layout
	check_approx(VillagePlan.facing(layout, "cami"), 0.0, 0.001, "arkadaki İbadethane meydana (+z) bakar")
	check_approx(VillagePlan.facing(layout, "kisla"), PI, 0.001, "kapının yanındaki Kışla halka yola (−z) bakar")
	check_approx(VillagePlan.facing(layout, "hamam"), PI / 2.0, 0.001, "soldaki Hamam halka yola (+x) bakar")
	check_approx(VillagePlan.facing(layout, "depo"), deg_to_rad(270.0), 0.001, "yazılan yön geçerli")


func test_unknown_plot_size_is_reported() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files(DATA_DIR, errors).duplicate(true)
	(files["village_layout"] as Dictionary)["plot_sizes"] = {"yok_boyle_bina": 3.0, "konak": "büyük"}
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["village_layout.json", "yok_boyle_bina"])
	check_error_contains(db.errors, ["village_layout.json", "sayı olmalı"])


## Meydan ve sokak dekorları (visuals.json › village_town.params.decor): öğeler yollara (meydanın döşeli dairesi
## dışında), arsalara, binaların önüne ve birbirine taşmaz.
func test_decor_stays_clear() -> void:
	var db := _db()
	var layout := db.village_layout
	var town := db.visuals.params_for("village_town", 0)
	var decor: Dictionary = town.get("decor", {})
	check(not decor.is_empty() and bool(decor.get("enabled", true)), "dekor açık")
	var plaza: Dictionary = town.get("plaza", {})
	var plaza_r := float(plaza.get("radius", 0.0))
	var scale_all := float(decor.get("scale", 1.0))
	var circles: Array[Vector3] = []
	for item: Dictionary in decor.get("items", []):
		var at: Array = item["at"]
		circles.append(Vector3(float(at[0]), float(at[1]), float(item["r"]) * scale_all * float(item.get("scale", 1.0))))
	check(circles.size() >= 15, "meydanda ve sokaklarda yeterince dekor")
	for i in circles.size():
		var c := Vector2(circles[i].x, circles[i].y)
		var r := circles[i].z
		var name := "%d. dekor (%s)" % [i, decor["items"][i]["type"]]
		for id in _ids(db):
			var rect := VillagePlan.plot_rect(layout, id)
			check(not _circle_hits_rect(c, r, rect.grow(0.1)), "%s %s arsasına taşıyor" % [name, id])
			check(not _circle_hits_rect(c, r, _front_zone(layout, id)), "%s %s binasının önünü kapatıyor" % [name, id])
		for index in layout.roads.size():
			var road := layout.roads[index]
			for k in road.size() - 1:
				var n := maxi(1, ceili(road[k].distance_to(road[k + 1]) / 0.1))
				for s in n + 1:
					var q := road[k].lerp(road[k + 1], float(s) / n)
					if q.length() < plaza_r:
						continue   # meydan döşeli
					check(q.distance_to(c) >= r + layout.road_width / 2.0 - 0.01, "%s %d. yolun üstünde" % [name, index])
		for j in range(i + 1, circles.size()):
			check(c.distance_to(Vector2(circles[j].x, circles[j].y)) >= r + circles[j].z - 0.05,
					"%s ile %d. dekor üst üste" % [name, j])


## Binanın önü: baktığı kenarın ortasında arsa genişliğinin %40'ı, 1,2 m derinliğinde şerit.
func _front_zone(layout: VillageLayoutDef, id: String) -> Rect2:
	var angle := VillagePlan.facing(layout, id)
	var dir := Vector2(sin(angle), cos(angle))
	var half := layout.size_of(id) / 2.0
	var c: Vector2 = layout.plots[id] + dir * (half + 0.6)
	var along := Vector2(absf(dir.y), absf(dir.x)) * half * 0.4 + Vector2(absf(dir.x), absf(dir.y)) * 0.6
	return Rect2(c - along, along * 2.0)


static func _circle_hits_rect(c: Vector2, r: float, rect: Rect2) -> bool:
	var q := Vector2(clampf(c.x, rect.position.x, rect.end.x), clampf(c.y, rect.position.y, rect.end.y))
	return q.distance_to(c) < r


## Görkem (2026-12-16): bütün binalar surun içinde; hiçbir arsa ve dekor sur duvarının altında kalmaz (surun 1 m
## içinde); dört medeniyetin suru aynı ölçüde ve köy alanı suru içine alır.
func test_everything_inside_wall() -> void:
	var db := _db()
	var radii := _wall_radii(db)
	var wall_id := db.buildings_with_effect("defense")[0].id
	for civ: String in db.civilizations.ids:
		var params := db.visuals.params_for(db.visuals.entity_for(civ, wall_id), 1)
		check_eq(Vector2(float(params["radius_x"]), float(params["radius_z"])), radii, "%s suru aynı ölçüde" % civ)
	var inner := radii - Vector2.ONE
	for id in _ids(db):
		var rect := VillagePlan.plot_rect(db.village_layout, id)
		for c: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]:
			check(Vector2(c.x / inner.x, c.y / inner.y).length() < 1.0, "%s surun içinde değil ya da duvarın altında" % id)
	var town := db.visuals.params_for("village_town", 0)
	var decor: Dictionary = town.get("decor", {})
	var scale_all := float(decor.get("scale", 1.0))
	for item: Dictionary in decor.get("items", []):
		var at := Vector2(float(item["at"][0]), float(item["at"][1]))
		var r := float(item["r"]) * scale_all * float(item.get("scale", 1.0))
		var reach := at + at.normalized() * r
		check(Vector2(reach.x / inner.x, reach.y / inner.y).length() < 1.0, "%s dekoru duvarın altında" % item["type"])
	var ground := db.village_layout.ground_size / 2.0
	check(ground.x > radii.x + 2.0 and ground.y > radii.y + 2.0, "köy alanı suru içine alır")
