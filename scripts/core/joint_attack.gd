class_name JointAttack
extends RefCounted
## Ortak saldırı (docs/TASARIM_ORTAK_SALDIRI.md): bir oyuncunun açtığı, takım arkadaşlarının ordularını haritadaki
## bir kampta (x, y) topladığı ve tek ordu olarak bir oyuncu köyüne yürüttüğü saldırı. Dünyada durur
## (GameStateData.joint_attacks); kurallar JointAttacks'ta.

const STATE_GATHERING := "gathering"
const STATE_MARCHING := "marching"

var id: int = 0
## Açan oyuncu (yalnızca o yürütür ve iptal eder).
var owner: int = 0
## Hedef köyün kimliği.
var target_village: int = 0
## Kamp karesi.
var x: int = 0
var y: int = 0
var state: String = STATE_GATHERING
var opened_time: float = 0.0
## Toplanırken: "Saldır" denmezse kamp bu anda dağılır.
var expires_time: float = 0.0
## Yürürken: kamptan çıkış ve hedefe varış.
var march_start: float = 0.0
var march_end: float = 0.0
## Kampa varmış (yürürken: yürüyen) gruplar.
var groups: Array[JointGroup] = []
## İstemcide rakibin kampı: hedef, birlikler ve süre gizli (ViewBuilder); kayıtta yok.
var hidden: bool = false


func is_gathering() -> bool:
	return state == STATE_GATHERING


func is_marching() -> bool:
	return state == STATE_MARCHING


## Tüm grupların birlikleri.
func troops() -> Dictionary[String, int]:
	var total: Dictionary[String, int] = {}
	for group in groups:
		total = Combat.plus(total, group.troops)
	return total


## Grubu olan oyuncular (sırayla, tekrarsız).
func members() -> Array[int]:
	var result: Array[int] = []
	for group in groups:
		if group.owner not in result:
			result.append(group.owner)
	return result


func find(owner_id: int, from_village: int) -> JointGroup:
	for group in groups:
		if group.owner == owner_id and group.from_village == from_village:
			return group
	return null


func to_dict() -> Dictionary:
	var group_list := []
	for group in groups:
		group_list.append(group.to_dict())
	return {"id": id, "owner": owner, "target": target_village, "x": x, "y": y, "state": state,
			"opened": opened_time, "expires": expires_time, "march_start": march_start, "march_end": march_end,
			"groups": group_list, "hidden": hidden}


## Kayıttan okur. Biçim bozuksa null.
static func from_dict(d: Dictionary) -> JointAttack:
	for k: String in ["id", "owner", "target", "x", "y", "state"]:
		if not d.has(k):
			return null
	var joint := JointAttack.new()
	joint.id = int(d["id"])
	joint.owner = int(d["owner"])
	joint.target_village = int(d["target"])
	joint.x = int(d["x"])
	joint.y = int(d["y"])
	joint.state = STATE_MARCHING if str(d["state"]) == STATE_MARCHING else STATE_GATHERING
	joint.opened_time = float(d.get("opened", 0.0)) if typeof(d.get("opened")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	joint.expires_time = float(d.get("expires", 0.0)) if typeof(d.get("expires")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	joint.march_start = float(d.get("march_start", 0.0)) if typeof(d.get("march_start")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	joint.march_end = float(d.get("march_end", 0.0)) if typeof(d.get("march_end")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	joint.hidden = d.get("hidden") is bool and d["hidden"]
	for entry: Variant in (d.get("groups") if d.get("groups") is Array else []):
		if entry is Dictionary:
			var group := JointGroup.from_dict(entry)
			if group != null:
				joint.groups.append(group)
	return joint
