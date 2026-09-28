class_name MapSite
extends RefCounted
## Haritadaki bir yer: eşkıya obası veya vaha. Birlikleri, ganimeti, yeniden dolma zamanı,
## oyuncunun son keşif bilgisi ve (vahalar için) ilhak durumu.

const KIND_CAMP := "camp"
const KIND_OASIS := "oasis"

var x: int = 0
var y: int = 0
var kind: String = ""
var level: int = 1
## Vahanın kaynağı (obalarda boş).
var resource: String = ""
## Tam güçteki birlikler (yeniden dolunca bu değerlere döner).
var base_troops: Dictionary[String, int] = {}
var troops: Dictionary[String, int] = {}
## Biriken ganimet (kesirli büyür).
var stash: Dictionary[String, float] = {}
## Büyümenin en son hesaplandığı an.
var last: float = 0.0
## Savunanlar sıfırlandıysa yeniden dolacağı an (0 = beklemiyor).
var respawn_at: float = 0.0
## Oyuncunun son bilgisi: {} veya {"time": float, "troops": {birim: adet}, "stash": {kaynak: int}}
var intel: Dictionary = {}
var annexed: bool = false


func key() -> String:
	return MapSite.key_of(x, y)


static func key_of(p_x: int, p_y: int) -> String:
	return "%d,%d" % [p_x, p_y]


func is_camp() -> bool:
	return kind == KIND_CAMP


func is_oasis() -> bool:
	return kind == KIND_OASIS


func troop_count() -> int:
	var total := 0
	for unit_id: String in troops:
		total += troops[unit_id]
	return total


func to_dict() -> Dictionary:
	return {
		"x": x, "y": y, "kind": kind, "level": level, "resource": resource,
		"base_troops": base_troops.duplicate(), "troops": troops.duplicate(), "stash": stash.duplicate(),
		"last": last, "respawn_at": respawn_at, "intel": intel.duplicate(true), "annexed": annexed,
	}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> MapSite:
	for k: String in ["x", "y", "kind", "level", "base_troops", "troops", "stash", "last"]:
		if not d.has(k):
			return null
	if not (d["base_troops"] is Dictionary and d["troops"] is Dictionary and d["stash"] is Dictionary):
		return null
	var site := MapSite.new()
	site.x = int(d["x"])
	site.y = int(d["y"])
	site.kind = str(d["kind"])
	site.level = int(d["level"])
	site.resource = str(d.get("resource", ""))
	site.base_troops = _int_map(d["base_troops"])
	site.troops = _int_map(d["troops"])
	var stash_src: Dictionary = d["stash"]
	for res_id: Variant in stash_src:
		site.stash[str(res_id)] = float(stash_src[res_id])
	site.last = float(d["last"])
	site.respawn_at = float(d.get("respawn_at", 0.0))
	site.intel = d.get("intel", {}) if d.get("intel") is Dictionary else {}
	site.annexed = bool(d.get("annexed", false))
	return site


static func _int_map(src: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in src:
		result[str(k)] = int(src[k])
	return result
