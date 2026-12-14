class_name BattlePower
extends RefCounted
## Savaş gücünün dökümü (Görkem'in isteği, 2026-12-14: "saldırı ve savunma gücünün nereden geldiği raporda yazsın; Sur,
## kahraman ve saraydaki hükümdarların etkisi anlaşılsın"). Saf fonksiyonlar; raporda "power" alanı:
##   {"attack": taraf, "defense": taraf}; taraf = {"total": float, "lines": [satır, ...]}
##   satır = {"key": String, "gain": float (güce katkısı), ...}; isteğe bağlı "value" (oran, 0.15 = %15), "id"
##   (bina/araştırma kimliği), "level", "ids" (hükümdarlar), "share" (atlı payı). Satırların gain toplamı total'dir.
## Saldırı: askerler (çıplak güç) → birlik çarpanları (donanım, Medrese, İbadethane, hükümdar, medeniyet) → ordu
##   çarpanları (kahramanın saldırı bonusu, surlu hedefe hükümdar) → kahramanın kendi saldırısı.
## Savunma: sabit savunma (köyün kendisi, Sur, rakibin suru) → askerler (atlı payına göre) → birlik çarpanları
##   (donanım, Medrese) → kahramanın savunması → savunma bonusları (Sur, medeniyet, Medrese › Nöbet, İbadethane,
##   hükümdar, kahramanın savunma bonusu).
## Türkçe metin üretmez (UiText.power_line_label).

const UNITS := "units"
const EQUIPMENT := "equipment"
const TREE := "tree"
const BLESSING := "blessing"
const RULER := "ruler"
const CIV := "civ"
const HERO_BONUS := "hero_bonus"
const HERO := "hero"
const BASE := "base"
const BUILDING := "building"
const CIV_WALL := "civ_wall"
const RIVAL_WALL := "rival_wall"
const OTHER := "other"


## Saldıran tarafın birlik satırları (bağlam: birliklerin sahibi ve çıkış köyü; hükümdar etkisi Rulers.begin_army ile
## açılmış ordu): askerler ve birlik çarpanlarının kaynakları. Ordu çarpanları ve kahraman ayrı (attack_side).
static func attack_unit_lines(db: GameDb, s: GameStateData, troops: Dictionary[String, int]) -> Array[Dictionary]:
	var base := 0.0
	var equipment := 0.0
	var tree := 0.0
	var village := CivEffects.village(db, s, CivEffects.ATTACK)
	var ruler := Rulers.bonus(db, s, RulersDef.ATTACK)
	var civ := Civilizations.bonus(db, s, "attack")
	for unit_id: String in troops:
		if not db.units.has(unit_id) or troops[unit_id] <= 0:
			continue
		var power: float = db.units[unit_id].attack * troops[unit_id]
		base += power
		equipment += power * (Research.stat_factor(db, s, unit_id) - 1.0)
		tree += power * (ResearchTree.unit_factors(db, s, unit_id).x - 1.0)
	var lines: Array[Dictionary] = [{"key": UNITS, "gain": base}]
	_add(lines, EQUIPMENT, equipment)
	_add(lines, TREE, tree)
	_add(lines, BLESSING, base * village, {"value": village, "civ": s.civilization})
	_add(lines, RULER, base * ruler, {"value": ruler, "ids": _rulers_with(db, s, RulersDef.ATTACK, true)})
	_add(lines, CIV, base * civ, {"value": civ, "id": s.civilization})
	return lines


## Saldıran taraf (bağlam: saldıranın çıkış köyü, ordusu açık): birlik satırları, ordu çarpanları
## (`multiplier_lines`: oranlı satırlar, gain'i burada (askerler + birlik çarpanları) × oran) ve kahraman.
static func attack_side(db: GameDb, s: GameStateData, troops: Dictionary[String, int], with_hero: bool,
		walled_target: bool) -> Dictionary:
	var lines := attack_unit_lines(db, s, troops)
	var factored := _sum(lines)
	if with_hero:
		var hero_bonus := Hero.attack_bonus(db, s)
		_add(lines, HERO_BONUS, factored * hero_bonus, {"value": hero_bonus})
	if walled_target:
		var walled := Rulers.bonus(db, s, RulersDef.WALLED_ATTACK)
		_add(lines, RULER, factored * walled, {"value": walled, "ids": _rulers_with(db, s, RulersDef.WALLED_ATTACK, true),
				"walled": true})
	if with_hero:
		_add(lines, HERO, Hero.attack(db, s))
	return {"total": _sum(lines), "lines": lines}


## Sahipsiz saldıran (eşkıya, rakip beylik): yalnızca askerlerin çıplak gücü (çarpanlar "diğer" satırına düşer).
static func attack_side_plain(db: GameDb, troops: Dictionary[String, int]) -> Dictionary:
	var base := 0.0
	for unit_id: String in troops:
		if db.units.has(unit_id):
			base += db.units[unit_id].attack * troops[unit_id]
	return {"total": base, "lines": [{"key": UNITS, "gain": base}]}


## Birden çok sahibin ordusu (ortak saldırı): her grubun satırları kendi bağlamında, aynı anahtarlı satırlar toplanır.
static func merge(sides: Array[Dictionary]) -> Dictionary:
	var merged: Array[Dictionary] = []
	for side in sides:
		for line: Dictionary in side["lines"]:
			var found: Dictionary = {}
			for m in merged:
				if m["key"] == line["key"] and bool(m.get("walled", false)) == bool(line.get("walled", false)):
					found = m
			if found.is_empty():
				var copy := line.duplicate(true)
				copy.erase("value")   # oranlar gruptan gruba değişebilir; toplamda yalnızca katkı
				merged.append(copy)
			else:
				found["gain"] = float(found["gain"]) + float(line["gain"])
				for ruler_id: Variant in line.get("ids", []):
					if ruler_id not in found.get("ids", []):
						(found["ids"] as Array).append(ruler_id)
	return {"total": _sum(merged), "lines": merged}


## Savunan tarafın birlik satırları: her bölüm (`parts`: [[PlayerState, birlikler], ...]) kendi sahibinin donanım ve
## Medrese çarpanıyla; `cavalry_share` saldıranın atlı payı (Combat.fight sonucundan).
static func defense_unit_lines(db: GameDb, s: GameStateData, parts: Array, cavalry_share: float) -> Array[Dictionary]:
	var base := 0.0
	var equipment := 0.0
	var tree := 0.0
	var context := s.player
	for part: Array in parts:
		var troops: Dictionary[String, int] = part[1]
		var owned: bool = part[0] != null   # obalar, vahalar, beylikler: donanım ve Medrese yok
		if owned:
			s.use_player(part[0])
		for unit_id: String in troops:
			if not db.units.has(unit_id) or troops[unit_id] <= 0:
				continue
			var u := db.units[unit_id]
			var power: float = troops[unit_id] * (u.defense_infantry * (1.0 - cavalry_share) + u.defense_cavalry * cavalry_share)
			base += power
			if owned:
				equipment += power * (Research.stat_factor(db, s, unit_id) - 1.0)
				tree += power * (ResearchTree.unit_factors(db, s, unit_id).y - 1.0)
		s.use_player(context)
	var lines: Array[Dictionary] = [{"key": UNITS, "gain": base, "share": cavalry_share}]
	_add(lines, EQUIPMENT, equipment)
	_add(lines, TREE, tree)
	return lines


## Savunan taraf: sabit savunma satırları (`flat_lines`, gain'li), birlik satırları, kahramanın savunması, sonra
## bonus satırları (`bonus_lines`, oranlı: gain = ara toplam × oran).
static func defense_side(flat_lines: Array, unit_lines: Array[Dictionary], hero_defense: float,
		bonus_lines: Array) -> Dictionary:
	var lines: Array[Dictionary] = []
	for line: Dictionary in flat_lines:
		if float(line.get("gain", 0.0)) != 0.0:
			lines.append(line.duplicate(true))
	lines.append_array(unit_lines)
	_add(lines, HERO, hero_defense)
	var subtotal := _sum(lines)
	for line: Dictionary in bonus_lines:
		var value := float(line.get("value", 0.0))
		if value == 0.0:
			continue
		var copy := line.duplicate(true)
		copy["gain"] = subtotal * value
		lines.append(copy)
	return {"total": _sum(lines), "lines": lines}


## Toplamı savaşın hesapladığı güçle aynı olsun diye (yuvarlama, eski kayıt, bilinmeyen kaynak) farkı "diğer" satırına
## yazar; fark yoksa dokunmaz.
static func reconcile(side: Dictionary, actual: float) -> Dictionary:
	var gap := actual - float(side["total"])
	if absf(gap) > 0.5:
		(side["lines"] as Array).append({"key": OTHER, "gain": gap})
	side["total"] = actual
	return side


## Bağlam oyuncusunun bu etkiyi veren hükümdarları (`army`: yalnızca ordudakiler).
static func _rulers_with(db: GameDb, s: GameStateData, type: String, army: bool) -> Array:
	var result: Array = []
	var pool: Array[String] = s.army_rulers if army and s.army_player == s.player else s.rulers
	if army and s.army_player != s.player:
		return result
	for ruler_id in pool:
		if ruler_id in s.rulers and Rulers.effect_of(db, ruler_id, type) != 0.0:
			result.append(ruler_id)
	return result


## Köy savunmasının satırları (bağlam: savunan ve köyü; Raids.village_defense'in kalemleri):
## {"flat": [...], "bonus": [...]}.
static func village_lines(db: GameDb, s: GameStateData) -> Dictionary:
	var flat: Array[Dictionary] = [{"key": BASE, "gain": db.raids.village_base_defense}]
	var bonus: Array[Dictionary] = []
	var levels := Towns.defense_levels(db, s, s.village)
	for b in db.buildings_with_effect("defense"):
		var level: int = levels.get(b.id, 0)
		if level <= 0:
			continue
		flat.append({"key": BUILDING, "id": b.id, "level": level, "civ": s.civilization,
				"gain": float(b.effects["defense"]["flat_per_level"]) * level})
		bonus.append({"key": BUILDING, "id": b.id, "level": level, "civ": s.civilization,
				"value": float(b.effects["defense"]["bonus_per_level"]) * level})
		if float(b.effects["defense"]["bonus_per_level"]) > 0.0:
			bonus.append({"key": CIV_WALL, "id": s.civilization, "level": level,
					"value": Civilizations.bonus(db, s, "wall_bonus_per_level") * level})
	bonus.append({"key": TREE, "value": ResearchTree.bonus(db, s, ResearchTree.VILLAGE_DEFENSE)})
	bonus.append({"key": BLESSING, "value": CivEffects.village(db, s, CivEffects.VILLAGE_DEFENSE), "civ": s.civilization})
	bonus.append({"key": RULER, "value": Rulers.bonus(db, s, RulersDef.DEFENSE),
			"ids": _rulers_with(db, s, RulersDef.DEFENSE, false)})
	return {"flat": flat, "bonus": bonus}


static func _add(lines: Array[Dictionary], key: String, gain: float, extra: Dictionary = {}) -> void:
	if absf(gain) < 0.0001:
		return
	var line := {"key": key, "gain": gain}
	line.merge(extra)
	lines.append(line)


static func _sum(lines: Array) -> float:
	var total := 0.0
	for line: Dictionary in lines:
		total += float(line["gain"])
	return total
