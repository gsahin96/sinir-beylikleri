class_name SiteRulesDef
extends RefCounted
## Bir harita yeri türünün (eşkıya obası veya vaha) üretim ve büyüme kuralları.
## Kaynak: data/world.json › camps / oases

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
## Zamanla güçlenme (yalnızca obalar; world.json › camps.growth): her `growth_days_per_level` oyun gününde bir
## seviye, en fazla `growth_max_level` (0 = büyümez).
var growth_days_per_level: float = 0.0
var growth_max_level: int = 0
## Hayvanların günlük artışı (yalnızca vahalar ve damarlar; oases.growth.troops_per_day, 0 = yok): seviyelerin üstüne
## her oyun günü tam güç × (1 + değer), sınırsız (Görkem, 2026-12-21).
var growth_troops_per_day: float = 0.0


static func parse(d: Dictionary, path: String, check: DataCheck, npc_unit_ids: Array[String],
		with_bonus: bool) -> SiteRulesDef:
	var keys: Array[String] = ["level", "troops", "loot_start_per_level", "loot_growth_per_level_hour",
			"loot_cap_per_level", "growth"]
	if with_bonus:
		keys.append("production_bonus")
	check.check_keys(d, path, keys)
	var def := SiteRulesDef.new()

	var level_path := DataCheck.join(path, "level")
	var level := check.get_dict(d, "level", path)
	check.check_keys(level, level_path, ["distance_divisor", "random", "min", "max"])
	def.level_distance_divisor = check.get_number(level, "distance_divisor", level_path, 0.01)
	def.level_random = check.get_number(level, "random", level_path, 0.0)
	def.level_min = check.get_int(level, "min", level_path, 1)
	def.level_max = check.get_int(level, "max", level_path, 1)
	if def.level_max < def.level_min:
		check.error(level_path, "max (%d), min'den (%d) küçük olamaz" % [def.level_max, def.level_min])
	if d.has("growth"):
		var growth_path := DataCheck.join(path, "growth")
		var growth := check.get_dict(d, "growth", path)
		check.check_keys(growth, growth_path, ["days_per_level", "max_level", "troops_per_day"])
		def.growth_days_per_level = check.get_number(growth, "days_per_level", growth_path, 0.01)
		def.growth_max_level = check.get_int(growth, "max_level", growth_path, def.level_max)
		if growth.has("troops_per_day"):
			def.growth_troops_per_day = check.get_number(growth, "troops_per_day", growth_path, 0.0)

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
			"max_level": check.get_int(src, "max_level", tp, 0) if src.has("max_level")
					else maxi(def.level_max, def.growth_max_level),
		})

	def.loot_start_per_level = check.get_number(d, "loot_start_per_level", path, 0.0)
	def.loot_growth_per_level_hour = check.get_number(d, "loot_growth_per_level_hour", path, 0.0)
	def.loot_cap_per_level = check.get_number(d, "loot_cap_per_level", path, 0.0)
	if with_bonus:
		def.production_bonus = check.get_number(d, "production_bonus", path, 0.0)
	return def
