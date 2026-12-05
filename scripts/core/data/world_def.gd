class_name WorldDef
extends RefCounted
## Dünya haritası kuralları. Kaynak: data/world.json

const NOISE_NUMBERS: Array[String] = ["height_scale", "height_offset", "height_weight", "detail_weight",
		"detail_seed_offset", "moisture_scale", "moisture_offset", "moisture_seed_offset",
		"water_below", "forest_above", "hill_above"]
const NOISE_TERRAINS: Array[String] = ["home_terrain", "water_terrain", "forest_terrain", "hill_terrain",
		"default_terrain"]

var radius: int = 0
var terrain_ids: Array[String] = []
## Arazi kimliği → ad ("Çayır").
var terrain_names: Dictionary[String, String] = {}
## Gürültü sayıları (NOISE_NUMBERS) ve arazi kimlikleri (NOISE_TERRAINS).
var noise: Dictionary = {}
var site_min_distance: float = 0.0
var blocked_terrain: Array[String] = []
var respawn_hours: float = 0.0
var max_attempts: int = 0
var camps: SiteRulesDef = SiteRulesDef.new()
var oases: SiteRulesDef = SiteRulesDef.new()
var max_reports: int = 0
## Çok oyunculu dünya (world.json › multiplayer): yarıçap, doğma halkası, yer sırası, oba/vaha sayısı.
var mp_radius: int = 0
var mp_spawn_ring_radius: float = 0.0
var mp_spawn_order: Array[int] = []
var mp_camps: int = 0
var mp_oases: int = 0
## Başlangıç koruması (oyun günü).
var mp_protection_days: float = 0.0


static func parse(d: Dictionary, check: DataCheck, npc_unit_ids: Array[String]) -> WorldDef:
	check.check_keys(d, "", ["radius", "terrain_types", "terrain_noise", "sites", "camps", "oases",
			"multiplayer", "max_reports"])
	var def := WorldDef.new()
	def.radius = check.get_int(d, "radius", "", 1)

	var types := check.get_dict(d, "terrain_types", "")
	def.terrain_ids = DataCheck.data_keys(types)
	for id in def.terrain_ids:
		var tp := DataCheck.join("terrain_types", id)
		var src := check.as_dict(types[id], tp)
		check.check_keys(src, tp, ["name"])
		def.terrain_names[id] = check.get_string(src, "name", tp)

	var noise_src := check.get_dict(d, "terrain_noise", "")
	var allowed: Array[String] = NOISE_NUMBERS.duplicate()
	allowed.append_array(NOISE_TERRAINS)
	check.check_keys(noise_src, "terrain_noise", allowed)
	for key in NOISE_NUMBERS:
		def.noise[key] = check.get_number(noise_src, key, "terrain_noise")
	for key in NOISE_TERRAINS:
		var terrain := check.get_string(noise_src, key, "terrain_noise")
		if not terrain.is_empty() and terrain not in def.terrain_ids:
			check.error("terrain_noise.%s" % key, "'%s' tanımlı bir arazi türü değil" % terrain)
		def.noise[key] = terrain

	var sites := check.get_dict(d, "sites", "")
	check.check_keys(sites, "sites", ["min_distance", "blocked_terrain", "respawn_hours", "max_attempts"])
	def.site_min_distance = check.get_number(sites, "min_distance", "sites", 0.0)
	def.blocked_terrain = check.get_string_list(sites, "blocked_terrain", "sites", def.terrain_ids)
	def.respawn_hours = check.get_number(sites, "respawn_hours", "sites", 0.0)
	def.max_attempts = check.get_int(sites, "max_attempts", "sites", 1)

	def.camps = SiteRulesDef.parse(check.get_dict(d, "camps", ""), "camps", check, npc_unit_ids, false)
	def.oases = SiteRulesDef.parse(check.get_dict(d, "oases", ""), "oases", check, npc_unit_ids, true)
	def.max_reports = check.get_int(d, "max_reports", "", 1)

	var cells := (2 * def.radius + 1) * (2 * def.radius + 1)
	if def.camps.count + def.oases.count >= cells:
		check.error("", "oba + vaha sayısı (%d) haritadaki kare sayısından (%d) az olmalı" % [
				def.camps.count + def.oases.count, cells])

	var mp := check.get_dict(d, "multiplayer", "")
	check.check_keys(mp, "multiplayer", ["radius", "spawn_ring_radius", "spawn_order", "camps", "oases",
			"protection_days"])
	def.mp_radius = check.get_int(mp, "radius", "multiplayer", 1)
	def.mp_spawn_ring_radius = check.get_number(mp, "spawn_ring_radius", "multiplayer", 1.0, def.mp_radius)
	def.mp_spawn_order = check.get_int_list(mp, "spawn_order", "multiplayer", -1, 0)
	var sorted := def.mp_spawn_order.duplicate()
	sorted.sort()
	for i in sorted.size():
		if sorted[i] != i:
			check.error("multiplayer.spawn_order", "0..%d sayılarının her biri bir kez geçmeli" % (sorted.size() - 1))
			break
	if def.mp_spawn_order.is_empty():
		check.error("multiplayer.spawn_order", "en az bir doğma yeri olmalı")
	def.mp_camps = check.get_int(mp, "camps", "multiplayer", 0)
	def.mp_oases = check.get_int(mp, "oases", "multiplayer", 0)
	def.mp_protection_days = check.get_number(mp, "protection_days", "multiplayer", 0.0)
	var mp_cells := (2 * def.mp_radius + 1) * (2 * def.mp_radius + 1)
	if def.mp_camps + def.mp_oases >= mp_cells:
		check.error("multiplayer", "oba + vaha sayısı (%d) haritadaki kare sayısından (%d) az olmalı" % [
				def.mp_camps + def.mp_oases, mp_cells])
	return def
