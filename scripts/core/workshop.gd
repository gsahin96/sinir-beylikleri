class_name Workshop
extends RefCounted
## Tabakhane ve Aşhane (hayvancılık 2. sürüm, Görkem 2026-12-16 gece; data/livestock.json › crafting, foods).
## Saf fonksiyonlar; bağlam köyü ve oyuncusu (s.village, s.player) üzerinden.
##   - Tabakhane (etkisi crafting olan bina): kahramanın crafting.slots yuvalarından (zırh, miğfer, kalkan, çanta, ayakkabı) bir
##     derecenin eşyası deriden yapılır. Derece k, binanın tier_levels[k] seviyesinde açılır. Bedel: deri, her
##     kaynaktan miktar, altın; süre oyun saati × (1 − indirim × seviye) ÷ hız.
##   - Aşhane (etkisi cooking olan bina): yemek et + tahıldan pişer, çantada derece gibi yığılır (PlayerState.hero_foods);
##     kahraman canlıyken yer (eat), canı heal kadar artar.
##   - Medrese (etkisi research_tree olan bina; Görkem, 2026-12-16): hero.json › items.revive.scribe seviyesinde
##     canlandırma parşömeni yazılır (her kaynaktan cost_each + altın, saat × araştırma süresi indirimi ÷ hız).
##   - Her köyde Tabakhane'de bir, Aşhane'de bir, Medrese'de bir iş (VillageState.craft_job, cook_job, scribe_job). Başlarken çantada yer olmalı;
##     bitince çanta doluysa iş "done" olarak bekler, yer açılınca collect ile alınır. İptal bedeli tamamen geri verir.

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
## Bina yok ya da derece / yemek için seviyesi yetmiyor.
const FAIL_LOCKED := "locked"
const FAIL_BUSY := "busy"
const FAIL_BAG_FULL := "bag_full"
const FAIL_RESOURCES := "resources"
const FAIL_CAPACITY := "capacity"
const FAIL_GOLD := "gold"
## Deri ya da et yetmiyor.
const FAIL_PRODUCTS := "products"
## Kahraman ölü / canı zaten dolu / yemek yok.
const FAIL_HERO_DEAD := "hero_dead"
const FAIL_FULL_HEALTH := "full_health"
const FAIL_NO_FOOD := "no_food"
## Medrese yazımının ürettiği malın kimliği (WorkshopJob.target).
const SCRIBE_TARGET := "revive"
## Medrese'de puan sıfırlama parşömeni (Görkem, 2026-12-18); aynı iş yeri, hedef "reset".
const SCRIBE_RESET := "reset"


## İşin binası (etkisi crafting ya da cooking olan; yoksa null).
static func building(db: GameDb, kind: String) -> BuildingDef:
	var effect := "cooking"
	if kind == WorkshopJob.KIND_CRAFT:
		effect = "crafting"
	elif kind == WorkshopJob.KIND_SCRIBE:
		effect = "research_tree"
	var list := db.buildings_with_effect(effect)
	return list[0] if not list.is_empty() else null


static func level(db: GameDb, s: GameStateData, kind: String) -> int:
	var b := building(db, kind)
	return s.building_level(b.id) if b != null else 0


static func job_of(s: GameStateData, kind: String) -> WorkshopJob:
	match kind:
		WorkshopJob.KIND_CRAFT:
			return s.village.craft_job
		WorkshopJob.KIND_SCRIBE:
			return s.village.scribe_job
	return s.village.cook_job


static func _set_job(s: GameStateData, kind: String, job: WorkshopJob) -> void:
	match kind:
		WorkshopJob.KIND_CRAFT:
			s.village.craft_job = job
		WorkshopJob.KIND_SCRIBE:
			s.village.scribe_job = job
		_:
			s.village.cook_job = job


# --- Medrese: canlandırma parşömeni ---

## Yazım kuralları: hedef SCRIBE_TARGET (canlandırma) ya da SCRIBE_RESET (sıfırlama).
static func _scribe_rules(db: GameDb, target: String) -> Dictionary:
	return db.hero.items.reset_scribe if target == SCRIBE_RESET else db.hero.items.revive_scribe


static func scribe_enabled(db: GameDb, target: String) -> bool:
	var named := HeroItems.reset_enabled(db) if target == SCRIBE_RESET else HeroItems.revive_enabled(db)
	return named and not _scribe_rules(db, target).is_empty()


static func scribe_name(db: GameDb, target: String) -> String:
	return db.hero.items.reset_name if target == SCRIBE_RESET else db.hero.items.revive_name


static func scribe_level(db: GameDb, target: String = SCRIBE_TARGET) -> int:
	return int(_scribe_rules(db, target).get("level", 1 << 30))


static func scribe_cost(db: GameDb, target: String = SCRIBE_TARGET) -> Dictionary[String, int]:
	var rules := _scribe_rules(db, target)
	var cost: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		cost[res_id] = int(rules.get("cost_each", 0))
	if int(rules.get("gold", 0)) > 0:
		cost[Gold.ID] = int(rules["gold"])
	return cost


## Süre (gerçek sn): saat × (1 − Medrese'nin araştırma indirimi × seviye) ÷ hız.
static func scribe_time(db: GameDb, s: GameStateData, target: String = SCRIBE_TARGET) -> float:
	var b := building(db, WorkshopJob.KIND_SCRIBE)
	var per_level := float(b.effects["research_tree"].get("time_reduction_per_level", 0.0)) if b != null else 0.0
	var factor := maxf(0.1, 1.0 - per_level * level(db, s, WorkshopJob.KIND_SCRIBE))
	return float(_scribe_rules(db, target).get("hours", 0.0)) * 3600.0 * factor / maxf(s.speed, 0.001)


static func _scribe_fits(db: GameDb, s: GameStateData, target: String) -> bool:
	return HeroItems.reset_fits(db, s) if target == SCRIBE_RESET else HeroItems.revive_fits(db, s)


static func check_scribe(db: GameDb, s: GameStateData, target: String = SCRIBE_TARGET) -> String:
	if target not in [SCRIBE_TARGET, SCRIBE_RESET] or not scribe_enabled(db, target):
		return FAIL_INVALID
	if level(db, s, WorkshopJob.KIND_SCRIBE) < scribe_level(db, target):
		return FAIL_LOCKED
	if job_of(s, WorkshopJob.KIND_SCRIBE) != null:
		return FAIL_BUSY
	if not _scribe_fits(db, s, target):
		return FAIL_BAG_FULL
	return _check_cost(db, s, scribe_cost(db, target))


static func start_scribe(db: GameDb, s: GameStateData, now: float, target: String = SCRIBE_TARGET) -> String:
	var code := check_scribe(db, s, target)
	if code != RESULT_OK:
		return code
	_start(db, s, WorkshopJob.KIND_SCRIBE, target, scribe_cost(db, target), scribe_time(db, s, target), now)
	return RESULT_OK


# --- Tabakhane ---

## Dereceyi açan Tabakhane seviyesi (geçersiz derecede çok büyük).
static func tier_level(db: GameDb, tier: int) -> int:
	var b := building(db, WorkshopJob.KIND_CRAFT)
	if b == null:
		return 1 << 30
	var levels: Array = b.effects["crafting"]["tier_levels"]
	return int(levels[tier]) if tier >= 0 and tier < levels.size() else 1 << 30


static func tier_count(db: GameDb) -> int:
	return db.livestock.craft_hide.size()


## Bu yuva ve derecenin eşyası (hero.json; yoksa "").
static func craft_item(db: GameDb, slot: String, tier: int) -> String:
	for item_id: String in db.hero.items.items:
		var it: Dictionary = db.hero.items.items[item_id]
		if str(it["slot"]) == slot and int(it["tier"]) == tier:
			return item_id
	return ""


## Zanaat bedeli: her kaynaktan miktar, "gold" (varsa) ve deri.
static func craft_cost(db: GameDb, tier: int) -> Dictionary[String, int]:
	var l := db.livestock
	var cost: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		cost[res_id] = l.craft_resources[tier]
	if l.craft_gold[tier] > 0:
		cost[Gold.ID] = l.craft_gold[tier]
	cost["deri"] = l.craft_hide[tier]
	return cost


static func craft_time(db: GameDb, s: GameStateData, tier: int) -> float:
	var b := building(db, WorkshopJob.KIND_CRAFT)
	var cut := float(b.effects["crafting"]["time_reduction_per_level"]) * s.building_level(b.id) if b != null else 0.0
	return db.livestock.craft_hours[tier] * 3600.0 * maxf(0.1, 1.0 - cut) / s.speed


static func check_craft(db: GameDb, s: GameStateData, slot: String, tier: int) -> String:
	if slot not in db.livestock.craft_slots or tier < 0 or tier >= tier_count(db) or craft_item(db, slot, tier).is_empty():
		return FAIL_INVALID
	if level(db, s, WorkshopJob.KIND_CRAFT) < tier_level(db, tier):
		return FAIL_LOCKED
	if s.village.craft_job != null:
		return FAIL_BUSY
	if HeroItems.bag_full(db, s):
		return FAIL_BAG_FULL
	return _check_cost(db, s, craft_cost(db, tier))


static func start_craft(db: GameDb, s: GameStateData, slot: String, tier: int, now: float) -> String:
	var code := check_craft(db, s, slot, tier)
	if code != RESULT_OK:
		return code
	_start(db, s, WorkshopJob.KIND_CRAFT, craft_item(db, slot, tier), craft_cost(db, tier), craft_time(db, s, tier), now)
	return RESULT_OK


# --- Aşhane ---

static func cook_cost(db: GameDb, food_id: String) -> Dictionary[String, int]:
	var f: Dictionary = db.livestock.foods[food_id]
	var cost: Dictionary[String, int] = {}
	if int(f["crop"]) > 0:
		cost["crop"] = int(f["crop"])
	if int(f["et"]) > 0:
		cost["et"] = int(f["et"])
	return cost


static func cook_time(db: GameDb, s: GameStateData, food_id: String) -> float:
	var b := building(db, WorkshopJob.KIND_COOK)
	var cut := float(b.effects["cooking"]["time_reduction_per_level"]) * s.building_level(b.id) if b != null else 0.0
	return float(db.livestock.foods[food_id]["hours"]) * 3600.0 * maxf(0.1, 1.0 - cut) / s.speed


static func food_fits(db: GameDb, s: GameStateData, food_id: String) -> bool:
	return food_count(s, food_id) > 0 or not HeroItems.bag_full(db, s)


static func check_cook(db: GameDb, s: GameStateData, food_id: String) -> String:
	if not db.livestock.foods.has(food_id):
		return FAIL_INVALID
	if level(db, s, WorkshopJob.KIND_COOK) < int(db.livestock.foods[food_id]["level"]):
		return FAIL_LOCKED
	if s.village.cook_job != null:
		return FAIL_BUSY
	if not food_fits(db, s, food_id):
		return FAIL_BAG_FULL
	return _check_cost(db, s, cook_cost(db, food_id))


static func start_cook(db: GameDb, s: GameStateData, food_id: String, now: float) -> String:
	var code := check_cook(db, s, food_id)
	if code != RESULT_OK:
		return code
	_start(db, s, WorkshopJob.KIND_COOK, food_id, cook_cost(db, food_id), cook_time(db, s, food_id), now)
	return RESULT_OK


# --- Yemekler (çantada) ---

static func food_count(s: GameStateData, food_id: String) -> int:
	return int(s.hero_foods.get(food_id, 0))


## Çantadaki yemek yığını sayısı (her yemek türü bir yer).
static func food_stacks(s: GameStateData) -> int:
	var n := 0
	for food_id: String in s.hero_foods:
		if int(s.hero_foods[food_id]) > 0:
			n += 1
	return n


## Çantadaki yemek türleri (verideki sırayla).
static func foods_owned(db: GameDb, s: GameStateData) -> Array[String]:
	var result: Array[String] = []
	for food_id in db.livestock.food_ids:
		if food_count(s, food_id) > 0:
			result.append(food_id)
	return result


static func add_food(s: GameStateData, food_id: String, n: int) -> void:
	s.hero_foods[food_id] = maxi(0, food_count(s, food_id) + n)
	if s.hero_foods[food_id] <= 0:
		s.hero_foods.erase(food_id)


static func check_eat(db: GameDb, s: GameStateData, food_id: String) -> String:
	if not db.livestock.foods.has(food_id):
		return FAIL_INVALID
	if food_count(s, food_id) <= 0:
		return FAIL_NO_FOOD
	if s.hero_dead:
		return FAIL_HERO_DEAD
	if s.hero_health >= db.hero.max_health - 0.01:
		return FAIL_FULL_HEALTH
	return RESULT_OK


## Kahraman bir yemek yer: canı heal kadar artar (en çok max_health). Dönen: {"code", "healed"}.
static func eat(db: GameDb, s: GameStateData, food_id: String) -> Dictionary:
	var code := check_eat(db, s, food_id)
	if code != RESULT_OK:
		return {"code": code}
	var before := s.hero_health
	s.hero_health = minf(db.hero.max_health, s.hero_health + float(db.livestock.foods[food_id]["heal"]))
	add_food(s, food_id, -1)
	return {"code": RESULT_OK, "healed": s.hero_health - before}


# --- Ortak ---

static func _check_cost(db: GameDb, s: GameStateData, cost: Dictionary[String, int]) -> String:
	var resources: Dictionary[String, int] = {}
	for key: String in cost:
		if key in db.resource_ids:
			resources[key] = cost[key]
	if not Economy.fits_capacity(db, s, resources):
		return FAIL_CAPACITY
	if not Economy.can_afford(s, resources):
		return FAIL_RESOURCES
	if not Gold.can_pay(s, cost.get(Gold.ID, 0)):
		return FAIL_GOLD
	for key: String in cost:
		if db.livestock.products.has(key) and Livestock.product(s, key) < cost[key]:
			return FAIL_PRODUCTS
	return RESULT_OK


static func _start(db: GameDb, s: GameStateData, kind: String, target: String, cost: Dictionary[String, int],
		duration: float, now: float) -> void:
	var products := {}
	for key: String in cost:
		if key in db.resource_ids:
			s.resources[key] -= cost[key]
		elif key == Gold.ID:
			Gold.pay(s, cost[key])
		elif db.livestock.products.has(key):
			products[key] = cost[key]
	Livestock.pay_products(s, products)
	var job := WorkshopJob.new()
	job.kind = kind
	job.target = target
	job.cost = cost.duplicate()
	job.start_time = now
	job.end_time = now + duration
	_set_job(s, kind, job)


## İşi iptal eder, bedeli geri verir (biten ve bekleyen iş iptal edilmez). Başarılıysa true.
static func cancel(db: GameDb, s: GameStateData, kind: String) -> bool:
	var job := job_of(s, kind)
	if job == null or job.done:
		return false
	_set_job(s, kind, null)
	refund(db, s, job.cost)
	return true


## Bedeli geri verir: kaynaklar ve altın Economy.gain ile, ürünler kapasiteye kadar.
static func refund(db: GameDb, s: GameStateData, cost: Dictionary[String, int]) -> void:
	var back: Dictionary[String, int] = {}
	for key: String in cost:
		if db.livestock.products.has(key):
			Livestock.add_product(db, s, key, cost[key])
		else:
			back[key] = cost[key]
	Economy.gain(db, s, back)


## Köyün işlerinden en erken biteni (bekleyen "done" işler sayılmaz; yoksa INF).
static func next_time(v: VillageState) -> float:
	var best := INF
	for job: WorkshopJob in [v.craft_job, v.cook_job, v.scribe_job]:
		if job != null and not job.done:
			best = minf(best, job.end_time)
	return best


## `now` anına kadar biten işleri teslim eder (bağlam köyü). Dönen: [{"kind", "target", "delivered": bool}].
static func complete(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for kind: String in WorkshopJob.KINDS:
		var job := job_of(s, kind)
		if job == null or job.done or job.end_time > now:
			continue
		var delivered := _deliver(db, s, job)
		if delivered:
			_set_job(s, kind, null)
		else:
			job.done = true
		results.append({"kind": kind, "target": job.target, "delivered": delivered})
	return results


## Bitmiş ve bekleyen işi çantaya alır (yer açıldıysa). Dönen: kod.
static func collect(db: GameDb, s: GameStateData, kind: String) -> String:
	var job := job_of(s, kind)
	if job == null or not job.done:
		return FAIL_INVALID
	if not _deliver(db, s, job):
		return FAIL_BAG_FULL
	_set_job(s, kind, null)
	return RESULT_OK


static func _deliver(db: GameDb, s: GameStateData, job: WorkshopJob) -> bool:
	if job.kind == WorkshopJob.KIND_SCRIBE:
		if not _scribe_fits(db, s, job.target):
			return false
		if job.target == SCRIBE_RESET:
			HeroItems.add_resets(s, 1)
		else:
			HeroItems.add_revives(s, 1)
		return true
	if job.kind == WorkshopJob.KIND_CRAFT:
		if HeroItems.bag_full(db, s):
			return false
		s.hero_items.append(job.target)
		Quests.count(s, Quests.COUNTER_CRAFTED)
		return true
	if not food_fits(db, s, job.target):
		return false
	add_food(s, job.target, 1)
	Quests.count(s, Quests.COUNTER_COOKED)
	return true
