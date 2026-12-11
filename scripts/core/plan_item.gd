class_name PlanItem
extends RefCounted
## Valinin sırasındaki tek iş. Yuvaya (slot) göre türü:
##   field / village: bir alanı veya binayı bir seviye yükselt (field_index / building_id),
##   tree: Medrese araştırma ağacında bir düğümü bir seviye (target = düğüm),
##   research: Silahhane'de bir birliğin donanımını bir seviye (target = birlik),
##   blessing: ibadethanede bir güçlendirmeyi bir seviye (target = güçlendirme),
##   train: `count` asker eğit (target = birlik; bedel eğitim başlarken ödenir).
## Hedef seviye saklanmaz; sıradaki konumundan hesaplanır (Governor.target_level), böylece iptaller sırayı bozmaz.
## (Görkem'in isteği, 2026-12-11: araştırmalar ve askerler de sıraya eklenebilsin.)

var slot: String = ""
## Bina işi ise bina kimliği, değilse boş.
var building_id: String = ""
## Alan işi ise alan sırası, değilse -1.
var field_index: int = -1
## Araştırma, donanım, güçlendirme ve eğitim işinin hedefi (düğüm / birlik / güçlendirme kimliği).
var target: String = ""
## Eğitim işinde asker sayısı.
var count: int = 0


func is_field() -> bool:
	return slot == GameStateData.SLOT_FIELD


## İnşaat işi mi (alan veya bina).
func is_construction() -> bool:
	return slot == GameStateData.SLOT_FIELD or slot == GameStateData.SLOT_VILLAGE


## Aynı hedef mi (aynı bina veya aynı alan).
func same_target(other_slot: String, other_building_id: String, other_field_index: int, other_target: String = "") -> bool:
	return slot == other_slot and building_id == other_building_id and field_index == other_field_index \
			and target == other_target


func same_as(other: PlanItem) -> bool:
	return same_target(other.slot, other.building_id, other.field_index, other.target)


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


## Araştırma ağacı (Governor.SLOT_TREE), donanım (SLOT_RESEARCH) veya güçlendirme (SLOT_BLESSING) işi.
static func for_target(p_slot: String, p_target: String) -> PlanItem:
	var item := PlanItem.new()
	item.slot = p_slot
	item.target = p_target
	return item


static func for_training(unit_id: String, p_count: int) -> PlanItem:
	var item := PlanItem.new()
	item.slot = Governor.SLOT_TRAIN
	item.target = unit_id
	item.count = p_count
	return item


func to_dict() -> Dictionary:
	var d := {"slot": slot, "building_id": building_id, "field_index": field_index}
	if not target.is_empty():
		d["target"] = target
	if count > 0:
		d["count"] = count
	return d


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> PlanItem:
	for key: String in ["slot", "building_id", "field_index"]:
		if not d.has(key):
			return null
	var item := PlanItem.new()
	item.slot = str(d["slot"])
	item.building_id = str(d["building_id"])
	item.field_index = int(d["field_index"])
	item.target = str(d.get("target", ""))
	item.count = int(d.get("count", 0))
	return item
