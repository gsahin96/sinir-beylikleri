class_name FieldsLayoutDef
extends RefCounted
## Araziler görünümünün yerleşimi. Kaynak: data/fields_layout.json

var hex_corner_to_corner: float = 4.0
var spacing: float = 1.0
var ground_margin: float = 0.0
## Alan sayısından hesaplanan halka sayısı (18 alan → 2 halka).
var rings: int = 0
## Tür → dilim merkezinin açısı (derece; isteğe bağlı): aynı türden alanlar yan yana (FieldsView).
var group_angles: Dictionary[String, float] = {}


## Altıgenin merkezden köşeye yarıçapı.
func hex_radius() -> float:
	return hex_corner_to_corner / 2.0


## `field_count` alanı tam halkalara yerleştirmek için gereken halka sayısı; tam oturmuyorsa -1.
## r halka toplam 3·r·(r+1) alan alır.
static func rings_for(field_count: int) -> int:
	var r := 0
	var total := 0
	while total < field_count:
		r += 1
		total = 3 * r * (r + 1)
	return r if total == field_count else -1


static func parse(d: Dictionary, check: DataCheck, field_count: int) -> FieldsLayoutDef:
	check.check_keys(d, "", ["hex_corner_to_corner", "spacing", "ground_margin", "group_angles"])
	var def := FieldsLayoutDef.new()
	def.hex_corner_to_corner = check.get_number(d, "hex_corner_to_corner", "", 0.5)
	def.spacing = check.get_number(d, "spacing", "", 1.0, 3.0)
	def.ground_margin = check.get_number(d, "ground_margin", "", 0.0)
	var groups: Variant = d.get("group_angles", {})
	if groups is Dictionary:
		for key: Variant in groups:
			def.group_angles[str(key)] = float(groups[key])
	else:
		check.error("group_angles", "tür → açı sözlüğü olmalı")
	def.rings = rings_for(field_count)
	if def.rings < 0:
		check.error("", "fields.json'daki %d alan tam halka oluşturmuyor (6, 18, 36, 60... olmalı)" % field_count)
	return def
