class_name SiteRulesDef
extends RefCounted
## Bir harita yeri türünün (eşkıya obası veya vaha) üretim ve büyüme kuralları.
## Kaynak: data/world.json › camps / oases

var count: int = 0
var level_distance_divisor: float = 1.0
var level_random: float = 0.0
var level_min: int = 1
var level_max: int = 1
## Her eleman: {unit: String, base: int, per_level: int, random: int, min_level: int, max_level: int}
var troops: Array[Dictionary] = []
var loot_start_per_level: float = 0.0
var loot_growth_per_level_hour: float = 0.0
var loot_cap_per_level: float = 0.0
## Yalnızca vahalar: ilhak edilince kendi kaynağına üretim katkısı.
var production_bonus: float = 0.0


static func parse(d: Dictionary, path: String, check: DataCheck, npc_unit_ids: Array[String],
		with_bonus: bool) -> SiteRulesDef:
	var keys: Array[String] = ["count", "level", "troops", "loot_start_per_level", "loot_growth_per_level_hour",
			"loot_cap_per_level"]
	if with_bonus:
		keys.append("production_bonus")
	check.check_keys(d, path, keys)
	var def := SiteRulesDef.new()
	def.count = check.get_int(d, "count", path, 0)

	var level_path := DataCheck.join(path, "level")
	var level := check.get_dict(d, "level", path)
	check.check_keys(level, level_path, ["distance_divisor", "random", "min", "max"])
	def.level_distance_divisor = check.get_number(level, "distance_divisor", level_path, 0.01)
	def.level_random = check.get_number(level, "random", level_path, 0.0)
	def.level_min = check.get_int(level, "min", level_path, 1)
	def.level_max = check.get_int(level, "max", level_path, 1)
	if def.level_max < def.level_min:
		check.error(level_path, "max (%d), min'den (%d) küçük olamaz" % [def.level_max, def.level_min])

	var troops := check.get_array(d, "troops", path, -1, 1)
	for i in troops.size():
		var tp := "%s[%d]" % [DataCheck.join(path, "troops"), i]
		var src := check.as_dict(troops[i], tp)
		check.check_keys(src, tp, ["unit", "base", "per_level", "random", "min_level", "max_level"])
		var unit := check.get_string(src, "unit", tp)
		if not unit.is_empty() and unit not in npc_unit_ids:
			check.error(DataCheck.join(tp, "unit"), "'%s' tanımlı bir NPC birimi değil (units.json › npc_units)" % unit)
		def.troops.append({
			"unit": unit,
			"base": check.get_int(src, "base", tp, 0),
			"per_level": check.get_int(src, "per_level", tp, 0) if src.has("per_level") else 0,
			"random": check.get_int(src, "random", tp, 0) if src.has("random") else 0,
			"min_level": check.get_int(src, "min_level", tp, 0) if src.has("min_level") else def.level_min,
			"max_level": check.get_int(src, "max_level", tp, 0) if src.has("max_level") else def.level_max,
		})

	def.loot_start_per_level = check.get_number(d, "loot_start_per_level", path, 0.0)
	def.loot_growth_per_level_hour = check.get_number(d, "loot_growth_per_level_hour", path, 0.0)
	def.loot_cap_per_level = check.get_number(d, "loot_cap_per_level", path, 0.0)
	if with_bonus:
		def.production_bonus = check.get_number(d, "production_bonus", path, 0.0)
	return def
