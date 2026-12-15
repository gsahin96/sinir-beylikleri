class_name GoldDef
extends RefCounted
## Altın. Kaynak: data/gold.json (açıklama orada). Kurallar: Gold.

var name: String = ""
var color: Color = Color.GOLD
var start: int = 0
## Harita kenarı → damar sayısı.
var vein_counts: Dictionary[int, int] = {}
var vein_level: int = 1
var vein_min_distance: float = 0.0
var vein_stash_start: float = 0.0
var vein_stash_growth_hour: float = 0.0
var vein_stash_cap: float = 0.0
var vein_income_per_hour: float = 0.0
var camp_start_per_level: float = 0.0
var camp_growth_per_level_hour: float = 0.0
var camp_cap_per_level: float = 0.0
var rival_start_per_level: float = 0.0
var rival_growth_per_level_hour: float = 0.0
var rival_cap_per_level: float = 0.0
var rival_tribute_per_level_hour: float = 0.0
var adventure_chance: float = 0.0
var adventure_base: float = 0.0
var adventure_per_distance: float = 0.0


static func parse(d: Dictionary, check: DataCheck) -> GoldDef:
	var def := GoldDef.new()
	check.check_keys(d, "", ["name", "color", "start", "veins", "camps", "rivals", "adventures"])
	def.name = check.get_string(d, "name", "")
	def.color = check.get_color(d, "color", "")
	def.start = check.get_int(d, "start", "", 0)
	var veins := check.get_dict(d, "veins", "")
	check.check_keys(veins, "veins", ["count_by_size", "level", "min_distance", "stash_start", "stash_growth_hour",
			"stash_cap", "income_per_hour"])
	var counts := check.get_dict(veins, "count_by_size", "veins")
	for key: Variant in counts:
		if not str(key).is_valid_int() or not (counts[key] is float or counts[key] is int):
			check.error("veins.count_by_size", "kenar → sayı olmalı: %s" % key)
			continue
		def.vein_counts[int(str(key))] = maxi(0, int(counts[key]))
	def.vein_level = check.get_int(veins, "level", "veins", 1)
	def.vein_min_distance = check.get_number(veins, "min_distance", "veins", 0.0)
	def.vein_stash_start = check.get_number(veins, "stash_start", "veins", 0.0)
	def.vein_stash_growth_hour = check.get_number(veins, "stash_growth_hour", "veins", 0.0)
	def.vein_stash_cap = check.get_number(veins, "stash_cap", "veins", 0.0)
	def.vein_income_per_hour = check.get_number(veins, "income_per_hour", "veins", 0.0)
	var camps := check.get_dict(d, "camps", "")
	check.check_keys(camps, "camps", ["start_per_level", "growth_per_level_hour", "cap_per_level"])
	def.camp_start_per_level = check.get_number(camps, "start_per_level", "camps", 0.0)
	def.camp_growth_per_level_hour = check.get_number(camps, "growth_per_level_hour", "camps", 0.0)
	def.camp_cap_per_level = check.get_number(camps, "cap_per_level", "camps", 0.0)
	var rivals := check.get_dict(d, "rivals", "")
	check.check_keys(rivals, "rivals", ["start_per_level", "growth_per_level_hour", "cap_per_level",
			"tribute_per_level_hour"])
	def.rival_start_per_level = check.get_number(rivals, "start_per_level", "rivals", 0.0)
	def.rival_growth_per_level_hour = check.get_number(rivals, "growth_per_level_hour", "rivals", 0.0)
	def.rival_cap_per_level = check.get_number(rivals, "cap_per_level", "rivals", 0.0)
	def.rival_tribute_per_level_hour = check.get_number(rivals, "tribute_per_level_hour", "rivals", 0.0)
	var adv := check.get_dict(d, "adventures", "")
	check.check_keys(adv, "adventures", ["chance", "base", "per_distance"])
	def.adventure_chance = check.get_number(adv, "chance", "adventures", 0.0, 1.0)
	def.adventure_base = check.get_number(adv, "base", "adventures", 0.0)
	def.adventure_per_distance = check.get_number(adv, "per_distance", "adventures", 0.0)
	return def


## Harita boyutundaki damar sayısı (tabloda yoksa 0).
func vein_count(map_size: int) -> int:
	return vein_counts.get(map_size, 0)
