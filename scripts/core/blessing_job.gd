class_name BlessingJob
extends RefCounted
## Bir köyün ibadethanesinde süren tek güçlendirme araştırması (bkz. Blessings): bir güçlendirmeyi bir seviye yükseltir.

var blessing: String = ""
var to_level: int = 0
var start_time: float = 0.0
var end_time: float = 0.0
## Ödenen bedel (iptalde tamamı iade edilir).
var cost: Dictionary[String, int] = {}


func duration() -> float:
	return end_time - start_time


## 0..1 arası ilerleme.
func progress(now: float) -> float:
	var d := duration()
	return 1.0 if d <= 0.0 else clampf((now - start_time) / d, 0.0, 1.0)


func to_dict() -> Dictionary:
	return {"blessing": blessing, "to_level": to_level, "start_time": start_time, "end_time": end_time,
			"cost": cost.duplicate()}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> BlessingJob:
	for key: String in ["blessing", "to_level", "start_time", "end_time", "cost"]:
		if not d.has(key):
			return null
	if not (d["cost"] is Dictionary):
		return null
	var job := BlessingJob.new()
	job.blessing = str(d["blessing"])
	job.to_level = int(d["to_level"])
	job.start_time = float(d["start_time"])
	job.end_time = float(d["end_time"])
	var cost_src: Dictionary = d["cost"]
	for res_id: Variant in cost_src:
		job.cost[str(res_id)] = int(cost_src[res_id])
	return job
