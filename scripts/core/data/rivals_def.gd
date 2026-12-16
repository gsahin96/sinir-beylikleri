class_name RivalsDef
extends RefCounted
## Rakip beylik kuralları (hafif model). Kaynak: data/rivals.json (açıklama orada).

var min_distance: float = 0.0
var min_spacing: float = 0.0
var seed_offset: int = 0
var max_attempts: int = 0
var names: Array[String] = []
var colors: Array[String] = []
## Rakiplerin medeniyet sırası (i. rakip civ_pattern[i % boyut]) ve varsayılan dışındaki medeniyetlerin adları.
var civ_pattern: Array[String] = []
var civ_names: Dictionary[String, Array] = {}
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
## Saldırılar (rivals.json › attacks).
var attacks_enabled_by_default: bool = true
var attack_min_level: int = 1
var attack_first_after_hours: float = 0.0
var attack_interval_hours: float = 0.0
var attack_interval_random_hours: float = 0.0
## En çok bu oranda ordu (rivals.json › attacks.army_share; Görkem 2026-12-14'ten beri üst sınır).
var attack_army_share: float = 0.0
## Akıl (Görkem, 2026-12-14): savunmayı bu katı güçle yenecek ordu; bilginin en çok yaşı (oyun saati); keşfe giden
## gözcü oranı; intikam süresi (oyun saati).
var attack_power_ratio: float = 1.3
## Üst üste bu kadar "yetmiyor, bekle" kararından sonra bütün orduyla saldırır (Görkem, 2026-12-15).
var attack_patience: int = 0
## Oyuncuya ayak uydurma: en yakın insan oyuncunun ordu gücünün bu katına kadar, en çok max_factor çarpan.
var pace_army_ratio: float = 0.0
var pace_max_factor: float = 1.0
var attack_intel_max_age_hours: float = 12.0
var attack_scout_share: float = 0.5
var attack_grudge_hours: float = 48.0
var attack_min_warning_seconds: float = 0.0
var attack_max_armies_marching: int = 1
var attack_min_gap_minutes: float = 0.0
## Tabi etme (rivals.json › vassals).
var tribute_per_level_hour: float = 0.0
var rebellion_check_hours: float = 0.0
var rebellion_warning_hours: float = 0.0
var rebellion_power_ratio: float = 1.0
## Fetih (rivals.json › conquest).
var loyalty_max: float = 100.0
var loyalty_drop_min: int = 0
var loyalty_drop_max: int = 0
var loyalty_regen_per_hour: float = 0.0
var village_field_ratio: float = 1.0
## Bina kimliği → oran (seviye = tavan(oran × beylik seviyesi)).
var village_buildings: Dictionary[String, float] = {}
## Bina kimliği → fetihte düşen seviye.
var level_loss: Dictionary[String, int] = {}
## Beyliklerin gelişmesi (RivalGrowth; rivals.json › growth; boş = kapalı). Doğrulanmış sözlük.
var growth: Dictionary = {}


static func parse(d: Dictionary, check: DataCheck, player_unit_ids: Array[String],
		building_ids: Array[String], civ_ids: Array[String] = []) -> RivalsDef:
	var numbers: Array[String] = ["min_distance", "min_spacing", "level_up_hours", "level_up_growth", "regen_hours",
			"defense_flat_per_level", "defense_bonus_per_level", "loot_start_per_level",
			"loot_growth_per_level_hour", "loot_cap_per_level"]
	var keys: Array[String] = ["seed_offset", "max_attempts", "names", "colors", "level", "max_level", "troops",
			"attacks", "vassals", "conquest", "civ_pattern", "civ_names", "growth"]
	keys.append_array(numbers)
	check.check_keys(d, "", keys)
	var def := RivalsDef.new()
	def.seed_offset = check.get_int(d, "seed_offset", "")
	if d.has("growth"):
		def.growth = _parse_growth(check.get_dict(d, "growth", ""), check)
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
	if d.has("civ_pattern"):
		def.civ_pattern = check.get_string_list(d, "civ_pattern", "", civ_ids)
	if d.has("civ_names"):
		var src := check.get_dict(d, "civ_names", "")
		for civ in DataCheck.data_keys(src):
			if not civ_ids.is_empty() and civ not in civ_ids:
				check.error(DataCheck.join("civ_names", civ), "'%s' tanımlı bir medeniyet değil" % civ)
				continue
			def.civ_names[civ] = check.get_string_list(src, civ, "civ_names")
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

	var attacks := check.get_dict(d, "attacks", "")
	check.check_keys(attacks, "attacks", ["enabled_by_default", "min_level", "first_after_hours", "interval_hours",
			"interval_random_hours", "army_share", "min_warning_seconds", "max_armies_marching", "min_gap_minutes",
			"power_ratio", "intel_max_age_hours", "scout_share", "grudge_hours", "patience", "pace"])
	def.attacks_enabled_by_default = check.get_bool(attacks, "enabled_by_default", "attacks")
	def.attack_min_level = check.get_int(attacks, "min_level", "attacks", 1)
	def.attack_first_after_hours = check.get_number(attacks, "first_after_hours", "attacks", 0.0)
	def.attack_interval_hours = check.get_number(attacks, "interval_hours", "attacks", 0.0)
	def.attack_interval_random_hours = check.get_number(attacks, "interval_random_hours", "attacks", 0.0)
	def.attack_army_share = check.get_number(attacks, "army_share", "attacks", 0.0, 1.0)
	def.attack_min_warning_seconds = check.get_number(attacks, "min_warning_seconds", "attacks", 0.0)
	def.attack_max_armies_marching = check.get_int(attacks, "max_armies_marching", "attacks", 1)
	def.attack_min_gap_minutes = check.get_number(attacks, "min_gap_minutes", "attacks", 0.0)
	def.attack_power_ratio = check.get_number(attacks, "power_ratio", "attacks", 0.1)
	def.attack_patience = check.get_int(attacks, "patience", "attacks", 0) if attacks.has("patience") else 0
	if attacks.has("pace"):
		var pace := check.get_dict(attacks, "pace", "attacks")
		check.check_keys(pace, "attacks.pace", ["army_ratio", "max_factor"])
		def.pace_army_ratio = check.get_number(pace, "army_ratio", "attacks.pace", 0.0)
		def.pace_max_factor = check.get_number(pace, "max_factor", "attacks.pace", 1.0)
	def.attack_intel_max_age_hours = check.get_number(attacks, "intel_max_age_hours", "attacks", 0.0)
	def.attack_scout_share = check.get_number(attacks, "scout_share", "attacks", 0.0, 1.0)
	def.attack_grudge_hours = check.get_number(attacks, "grudge_hours", "attacks", 0.0)
	if def.attack_interval_hours + def.attack_interval_random_hours <= 0.0:
		check.error("attacks.interval_hours", "saldırı aralığı 0'dan büyük olmalı")

	var vassals := check.get_dict(d, "vassals", "")
	check.check_keys(vassals, "vassals", ["tribute_per_level_hour", "rebellion_check_hours", "rebellion_warning_hours",
			"rebellion_power_ratio"])
	def.tribute_per_level_hour = check.get_number(vassals, "tribute_per_level_hour", "vassals", 0.0)
	def.rebellion_check_hours = check.get_number(vassals, "rebellion_check_hours", "vassals", 0.0)
	def.rebellion_warning_hours = check.get_number(vassals, "rebellion_warning_hours", "vassals", 0.0)
	def.rebellion_power_ratio = check.get_number(vassals, "rebellion_power_ratio", "vassals", 0.0)
	if def.rebellion_check_hours <= 0.0:
		check.error("vassals.rebellion_check_hours", "0'dan büyük olmalı")
	if def.rebellion_warning_hours >= def.rebellion_check_hours:
		check.error("vassals.rebellion_warning_hours", "kontrol aralığından küçük olmalı")

	var conquest := check.get_dict(d, "conquest", "")
	check.check_keys(conquest, "conquest", ["loyalty_max", "loyalty_drop_min", "loyalty_drop_max",
			"loyalty_regen_per_hour", "village_field_ratio", "village_buildings", "level_loss"])
	def.loyalty_max = check.get_number(conquest, "loyalty_max", "conquest", 1.0)
	def.loyalty_drop_min = check.get_int(conquest, "loyalty_drop_min", "conquest", 1)
	def.loyalty_drop_max = check.get_int(conquest, "loyalty_drop_max", "conquest", 1)
	if def.loyalty_drop_max < def.loyalty_drop_min:
		check.error("conquest.loyalty_drop_max", "loyalty_drop_min'den küçük olamaz")
	def.loyalty_regen_per_hour = check.get_number(conquest, "loyalty_regen_per_hour", "conquest", 0.0)
	def.village_field_ratio = check.get_number(conquest, "village_field_ratio", "conquest", 0.0)
	var ratios := check.get_dict(conquest, "village_buildings", "conquest")
	for id in DataCheck.data_keys(ratios):
		if id not in building_ids:
			check.error("conquest.village_buildings.%s" % id, "'%s' tanımlı bir bina değil" % id)
			continue
		def.village_buildings[id] = check.get_number(ratios, id, "conquest.village_buildings", 0.0)
	def.level_loss = check.get_id_int_map(conquest, "level_loss", "conquest", building_ids, 0)
	return def

## rivals.json › growth: sayıları denetler, eksikte hata yazar.
static func _parse_growth(src: Dictionary, check: DataCheck) -> Dictionary:
	check.check_keys(src, "growth", ["check_days", "conquer", "annex", "found", "village_names"])
	var result := {"check_days": check.get_number(src, "check_days", "growth", 0.01)}
	var parts := {"conquer": ["min_level", "max_distance", "army_share", "power_ratio"],
			"annex": ["min_level", "levels_per_oasis", "max_distance", "army_share", "power_ratio", "garrison_share", "bonus"],
			"found": ["min_level", "every_days", "max_villages", "distance", "level", "player_distance", "site_distance"]}
	for part: String in parts:
		var p := DataCheck.join("growth", part)
		var d := check.get_dict(src, part, "growth")
		var wanted: Array[String] = []
		wanted.assign(parts[part])
		check.check_keys(d, p, wanted)
		var values := {}
		for key: String in wanted:
			if key == "distance":
				var pair := check.get_array(d, key, p, 2, 2)
				values[key] = [float(pair[0]), float(pair[1])] if pair.size() == 2 else [3.0, 5.0]
			else:
				values[key] = check.get_number(d, key, p, 0.0)
		result[part] = values
	var names := check.get_dict(src, "village_names", "growth")
	var lists := {}
	for civ: String in DataCheck.data_keys(names):
		lists[civ] = check.get_array(names, civ, "growth.village_names")
	result["village_names"] = lists
	return result

