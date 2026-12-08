class_name Civilizations
extends RefCounted
## Medeniyet kuralları (saf; bağlam oyuncusu). Veri: data/civilizations.json, birimlerde civ/role (units.json).
## Tasarım: docs/TASARIM_MEDENIYET.md.


## Bağlam oyuncusunun birlikleri (eğitebildikleri; verideki sırayla).
static func units(db: GameDb, s: GameStateData) -> Array[String]:
	return db.units_of(s.civilization)


## Bağlam oyuncusunun bu roldeki birimi (rol = varsayılan medeniyetteki birim kimliği).
static func unit_for_role(db: GameDb, s: GameStateData, role: String) -> String:
	return db.unit_for_role(s.civilization, role)


## Bağlam oyuncusunun medeniyet bonusu (CivilizationsDef.BONUS_TYPES).
static func bonus(db: GameDb, s: GameStateData, type: String) -> float:
	return db.civilizations.bonus(s.civilization, type)


## Birliklerde bu roldeki birimlerin toplamı (her medeniyetten).
static func role_count(db: GameDb, troops: Dictionary, role: String) -> int:
	var n := 0
	for unit_id: String in troops:
		if db.units.has(unit_id) and db.unit_role(unit_id) == role:
			n += int(troops[unit_id])
	return n


static func name_of(db: GameDb, civ: String) -> String:
	return db.civilizations.names[db.civilizations.valid_or_default(civ)]
