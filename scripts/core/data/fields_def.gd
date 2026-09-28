class_name FieldsDef
extends RefCounted
## Kaynak alanlarının ortak kuralları, türleri ve köy çevresindeki dizilimi.
## Kaynak: data/fields.json

var max_level: int = 0
## Seviye 0..max_level için saatlik üretim (oyun hızı ×1).
var production_per_hour: Array[float] = []
var cost_growth: float = 1.0
var time_base_sec: float = 0.0
var time_growth: float = 1.0
var type_ids: Array[String] = []
var types: Dictionary[String, FieldTypeDef] = {}
## Alanların sırası (her eleman bir tür kimliği).
var layout: Array[String] = []


static func parse(d: Dictionary, check: DataCheck, resource_ids: Array[String]) -> FieldsDef:
	check.check_keys(d, "", ["max_level", "production_per_hour", "cost_growth", "time_base_sec",
			"time_growth", "types", "layout"])
	var def := FieldsDef.new()
	def.max_level = check.get_int(d, "max_level", "", 1)
	var table_size := def.max_level + 1 if def.max_level >= 1 else -1
	def.production_per_hour = check.get_number_list(d, "production_per_hour", "", table_size, 0.0)
	def.cost_growth = check.get_number(d, "cost_growth", "", 0.001)
	def.time_base_sec = check.get_number(d, "time_base_sec", "", 0.001)
	def.time_growth = check.get_number(d, "time_growth", "", 0.001)

	var types_src := check.get_dict(d, "types", "")
	def.type_ids = DataCheck.data_keys(types_src)
	if d.has("types") and def.type_ids.is_empty():
		check.error("types", "en az bir arazi türü tanımlanmalı")
	for type_id in def.type_ids:
		var path := DataCheck.join("types", type_id)
		var src := check.as_dict(types_src[type_id], path)
		def.types[type_id] = FieldTypeDef.parse(type_id, src, path, check, resource_ids)

	def.layout = check.get_string_list(d, "layout", "", def.type_ids, 1)
	return def
