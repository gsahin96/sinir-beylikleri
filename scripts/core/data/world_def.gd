class_name WorldDef
extends RefCounted
## Dünya haritası kuralları. Kaynak: data/world.json

const NOISE_NUMBERS: Array[String] = ["height_scale", "height_offset", "height_weight", "detail_weight",
		"detail_seed_offset", "moisture_scale", "moisture_offset", "moisture_seed_offset",
		"water_below", "forest_above", "hill_above"]
const NOISE_TERRAINS: Array[String] = ["home_terrain", "water_terrain", "forest_terrain", "hill_terrain",
		"default_terrain"]

## Harita boyutları (world.json › map_sizes): kenar uzunluğuna göre sıralı; varsayılanlar kipe göre.
var map_sizes: Array[MapSizeDef] = []
var default_single_size: int = 0
var default_multiplayer_size: int = 0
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
## Çok oyunculu dünya (world.json › multiplayer). Başlangıç koruması (oyun günü).
var mp_protection_days: float = 0.0
## Nehirler (world.json › rivers; bkz. Rivers): kenar → sayı, arazi türü, kıvrılma, kenar payı, köprü sayısı,
## köprüsüz geçiş cezası (kare), tohum farkı.
var river_counts: Dictionary[int, int] = {}
var river_terrain: String = ""
var river_meander: float = 0.0
var river_edge_margin: int = 0
var river_bridges_min: int = 0
var river_bridges_max: int = 0
var river_crossing_penalty: float = 0.0
var river_seed_offset: int = 0


static func parse(d: Dictionary, check: DataCheck, npc_unit_ids: Array[String]) -> WorldDef:
	check.check_keys(d, "", ["map_sizes", "terrain_types", "terrain_noise", "sites", "camps", "oases",
			"multiplayer", "max_reports", "rivers"])
	var def := WorldDef.new()
	var sizes := check.get_dict(d, "map_sizes", "")
	check.check_keys(sizes, "map_sizes", ["default_single", "default_multiplayer", "list"])
	var list := check.get_array(sizes, "list", "map_sizes", -1, 1)
	for i in list.size():
		var sp := "map_sizes.list[%d]" % i
		var size_def := MapSizeDef.parse(check.as_dict(list[i], sp), sp, check)
		for other in def.map_sizes:
			if other.size == size_def.size:
				check.error(sp, "%d boyutu birden çok kez tanımlı" % size_def.size)
		def.map_sizes.append(size_def)
	def.map_sizes.sort_custom(func(a: MapSizeDef, b: MapSizeDef) -> bool: return a.size < b.size)
	def.default_single_size = check.get_int(sizes, "default_single", "map_sizes", 1)
	def.default_multiplayer_size = check.get_int(sizes, "default_multiplayer", "map_sizes", 1)
	var single_def := def.size_def(def.default_single_size)
	if single_def == null or not single_def.single:
		check.error("map_sizes.default_single", "tek oyunculuda seçilebilen bir boyut olmalı")
	var mp_def := def.size_def(def.default_multiplayer_size)
	if mp_def == null or not mp_def.multiplayer:
		check.error("map_sizes.default_multiplayer", "çok oyunculuda seçilebilen bir boyut olmalı")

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


	if d.has("rivers"):
		var rv := check.get_dict(d, "rivers", "")
		check.check_keys(rv, "rivers", ["count_by_size", "terrain", "meander", "edge_margin", "bridges_min",
				"bridges_max", "crossing_penalty_tiles", "seed_offset"])
		var counts := check.get_dict(rv, "count_by_size", "rivers")
		for key in DataCheck.data_keys(counts):
			if not key.is_valid_int():
				check.error("rivers.count_by_size.%s" % key, "harita kenarı (tam sayı) olmalı")
				continue
			def.river_counts[int(key)] = check.get_int(counts, key, "rivers.count_by_size", 0)
		def.river_terrain = check.get_string(rv, "terrain", "rivers")
		if not def.river_terrain.is_empty() and def.river_terrain not in def.terrain_ids:
			check.error("rivers.terrain", "'%s' tanımlı bir arazi türü değil" % def.river_terrain)
		def.river_meander = check.get_number(rv, "meander", "rivers", 0.0, 1.0)
		def.river_edge_margin = check.get_int(rv, "edge_margin", "rivers", 0)
		def.river_bridges_min = check.get_int(rv, "bridges_min", "rivers", 0)
		def.river_bridges_max = check.get_int(rv, "bridges_max", "rivers", 0)
		if def.river_bridges_max < def.river_bridges_min:
			check.error("rivers.bridges_max", "bridges_min'den küçük olamaz")
		def.river_crossing_penalty = check.get_number(rv, "crossing_penalty_tiles", "rivers", 0.0)
		def.river_seed_offset = check.get_int(rv, "seed_offset", "rivers")

	var mp := check.get_dict(d, "multiplayer", "")
	check.check_keys(mp, "multiplayer", ["protection_days"])
	def.mp_protection_days = check.get_number(mp, "protection_days", "multiplayer", 0.0)
	return def


## Kenar uzunluğu `size` olan boyut (yoksa null).
func size_def(size: int) -> MapSizeDef:
	for def in map_sizes:
		if def.size == size:
			return def
	return null


## Kipte seçilebilen boyutlar (küçükten büyüğe).
func sizes_for(mode: String) -> Array[int]:
	var result: Array[int] = []
	for def in map_sizes:
		if def.multiplayer if mode == GameStateData.MODE_MULTIPLAYER else def.single:
			result.append(def.size)
	return result


func default_size(mode: String) -> int:
	return default_multiplayer_size if mode == GameStateData.MODE_MULTIPLAYER else default_single_size


## Kayıttaki boyutun kuralları; veride yoksa (boyut kaldırıldı) kipin varsayılanı.
func size_rules(size: int, mode: String) -> MapSizeDef:
	var def := size_def(size)
	return def if def != null else size_def(default_size(mode))
