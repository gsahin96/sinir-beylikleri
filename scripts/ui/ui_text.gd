class_name UiText
extends RefCounted
## Oyuncuya görünen metinlerin biçimlendirilmesi (sayılar, süreler, hata nedenleri).


## Tam sayıya indirip binlik ayırıcı olarak nokta kullanır: 12345.7 → "12.345"
static func number(value: float) -> String:
	var n := int(floorf(value))
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out


## Saniyeyi "s:dd:ss" veya "d:ss" biçimine çevirir (yukarı yuvarlar).
static func duration(seconds: float) -> String:
	var total := int(ceilf(maxf(0.0, seconds)))
	var h := floori(total / 3600.0)
	var m := floori((total % 3600) / 60.0)
	var s := total % 60
	if h > 0:
		return "%d:%02d:%02d" % [h, m, s]
	return "%d:%02d" % [m, s]


## Construction.FAIL_* kodunun oyuncuya gösterilecek açıklaması.
static func construction_failure(code: String, slot: String = "") -> String:
	match code:
		Construction.FAIL_QUEUE_BUSY:
			return "Arazi kuyruğu dolu" if slot == GameStateData.SLOT_FIELD else "Köy kuyruğu dolu"
		Construction.FAIL_MAX_LEVEL:
			return "En yüksek seviyede"
		Construction.FAIL_REQUIREMENTS:
			return "Gereksinimler karşılanmadı"
		Construction.FAIL_CAPACITY:
			return "Depo kapasitesi yetersiz"
		Construction.FAIL_RESOURCES:
			return "Yeterli kaynak yok"
		_:
			return "Bu işlem yapılamaz"


## İnşaat işinin hedefinin adı ("Ormanlık", "Merkez Konak").
static func job_target_name(db: GameDb, job: ConstructionJob) -> String:
	if job.is_field():
		return Construction.field_type(db, job.field_index).name
	return db.buildings[job.building_id].name


## Maliyeti tek satır metin olarak yazar: "Kereste 65 · Kil 160 · ..."
static func cost(db: GameDb, amounts: Dictionary[String, int]) -> String:
	var parts: PackedStringArray = []
	for res_id in db.resource_ids:
		parts.append("%s %s" % [db.resources[res_id].name, number(amounts.get(res_id, 0))])
	return " · ".join(parts)
