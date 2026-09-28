class_name FieldTypeDef
extends RefCounted
## Bir kaynak alanı türü (Ormanlık, Kil Ocağı...). Kaynak: data/fields.json › types

var id: String = ""
var name: String = ""
## Ürettiği kaynağın kimliği.
var resource: String = ""
var base_cost: Dictionary[String, int] = {}


static func parse(p_id: String, d: Dictionary, path: String, check: DataCheck,
		resource_ids: Array[String]) -> FieldTypeDef:
	check.check_keys(d, path, ["name", "resource", "base_cost"])
	var def := FieldTypeDef.new()
	def.id = p_id
	def.name = check.get_string(d, "name", path)
	def.resource = check.get_string(d, "resource", path)
	if not def.resource.is_empty() and def.resource not in resource_ids:
		check.error(DataCheck.join(path, "resource"),
				"'%s' tanımlı bir kaynak değil. Geçerli değerler: %s" % [def.resource, ", ".join(resource_ids)])
	def.base_cost = check.get_amounts(d, "base_cost", path, resource_ids)
	return def
