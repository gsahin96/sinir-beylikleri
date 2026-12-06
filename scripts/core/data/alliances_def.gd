class_name AlliancesDef
extends RefCounted
## İttifak kuralları. Kaynak: data/alliances.json (açıklama orada).

var max_members: int = 3
var leave_cooldown_days: float = 1.0
var name_max_length: int = 24
var tag_max_length: int = 4
var max_invites: int = 5


static func parse(d: Dictionary, check: DataCheck) -> AlliancesDef:
	check.check_keys(d, "", ["max_members", "leave_cooldown_days", "name_max_length", "tag_max_length", "max_invites"])
	var def := AlliancesDef.new()
	def.max_members = check.get_int(d, "max_members", "", 2)
	def.leave_cooldown_days = check.get_number(d, "leave_cooldown_days", "", 0.0)
	def.name_max_length = check.get_int(d, "name_max_length", "", 2)
	def.tag_max_length = check.get_int(d, "tag_max_length", "", 1)
	def.max_invites = check.get_int(d, "max_invites", "", 1)
	return def
