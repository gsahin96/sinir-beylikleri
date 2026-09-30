class_name RivalsDef
extends RefCounted
## Rakip beylik kuralları (hafif model). Kaynak: data/rivals.json (açıklama orada).

var count: int = 0
var min_distance: float = 0.0
var min_spacing: float = 0.0
var seed_offset: int = 0
var max_attempts: int = 0
var names: Array[String] = []
var colors: Array[String] = []
var level_distance_divisor: float = 1.0
var level_random: float = 0.0
var level_min: int = 1
var level_max: int = 1
var max_level: int = 1
var level_up_hours: float = 0.0
var level_up_growth: float = 1.0
## Her eleman: {unit: String, base: int, per_level: int, random: 0, min_level: int, max_level: int}
## (World.troops_for ile aynı biçim; rakiplerde rastgelelik yok).
var troops: Array[Dictionary] = []
var regen_hours: float = 0.0
var defense_flat_per_level: float = 0.0
var defense_bonus_per_level: float = 0.0
var loot_start_per_level: float = 0.0
var loot_growth_per_level_hour: float = 0.0
var loot_cap_per_level: float = 0.0


static func parse(d: Dictionary, check: DataCheck, player_unit_ids: Array[String]) -> RivalsDef:
	var numbers: Array[String] = ["min_distance", "min_spacing", "level_up_hours", "level_up_growth", "regen_hours",
			"defense_flat_per_level", "defense_bonus_per_level", "loot_start_per_level",
			"loot_growth_per_level_hour", "loot_cap_per_level"]
	var keys: Array[String] = ["count", "seed_offset", "max_attempts", "names", "colors", "level", "max_level", "troops"]
	keys.append_array(numbers)
	check.check_keys(d, "", keys)
	var def := RivalsDef.new()
	def.count = check.get_int(d, "count", "", 0)
	def.seed_offset = check.get_int(d, "seed_offset", "")
	def.max_attempts = check.get_int(d, "max_attempts", "", 1)
	for key in numbers:
		def.set(key, check.get_number(d, key, "", 0.0))
	if def.level_up_hours <= 0.0:
		check.error("level_up_hours", "0'dan büyük olmalı")
	if def.level_up_growth < 1.0:
		check.error("level_up_growth", "en az 1 olmalı (seviye atlama süresi kısalmaz)")
	if def.regen_hours <= 0.0:
		check.error("regen_hours", "0'dan büyük olmalı")
	def.names = check.get_string_list(d, "names", "")
	if def.names.size() < def.count:
		check.error("names", "en az count (%d) ad olmalı" % def.count)
	var color_list := check.get_array(d, "colors", "", -1, 1)
	for i in color_list.size():
		var p := "colors[%d]" % i
		if not (color_list[i] is String and Color.html_is_valid(str(color_list[i]))):
			check.error(p, "renk \"#rrggbb\" biçiminde olmalı")
		else:
			def.colors.append(str(color_list[i]))

	var level := check.get_dict(d, "level", "")
	check.check_keys(level, "level", ["distance_divisor", "random", "min", "max"])
	def.level_distance_divisor = check.get_number(level, "distance_divisor", "level", 0.01)
	def.level_random = check.get_number(level, "random", "level", 0.0)
	def.level_min = check.get_int(level, "min", "level", 1)
	def.level_max = check.get_int(level, "max", "level", 1)
	def.max_level = check.get_int(d, "max_level", "", 1)
	if def.level_max < def.level_min:
		check.error("level", "max (%d), min'den (%d) küçük olamaz" % [def.level_max, def.level_min])
	if def.max_level < def.level_max:
		check.error("max_level", "başlangıç seviyesinin üst sınırından (%d) küçük olamaz" % def.level_max)

	var list := check.get_array(d, "troops", "", -1, 1)
	for i in list.size():
		var tp := "troops[%d]" % i
		var src := check.as_dict(list[i], tp)
		check.check_keys(src, tp, ["unit", "base", "per_level", "min_level", "max_level"])
		var unit := check.get_string(src, "unit", tp)
		if not unit.is_empty() and unit not in player_unit_ids:
			check.error(DataCheck.join(tp, "unit"), "'%s' tanımlı bir oyuncu birimi değil (units.json › player_units)" % unit)
		def.troops.append({
			"unit": unit,
			"base": check.get_int(src, "base", tp, 0),
			"per_level": check.get_int(src, "per_level", tp, 0) if src.has("per_level") else 0,
			"random": 0,
			"min_level": check.get_int(src, "min_level", tp, 0) if src.has("min_level") else 1,
			"max_level": check.get_int(src, "max_level", tp, 0) if src.has("max_level") else def.max_level,
		})
	return def
