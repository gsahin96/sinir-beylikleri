class_name RulersDef
extends RefCounted
## Hükümdarlar. Kaynak: data/rulers.json (açıklama orada). Kurallar: Rulers.

## Etki türleri ve azaltan olanlar (değer 1'den küçük olmalı).
const PRODUCTION := "production"
const SETTLER_TRAINING_TIME := "settler_training_time"
const CONQUEST_LOYALTY := "conquest_loyalty"
const WALLED_ATTACK := "walled_attack"
const ATTACK := "attack"
const MARCH_SPEED := "march_speed"
const DEFENSE := "defense"
const UPKEEP := "upkeep"
const CONSTRUCTION_TIME := "construction_time"
const HEAL := "heal"
const EFFECT_TYPES: Array[String] = [PRODUCTION, SETTLER_TRAINING_TIME, CONQUEST_LOYALTY, WALLED_ATTACK, ATTACK,
		MARCH_SPEED, DEFENSE, UPKEEP, CONSTRUCTION_TIME, HEAL]
const REDUCING_TYPES: Array[String] = [SETTLER_TRAINING_TIME, UPKEEP, CONSTRUCTION_TIME]
## Savaş etkileri: yalnızca hükümdarın katıldığı orduda geçerli (Görkem'in kararı, 2026-12-13; bkz. Rulers.bonus).
## Diğerleri (üretim, tüketim, inşaat, Göçmen, köy savunması) hükümdar sağken her yerde.
const ARMY_TYPES: Array[String] = [CONQUEST_LOYALTY, WALLED_ATTACK, ATTACK, MARCH_SPEED, HEAL]

var cost_each: int = 0
## Hükümdarın altın bedeli (hazineden; Gold).
var gold_cost: int = 0
var train_hours: float = 0.0
## Kimlik → {civ, name, description, effects: {tür: değer}} (verideki sırayla).
var rulers: Dictionary[String, Dictionary] = {}
var ids: Array[String] = []


## Medeniyetin hükümdarları (verideki sırayla).
func ids_of(civ: String) -> Array[String]:
	var result: Array[String] = []
	for id in ids:
		if str(rulers[id]["civ"]) == civ:
			result.append(id)
	return result


func has(id: String) -> bool:
	return rulers.has(id)


static func parse(d: Dictionary, check: DataCheck, civ_ids: Array[String]) -> RulersDef:
	check.check_keys(d, "", ["cost_each", "gold_cost", "train_hours", "rulers"])
	var def := RulersDef.new()
	def.cost_each = check.get_int(d, "cost_each", "", 0)
	def.gold_cost = check.get_int(d, "gold_cost", "", 0) if d.has("gold_cost") else 0
	def.train_hours = check.get_number(d, "train_hours", "", 0.001)
	var src := check.get_dict(d, "rulers", "")
	for id in DataCheck.data_keys(src):
		var path := DataCheck.join("rulers", id)
		var r := check.as_dict(src[id], path)
		check.check_keys(r, path, ["civ", "name", "description", "effects"])
		var civ := check.get_string(r, "civ", path)
		if not civ_ids.is_empty() and civ not in civ_ids:
			check.error(DataCheck.join(path, "civ"), "'%s' tanımlı bir medeniyet değil" % civ)
		var effects := {}
		var list := check.get_array(r, "effects", path)
		for i in list.size():
			var ep := "%s.effects[%d]" % [path, i]
			var e := check.as_dict(list[i], ep)
			check.check_keys(e, ep, ["type", "value"])
			var type := check.get_string(e, "type", ep)
			if type not in EFFECT_TYPES:
				check.error(DataCheck.join(ep, "type"), "'%s' bilinmeyen etki türü. Geçerli: %s" % [type, ", ".join(EFFECT_TYPES)])
				continue
			effects[type] = float(effects.get(type, 0.0)) + check.get_number(e, "value", ep, 0.0)
		for type: String in REDUCING_TYPES:
			if float(effects.get(type, 0.0)) >= 1.0:
				check.error(DataCheck.join(path, "effects"), "%s 1'den küçük olmalı" % type)
		def.rulers[id] = {"civ": civ, "name": check.get_string(r, "name", path),
				"description": check.get_string(r, "description", path, true), "effects": effects}
		def.ids.append(id)
	return def
