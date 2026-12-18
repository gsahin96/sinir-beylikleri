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
