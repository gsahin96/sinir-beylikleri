class_name WorkshopJob
extends RefCounted
## Bir köyün Tabakhane'sinde, Aşhane'sinde ya da Medrese'sinde süren tek iş (bkz. Workshop): bir eşya yapımı, bir yemek
## ya da bir canlandırma parşömeni yazımı.

const KIND_CRAFT := "craft"
const KIND_COOK := "cook"
## Medrese'de canlandırma parşömeni yazımı (Görkem, 2026-12-16); target "revive".
const KIND_SCRIBE := "scribe"
const KINDS: Array[String] = [KIND_CRAFT, KIND_COOK, KIND_SCRIBE]

var kind: String = KIND_CRAFT
## Yapılan eşyanın kimliği (zanaat) ya da yemeğin kimliği (aşçılık).
var target: String = ""
var start_time: float = 0.0
var end_time: float = 0.0
## Bitti ama çanta doluydu: eşya / yemek çantada yer açılınca alınır (Workshop.collect).
var done: bool = false
## Ödenen bedel (kaynaklar, "gold", ürünler; iptalde tamamı iade edilir).
var cost: Dictionary[String, int] = {}


func duration() -> float:
	return end_time - start_time


## 0..1 arası ilerleme.
func progress(now: float) -> float:
	var d := duration()
	return 1.0 if done or d <= 0.0 else clampf((now - start_time) / d, 0.0, 1.0)


func to_dict() -> Dictionary:
	return {"kind": kind, "target": target, "start_time": start_time, "end_time": end_time, "done": done,
			"cost": cost.duplicate()}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> WorkshopJob:
	for key: String in ["kind", "target", "start_time", "end_time", "cost"]:
		if not d.has(key):
			return null
	if not (d["cost"] is Dictionary) or str(d["kind"]) not in KINDS:
		return null
	var job := WorkshopJob.new()
	job.kind = str(d["kind"])
	job.target = str(d["target"])
	job.start_time = float(d["start_time"])
	job.end_time = float(d["end_time"])
	job.done = bool(d.get("done", false))
	var cost_src: Dictionary = d["cost"]
	for key: Variant in cost_src:
		job.cost[str(key)] = int(cost_src[key])
	return job
