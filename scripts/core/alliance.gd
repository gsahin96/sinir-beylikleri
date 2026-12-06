class_name Alliance
extends RefCounted
## Oyuncuların ittifakı (dünyaya ait; bkz. Alliances). Üyelik tek kaynaktan: `members` (katılma sırasıyla,
## kurucu dahil). Davetler oyuncu kimlikleridir.

var id: int = 0
var name: String = ""
var tag: String = ""
var founder: int = 0
var members: Array[int] = []
var invites: Array[int] = []
var created: float = 0.0


func to_dict() -> Dictionary:
	return {"id": id, "name": name, "tag": tag, "founder": founder, "members": members.duplicate(),
			"invites": invites.duplicate(), "created": created}
