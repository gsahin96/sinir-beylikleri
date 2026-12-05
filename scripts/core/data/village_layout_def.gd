class_name VillageLayoutDef
extends RefCounted
## Köy içi yerleşim: zemin, bina arsaları ve yollar (metre). Kaynak: data/village_layout.json

var ground_size: Vector2 = Vector2.ZERO
## Köy alanının çevresindeki görsel pay (orman, tarlalar; her yönde metre).
var surroundings: float = 0.0
var plot_size: float = 4.0
## Bina kimliği → arsa merkezi (x, z).
var plots: Dictionary[String, Vector2] = {}
var road_width: float = 1.0
## Her yol bir nokta listesi (x, z).
var roads: Array[PackedVector2Array] = []


static func parse(d: Dictionary, check: DataCheck, building_ids: Array[String]) -> VillageLayoutDef:
	check.check_keys(d, "", ["ground", "plot_size", "plots", "road_width", "roads"])
	var def := VillageLayoutDef.new()

	var ground := check.get_dict(d, "ground", "")
	check.check_keys(ground, "ground", ["size_x", "size_z", "surroundings"])
	def.ground_size = Vector2(check.get_number(ground, "size_x", "ground", 1.0),
			check.get_number(ground, "size_z", "ground", 1.0))
	def.surroundings = check.get_number(ground, "surroundings", "ground", 0.0)
	def.plot_size = check.get_number(d, "plot_size", "", 0.5)

	var plots := check.get_dict(d, "plots", "")
	for id in DataCheck.data_keys(plots):
		if id not in building_ids:
			check.error(DataCheck.join("plots", id), "'%s' tanımlı bir bina değil" % id)
			continue
		def.plots[id] = check.as_vec2(plots[id], DataCheck.join("plots", id))
	if d.has("plots"):
		for id in building_ids:
			if not def.plots.has(id):
				check.error("plots", "'%s' binasının arsası yok" % id)

	def.road_width = check.get_number(d, "road_width", "", 0.1)
	var roads := check.get_array(d, "roads", "")
	for i in roads.size():
		var path := "roads[%d]" % i
		if not roads[i] is Array or (roads[i] as Array).size() < 2:
			check.error(path, "en az iki noktadan oluşan bir liste olmalı")
			continue
		var points := PackedVector2Array()
		var src: Array = roads[i]
		for j in src.size():
			points.append(check.as_vec2(src[j], "%s[%d]" % [path, j]))
		def.roads.append(points)
	return def
