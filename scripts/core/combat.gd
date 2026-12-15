class_name Combat
extends RefCounted
## Savaş formülü ve ganimet. Saf fonksiyonlar.
##   A = Σ saldırı × adet; atlı payı = atlıların saldırı gücü / A
##   D = (sabit + Σ adet × (sav_piyade × (1 − atlı payı) + sav_atlı × atlı payı)) × bonus
##   A > D: saldıran kazanır, kayıp oranı (D/A)^üs; savunanın tamamı ölür.
##   Değilse: saldıranın tamamı ölür, savunanın kayıp oranı (A/D)^üs.
##   Kayıplar adet × oran, en yakın tam sayıya yuvarlanır. Üs: balance.json › combat_loss_exponent.
##   Güç çarpanları (isteğe bağlı, birim → çarpan; Silahhane donanımı): birliğin saldırısı ve
##   savunmaları bu çarpanla büyür. Listede olmayan birim için 1.
##   Kahraman: saldıran tarafta birliklerin saldırısı × attacker_multiplier, üstüne kahramanın saldırısı
##   (piyade); savunan tarafta kahramanın savunması birliklerinkine eklenir (bonus öncesi).
##   Sonuçta tarafların kayıp oranları da döner (kahramanın can kaybı için).


## Sonuç: {attack: float, defense: float, attacker_won: bool,
##         attacker_losses: {birim: adet}, defender_losses: {birim: adet},
##         attacker_ratio: float, defender_ratio: float}   (kayıp oranları, 0..1)
static func fight(db: GameDb, attackers: Dictionary[String, int], defenders: Dictionary[String, int],
		defense_bonus: float = 1.0, flat_defense: float = 0.0,
		attacker_factors: Dictionary[String, float] = {}, defender_factors: Dictionary[String, float] = {},
		attacker_multiplier: float = 1.0, attacker_hero_attack: float = 0.0,
		defender_hero_defense: float = 0.0) -> Dictionary:
	var attack := 0.0
	var cavalry := 0.0
	for unit_id: String in attackers:
		var power: float = db.units[unit_id].attack * attackers[unit_id] * attacker_factors.get(unit_id, 1.0) \
				* attacker_multiplier
		attack += power
		if db.units[unit_id].cavalry:
			cavalry += power
	attack += attacker_hero_attack
	var cavalry_share := cavalry / attack if attack > 0.0 else 0.0
	var defense := flat_defense + defender_hero_defense
	for unit_id: String in defenders:
		var u := db.units[unit_id]
		defense += defenders[unit_id] * defender_factors.get(unit_id, 1.0) \
				* (u.defense_infantry * (1.0 - cavalry_share) + u.defense_cavalry * cavalry_share)
	defense *= defense_bonus

	var won := attack > defense
	var exponent := db.balance.combat_loss_exponent
	var ratio := 0.0
	if won:
		ratio = pow(defense / attack, exponent) if attack > 0.0 else 0.0
	else:
		ratio = pow(attack / defense, exponent) if defense > 0.0 else 0.0
	var attacker_losses: Dictionary[String, int] = {}
	for unit_id: String in attackers:
		attacker_losses[unit_id] = roundi(attackers[unit_id] * ratio) if won else attackers[unit_id]
	var defender_losses: Dictionary[String, int] = {}
	for unit_id: String in defenders:
		defender_losses[unit_id] = defenders[unit_id] if won else roundi(defenders[unit_id] * ratio)
	return {
		"attack": attack,
		"defense": defense,
		"attacker_won": won,
		"attacker_losses": attacker_losses,
		"defender_losses": defender_losses,
		"attacker_ratio": ratio if won else 1.0,
		"defender_ratio": 1.0 if won else ratio,
		"cavalry_share": cavalry_share,   # savunmanın atlı/piyade karışımı (BattlePower dökümü için)
	}


## Oyuncunun kazandığı savaşta düşenlerin iyileşen oranı: Σ heal_per_level × seviye, en fazla 1.
static func heal_ratio(db: GameDb, s: GameStateData) -> float:
	var ratio := 0.0
	for b in db.buildings_with_effect("heal_per_level"):
		ratio += float(b.effects["heal_per_level"]) * s.building_level(b.id)
	ratio += CivEffects.village(db, s, CivEffects.HEAL)   # Templum › Şifa
	ratio += Rulers.bonus(db, s, RulersDef.HEAL)   # Marcus Aurelius
	ratio += Civilizations.bonus(db, s, "heal")   # Japonya › Buşido
	return minf(ratio, 1.0)


## Kayıplardan iyileşenler: adet × oran, en yakın tam sayıya yuvarlanır (kayıplar gibi).
## Sıfır olanlar sonuçtan çıkar.
static func healed(losses: Dictionary[String, int], ratio: float) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	if ratio <= 0.0:
		return result
	for unit_id: String in losses:
		var n := mini(roundi(losses[unit_id] * ratio), losses[unit_id])
		if n > 0:
			result[unit_id] = n
	return result


## a + b.
static func plus(a: Dictionary[String, int], b: Dictionary[String, int]) -> Dictionary[String, int]:
	var result := a.duplicate()
	for unit_id: String in b:
		result[unit_id] = result.get(unit_id, 0) + b[unit_id]
	return result


## a − b; sıfıra düşen birlikler sonuçtan çıkar.
static func minus(a: Dictionary[String, int], b: Dictionary[String, int]) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for unit_id: String in a:
		var n: int = a[unit_id] - b.get(unit_id, 0)
		if n > 0:
			result[unit_id] = n
	return result


static func total(troops: Dictionary[String, int]) -> int:
	var n := 0
	for unit_id: String in troops:
		n += troops[unit_id]
	return n


## Birliklerin toplam taşıma kapasitesi; `factor`: sahibinin Medrese › Heybe çarpanı (bkz. carry_factor).
static func carry_capacity(db: GameDb, troops: Dictionary[String, int], factor: float = 1.0) -> int:
	var capacity := 0
	for unit_id: String in troops:
		capacity += db.units[unit_id].carry * troops[unit_id]
	return floori(capacity * factor + 0.0001)


## Bağlam oyuncusunun taşıma çarpanı (Medrese › Heybe).
static func carry_factor(db: GameDb, s: GameStateData) -> float:
	return ResearchTree.factor(db, s, ResearchTree.CARRY) + Civilizations.bonus(db, s, "raid_carry")


## Ganimeti kaynaklardan orantılı alır (stash'ten düşer). Alınan miktarları döndürür.
static func take_loot(db: GameDb, stash: Dictionary[String, float], capacity: int) -> Dictionary[String, int]:
	var loot: Dictionary[String, int] = {}
	var available := 0.0
	for res_id in db.resource_ids:
		loot[res_id] = 0
		available += stash.get(res_id, 0.0)
	if available + stash.get(Gold.ID, 0.0) <= 0.0 or capacity <= 0:
		return loot
	var gold: float = stash.get(Gold.ID, 0.0)
	available += gold
	var k := minf(1.0, capacity / available)
	for res_id in db.resource_ids:
		loot[res_id] = floori(stash.get(res_id, 0.0) * k)
		stash[res_id] = stash.get(res_id, 0.0) - loot[res_id]
	# Altın (Gold): yerde birikmişse aynı oranla; ganimete yalnızca alındıysa girer (hazineye Economy.gain koyar).
	var gold_taken := floori(gold * k)
	if gold_taken > 0:
		loot[Gold.ID] = gold_taken
		stash[Gold.ID] = gold - gold_taken
	return loot
