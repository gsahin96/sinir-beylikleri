class_name LivestockDef
extends RefCounted
## Hayvancılık. Kaynak: data/livestock.json (açıklama orada). Kurallar: Livestock.

const BONUS_POPULATION_UPKEEP := "population_upkeep"
const BONUS_PRODUCTION := "production"

## Hayvan kimlikleri (verideki sırayla).
var ids: Array[String] = []
## Hayvan kimliği → {name, color, description, births (Array[float]), capacity (Array[int]), winter_feed, sell_gold, start,
## bonus ({} ya da {type, resource, per_animals, value, max})}.
var animals: Dictionary[String, Dictionary] = {}
## Mevsim kimliği → doğum çarpanı (olmayan 1) ve kış yemi çarpanı (olmayan 0).
var season_births: Dictionary[String, float] = {}
var season_feed: Dictionary[String, float] = {}
var starvation_per_animal: float = 20.0
var starve_order: Array[String] = []
var sell_batch: int = 10
var sell_requires: Dictionary[String, int] = {}
var loot_share: float = 0.0


static func parse(d: Dictionary, check: DataCheck, resource_ids: Array[String], building_ids: Array[String],
		season_ids: Array[String]) -> LivestockDef:
	var def := LivestockDef.new()
	check.check_keys(d, "", ["animals", "season_births", "season_feed", "starvation_per_animal", "starve_order",
			"sell_batch", "sell_requires", "loot_share"])
	var src := check.get_dict(d, "animals", "")
	for key: Variant in src:
		var id := str(key)
		if id.begins_with("_"):
			continue
		var p := DataCheck.join("animals", id)
		var a := check.as_dict(src[key], p)
		check.check_keys(a, p, ["name", "color", "description", "births_per_hour", "capacity", "winter_feed",
				"sell_gold_per_batch", "start", "bonus"])
		var births: Array[float] = []
		for n in check.get_number_list(a, "births_per_hour", p, -1, 0.0):
			births.append(float(n))
		var capacity: Array[int] = []
		for n in check.get_int_list(a, "capacity", p, births.size(), 0):
			capacity.append(int(n))
		var bonus := {}
		if a.has("bonus"):
			var bp := DataCheck.join(p, "bonus")
			var b := check.get_dict(a, "bonus", p)
			check.check_keys(b, bp, ["type", "resource", "per_animals", "value", "max"])
			var type := check.get_string(b, "type", bp)
			if type not in [BONUS_POPULATION_UPKEEP, BONUS_PRODUCTION]:
				check.error(DataCheck.join(bp, "type"), "'%s' geçersiz. Geçerli değerler: %s, %s" % [type,
						BONUS_POPULATION_UPKEEP, BONUS_PRODUCTION])
			var resource := ""
			if type == BONUS_PRODUCTION:
				resource = check.get_string(b, "resource", bp)
				if resource not in resource_ids:
					check.error(DataCheck.join(bp, "resource"), "bilinmeyen kaynak '%s'" % resource)
			bonus = {"type": type, "resource": resource, "per_animals": check.get_int(b, "per_animals", bp, 1),
					"value": check.get_number(b, "value", bp, 0.0), "max": check.get_number(b, "max", bp, 0.0, 1.0)}
		def.ids.append(id)
		def.animals[id] = {
			"name": check.get_string(a, "name", p),
			"color": check.get_color(a, "color", p) if a.has("color") else Color.WHITE,
			"description": check.get_string(a, "description", p, true),
			"births": births,
			"capacity": capacity,
			"winter_feed": check.get_number(a, "winter_feed", p, 0.0),
			"sell_gold": check.get_int(a, "sell_gold_per_batch", p, 0),
			"start": check.get_int(a, "start", p, 0),
			"bonus": bonus,
		}
	if def.ids.is_empty():
		check.error("animals", "en az bir hayvan olmalı")
	for pair: Array in [["season_births", def.season_births], ["season_feed", def.season_feed]]:
		var table := check.get_dict(d, pair[0], "")
		for key: Variant in table:
			if str(key).begins_with("_"):
				continue
			if str(key) not in season_ids:
				check.error(DataCheck.join(pair[0], str(key)), "bilinmeyen mevsim (seasons.json)")
				continue
			(pair[1] as Dictionary)[str(key)] = check.get_number(table, str(key), pair[0], 0.0)
	def.starvation_per_animal = check.get_number(d, "starvation_per_animal", "", 0.001)
	for id in check.get_string_list(d, "starve_order", "", def.ids, 0):
		def.starve_order.append(id)
	for id in def.ids:
		if id not in def.starve_order:
			check.error("starve_order", "'%s' listede yok (her hayvan bir kez olmalı)" % id)
	def.sell_batch = check.get_int(d, "sell_batch", "", 1)
	def.sell_requires = check.get_id_int_map(d, "sell_requires", "", building_ids, 1)
	def.loot_share = check.get_number(d, "loot_share", "", 0.0, 1.0)
	return def


func has(id: String) -> bool:
	return animals.has(id)


func name_of(id: String) -> String:
	return str(animals[id]["name"]) if animals.has(id) else id


func color_of(id: String) -> Color:
	return animals[id]["color"] if animals.has(id) else Color.WHITE
