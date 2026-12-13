class_name Scouting
extends RefCounted
## Keşifte gözcülerin karşılaşması (Görkem'in isteği, 2026-12-11: "1 gözcü 9 gözcülü köyü görmesin"). Saf.
## Gözleme gücü = Σ adet × units.json › scout_power (yalnızca keşif birimleri). Saldıranın gücü A, hedefteki
## gözcülerin gücü D. D = 0 ise keşif kayıpsız başarılır.
##   A > D: keşif başarılı; saldıran gözcülerin (D/A)^üs'ü ölür.
##   A ≤ D: keşif başarısız (bilgi gelmez); saldıran gözcülerin hepsi ölür.
## Hedefteki gözcüler hiç ölmez (Görkem, arkadaş denemesi 2026-12-13; önceden savaştaki gibi onlar da kayıp veriyordu).
## Üs balance.combat_loss_exponent; kayıplar en yakın tam sayıya yuvarlanır (Combat gibi).


## Birliklerdeki keşif birimlerinin gözleme gücü.
static func power(db: GameDb, troops: Dictionary) -> float:
	var total := 0.0
	for unit_id: Variant in troops:
		var unit: UnitDef = db.units.get(str(unit_id))
		if unit != null and unit.scout:
			total += unit.scout_power * int(troops[unit_id])
	return total


## Birliklerin yalnızca keşif birimleri.
static func scouts_of(db: GameDb, troops: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for unit_id: Variant in troops:
		var unit: UnitDef = db.units.get(str(unit_id))
		if unit != null and unit.scout and int(troops[unit_id]) > 0:
			result[str(unit_id)] = int(troops[unit_id])
	return result


## Karşılaşma: {"success", "attack", "defense", "attacker_losses", "defender_ratio"} (defender_ratio: hedefteki
## gözcülerden ölen oran; 2026-12-13'ten beri hep 0, raporlar ve çağıranlar aynı kalsın diye alan duruyor).
static func duel(db: GameDb, attackers: Dictionary, defenders: Dictionary) -> Dictionary:
	var a := power(db, attackers)
	var d := power(db, defenders)
	var exponent := db.balance.combat_loss_exponent
	var losses: Dictionary[String, int] = {}
	if d <= 0.0:
		return {"success": true, "attack": a, "defense": 0.0, "attacker_losses": losses, "defender_ratio": 0.0}
	var success := a > d
	var attacker_ratio := pow(d / a, exponent) if success else 1.0
	for unit_id: Variant in attackers:
		var n := int(attackers[unit_id])
		var lost := roundi(n * attacker_ratio) if success else n
		if lost > 0:
			losses[str(unit_id)] = mini(lost, n)
	return {"success": success, "attack": a, "defense": d, "attacker_losses": losses, "defender_ratio": 0.0}


## Hedefteki gözcülerin kaybını uygular (oranla, en yakın tam sayı); düşenleri döndürür.
static func apply_defender_losses(db: GameDb, troops: Dictionary, ratio: float) -> Dictionary[String, int]:
	var lost: Dictionary[String, int] = {}
	if ratio <= 0.0:
		return lost
	for unit_id: String in scouts_of(db, troops):
		var n := int(troops[unit_id])
		var k := n if ratio >= 1.0 else mini(roundi(n * ratio), n)
		if k > 0:
			troops[unit_id] = n - k
			lost[unit_id] = k
	return lost
