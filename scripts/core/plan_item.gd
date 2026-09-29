class_name PlanItem
extends RefCounted
## Valinin sırasındaki tek iş: bir alanı veya binayı bir seviye yükselt. Hedef seviye saklanmaz;
## sıradaki konumundan hesaplanır (Governor.target_level), böylece iptaller sırayı bozmaz.

var slot: String = ""
## Bina işi ise bina kimliği, alan işi ise boş.
var building_id: String = ""
## Alan işi ise alan sırası, bina işi ise -1.
var field_index: int = -1


func is_field() -> bool:
	return field_index >= 0


## Aynı hedef mi (aynı bina veya aynı alan).
func same_target(other_slot: String, other_building_id: String, other_field_index: int) -> bool:
	return slot == other_slot and building_id == other_building_id and field_index == other_field_index


static func for_building(p_building_id: String) -> PlanItem:
	var item := PlanItem.new()
	item.slot = GameStateData.SLOT_VILLAGE
	item.building_id = p_building_id
	return item


static func for_field(index: int) -> PlanItem:
	var item := PlanItem.new()
	item.slot = GameStateData.SLOT_FIELD
	item.field_index = index
	return item


func to_dict() -> Dictionary:
	return {"slot": slot, "building_id": building_id, "field_index": field_index}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> PlanItem:
	for key: String in ["slot", "building_id", "field_index"]:
		if not d.has(key):
			return null
	var item := PlanItem.new()
	item.slot = str(d["slot"])
	item.building_id = str(d["building_id"])
	item.field_index = int(d["field_index"])
	return item
