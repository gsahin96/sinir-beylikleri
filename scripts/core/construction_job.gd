class_name ConstructionJob
extends RefCounted
## İnşaat kuyruğundaki tek bir iş (bir alanın veya binanın bir seviye yükseltilmesi).

var slot: String = ""
## Bina işi ise bina kimliği, alan işi ise boş.
var building_id: String = ""
## Alan işi ise alan sırası, bina işi ise -1.
var field_index: int = -1
var to_level: int = 0
var start_time: float = 0.0
var end_time: float = 0.0
## Ödenen maliyet (iptalde tamamı iade edilir).
var cost: Dictionary[String, int] = {}


func is_field() -> bool:
	return field_index >= 0


func duration() -> float:
	return end_time - start_time


## 0..1 arası ilerleme.
func progress(now: float) -> float:
	var d := duration()
	return 1.0 if d <= 0.0 else clampf((now - start_time) / d, 0.0, 1.0)


func to_dict() -> Dictionary:
	return {
		"slot": slot,
		"building_id": building_id,
		"field_index": field_index,
		"to_level": to_level,
		"start_time": start_time,
		"end_time": end_time,
		"cost": cost.duplicate(),
	}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> ConstructionJob:
	for key: String in ["slot", "building_id", "field_index", "to_level", "start_time", "end_time", "cost"]:
		if not d.has(key):
			return null
	if not (d["cost"] is Dictionary):
		return null
	var job := ConstructionJob.new()
	job.slot = str(d["slot"])
	job.building_id = str(d["building_id"])
	job.field_index = int(d["field_index"])
	job.to_level = int(d["to_level"])
	job.start_time = float(d["start_time"])
	job.end_time = float(d["end_time"])
	var cost_src: Dictionary = d["cost"]
	for res_id: Variant in cost_src:
		job.cost[str(res_id)] = int(cost_src[res_id])
	return job
