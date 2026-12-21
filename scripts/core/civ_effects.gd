class_name CivEffects
extends RefCounted
## Medeniyete göre değişen bina etkileri (Görkem'in kararı, 2026-12-11): buildings.json › <bina>.effects.civ_effects
## = {medeniyet: [{type, per_level, blessing?}]}; değer = Σ per_level × güçlendirmenin başkentteki seviyesi
## (Blessings: Silahhane gibi araştırılır, ibadethanenin seviyesini geçemez), köyün sahibinin medeniyetine göre.
## İbadethane yalnızca başkentte (Görkem, 2026-12-21): başkentinkiler oyuncunun bütün köylerine işler (önceden köy başına).
## Cami (Osmanlı) / Templum (Roma) / Hof (Viking). Saf; bağlam oyuncusu ve köyü GameStateData'dan.

## Osmanlı Cami › Gazâ ruhu: bu köyden çıkan seferlerde birliklerin saldırısı + (Research.battle_factor).
const ATTACK := "attack"
## İmaret: köyün nüfus tahıl tüketimi − (Economy.consumption_per_hour).
const POPULATION_UPKEEP := "population_upkeep"
## Asker toplama: bu köyde piyade (atlı, göçmen ve fetih birimi olmayan) eğitim süresi − (Training.unit_time).
const INFANTRY_TRAINING := "infantry_training_time"
## Sadakat: köyün sadakat toparlanması + (Pvp.loyalty_at) ve fetih biriminin düşürdüğü sadakat − (Pvp).
const LOYALTY_REGEN := "loyalty_regen"
const LOYALTY_DROP := "loyalty_drop"
## Roma Templum › Kutsal koruma: köyü savunanların gücü + (Raids.village_defense bonusuna eklenir).
const VILLAGE_DEFENSE := "village_defense"
## Şifa: kazanılan savaşta iyileşen oranı + (Combat.heal_ratio; savaşın çözüldüğü köy).
const HEAL := "heal"
## Tanrıların lütfu: kahramanın diriltme süresi ve bedeli −, iyileşmesi + (oyuncunun en yüksek seviyeli köyünden).
const HERO_REVIVE := "hero_revive"
const HERO_REGEN := "hero_regen"
## Pax Romana: köyün tüm kaynak üretimi + (Economy.production_bonus).
const PRODUCTION := "production"

const TYPES: Array[String] = [ATTACK, POPULATION_UPKEEP, INFANTRY_TRAINING, LOYALTY_REGEN, LOYALTY_DROP,
		VILLAGE_DEFENSE, HEAL, HERO_REVIVE, HERO_REGEN, PRODUCTION]
## Azaltan türler: toplamı %100'e ulaşamaz (veri doğrular), çarpan = 1 − toplam.
const REDUCING: Array[String] = [POPULATION_UPKEEP, INFANTRY_TRAINING, LOYALTY_DROP, HERO_REVIVE]


## Verilen medeniyetin `v` köyündeki toplam etkisi (bağlamdan bağımsız; başka oyuncuların köyleri için de).
static func in_village(db: GameDb, civ: String, v: VillageState, type: String) -> float:
	if v == null:
		return 0.0
	var key := db.civilizations.valid_or_default(civ)
	var total := 0.0
	for b in db.buildings_with_effect("civ_effects"):
		var building_level: int = v.building_levels.get(b.id, 0)
		if building_level <= 0:
			continue
		for e: Dictionary in b.effects["civ_effects"].get(key, []):
			if e["type"] == type:
				var level := mini(int(v.blessing_levels.get(Blessings.blessing_of(e), 0)), building_level)
				total += float(e["per_level"]) * level
	return total


## Bağlam köyünde, bağlam oyuncusunun medeniyetine göre (başkentin güçlendirmeleri).
static func village(db: GameDb, s: GameStateData, type: String) -> float:
	return in_village(db, s.civilization, s.capital(), type)


## Oyuncunun başkenti (güçlendirmelerin okunduğu köy; köyü yoksa null).
static func capital_of(p: PlayerState) -> VillageState:
	for v in p.villages:
		if v.capital:
			return v
	return p.villages[0] if not p.villages.is_empty() else null


## Bağlam oyuncusunun köyleri arasında en yüksek değer (kahraman gibi köye bağlı olmayan etkiler).
static func best(db: GameDb, s: GameStateData, type: String) -> float:
	var result := 0.0
	for v in s.villages:
		result = maxf(result, in_village(db, s.civilization, v, type))
	return result


## Azaltan etkinin çarpanı (en az 0).
static func reduction(value: float) -> float:
	return maxf(0.0, 1.0 - value)


## Medeniyetin bu binadaki etkileri ([{type, per_level}]; arayüz için).
static func entries(db: GameDb, building: BuildingDef, civ: String) -> Array:
	if not building.has_effect("civ_effects"):
		return []
	return building.effects["civ_effects"].get(db.civilizations.valid_or_default(civ), [])
