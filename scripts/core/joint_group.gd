class_name JointGroup
extends RefCounted
## Ortak saldırıda bir oyuncunun bir köyünden gelen birlikler (kampta veya yürüyen orduda; bkz. JointAttack).

var owner: int = 0
## Çıktığı (döneceği, tahılını ödeyen) köy.
var from_village: int = 0
var troops: Dictionary[String, int] = {}
## Sahibinin kahramanı bu grupta mı.
var hero: bool = false
## Gruptaki hükümdarlar (yalnızca başkentten gelen grupta).
var rulers: Array[String] = []


func to_dict() -> Dictionary:
	var d := {"owner": owner, "from": from_village, "troops": troops.duplicate(), "hero": hero}
	if not rulers.is_empty():
		d["rulers"] = rulers.duplicate()
	return d


static func from_dict(d: Dictionary) -> JointGroup:
	if not d.has("owner") or not d.has("from") or not d.get("troops") is Dictionary:
		return null
	var group := JointGroup.new()
	group.owner = int(d["owner"])
	group.from_village = int(d["from"])
	group.troops = MapSite._int_map(d["troops"])
	group.hero = d.get("hero") is bool and d["hero"]
	for ruler_id: Variant in (d.get("rulers") if d.get("rulers") is Array else []):
		if ruler_id is String and ruler_id not in group.rulers:
			group.rulers.append(ruler_id)
	return group
