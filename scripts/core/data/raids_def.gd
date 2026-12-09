class_name RaidsDef
extends RefCounted
## Eşkıya baskını kuralları. Kaynak: data/raids.json (aralıklar oyun saati; min_gap/uyarı/aç-kapa gerçek süre).

var enabled_by_default: bool = true
var first_after_hours: float = 0.0
var interval_hours: float = 0.0
var interval_random_hours: float = 0.0
## Saldıran formülünde baskın sayısının üst sınırı.
var max_raid_count: int = 0
var min_gap_minutes: float = 0.0
## Eşkıyaların yürüyüş hızı (kare/saat) ve en kısa yürüyüş (= uyarı, gerçek saniye).
var march_speed: float = 0.0
var min_warning_seconds: float = 0.0
var disabled_check_minutes: float = 0.0
var reenable_delay_minutes: float = 0.0
var village_base_defense: float = 0.0
## Her eleman: {unit: String, base: float, per_raid: float, population_divisor: float, min_raid: int}
var attackers: Array[Dictionary] = []


static func parse(d: Dictionary, check: DataCheck, npc_unit_ids: Array[String]) -> RaidsDef:
	var numbers: Array[String] = ["first_after_hours", "interval_hours", "interval_random_hours",
			"min_gap_minutes", "march_speed", "min_warning_seconds", "disabled_check_minutes", "reenable_delay_minutes",
			"village_base_defense"]
	var keys: Array[String] = ["enabled_by_default", "attackers", "max_raid_count"]
	keys.append_array(numbers)
	check.check_keys(d, "", keys)
	var def := RaidsDef.new()
	def.enabled_by_default = check.get_bool(d, "enabled_by_default", "")
	for key in numbers:
		def.set(key, check.get_number(d, key, "", 0.0))
	def.max_raid_count = check.get_int(d, "max_raid_count", "", 0)
	if def.march_speed <= 0.0:
		check.error("march_speed", "yürüyüş hızı 0'dan büyük olmalı")
	if def.interval_hours + def.interval_random_hours <= 0.0:
		check.error("interval_hours", "baskın aralığı 0'dan büyük olmalı")

	var list := check.get_array(d, "attackers", "", -1, 1)
	for i in list.size():
		var p := "attackers[%d]" % i
		var src := check.as_dict(list[i], p)
		check.check_keys(src, p, ["unit", "base", "per_raid", "population_divisor", "min_raid"])
		var unit := check.get_string(src, "unit", p)
		if not unit.is_empty() and unit not in npc_unit_ids:
			check.error(DataCheck.join(p, "unit"), "'%s' tanımlı bir NPC birimi değil (units.json › npc_units)" % unit)
		def.attackers.append({
			"unit": unit,
			"base": check.get_number(src, "base", p, 0.0),
			"per_raid": check.get_number(src, "per_raid", p, 0.0),
			"population_divisor": check.get_number(src, "population_divisor", p, 0.0),
			"min_raid": check.get_int(src, "min_raid", p, 0),
		})
	return def
