class_name TrainingBatch
extends RefCounted
## Eğitim kuyruğundaki tek bir sipariş: aynı türden `count` birlik, sırayla birer birer teslim edilir.

var unit_id: String = ""
var count: int = 0
## Henüz teslim edilmemiş birlik sayısı.
var remaining: int = 0
## Birim başına süre (saniye).
var each_sec: float = 0.0
## İlk birliğin eğitiminin başladığı an.
var start_time: float = 0.0
## Birim başına ödenen maliyet (geçersiz kayıtta iade için).
var unit_cost: Dictionary[String, int] = {}


func delivered() -> int:
	return count - remaining


## Sıradaki birliğin teslim anı.
func next_delivery_time() -> float:
	return start_time + (delivered() + 1) * each_sec


## Siparişin tamamının biteceği an.
func end_time() -> float:
	return start_time + count * each_sec


## Sıradaki birliğin 0..1 ilerlemesi.
func next_progress(now: float) -> float:
	var begin := start_time + delivered() * each_sec
	return 1.0 if each_sec <= 0.0 else clampf((now - begin) / each_sec, 0.0, 1.0)


func to_dict() -> Dictionary:
	return {
		"unit_id": unit_id,
		"count": count,
		"remaining": remaining,
		"each_sec": each_sec,
		"start_time": start_time,
		"unit_cost": unit_cost.duplicate(),
	}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> TrainingBatch:
	for key: String in ["unit_id", "count", "remaining", "each_sec", "start_time", "unit_cost"]:
		if not d.has(key):
			return null
	if not (d["unit_cost"] is Dictionary):
		return null
	var batch := TrainingBatch.new()
	batch.unit_id = str(d["unit_id"])
	batch.count = int(d["count"])
	batch.remaining = int(d["remaining"])
	batch.each_sec = float(d["each_sec"])
	batch.start_time = float(d["start_time"])
	var cost_src: Dictionary = d["unit_cost"]
	for res_id: Variant in cost_src:
		batch.unit_cost[str(res_id)] = int(cost_src[res_id])
	return batch
