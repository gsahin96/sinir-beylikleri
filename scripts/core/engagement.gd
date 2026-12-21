class_name Engagement
extends RefCounted
## Çarpışma (Görkem'in onayı, 2026-12-18; mimari tarama adayı 1, docs/mimari/ordu_harita_baskin.md §4.67): bir
## oyuncu ordusunun saldırısında saldıran tarafın kurulması tek yerde. Saf fonksiyonlar. Altı yol bunu kullanır:
## beyliğe/obaya/vahaya sefer (Expeditions), oyuncuya anlık saldırı (Pvp), turlu savaş (Battles), ortak saldırı ve
## takım kampına saldırı (JointAttacks), baskını yolda karşılama (Raids). Savunan taraf ayrıdır (Raids.defend).


## Saldıran tarafın savaşa girdiği hali, bağlam oyuncusunun ve ordusunun (Rulers.begin_army çağıranda) gözünden:
##   factors: birim başına araştırma çarpanları (Research.factors), multiplier: 1 + kahraman katılırsa saldırı bonusu +
##   surlu hedefse hükümdarın surlu hedef bonusu (Fatih / Traianus), hero_attack: kahramanın kendi saldırısı,
##   carry: taşıma çarpanı (kahraman katılırsa çantası), hero_carry: kahramanın taşıması, power: güç dökümü
##   (BattlePower.attack_side; savaştan sonra BattlePower.reconcile ile savaşın gücüne uydurulur).
## `walled_target`: hedefte sur var (oyuncu köyü, rakip beylik); oba, vaha, kamp ve yoldaki baskın ordusu surusuz.
static func attacker_side(db: GameDb, s: GameStateData, troops: Dictionary[String, int], with_hero: bool,
		walled_target: bool) -> Dictionary:
	return {
		"factors": Research.factors(db, s, troops, true),
		"multiplier": 1.0 + (Hero.attack_bonus(db, s) if with_hero else 0.0)
				+ (Rulers.bonus(db, s, RulersDef.WALLED_ATTACK) if walled_target else 0.0),
		"hero_attack": Hero.attack(db, s) if with_hero else 0.0,
		"carry": Combat.carry_factor(db, s, with_hero),
		"hero_carry": Hero.carry(db, s) if with_hero else 0,
		"power": BattlePower.attack_side(db, s, troops, with_hero, walled_target),
	}


## Saldıranın savaş sonrası (bağlam: saldıran oyuncu; ordusu açık, hükümdar etkileri iyileşmeye de girer): kazandıysa
## Hamam iyileştirmesi (+ görev sayacı), kahramanın deneyimi ve canı, hükümdarların düşmesi ve raporun ortak alanları.
## `o` (savaşın sonucu):
##   won, sent, lost (saldıranın kayıpları), survivors, defenders, defender_losses: rapora ve hesaplara.
##   attack, defense, power, points, loot, carry_factor: varsa rapora (carry_factor yalnızca 1'den farklıysa).
##   carry_with_hero: carry_factor yerine verilirse taşıma çarpanı ve kaynakları (carry_parts) bağlamdan, kahramanın
##     sonucundan ÖNCE hesaplanır: ganimet de o çarpanla alındı (2026-12-21'e kadar sonra hesaplanıyordu, kahraman
##     savaşta ölünce raporda çantası düşüyordu; §4.67'deki korunan fark kalktı).
##   hero_carry: ganimetteki kahraman taşıması; verilmezse kahraman katıldıysa Hero.carry (sonucundan önce). Raporda
##     kapasite ve üstüne gelince kırılımı için (Görkem 2026-12-21: rapordaki kapasite kahramanı saymıyordu).
##   hero: kahraman katıldı mı; hero_killed (yoksa defender_losses) ve hero_ratio: kahramanın deneyimi ve can kaybı;
##     hero_report: önceden hesaplandıysa (turlu savaş) onu yazar.
##   rulers: Rulers.after_battle'a giden sefer (katılan hükümdarlar; ordu düştüyse hükümdarlar da düşer).
##   heal_ratio: verilmezse bağlamdan (Combat.heal_ratio); heal: false ise iyileşme yok ve raporda "healed" yok.
## Dönen: {"healed": iyileşenler, "hero_alive": kahraman katıldı ve sağ}.
static func settle(db: GameDb, s: GameStateData, report: Dictionary, o: Dictionary) -> Dictionary:
	var won := bool(o["won"])
	var lost: Dictionary[String, int] = o["lost"]
	var survivors: Dictionary[String, int] = o["survivors"]
	var defender_losses: Dictionary[String, int] = o["defender_losses"]
	var healed: Dictionary[String, int] = {}
	var carry := float(o["carry_factor"]) if o.has("carry_factor") else 1.0
	var carry_parts: Array[Dictionary] = []
	if o.has("carry_with_hero"):
		carry = Combat.carry_factor(db, s, bool(o["carry_with_hero"]))
		carry_parts = Combat.carry_parts(db, s, bool(o["carry_with_hero"]))
	var with_hero := bool(o.get("hero", false)) or bool(o.get("carry_with_hero", false))
	var hero_carry := int(o["hero_carry"]) if o.has("hero_carry") else (Hero.carry(db, s) if with_hero else 0)
	var heals := bool(o.get("heal", true))
	if won and heals:
		healed = Combat.healed(lost, float(o["heal_ratio"]) if o.has("heal_ratio") else Combat.heal_ratio(db, s))
		Quests.count(s, Quests.COUNTER_HEALED, Combat.total(healed))
	var hero_alive := bool(o.get("hero", false))
	if o.has("hero_report"):
		if not (o["hero_report"] as Dictionary).is_empty():
			report["hero"] = o["hero_report"]
	elif hero_alive:
		var killed: Dictionary[String, int] = o["hero_killed"] if o.has("hero_killed") else defender_losses
		report["hero"] = Hero.after_battle(db, s, killed, float(o["hero_ratio"]))
		hero_alive = not report["hero"]["died"]
	if o.get("rulers") is Expedition:
		Rulers.after_battle(s, o["rulers"], survivors, report)
	report["win"] = won
	report["sent"] = o["sent"]
	report["lost"] = lost
	if heals:
		report["healed"] = healed
	report["defenders"] = o["defenders"]
	report["defender_losses"] = defender_losses
	if o.has("loot"):
		report["loot"] = o["loot"]
	if carry != 1.0:
		report["carry_factor"] = carry
	if o.has("carry_with_hero"):
		report["carry_parts"] = carry_parts   # boşsa da: arayüz çarpanın kalanını oyun hızı sayar
	if hero_carry > 0:
		report["hero_carry"] = hero_carry
	for key: String in ["attack", "defense", "power", "points"]:
		if o.has(key):
			report[key] = o[key]
	return {"healed": healed, "hero_alive": hero_alive}


## Eve dönen askerler: sağ kalanlar + iyileşenler; fetihte Reisler köyün yönetimine geçer (dönmez).
static func returning(db: GameDb, survivors: Dictionary[String, int], healed: Dictionary[String, int],
		conquered: bool) -> Dictionary[String, int]:
	var back := Combat.plus(survivors, healed)
	if conquered:
		for unit_id in Rivals.conqueror_units(db):
			back.erase(unit_id)
	return back
