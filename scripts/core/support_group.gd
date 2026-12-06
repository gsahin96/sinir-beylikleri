class_name SupportGroup
extends RefCounted
## Müttefik köyünde duran destek birlikleri (bkz. Support): ev sahibi köyün `support` listesindedir. Sahibi
## (oyuncu kimliği) ve çıktıkları köy (tahıllarını o köy öder, geri çağrılınca oraya döner).

var owner: int = 0
var from_village: int = 0
var troops: Dictionary[String, int] = {}


func to_dict() -> Dictionary:
	return {"owner": owner, "from": from_village, "troops": troops.duplicate()}


static func from_dict(d: Dictionary) -> SupportGroup:
	var g := SupportGroup.new()
	g.owner = int(d["owner"]) if (d.get("owner") is int or d.get("owner") is float) else 0
	g.from_village = int(d["from"]) if (d.get("from") is int or d.get("from") is float) else 0
	var src: Dictionary = d.get("troops") if d.get("troops") is Dictionary else {}
	for unit_id: Variant in src:
		if src[unit_id] is int or src[unit_id] is float:
			g.troops[str(unit_id)] = int(src[unit_id])
	return g
