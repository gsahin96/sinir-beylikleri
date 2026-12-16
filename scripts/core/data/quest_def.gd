class_name QuestDef
extends RefCounted
## Bir görev. Kaynak: data/quests.json › quests
## condition: {"type": ..., diğer alanlar}; türler ve alanları CONDITION_KEYS'te.

const CONDITION_KEYS := {
	"field_level": ["field_type", "level", "count"],
	"building_level": ["building", "level"],
	"unit_total": ["unit", "count"],
	"flag": ["flag"],
	"annexed": ["count"],
	"title": ["title"],
	"villages": ["count"],
	"regions": ["count"],
	"governor": [],
	"hero_level": ["level"],
	"research_level": ["level"],
	"vassals": ["count"],
	"hero_named": [],
	"hero_points": ["count"],
	"adventures": ["count"],
	"fields_all": ["level"],
	"trades": ["count"],
	"counter": ["counter", "count"],
	"population": ["count"],
	"vp": ["count"],
	"tree_total": ["count"],
	"blessing_level": ["level"],
	"blessing_total": ["count"],
}
## Görev sayaçları (s.counters): adventures (sağ dönülen macera), trades (takas), camps_won (yağmalanan oba),
## scouts (keşif raporu), raids_repelled (püskürtülen eşkıya baskını).
const KNOWN_COUNTERS: Array[String] = ["adventures", "trades", "camps_won", "scouts", "raids_repelled", "hero_camps", "crafted", "cooked"]
## scouted: keşif raporu alındı, camp_won: bir oba yağmalandı, raid_repelled: eşkıya baskını püskürtüldü,
## traded: Pazarda takas yapıldı, adventure_done: kahraman bir maceradan döndü (sağ veya ölü),
## hero_camp_won: kahramanın katıldığı bir seferde oba yağmalandı.
const KNOWN_FLAGS: Array[String] = ["scouted", "camp_won", "raid_repelled", "traded", "adventure_done", "hero_camp_won"]

var id: String = ""
## Görevler sayfasındaki sekme (quests.json › categories).
var category: String = ""
var title: String = ""
var description: String = ""
var reward_each: int = 0
var condition: Dictionary = {}


static func parse(d: Dictionary, path: String, check: DataCheck, db: GameDb) -> QuestDef:
	check.check_keys(d, path, ["id", "category", "title", "description", "reward_each", "condition"])
	var def := QuestDef.new()
	def.id = check.get_string(d, "id", path)
	def.category = _get_id(check, d, "category", path, db.quest_category_ids)
	def.title = check.get_string(d, "title", path)
	def.description = check.get_string(d, "description", path, true)
	def.reward_each = check.get_int(d, "reward_each", path, 0)

	var cp := DataCheck.join(path, "condition")
	var src := check.get_dict(d, "condition", path)
	var type := check.get_string(src, "type", cp)
	if not CONDITION_KEYS.has(type):
		if not type.is_empty():
			check.error(DataCheck.join(cp, "type"), "'%s' bilinmeyen koşul türü. Geçerli türler: %s" % [
					type, ", ".join(PackedStringArray(CONDITION_KEYS.keys()))])
		return def
	var allowed: Array[String] = ["type"]
	for key: String in CONDITION_KEYS[type]:
		allowed.append(key)
	check.check_keys(src, cp, allowed)
	def.condition = {"type": type}
	match type:
		"field_level":
			def.condition["field_type"] = _get_id(check, src, "field_type", cp, db.fields.type_ids)
			def.condition["level"] = check.get_int(src, "level", cp, 1, db.fields.max_level)
			var count := check.get_string(src, "count", cp)
			if not count.is_empty() and count not in ["any", "all"]:
				check.error(DataCheck.join(cp, "count"), "'any' veya 'all' olmalı")
			def.condition["count"] = count
		"building_level":
			def.condition["building"] = _get_id(check, src, "building", cp, db.building_ids)
			def.condition["level"] = check.get_int(src, "level", cp, 1)
		"unit_total":
			def.condition["unit"] = _get_id(check, src, "unit", cp, db.unit_ids)
			def.condition["count"] = check.get_int(src, "count", cp, 1)
		"flag":
			def.condition["flag"] = _get_id(check, src, "flag", cp, KNOWN_FLAGS)
		"annexed", "villages", "regions", "vassals", "hero_points", "adventures", "trades", "population", "vp":
			def.condition["count"] = check.get_int(src, "count", cp, 1)
		"hero_level":
			def.condition["level"] = check.get_int(src, "level", cp, 1)
		"fields_all":
			def.condition["level"] = check.get_int(src, "level", cp, 1, db.fields.max_level)
		"counter":
			def.condition["counter"] = _get_id(check, src, "counter", cp, KNOWN_COUNTERS)
			def.condition["count"] = check.get_int(src, "count", cp, 1)
		"research_level":
			def.condition["level"] = check.get_int(src, "level", cp, 1)
		"tree_total", "blessing_total":
			def.condition["count"] = check.get_int(src, "count", cp, 1)
		"blessing_level":
			def.condition["level"] = check.get_int(src, "level", cp, 1)
		"title":
			def.condition["title"] = _get_id(check, src, "title", cp, db.titles.ids)
	return def


static func _get_id(check: DataCheck, src: Dictionary, key: String, path: String, allowed: Array[String]) -> String:
	var value := check.get_string(src, key, path)
	if not value.is_empty() and value not in allowed:
		check.error(DataCheck.join(path, key), "'%s' tanımlı değil. Geçerli değerler: %s" % [value, ", ".join(allowed)])
	return value
