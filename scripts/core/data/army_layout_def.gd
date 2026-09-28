class_name ArmyLayoutDef
extends RefCounted
## Ordu görünümünün (talim alanı) yerleşimi, metre. Kaynak: data/army_layout.json

var ground_size: Vector2 = Vector2.ZERO
var station_size: Vector2 = Vector2(4, 3)
## Oyuncu birimi → kürsü merkezi (x, z).
var stations: Dictionary[String, Vector2] = {}
## Dekor bina kimliği → konum (x, z).
var buildings: Dictionary[String, Vector2] = {}


static func parse(d: Dictionary, check: DataCheck, unit_ids: Array[String],
		building_ids: Array[String]) -> ArmyLayoutDef:
	check.check_keys(d, "", ["ground", "station_size", "stations", "buildings"])
	var def := ArmyLayoutDef.new()
	var ground := check.get_dict(d, "ground", "")
	check.check_keys(ground, "ground", ["size_x", "size_z"])
	def.ground_size = Vector2(check.get_number(ground, "size_x", "ground", 1.0),
			check.get_number(ground, "size_z", "ground", 1.0))
	if d.has("station_size"):
		def.station_size = check.as_vec2(d["station_size"], "station_size")
	else:
		check.error("station_size", "alan eksik")

	var stations := check.get_dict(d, "stations", "")
	for id in DataCheck.data_keys(stations):
		if id not in unit_ids:
			check.error(DataCheck.join("stations", id), "'%s' tanımlı bir oyuncu birimi değil" % id)
			continue
		def.stations[id] = check.as_vec2(stations[id], DataCheck.join("stations", id))
	if d.has("stations"):
		for id in unit_ids:
			if not def.stations.has(id):
				check.error("stations", "'%s' biriminin kürsüsü yok" % id)

	var buildings := check.get_dict(d, "buildings", "")
	for id in DataCheck.data_keys(buildings):
		if id not in building_ids:
			check.error(DataCheck.join("buildings", id), "'%s' tanımlı bir bina değil" % id)
			continue
		def.buildings[id] = check.as_vec2(buildings[id], DataCheck.join("buildings", id))
	return def
