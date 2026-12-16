class_name VillageLayoutDef
extends RefCounted
## Köy içi yerleşim: zemin, bina arsaları ve yollar (metre). Kaynak: data/village_layout.json

var ground_size: Vector2 = Vector2.ZERO
## Köy alanının çevresindeki görsel pay (orman, tarlalar; her yönde metre).
var surroundings: float = 0.0
## Varsayılan arsa kenarı (m); `plot_sizes`'ta olmayan binalar.
var plot_size: float = 4.0
## Bina kimliği → arsa merkezi (x, z).
var plots: Dictionary[String, Vector2] = {}
## Bina kimliği → arsa kenarı (m; isteğe bağlı, 2026-12-16: Sığınak küçük, Konak ve Saray büyük).
var plot_sizes: Dictionary[String, float] = {}
## Bina kimliği → ön yüzün (+z) döndüğü yön (derece, y ekseni; isteğe bağlı). Yoksa en yakın sokaktan hesaplanır.
var facing: Dictionary[String, float] = {}
## Hesaplanan yön bu kadar dereceye yuvarlanır (90: binalar eksenlere hizalı).
var facing_snap: float = 90.0
## Modelin arsaya uyması (plot_fit): bina modelleri 4 m'lik arsaya göre kuruludur; tabanı arsa / 4 kadar ölçeklenir,
## yüksekliği (arsa / 4)^fit_height_exponent, en az fit_min_height (küçük binaların kapısı insan boyunda kalsın).
var fit_height_exponent: float = 0.5
var fit_min_height: float = 0.85
var road_width: float = 1.0
## Her yol bir nokta listesi (x, z).
var roads: Array[PackedVector2Array] = []


static func parse(d: Dictionary, check: DataCheck, building_ids: Array[String]) -> VillageLayoutDef:
	check.check_keys(d, "", ["ground", "plot_size", "plots", "road_width", "roads", "plot_sizes", "facing", "facing_snap", "plot_fit"])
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

	for key: String in ["plot_sizes", "facing"]:
		var src: Dictionary = check.as_dict(d[key], key) if d.has(key) else {}
		for id in DataCheck.data_keys(src):
			if not def.plots.has(id):
				check.error(DataCheck.join(key, id), "'%s' arsası olan bir bina değil" % id)
				continue
			if not (src[id] is float or src[id] is int):
				check.error(DataCheck.join(key, id), "sayı olmalı")
				continue
			var value := float(src[id])
			if key == "plot_sizes":
				if value < 0.5:
					check.error(DataCheck.join(key, id), "en az 0.5 olmalı")
				def.plot_sizes[id] = maxf(value, 0.5)
			else:
				def.facing[id] = value
	if d.has("plot_fit"):
		var fit := check.get_dict(d, "plot_fit", "")
		check.check_keys(fit, "plot_fit", ["height_exponent", "min_height"])
		def.fit_height_exponent = check.get_number(fit, "height_exponent", "plot_fit", 0.0, 2.0)
		def.fit_min_height = check.get_number(fit, "min_height", "plot_fit", 0.1, 2.0)
	if d.has("facing_snap"):
		def.facing_snap = check.get_number(d, "facing_snap", "", 0.0)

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


## Binanın arsa kenarı (m).
func size_of(id: String) -> float:
	return plot_sizes.get(id, plot_size)


## Modelin arsaya uyma ölçeği [taban, yükseklik] (`design` modelin kurulduğu arsa kenarı).
func fit_of(id: String, design: float = 4.0) -> Vector2:
	var k := size_of(id) / design
	return Vector2(k, maxf(pow(k, fit_height_exponent), minf(fit_min_height, 1.0)))
