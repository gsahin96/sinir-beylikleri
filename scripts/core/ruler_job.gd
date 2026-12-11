class_name RulerJob
extends RefCounted
## Sarayda süren hükümdar eğitimi (oyuncu başına tek; bkz. Rulers).

var ruler_id: String = ""
var start_time: float = 0.0
var end_time: float = 0.0
## Ödenen bedel (iptalde tamamı başkente iade edilir).
var cost: Dictionary[String, int] = {}


func duration() -> float:
	return end_time - start_time


## 0..1 arası ilerleme.
func progress(now: float) -> float:
	var d := duration()
	return 1.0 if d <= 0.0 else clampf((now - start_time) / d, 0.0, 1.0)


func to_dict() -> Dictionary:
	return {"ruler_id": ruler_id, "start_time": start_time, "end_time": end_time, "cost": cost.duplicate()}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> RulerJob:
	for key: String in ["ruler_id", "start_time", "end_time", "cost"]:
		if not d.has(key):
			return null
	if not (d["cost"] is Dictionary) or not (d["start_time"] is float or d["start_time"] is int) \
			or not (d["end_time"] is float or d["end_time"] is int):
		return null
	var job := RulerJob.new()
	job.ruler_id = str(d["ruler_id"])
	job.start_time = float(d["start_time"])
	job.end_time = float(d["end_time"])
	var cost_src: Dictionary = d["cost"]
	for res_id: Variant in cost_src:
		if cost_src[res_id] is float or cost_src[res_id] is int:
			job.cost[str(res_id)] = int(cost_src[res_id])
	return job
