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


## Varsayılan medeniyetin adlarıyla yazılmış metni (görevler, yardım) medeniyetin adlarına çevirir
## (civilizations.json › text_replacements; yalnızca tam sözcük: önünde ve arkasında harf olmayan).
static func text(db: GameDb, civ: String, source: String) -> String:
	var pairs: Array = db.civilizations.text_replacements.get(db.civilizations.valid_or_default(civ), [])
	if pairs.is_empty():
		return source
	var result := source
	for pair: Array in pairs:
		result = _replace_words(result, str(pair[0]), str(pair[1]))
	return result


static func _replace_words(source: String, old: String, new: String) -> String:
	var out := ""
	var from := 0
	while true:
		var i := source.find(old, from)
		if i < 0:
			break
		var before_ok := i == 0 or not _is_letter(source[i - 1])
		var after := i + old.length()
		var after_ok := after >= source.length() or not _is_letter(source[after])
		if before_ok and after_ok:
			out += source.substr(from, i - from) + new
		else:
			out += source.substr(from, after - from)
		from = after
	return out + source.substr(from)


static func _is_letter(c: String) -> bool:
	return c.to_upper() != c.to_lower() or c == "'"


## Yeni oyunda kahramanın adı (medeniyetin hero_name'i, yoksa hero.json).
static func hero_name(db: GameDb, civ: String) -> String:
	return db.civilizations.hero_names.get(db.civilizations.valid_or_default(civ), db.hero.name)


static func name_of(db: GameDb, civ: String) -> String:
	return db.civilizations.names[db.civilizations.valid_or_default(civ)]
