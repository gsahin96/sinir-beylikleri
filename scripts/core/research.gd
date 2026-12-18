class_name Research
extends RefCounted
## Birlik donanımı araştırması (Silahhane). Saf fonksiyonlar.
## Kurallar unit_upgrades etkili binadan gelir (data/buildings.json):
##   Güç çarpanı = 1 + per_level × donanım seviyesi (saldırı ve iki savunma; her savaşta).
##   Maliyet = birlik maliyeti × cost_multiplier × cost_growth^seviye (balance.cost_rounding'e yuvarlanır); kuşatma
##   birimlerinde (UnitDef.siege) cost_multiplier yerine siege_cost_multiplier.
##   Süre = birlik eğitim süresi × time_multiplier × time_growth^seviye / hız.
##   Donanım seviyesi en fazla min(max_level, bina seviyesi). Birlik kilitliyse araştırılamaz.
##   Aynı anda tek araştırma; inşaat ve eğitimle paralel. İptalde maliyetin tamamı iade edilir.
## Komutlar sonuç kodu döndürür (Construction ile aynı düzen).

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_BUSY := "busy"
const FAIL_LOCKED := "locked"
const FAIL_MAX_LEVEL := "max_level"
const FAIL_BUILDING_LEVEL := "building_level"
const FAIL_CAPACITY := "capacity"
const FAIL_RESOURCES := "resources"


## Araştırma binası (unit_upgrades etkili ilk bina); yoksa null.
static func building(db: GameDb) -> BuildingDef:
	var found := db.buildings_with_effect("unit_upgrades")
	return found[0] if not found.is_empty() else null


## Araştırma kuralları (unit_upgrades etkisi); araştırma binası yoksa {}.
static func rules(db: GameDb) -> Dictionary:
	var b := building(db)
	return b.effects["unit_upgrades"] if b != null else {}


static func max_level(db: GameDb) -> int:
	return int(rules(db).get("max_level", 0))


static func level(s: GameStateData, unit_id: String) -> int:
	return s.unit_levels.get(unit_id, 0)


## Şu an ulaşılabilecek en yüksek donanım seviyesi: min(max_level, köylerdeki en yüksek bina seviyesi).
static func level_cap(db: GameDb, s: GameStateData) -> int:
	var b := building(db)
	if b == null:
		return 0
	var best := 0
	for v in s.villages:
		best = maxi(best, v.building_levels.get(b.id, 0))
	return mini(max_level(db), best)


## Birliğin savaş gücü çarpanı (oyuncu birimi değilse 1).
static func stat_factor(db: GameDb, s: GameStateData, unit_id: String) -> float:
	return 1.0 + float(rules(db).get("per_level", 0.0)) * level(s, unit_id)


## Savaştaki çarpan: donanım + Medrese ağacının yüzdeleri (toplanır). `attacking`: saldırı (Hücum, Akın) mı,
## savunma (Siper, Kale muhafızı) mı.
static func battle_factor(db: GameDb, s: GameStateData, unit_id: String, attacking: bool) -> float:
	var tree := ResearchTree.unit_factors(db, s, unit_id)
	# Cami › Gazâ ruhu: bağlam köyünden (seferin çıkış köyü) çıkan saldırılarda.
	# + hükümdar (Yavuz / Caesar / Ragnar) ve medeniyet bonusu (Vikingler): tüm saldırılar.
	var civ := CivEffects.village(db, s, CivEffects.ATTACK) + Rulers.bonus(db, s, RulersDef.ATTACK) \
			+ Civilizations.bonus(db, s, "attack") if attacking else 0.0
	return stat_factor(db, s, unit_id) + (tree.x if attacking else tree.y) - 1.0 + civ


## Birlikler için güç çarpanları (Combat.fight'a verilir; bağlam: birliklerin sahibi).
static func factors(db: GameDb, s: GameStateData, troops: Dictionary[String, int],
		attacking: bool) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	for unit_id: String in troops:
		result[unit_id] = battle_factor(db, s, unit_id, attacking)
	return result


## Bir sonraki seviyenin maliyeti.
static func cost(db: GameDb, s: GameStateData, unit_id: String) -> Dictionary[String, int]:
	var r := rules(db)
	var base: float = r["siege_cost_multiplier"] if not db.units[unit_id].siege.is_empty() else r["cost_multiplier"]
	var multiplier: float = base * pow(r["cost_growth"], level(s, unit_id))
	var unit_cost := db.units[unit_id].cost
	var result: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		result[res_id] = Construction.round_cost(unit_cost.get(res_id, 0) * multiplier, db.balance.cost_rounding)
	return result


## Bir sonraki seviyenin süresi (saniye).
static func time(db: GameDb, s: GameStateData, unit_id: String) -> float:
	var r := rules(db)
	return db.units[unit_id].train_time_sec * r["time_multiplier"] \
			* pow(r["time_growth"], level(s, unit_id)) / s.speed


static func check(db: GameDb, s: GameStateData, unit_id: String) -> String:
	if not db.units.has(unit_id) or not db.units[unit_id].upgradable() or rules(db).is_empty() \
			or unit_id not in Civilizations.units(db, s):
		return FAIL_INVALID
	if s.research != null:
		return FAIL_BUSY
	if not Training.is_unlocked(db, s, unit_id):
		return FAIL_LOCKED
	if level(s, unit_id) >= max_level(db):
		return FAIL_MAX_LEVEL
	if level(s, unit_id) >= level_cap(db, s):
		return FAIL_BUILDING_LEVEL
	var price := cost(db, s, unit_id)
	if not Economy.fits_capacity(db, s, price):
		return FAIL_CAPACITY
	if not Economy.can_afford(s, price):
		return FAIL_RESOURCES
	return RESULT_OK


## Araştırmayı başlatır ve bedelini öder.
static func start(db: GameDb, s: GameStateData, unit_id: String, now: float) -> String:
	var result := check(db, s, unit_id)
	if result != RESULT_OK:
		return result
	var job := ResearchJob.new()
	job.unit_id = unit_id
	job.to_level = level(s, unit_id) + 1
	job.cost = cost(db, s, unit_id)
	job.start_time = now
	job.end_time = now + time(db, s, unit_id)
	job.village_id = s.village.id
	Economy.pay(s, job.cost)
	s.research = job
	return RESULT_OK


## Araştırmayı iptal eder, maliyetin tamamını ödeyen köye (yoksa başkente) iade eder. Araştırma yoksa false.
static func cancel(db: GameDb, s: GameStateData) -> bool:
	if s.research == null:
		return false
	var job := s.research
	s.research = null
	var previous := s.use_village(s.village_or_capital(job.village_id))
	Economy.gain(db, s, job.cost)
	s.use_village(previous)
	return true


## Süren araştırmanın bitiş anı; yoksa INF.
static func next_time(s: GameStateData) -> float:
	return s.research.end_time if s.research != null else INF


## Araştırmayı tamamlar: donanım seviyesini uygular. Biten işi döndürür.
static func complete(s: GameStateData) -> ResearchJob:
	var job := s.research
	s.unit_levels[job.unit_id] = job.to_level
	s.research = null
	return job
