class_name SeasonsDef
extends RefCounted
## Mevsimler. Kaynak: data/seasons.json (açıklama orada). Kurallar: Seasons.

const DAY_KEYS: Array[String] = ["sunrise", "sunset", "imsak", "ogle", "ikindi", "aksam", "yatsi"]

var year_days: float = 30.0
## Sırayla: {id, name, share, production: {kaynak: bonus}, travel_time}.
var seasons: Array[Dictionary] = []
## "summer" / "winter" → {anahtar: saat}.
var day: Dictionary = {}


static func parse(d: Dictionary, check: DataCheck, resource_ids: Array[String]) -> SeasonsDef:
	var def := SeasonsDef.new()
	check.check_keys(d, "", ["year_days", "seasons", "day"])
	def.year_days = check.get_number(d, "year_days", "", 1.0)
	var total := 0.0
	var list := check.get_array(d, "seasons", "", -1, 1)
	for k in list.size():
		var path := "seasons[%d]" % k
		if not list[k] is Dictionary:
			check.error(path, "sözlük olmalı")
			continue
		var e: Dictionary = list[k]
		check.check_keys(e, path, ["id", "name", "share", "production", "travel_time"])
		var production: Dictionary = {}
		var src := check.get_dict(e, "production", path)
		for res_id: Variant in src:
			if str(res_id) not in resource_ids:
				check.error(path + ".production", "bilinmeyen kaynak: %s" % res_id)
			production[str(res_id)] = float(src[res_id])
		var share := check.get_number(e, "share", path, 0.0, 1.0)
		total += share
		def.seasons.append({"id": check.get_string(e, "id", path), "name": check.get_string(e, "name", path),
				"share": share, "production": production,
				"travel_time": check.get_number(e, "travel_time", path, 0.1, 5.0)})
	if not is_equal_approx(total, 1.0):
		check.error("seasons", "share toplamı 1 olmalı (şimdi %s)" % total)
	var day_src := check.get_dict(d, "day", "")
	for key: String in ["summer", "winter"]:
		var times := check.get_dict(day_src, key, "day")
		check.check_keys(times, "day." + key, DAY_KEYS)
		var parsed := {}
		for k: String in DAY_KEYS:
			parsed[k] = check.get_number(times, k, "day." + key, 0.0, 24.0)
		def.day[key] = parsed
	return def
