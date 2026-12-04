class_name Region
extends RefCounted
## Bir bölge: merkezi (bir rakip beyliğin karesi; fethedilince oradaki oyuncu köyü), adı, günlük ZP'si ve
## merkezde biriken ZP. Merkezi kim tutuyorsa ZP onundur (bkz. Victory).

var id: int = 0
var x: int = 0
var y: int = 0
var name: String = ""
## Günlük ZP (oyun günü).
var vp_per_day: float = 0.0
## Merkezde biriken ZP (kesirli birikir).
var vp: float = 0.0


func key() -> String:
	return MapSite.key_of(x, y)


func to_dict() -> Dictionary:
	return {"id": id, "x": x, "y": y, "name": name, "vp_per_day": vp_per_day, "vp": vp}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> Region:
	for k: String in ["id", "x", "y", "vp_per_day", "vp"]:
		if typeof(d.get(k)) not in [TYPE_INT, TYPE_FLOAT]:
			return null
	var region := Region.new()
	region.id = int(d["id"])
	region.x = int(d["x"])
	region.y = int(d["y"])
	region.name = str(d.get("name", ""))
	region.vp_per_day = maxf(0.0, float(d["vp_per_day"]))
	region.vp = maxf(0.0, float(d["vp"]))
	return region
