class_name Region
extends RefCounted
## Bir bölge: merkezi (bir rakip beyliğin başlangıç karesi; yalnızca bölgenin sınırlarını belirler), adı ve günlük ZP'si.
## Bölgeyi bölgedeki nüfusu en yüksek taraf tutar (Görkem, 2026-12-16; bkz. Victory): oyuncu, takım (ittifakın
## toplamı) ya da beylik ailesi. ZP bölgede değil, tutan tarafın o bölgedeki köylerinde birikir (VillageState.vp,
## MapSite.vp).

var id: int = 0
var x: int = 0
var y: int = 0
var name: String = ""
## Günlük ZP (oyun günü).
var vp_per_day: float = 0.0
## Bölgeyi tutan taraf (Victory.side_of_*: "p<oyuncu>", "a<ittifak>", "r<beylik karesi>"; "" = kimse). Kayıtta durur:
## nüfus eşitliğinde tutan bırakmaz.
var holder: String = ""

## --- Kayıtta olmayan, Victory.refresh'in hesapladıkları ---
## Tutan tarafın bölgedeki toplam nüfusu.
var population: int = 0
## Tutan tarafın bölgedeki en kalabalık üyesi ("v<köy kimliği>" ya da "s<kare>"; harita rengi ve ad için).
var lead: String = ""
## Üye ("v<köy>" / "s<kare>") → günlük ZP'deki payı (nüfus oranı; toplamı 1).
var shares: Dictionary[String, float] = {}
## Eski kayıtlarda (v56 öncesi) merkezde biriken ZP: okunurken merkezdeki köye ya da beyliğe aktarılır.
var legacy_vp: float = 0.0


func key() -> String:
	return MapSite.key_of(x, y)


func to_dict() -> Dictionary:
	return {"id": id, "x": x, "y": y, "name": name, "vp_per_day": vp_per_day, "holder": holder}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> Region:
	for k: String in ["id", "x", "y", "vp_per_day"]:
		if typeof(d.get(k)) not in [TYPE_INT, TYPE_FLOAT]:
			return null
	var region := Region.new()
	region.id = int(d["id"])
	region.x = int(d["x"])
	region.y = int(d["y"])
	region.name = str(d.get("name", ""))
	region.vp_per_day = maxf(0.0, float(d["vp_per_day"]))
	region.holder = str(d["holder"]) if d.get("holder") is String else ""
	region.legacy_vp = maxf(0.0, float(d["vp"])) if typeof(d.get("vp")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	return region
