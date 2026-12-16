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
## Mevsim kimliği → ürün çarpanı (olmayan 1).
var season_products: Dictionary[String, float] = {}
## Ürünler (verideki sırayla) ve ürün → {name, color, sell_gold (0 = satılmaz)}.
var product_ids: Array[String] = []
var products: Dictionary[String, Dictionary] = {}
## Her ürünün köydeki en çok miktarı, kesilen hayvanın barınağının seviyesine göre.
var product_capacity: Array[int] = []
## Kesim: hayvan, hayvan başına ürün, gereken bina.
var slaughter_animal: String = ""
var slaughter_yield: Dictionary[String, int] = {}
var slaughter_requires: Dictionary[String, int] = {}
## Öküzle tarla: bu arazi türünün yükseltmesi bu hayvanı harcar (hedef seviye − 1 sırasıyla).
var field_oxen_type: String = ""
var field_oxen_animal: String = ""
var field_oxen_by_level: Array[int] = []
## Tabakhane: yuvalar ve derece başına deri, her kaynaktan miktar, altın, oyun saati.
var craft_slots: Array[String] = []
var craft_hide: Array[int] = []
var craft_resources: Array[int] = []
var craft_gold: Array[int] = []
var craft_hours: Array[float] = []
## Aşhane: yemek kimlikleri (sırayla) ve yemek → {name, level, et, crop, hours, heal}.
var food_ids: Array[String] = []
var foods: Dictionary[String, Dictionary] = {}


static func parse(d: Dictionary, check: DataCheck, resource_ids: Array[String], building_ids: Array[String],
		season_ids: Array[String]) -> LivestockDef:
	var def := LivestockDef.new()
	check.check_keys(d, "", ["animals", "season_births", "season_feed", "season_products", "products",
			"product_capacity", "slaughter", "field_oxen", "starvation_per_animal", "starve_order", "sell_batch",
			"sell_requires", "loot_share", "crafting", "foods"])
	var product_src := check.get_dict(d, "products", "")
	for key: Variant in product_src:
		var id := str(key)
		if id.begins_with("_"):
			continue
		var pp := DataCheck.join("products", id)
		var pr := check.as_dict(product_src[key], pp)
		check.check_keys(pr, pp, ["name", "color", "sell_gold_per_batch"])
		def.product_ids.append(id)
		def.products[id] = {"name": check.get_string(pr, "name", pp),
				"color": check.get_color(pr, "color", pp) if pr.has("color") else Color.WHITE,
				"sell_gold": check.get_int(pr, "sell_gold_per_batch", pp, 0) if pr.has("sell_gold_per_batch") else 0}
	var src := check.get_dict(d, "animals", "")
	for key: Variant in src:
		var id := str(key)
		if id.begins_with("_"):
			continue
		var p := DataCheck.join("animals", id)
		var a := check.as_dict(src[key], p)
		check.check_keys(a, p, ["name", "color", "description", "births_per_hour", "capacity", "upkeep", "winter_feed",
				"products", "sell_gold_per_batch", "start", "bonus"])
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
			"upkeep": check.get_number(a, "upkeep", p, 0.0) if a.has("upkeep") else 0.0,
			"products": _number_map(check, a, "products", p),
			"sell_gold": check.get_int(a, "sell_gold_per_batch", p, 0),
			"start": check.get_int(a, "start", p, 0),
			"bonus": bonus,
		}
	if def.ids.is_empty():
		check.error("animals", "en az bir hayvan olmalı")
	for pair: Array in [["season_births", def.season_births], ["season_feed", def.season_feed],
			["season_products", def.season_products]]:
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
	for id in def.ids:
		for product: String in (def.animals[id]["products"] as Dictionary):
			if product not in def.product_ids:
				check.error(DataCheck.join(DataCheck.join("animals", id), "products"), "bilinmeyen ürün '%s'" % product)
	for n in check.get_int_list(d, "product_capacity", "", -1, 0):
		def.product_capacity.append(int(n))
	var sl := check.get_dict(d, "slaughter", "")
	check.check_keys(sl, "slaughter", ["animal", "yield", "requires"])
	def.slaughter_animal = check.get_string(sl, "animal", "slaughter")
	if def.slaughter_animal not in def.ids:
		check.error("slaughter.animal", "bilinmeyen hayvan '%s'" % def.slaughter_animal)
	def.slaughter_yield = check.get_id_int_map(sl, "yield", "slaughter", def.product_ids, 1)
	def.slaughter_requires = check.get_id_int_map(sl, "requires", "slaughter", building_ids, 1)
	var fo := check.get_dict(d, "field_oxen", "")
	check.check_keys(fo, "field_oxen", ["field_type", "animal", "by_target_level"])
	def.field_oxen_type = check.get_string(fo, "field_type", "field_oxen")
	def.field_oxen_animal = check.get_string(fo, "animal", "field_oxen")
	if def.field_oxen_animal not in def.ids:
		check.error("field_oxen.animal", "bilinmeyen hayvan '%s'" % def.field_oxen_animal)
	for n in check.get_int_list(fo, "by_target_level", "field_oxen", -1, 0):
		def.field_oxen_by_level.append(int(n))
	var cr := check.get_dict(d, "crafting", "")
	check.check_keys(cr, "crafting", ["slots", "deri", "resources_each", "gold", "hours"])
	def.craft_slots = check.get_string_list(cr, "slots", "crafting", [], 1)
	for n in check.get_int_list(cr, "deri", "crafting", -1, 0):
		def.craft_hide.append(int(n))
	var tiers := def.craft_hide.size()
	for n in check.get_int_list(cr, "resources_each", "crafting", tiers, 0):
		def.craft_resources.append(int(n))
	for n in check.get_int_list(cr, "gold", "crafting", tiers, 0):
		def.craft_gold.append(int(n))
	for n in check.get_number_list(cr, "hours", "crafting", tiers, 0.001):
		def.craft_hours.append(float(n))
	var fd := check.get_dict(d, "foods", "")
	for key: Variant in fd:
		var id := str(key)
		if id.begins_with("_"):
			continue
		var fp := DataCheck.join("foods", id)
		var f := check.as_dict(fd[key], fp)
		check.check_keys(f, fp, ["name", "level", "et", "crop", "hours", "heal"])
		def.food_ids.append(id)
		def.foods[id] = {"name": check.get_string(f, "name", fp), "level": check.get_int(f, "level", fp, 1),
				"et": check.get_int(f, "et", fp, 0), "crop": check.get_int(f, "crop", fp, 0),
				"hours": check.get_number(f, "hours", fp, 0.001), "heal": check.get_number(f, "heal", fp, 0.0)}
	return def


static func _number_map(check: DataCheck, d: Dictionary, key: String, path: String) -> Dictionary:
	var result := {}
	if not d.has(key):
		return result
	var src := check.get_dict(d, key, path)
	for k: Variant in src:
		if not str(k).begins_with("_"):
			result[str(k)] = check.get_number(src, str(k), DataCheck.join(path, key), 0.0)
	return result


func product_name(id: String) -> String:
	return str(products[id]["name"]) if products.has(id) else id


func product_color(id: String) -> Color:
	return products[id]["color"] if products.has(id) else Color.WHITE


func has(id: String) -> bool:
	return animals.has(id)


func name_of(id: String) -> String:
	return str(animals[id]["name"]) if animals.has(id) else id


func color_of(id: String) -> Color:
	return animals[id]["color"] if animals.has(id) else Color.WHITE
