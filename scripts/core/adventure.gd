class_name Adventure
extends RefCounted
## Haritada bir macera yeri: yalnızca kahraman gidebilir, belirli bir anda kaybolur.

var id: int = 0
var x: int = 0
var y: int = 0
var expires_at: float = 0.0


func key() -> String:
	return MapSite.key_of(x, y)


func to_dict() -> Dictionary:
	return {"id": id, "x": x, "y": y, "expires_at": expires_at}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> Adventure:
	for key: String in ["id", "x", "y", "expires_at"]:
		if not d.has(key):
			return null
	var a := Adventure.new()
	a.id = int(d["id"])
	a.x = int(d["x"])
	a.y = int(d["y"])
	a.expires_at = float(d["expires_at"])
	return a
