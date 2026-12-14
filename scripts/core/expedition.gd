class_name Expedition
extends RefCounted
## Yoldaki bir sefer: bir köyden bir yere (yağma, keşif, macera, takviye) ya da oradan çıkış köyüne dönüş.

const TYPE_ATTACK := "attack"
const TYPE_SCOUT := "scout"
const TYPE_RETURN := "return"
## Yalnızca kahraman; hedef bir macera (target_id).
const TYPE_ADVENTURE := "adventure"
## Rakip beyliğin köye yürüyen ordusu (s.rival_attacks'te; x, y = rakibin yeri, target_id = hedef köy).
const TYPE_RIVAL_ATTACK := "rival_attack"
## Takviye: birlikler (ve isteğe bağlı kahraman) başka bir kendi köyüne kalıcı taşınır (x, y = hedef köy).
const TYPE_REINFORCE := "reinforce"
## Göç: tek bir Göçmen boş bir kareye gidip yeni köy kurar (bkz. Villages).
const TYPE_SETTLE := "settle"
## Destek: birlikler müttefik bir oyuncunun köyünde kalıp onu savunur (x, y = ev sahibi köy; bkz. Support).
const TYPE_SUPPORT := "support"
## Kervan: yük (loot) aynı oyuncunun başka köyüne taşınır (x, y ve target_id alıcı köy; bkz. Caravans).
const TYPE_CARAVAN := "caravan"
## Eşkıya baskın ordusu (oyuncunun `raid_march`'ında; `moves`'ta değil): x/y kaynak oba, target_id hedef köy.
const TYPE_BANDIT_RAID := "bandit_raid"
## Ortak saldırıya katılma: birlikler (ve isteğe bağlı kahraman, hükümdarlar) kampa yürür (x, y kamp; target_id
## ortak saldırının kimliği; bkz. JointAttacks).
const TYPE_JOIN := "join"
## Rakip beyliğin gözcüleri (s.rival_scouts'ta; x, y = rakip, target_id = keşfedilen köy; bkz. Rivals).
const TYPE_RIVAL_SCOUT := "rival_scout"

var id: int = 0
var type: String = ""
## Hedef (dönüşte: dönülen yer).
var x: int = 0
var y: int = 0
var troops: Dictionary[String, int] = {}
## Dönüşte taşınan ganimet.
var loot: Dictionary[String, int] = {}
## Kahraman bu seferde mi.
var hero: bool = false
## Seferdeki hükümdarlar (data/rulers.json kimlikleri; bkz. Rulers): yalnızca başkentten çıkan yağma seferinde.
var rulers: Array[String] = []
## Macera seferinde hedef maceranın kimliği; rakip ordusunda hedef köyün kimliği; katılmada ortak saldırının
## kimliği (diğerlerinde 0).
var target_id: int = 0
## Seferin çıktığı (dönüşte döneceği) köyün kimliği; 0 = başkent (eski kayıtlar).
var from_village: int = 0
## Mancınıkların hedef binası (yağma seferinde; "" = rastgele; bkz. Siege). Kayıtta isteğe bağlı "siege_target".
var siege_target: String = ""
## Valinin gönderdiği yağma (bkz. AutoRaid; dönüşü de taşır).
var auto: bool = false
var start_time: float = 0.0
var end_time: float = 0.0


func is_return() -> bool:
	return type == TYPE_RETURN


## 0..1 arası ilerleme.
func progress(now: float) -> float:
	var d := end_time - start_time
	return 1.0 if d <= 0.0 else clampf((now - start_time) / d, 0.0, 1.0)


func to_dict() -> Dictionary:
	var d := {
		"id": id, "type": type, "x": x, "y": y,
		"troops": troops.duplicate(), "loot": loot.duplicate(), "hero": hero, "target_id": target_id,
		"from": from_village, "auto": auto,
		"start_time": start_time, "end_time": end_time,
	}
	if not rulers.is_empty():
		d["rulers"] = rulers.duplicate()
	if not siege_target.is_empty():
		d["siege_target"] = siege_target
	return d


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> Expedition:
	for k: String in ["id", "type", "x", "y", "troops", "start_time", "end_time"]:
		if not d.has(k):
			return null
	if not d["troops"] is Dictionary:
		return null
	var move := Expedition.new()
	move.id = int(d["id"])
	move.type = str(d["type"])
	move.x = int(d["x"])
	move.y = int(d["y"])
	move.troops = MapSite._int_map(d["troops"])
	move.loot = MapSite._int_map(d["loot"]) if d.get("loot") is Dictionary else {} as Dictionary[String, int]
	move.hero = d.get("hero") is bool and d["hero"]
	var ruler_list: Array = d.get("rulers") if d.get("rulers") is Array else []
	for ruler_id: Variant in ruler_list:
		if ruler_id is String and ruler_id not in move.rulers:
			move.rulers.append(ruler_id)
	move.target_id = int(d.get("target_id", 0)) if typeof(d.get("target_id")) in [TYPE_INT, TYPE_FLOAT] else 0
	move.from_village = int(d.get("from", 0)) if typeof(d.get("from")) in [TYPE_INT, TYPE_FLOAT] else 0
	move.auto = d.get("auto") is bool and d["auto"]
	move.siege_target = d["siege_target"] if d.get("siege_target") is String else ""
	move.start_time = float(d["start_time"])
	move.end_time = float(d["end_time"])
	return move
