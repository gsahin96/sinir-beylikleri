class_name ResearchJob
extends RefCounted
## Silahhanede süren tek araştırma: bir birlik türünün donanımını bir seviye yükseltir.

var unit_id: String = ""
var to_level: int = 0
var start_time: float = 0.0
var end_time: float = 0.0
## Ödenen maliyet (iptalde tamamı iade edilir).
var cost: Dictionary[String, int] = {}
## Bedeli ödeyen köy (iptalde iade oraya; v58, eski kayıtlarda 0 = başkent). Önceden iade o an açık köye gidiyordu.
var village_id: int = 0


func duration() -> float:
	return end_time - start_time


## 0..1 arası ilerleme.
func progress(now: float) -> float:
	var d := duration()
	return 1.0 if d <= 0.0 else clampf((now - start_time) / d, 0.0, 1.0)


func to_dict() -> Dictionary:
	return {
		"unit_id": unit_id,
		"to_level": to_level,
		"start_time": start_time,
		"end_time": end_time,
		"cost": cost.duplicate(),
		"village": village_id,
	}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> ResearchJob:
	for key: String in ["unit_id", "to_level", "start_time", "end_time", "cost"]:
		if not d.has(key):
			return null
	if not (d["cost"] is Dictionary):
		return null
	var job := ResearchJob.new()
	job.unit_id = str(d["unit_id"])
	job.to_level = int(d["to_level"])
	job.start_time = float(d["start_time"])
	job.end_time = float(d["end_time"])
	var cost_src: Dictionary = d["cost"]
	for res_id: Variant in cost_src:
		job.cost[str(res_id)] = int(cost_src[res_id])
	if d.get("village") is float or d.get("village") is int:
		job.village_id = int(d["village"])
	return job
