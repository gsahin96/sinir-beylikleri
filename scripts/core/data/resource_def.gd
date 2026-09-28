class_name ResourceDef
extends RefCounted
## Bir kaynak türü (kereste, kil, demir, tahıl). Kaynak: data/resources.json

var id: String = ""
var name: String = ""
var color: Color = Color.WHITE


static func parse(p_id: String, d: Dictionary, path: String, check: DataCheck) -> ResourceDef:
	check.check_keys(d, path, ["name", "color"])
	var def := ResourceDef.new()
	def.id = p_id
	def.name = check.get_string(d, "name", path)
	def.color = check.get_color(d, "color", path)
	return def
