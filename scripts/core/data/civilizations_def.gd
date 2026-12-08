class_name CivilizationsDef
extends RefCounted
## Medeniyetler. Kaynak: data/civilizations.json (açıklama orada). Bkz. Civilizations.

## Bilinen bonus türleri ve azaltan olanlar (toplamı 1'den küçük olmalı).
const BONUS_TYPES: Array[String] = ["raid_carry", "settler_training_time", "wall_bonus_per_level", "construction_time"]
const REDUCING_TYPES: Array[String] = ["settler_training_time", "construction_time"]

## Medeniyet kimlikleri (verideki sırayla) ve varsayılan.
var ids: Array[String] = []
var default_id: String = ""
var names: Dictionary[String, String] = {}
var descriptions: Dictionary[String, String] = {}
## Medeniyet → bonus türü → toplam değer.
var bonuses: Dictionary[String, Dictionary] = {}


func has(civ: String) -> bool:
	return civ in ids


## Bilinmeyen veya boş kimlikte varsayılan.
func valid_or_default(civ: String) -> String:
	return civ if has(civ) else default_id


func bonus(civ: String, type: String) -> float:
	return float(bonuses.get(valid_or_default(civ), {}).get(type, 0.0))


static func parse(d: Dictionary, check: DataCheck) -> CivilizationsDef:
	check.check_keys(d, "", ["default", "civilizations"])
	var def := CivilizationsDef.new()
	var src := check.get_dict(d, "civilizations", "")
	def.ids = DataCheck.data_keys(src)
	if d.has("civilizations") and def.ids.is_empty():
		check.error("civilizations", "en az bir medeniyet tanımlanmalı")
	def.default_id = check.get_string(d, "default", "")
	if not def.default_id.is_empty() and not def.ids.is_empty() and not def.has(def.default_id):
		check.error("default", "'%s' tanımlı bir medeniyet değil. Geçerli: %s" % [def.default_id, ", ".join(def.ids)])
	for id in def.ids:
		var path := DataCheck.join("civilizations", id)
		var c := check.as_dict(src[id], path)
		check.check_keys(c, path, ["name", "description", "bonuses"])
		def.names[id] = check.get_string(c, "name", path)
		def.descriptions[id] = check.get_string(c, "description", path, true)
		var totals := {}
		var list := check.get_array(c, "bonuses", path)
		for i in list.size():
			var bp := "%s.bonuses[%d]" % [path, i]
			var b := check.as_dict(list[i], bp)
			check.check_keys(b, bp, ["type", "value"])
			var type := check.get_string(b, "type", bp)
			if not type.is_empty() and type not in BONUS_TYPES:
				check.error(DataCheck.join(bp, "type"), "'%s' bilinmeyen bonus türü. Geçerli: %s" % [type, ", ".join(BONUS_TYPES)])
				continue
			totals[type] = float(totals.get(type, 0.0)) + check.get_number(b, "value", bp, 0.0)
		for type: String in REDUCING_TYPES:
			if float(totals.get(type, 0.0)) >= 1.0:
				check.error(DataCheck.join(path, "bonuses"), "%s toplamı 1'den küçük olmalı" % type)
		def.bonuses[id] = totals
	return def
