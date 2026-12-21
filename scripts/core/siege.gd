class_name Siege
extends RefCounted
## Kuşatma (Görkem'in isteği ve kararları, 2026-12-14): Kuşatma Atölyesi'nde eğitilen koçbaşı ve mancınık. Saf
## fonksiyonlar; sayılar balance.json › siege.
##   Yıkım: bir Sur'u ya da binayı L seviyesinden L−1'e düşürmek units_base + units_per_level × L birim ister; birimler
##     seviye seviye harcanır, artanlar bir sonraki seviyeye yetmezse boşa gider (levels_destroyed).
##   Koçbaşı (UnitDef.SIEGE_WALL): savaş başlamadan gönderilen koçbaşıların hepsi hedefin Surunu döver; savaş düşmüş
##     Surla yapılır, yıkım saldırı kaybedilse de kalır. Oyuncu köyünde kasabanın Surunu sağlayan köyün Suru
##     (Towns.wall_village), rakip beylikte suru geçici: her rival_repair_hours oyun saatinde bir seviye onarılır
##     (MapSite.wall_damage). Oba ve vahada sur yok, etkisiz.
##   Mancınık (UnitDef.SIEGE_BUILDING): kazanılan saldırıdan sonra sağ kalanlar oyuncu köyünde bir binayı vurur:
##     gönderirken seçilen (Expedition.siege_target) ya da (seçilmediyse veya köyde o bina kurulu değilse) rastgele
##     kurulu bir bina. Sur hedef olamaz (koçbaşının işi); keep_levels'in (başkentte capital_keep_levels: Konak 1)
##     altına inilmez. Konak'ı 0'a inen köy yıkılmış sayılır: biriken ZP silinir (Görkem, 2026-12-16).
##   Yıkılan binada süren inşaat yeni seviyeden devam eder (iş bir sonraki seviyeye iner; ödenen bedel değişmez).

## Rapordaki "siege" alanı: {"wall": {...}, "building": {...}} (yalnızca olanlar). Satırlar:
##   wall: {"id": bina (rakipte ""), "before", "after", "units": koçbaşı sayısı, "rival": bool, "village": köy kimliği
##     (kasabada Surunu sağlayan başka köyse)}
##   building: {"id", "before", "after", "units": sağ kalan mancınık, "target": seçilen hedef ("" = rastgele),
##     "random": hedef rastgele mi seçildi, "razed": Konak 0'a indi (köy yıkıldı), "vp_lost": silinen ZP}


## Bu bina 0'a inince köy yıkılmış sayılır (ZP silinir).
const RAZE_BUILDING := "konak"


## Birliklerde bu türden (SIEGE_WALL / SIEGE_BUILDING) kaç kuşatma birimi var.
static func count(db: GameDb, troops: Dictionary, kind: String) -> int:
	var n := 0
	for unit_id: Variant in troops:
		var unit: UnitDef = db.units.get(str(unit_id))
		if unit != null and unit.siege == kind:
			n += int(troops[unit_id])
	return n


## Birlikler kuşatma birimi içeriyor mu (herhangi türden).
static func has_siege(db: GameDb, troops: Dictionary) -> bool:
	return count(db, troops, UnitDef.SIEGE_WALL) + count(db, troops, UnitDef.SIEGE_BUILDING) > 0


## L'den L−1'e düşürmek için gereken birim.
static func units_for_level(db: GameDb, level: int) -> int:
	return db.balance.siege_units_base + db.balance.siege_units_per_level * level


## `units` birimle `level` seviyesinden kaç seviye yıkılır (`floor_level`'ın altına inmez).
static func levels_destroyed(db: GameDb, units: int, level: int, floor_level: int = 0) -> int:
	var left := units
	var current := level
	while current > floor_level and left >= units_for_level(db, current):
		left -= units_for_level(db, current)
		current -= 1
	return level - current


## Mancınığın vurabileceği binalar (savunma binaları, yani Sur, hariç).
static func targetable(db: GameDb, building_id: String) -> bool:
	return db.buildings.has(building_id) and not db.buildings[building_id].effects.has("defense")


## Mancınığın hedef seçeneği olabilecek bina kimlikleri (veri sırasıyla).
static func target_ids(db: GameDb) -> Array[String]:
	var result: Array[String] = []
	for building_id in db.building_ids:
		if targetable(db, building_id):
			result.append(building_id)
	return result


## Binanın seviyesini düşürür; süren inşaatı yeni seviyenin bir üstüne indirir.
static func set_level(v: VillageState, building_id: String, level: int) -> void:
	v.building_levels[building_id] = level
	var job: ConstructionJob = v.queue.get(GameStateData.SLOT_VILLAGE)
	if job != null and job.building_id == building_id:
		job.to_level = level + 1


## Koçbaşılar savaştan önce bağlam köyünün (savunanın) Surunu döver. Yıkım olmasa da koçbaşı varsa satır döner
## ("before" = "after"); koçbaşı yoksa {}.
static func wall_strike(db: GameDb, s: GameStateData, rams: int) -> Dictionary:
	if rams <= 0:
		return {}
	var village: VillageState = Towns.wall_village(db, s, s.village)
	if village == null:
		village = s.village
	var wall_id := ""
	var level := 0
	for b in db.buildings_with_effect("defense"):
		var l := int(village.building_levels.get(b.id, 0))
		if l > level or wall_id.is_empty():
			wall_id = b.id
			level = l
	var lost := levels_destroyed(db, rams, level)
	if lost > 0:
		set_level(village, wall_id, level - lost)
	var line := {"id": wall_id, "before": level, "after": level - lost, "units": rams, "rival": false}
	if village != s.village:
		line["village"] = village.id
		line["village_name"] = village.name
	return line


## Kazanılan saldırıdan sonra sağ kalan mancınıklar bağlam köyünde (savunanın) bir binayı vurur. `target`: seçilen bina
## ("" = rastgele); köyde kurulu değilse rastgele kurulu bir bina. Vurulacak bina yoksa ya da mancınık yoksa {}.
static func building_strike(db: GameDb, s: GameStateData, catapults: int, target: String) -> Dictionary:
	if catapults <= 0:
		return {}
	var v := s.village
	var chosen := target
	var random := false
	if not targetable(db, chosen) or int(v.building_levels.get(chosen, 0)) <= _floor(db, v, chosen):
		var built: Array[String] = []
		for building_id in target_ids(db):
			if int(v.building_levels.get(building_id, 0)) > _floor(db, v, building_id):
				built.append(building_id)
		if built.is_empty():
			return {}
		chosen = built[mini(floori(Rivals._roll(s) * built.size()), built.size() - 1)]
		random = true
	var level := int(v.building_levels.get(chosen, 0))
	var lost := levels_destroyed(db, catapults, level, _floor(db, v, chosen))
	if lost > 0:
		set_level(v, chosen, level - lost)
	var result := {"id": chosen, "before": level, "after": level - lost, "units": catapults, "target": target,
			"random": random}
	# Konak'ı 0'a inen köy yıkılmış sayılır: biriken ZP silinir (Görkem, 2026-12-16; başkentte Konak 1'de kalır).
	if chosen == RAZE_BUILDING and level - lost <= 0 and lost > 0:
		result["razed"] = true
		result["vp_lost"] = v.vp
		v.vp = 0.0
	return result


static func _floor(db: GameDb, v: VillageState, building_id: String) -> int:
	if v.capital and db.balance.siege_capital_keep_levels.has(building_id):
		return db.balance.siege_capital_keep_levels[building_id]
	return int(db.balance.siege_keep_levels.get(building_id, 0))


# --- Rakip beylikler ---

## Mancınığın beylikteki hedefi (raporda "building" satırının kimliği).
const RIVAL_LEVEL := "rival_level"


## Mancınık beylikte (Görkem, 2026-12-21: beylikte işe yaramıyordu; seçimi "seviyesini düşürsün"): kazanılan saldırıdan
## sonra sağ kalan mancınıklar beyliğin seviyesini oyuncu binalarındaki kuralla düşürür (L → L−1 için 2 + L), en az 1.
## Taban askerleri yeni seviyeye iner; en üst seviyede durmuş büyüme yeniden başlar. Mancınık yoksa {}.
static func rival_level_strike(db: GameDb, s: GameStateData, site: MapSite, catapults: int, t: float) -> Dictionary:
	if catapults <= 0:
		return {}
	var level := site.level
	var lost := levels_destroyed(db, catapults, level, 1)
	if lost > 0:
		site.level = level - lost
		site.base_troops = Rivals.base_troops(db, site.level, site.civ)
		if site.next_level_at <= 0.0:
			site.next_level_at = t + Rivals.level_up_seconds(db, site.level, s.speed)
	return {"id": RIVAL_LEVEL, "before": level, "after": level - lost, "units": catapults, "rival": true}


## Rakibin yıkık sur seviyeleri `t` anında (onarılanlar düşülmüş).
static func rival_damage_at(db: GameDb, s: GameStateData, site: MapSite, t: float) -> int:
	if site.wall_damage <= 0:
		return 0
	var repair := db.balance.siege_rival_repair_hours * 3600.0 / maxf(1.0, float(s.speed))
	var repaired := maxi(0, floori((t - site.wall_damage_time) / repair)) if repair > 0.0 else site.wall_damage
	return clampi(site.wall_damage - repaired, 0, site.level)


## Rakibin `t` anındaki sur seviyesi (seviyesi eksi yıkılan).
static func rival_wall_level(db: GameDb, s: GameStateData, site: MapSite, t: float) -> int:
	return maxi(0, site.level - rival_damage_at(db, s, site, t))


## Koçbaşılar rakibin surunu döver (savaştan önce). Koçbaşı yoksa {}.
static func rival_wall_strike(db: GameDb, s: GameStateData, site: MapSite, rams: int, t: float) -> Dictionary:
	if rams <= 0:
		return {}
	var damage := rival_damage_at(db, s, site, t)
	var level := site.level - damage
	var lost := levels_destroyed(db, rams, level)
	if lost > 0:
		site.wall_damage = damage + lost
		site.wall_damage_time = t   # onarım bu andan yeniden sayılır
	return {"id": "", "before": level, "after": level - lost, "units": rams, "rival": true}
