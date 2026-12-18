class_name ResearchTree
extends RefCounted
## Medrese araştırma ağacı (docs/TASARIM_MEDRESE.md). Saf fonksiyonlar; bağlam oyuncusu üzerinde çalışır.
## Veri: data/research_tree.json (düğümler, kademeler, bedel/süre) + research_tree etkili bina (Medrese: kademelerin
## açıldığı seviyeler, süre indirimi).
##   Ağaç oyuncuya aittir: düğüm seviyeleri tüm köylerde geçerli. Medrese seviyesi = oyuncunun köylerindeki en yüksek.
##   Kademe k, Medrese tier_levels[k−1] seviyesindeyken açılır. Düğüm, gereksinim düğümleri istenen seviyedeyken açılır.
##   Bedel (her kaynaktan) = kademe bedeli × cost_growth^seviye (cost_rounding'e yuvarlanır); etkin köyden ödenir.
##   Süre = kademe süresi × time_growth^seviye × (1 − Medrese × time_reduction_per_level) ÷ hız.
##   Aynı anda tek araştırma (Silahhane donanımıyla, inşaat ve eğitimle paralel). İptalde bedelin tamamı iade edilir.
## Etkiler `bonus(db, s, type)` ile okunur (toplam: Σ per_level × seviye); her kural kendi yerinde uygular.

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_BUSY := "busy"
const FAIL_MAX_LEVEL := "max_level"
## Medrese yok veya kademesi henüz açılmadı.
const FAIL_TIER := "tier"
## Gereksinim düğümleri istenen seviyede değil.
const FAIL_REQUIREMENTS := "requirements"
const FAIL_CAPACITY := "capacity"
const FAIL_RESOURCES := "resources"

## Etki türleri (ResearchTreeDef.EFFECT_TYPES ile aynı).
const PRODUCTION := "production"
const CONSTRUCTION_TIME := "construction_time"
const STORAGE := "storage"
const CARAVAN_CAPACITY := "caravan_capacity"
const CARAVAN_SPEED := "caravan_speed"
const ATTACK := "attack"
const DEFENSE := "defense"
const TRAINING_TIME := "training_time"
const UPKEEP := "upkeep"
const CARRY := "carry"
const CAVALRY_ATTACK := "cavalry_attack"
const INFANTRY_DEFENSE := "infantry_defense"
const MARCH_SPEED := "march_speed"
const HIDE := "hide"
const VILLAGE_DEFENSE := "village_defense"
const REVIVE_TIME := "revive_time"
const HERO_REGEN := "hero_regen"


## Araştırma ağacının binası (Medrese); yoksa null.
static func building(db: GameDb) -> BuildingDef:
	var found := db.buildings_with_effect("research_tree")
	return found[0] if not found.is_empty() else null


static func rules(db: GameDb) -> Dictionary:
	var b := building(db)
	return b.effects["research_tree"] if b != null else {}


## Oyuncunun köylerindeki en yüksek Medrese seviyesi.
static func building_level(db: GameDb, s: GameStateData) -> int:
	var b := building(db)
	if b == null:
		return 0
	var best := 0
	for v in s.villages:
		best = maxi(best, v.building_levels.get(b.id, 0))
	return best


## Kademenin açıldığı Medrese seviyesi (kademe 1'den başlar); bina yoksa -1.
static func tier_level(db: GameDb, tier: int) -> int:
	var levels: Array = rules(db).get("tier_levels", [])
	return int(levels[tier - 1]) if tier >= 1 and tier <= levels.size() else -1


static func is_tier_open(db: GameDb, s: GameStateData, tier: int) -> bool:
	var needed := tier_level(db, tier)
	return needed >= 0 and building_level(db, s) >= needed


static func level(s: GameStateData, node_id: String) -> int:
	return s.tree_levels.get(node_id, 0)


## Karşılanmamış düğüm gereksinimleri: düğüm kimliği → istenen seviye.
static func unmet(db: GameDb, s: GameStateData, node_id: String) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var node := db.research_tree.nodes[node_id]
	for req_id: String in node.requires:
		if level(s, req_id) < node.requires[req_id]:
			result[req_id] = node.requires[req_id]
	return result


## Düğüm araştırılabilir hale geldi mi (kademesi açık ve gereksinimleri karşılandı).
static func is_unlocked(db: GameDb, s: GameStateData, node_id: String) -> bool:
	return is_tier_open(db, s, db.research_tree.nodes[node_id].tier) and unmet(db, s, node_id).is_empty()


## Bir sonraki seviyenin bedeli.
static func cost(db: GameDb, s: GameStateData, node_id: String) -> Dictionary[String, int]:
	return cost_at(db, node_id, level(s, node_id))


## `from_level` → `from_level + 1` bedeli.
static func cost_at(db: GameDb, node_id: String, from_level: int) -> Dictionary[String, int]:
	var base := float(db.research_tree.tier_rules(node_id)["cost"])
	var amount := Construction.round_cost(base * pow(db.research_tree.cost_growth, from_level), db.balance.cost_rounding)
	var result: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		result[res_id] = amount
	return result


## Süre çarpanı Medrese'den (1 − seviye × indirim).
static func time_factor(db: GameDb, s: GameStateData) -> float:
	return maxf(0.0, 1.0 - float(rules(db).get("time_reduction_per_level", 0.0)) * building_level(db, s))


## Bir sonraki seviyenin süresi (saniye).
static func time(db: GameDb, s: GameStateData, node_id: String) -> float:
	var base := float(db.research_tree.tier_rules(node_id)["time_sec"])
	return base * pow(db.research_tree.time_growth, level(s, node_id)) * time_factor(db, s) / s.speed


static func check(db: GameDb, s: GameStateData, node_id: String) -> String:
	if not db.research_tree.nodes.has(node_id) or building(db) == null:
		return FAIL_INVALID
	if s.tree_job != null:
		return FAIL_BUSY
	if level(s, node_id) >= db.research_tree.nodes[node_id].max_level:
		return FAIL_MAX_LEVEL
	if not is_tier_open(db, s, db.research_tree.nodes[node_id].tier):
		return FAIL_TIER
	if not unmet(db, s, node_id).is_empty():
		return FAIL_REQUIREMENTS
	var price := cost(db, s, node_id)
	if not Economy.fits_capacity(db, s, price):
		return FAIL_CAPACITY
	if not Economy.can_afford(s, price):
		return FAIL_RESOURCES
	return RESULT_OK


## Araştırmayı başlatır ve bedelini bağlam köyünden öder.
static func start(db: GameDb, s: GameStateData, node_id: String, now: float) -> String:
	var result := check(db, s, node_id)
	if result != RESULT_OK:
		return result
	var job := TreeJob.new()
	job.node_id = node_id
	job.to_level = level(s, node_id) + 1
	job.cost = cost(db, s, node_id)
	job.start_time = now
	job.end_time = now + time(db, s, node_id)
	job.village_id = s.village.id
	Economy.pay(s, job.cost)
	s.tree_job = job
	return RESULT_OK


## Araştırmayı iptal eder, bedelin tamamını ödeyen köye (yoksa başkente) iade eder. Araştırma yoksa false.
static func cancel(db: GameDb, s: GameStateData) -> bool:
	if s.tree_job == null:
		return false
	var job := s.tree_job
	s.tree_job = null
	var previous := s.use_village(s.village_or_capital(job.village_id))
	Economy.gain(db, s, job.cost)
	s.use_village(previous)
	return true


## Süren araştırmanın bitiş anı; yoksa INF.
static func next_time(s: GameStateData) -> float:
	return s.tree_job.end_time if s.tree_job != null else INF


## Araştırmayı tamamlar: düğümün seviyesini uygular. Biten işi döndürür.
static func complete(s: GameStateData) -> TreeJob:
	var job := s.tree_job
	s.tree_levels[job.node_id] = job.to_level
	s.tree_job = null
	return job


## Bağlam oyuncusunun bu türdeki toplam etkisi (Σ per_level × seviye). `resource` yalnızca production için.
static func bonus(db: GameDb, s: GameStateData, type: String, resource: String = "") -> float:
	return bonus_at(db, s.tree_levels, type, resource)


## Verilen seviyelerle toplam etki (arayüz "sonraki seviye" için de kullanır).
static func bonus_at(db: GameDb, levels: Dictionary[String, int], type: String, resource: String = "") -> float:
	var total := 0.0
	for node_id: String in levels:
		var node: TreeNodeDef = db.research_tree.nodes.get(node_id)
		if node == null or levels[node_id] <= 0:
			continue
		for e in node.effects:
			if e["type"] == type and e["resource"] == resource:
				total += float(e["per_level"]) * levels[node_id]
	return total


## Artıran etkinin çarpanı (1 + toplam).
static func factor(db: GameDb, s: GameStateData, type: String, resource: String = "") -> float:
	return 1.0 + bonus(db, s, type, resource)


## Azaltan etkinin çarpanı (1 − toplam; en az 0).
static func reduction(db: GameDb, s: GameStateData, type: String) -> float:
	return maxf(0.0, 1.0 - bonus(db, s, type))


## Bir birliğin ağaçtan gelen saldırı ve savunma çarpanları: Vector2(saldırı, savunma).
static func unit_factors(db: GameDb, s: GameStateData, unit_id: String) -> Vector2:
	var unit: UnitDef = db.units.get(unit_id)
	if unit == null or not unit.trainable:
		return Vector2.ONE
	var attack := 1.0 + bonus(db, s, ATTACK)
	var defense := 1.0 + bonus(db, s, DEFENSE)
	if unit.cavalry:
		attack += bonus(db, s, CAVALRY_ATTACK)
	else:
		defense += bonus(db, s, INFANTRY_DEFENSE)
	return Vector2(attack, defense)
