class_name Alliance
extends RefCounted
## Bir takım (eski adıyla ittifak; dünyaya ait, bkz. Alliances). Üyelik tek kaynaktan: `members` (katılma
## sırasıyla).

var id: int = 0
var name: String = ""
var tag: String = ""
var members: Array[int] = []


func to_dict() -> Dictionary:
	return {"id": id, "name": name, "tag": tag, "members": members.duplicate()}
