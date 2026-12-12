class_name BotsDef
extends RefCounted
## Yapay zekâ oyuncuların kuralları. Kaynak: data/bots.json (açıklama orada).

var names: Array[String] = []
var name_suffix: String = ""
var focus_cycle: Array[String] = []
var check_hours: float = 2.0
var attack_radius: float = 16.0
var attack_power_ratio: float = 1.5
var attack_keep_share: float = 0.3
var attack_max_active: int = 1
var support_radius: float = 12.0
var support_share: float = 0.5


static func parse(d: Dictionary, check: DataCheck) -> BotsDef:
	check.check_keys(d, "", ["names", "name_suffix", "focus_cycle", "check_hours", "attack", "support"])
	var def := BotsDef.new()
	for value: Variant in check.get_array(d, "names", "", -1, 1):
		def.names.append(str(value))
	def.name_suffix = check.get_string(d, "name_suffix", "", true)
	for value: Variant in check.get_array(d, "focus_cycle", "", -1, 1):
		def.focus_cycle.append(str(value))
	def.check_hours = check.get_number(d, "check_hours", "", 0.01)
	var attack := check.get_dict(d, "attack", "")
	check.check_keys(attack, "attack", ["radius", "power_ratio", "keep_share", "max_active"])
	def.attack_radius = check.get_number(attack, "radius", "attack", 1.0)
	def.attack_power_ratio = check.get_number(attack, "power_ratio", "attack", 0.1)
	def.attack_keep_share = check.get_number(attack, "keep_share", "attack", 0.0, 1.0)
	def.attack_max_active = check.get_int(attack, "max_active", "attack", 0)
	var support := check.get_dict(d, "support", "")
	check.check_keys(support, "support", ["radius", "share"])
	def.support_radius = check.get_number(support, "radius", "support", 0.0)
	def.support_share = check.get_number(support, "share", "support", 0.0, 1.0)
	return def
