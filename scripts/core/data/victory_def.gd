class_name VictoryDef
extends RefCounted
## Zafer Puanı ve tur kuralları. Kaynak: data/victory.json (açıklama orada).

## Turun uzunluğu (oyun günü).
var round_days: float = 30.0
## Bölge merkezinin günlük ZP'si = bu değer × merkezdeki beyliğin başlangıç seviyesi.
var vp_per_day_per_level: float = 1.0


static func parse(d: Dictionary, check: DataCheck) -> VictoryDef:
	check.check_keys(d, "", ["round_days", "vp_per_day_per_level"])
	var def := VictoryDef.new()
	def.round_days = check.get_number(d, "round_days", "", 0.01)
	def.vp_per_day_per_level = check.get_number(d, "vp_per_day_per_level", "", 0.0)
	return def
