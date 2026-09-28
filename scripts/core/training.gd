class_name Training
extends RefCounted
## Birlik eğitimi kuralları: kilit, maliyet, süre ve sıralı kuyruk. Saf fonksiyonlar.
## Kuyruk sıralı işler: bir sipariş bitmeden sonraki başlamaz; birlikler tek tek teslim edilir.
## Komutlar sonuç kodu döndürür (Construction ile aynı düzen).

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_LOCKED := "locked"
const FAIL_COUNT := "count"
const FAIL_RESOURCES := "resources"


## Eğitim süresi çarpanı: training_time_factor etkili binalar için değer^(seviye − 1).
static func time_factor(db: GameDb, s: GameStateData) -> float:
	var factor := 1.0
	for b in db.buildings_with_effect("training_time_factor"):
		factor *= pow(b.effects["training_time_factor"], maxi(s.building_level(b.id) - 1, 0))
	return factor


## Birim başına eğitim süresi (saniye).
static func unit_time(db: GameDb, s: GameStateData, unit_id: String) -> float:
	return db.units[unit_id].train_time_sec * time_factor(db, s) / s.speed


## Karşılanmamış gereksinimler: bina kimliği → gereken seviye.
static func unmet_requirements(db: GameDb, s: GameStateData, unit_id: String) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var requires := db.units[unit_id].requires
	for req_id: String in requires:
		if s.building_level(req_id) < requires[req_id]:
			result[req_id] = requires[req_id]
	return result


## Bu binada eğitilen birlikler: gereksinimlerinde bu bina geçen oyuncu birimleri (verideki sırayla).
static func units_trained_at(db: GameDb, building_id: String) -> Array[String]:
	var result: Array[String] = []
	for unit_id in db.unit_ids:
		if db.units[unit_id].requires.has(building_id):
			result.append(unit_id)
	return result


## Birliğin eğitildiği bina: gereksinimlerindeki ilk bina ("" yoksa).
static func training_building(db: GameDb, unit_id: String) -> String:
	var requires := db.units[unit_id].requires
	return requires.keys()[0] if not requires.is_empty() else ""


static func is_unlocked(db: GameDb, s: GameStateData, unit_id: String) -> bool:
	return unmet_requirements(db, s, unit_id).is_empty()


## `count` birliğin toplam maliyeti.
static func total_cost(db: GameDb, unit_id: String, count: int) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var unit_cost := db.units[unit_id].cost
	for res_id: String in unit_cost:
		result[res_id] = unit_cost[res_id] * count
	return result


## Mevcut kaynaklarla eğitilebilecek en fazla birlik.
static func max_affordable(db: GameDb, s: GameStateData, unit_id: String) -> int:
	var best := -1
	var unit_cost := db.units[unit_id].cost
	for res_id: String in unit_cost:
		if unit_cost[res_id] <= 0:
			continue
		var n := floori(s.resources.get(res_id, 0.0) / unit_cost[res_id])
		best = n if best < 0 else mini(best, n)
	return maxi(best, 0)


static func check_train(db: GameDb, s: GameStateData, unit_id: String, count: int) -> String:
	if not db.units.has(unit_id) or not db.units[unit_id].trainable:
		return FAIL_INVALID
	if not is_unlocked(db, s, unit_id):
		return FAIL_LOCKED
	if count <= 0:
		return FAIL_COUNT
	if not Economy.can_afford(s, total_cost(db, unit_id, count)):
		return FAIL_RESOURCES
	return RESULT_OK


## Siparişi kuyruğun sonuna ekler ve bedelini öder.
static func start(db: GameDb, s: GameStateData, unit_id: String, count: int, now: float) -> String:
	var result := check_train(db, s, unit_id, count)
	if result != RESULT_OK:
		return result
	Economy.pay(s, total_cost(db, unit_id, count))
	var batch := TrainingBatch.new()
	batch.unit_id = unit_id
	batch.count = count
	batch.remaining = count
	batch.each_sec = unit_time(db, s, unit_id)
	batch.unit_cost = db.units[unit_id].cost.duplicate()
	batch.start_time = now if s.training_queue.is_empty() else maxf(now, s.training_queue.back().end_time())
	s.training_queue.append(batch)
	return RESULT_OK


## Sıradaki birliğin teslim anı; kuyruk boşsa INF.
static func next_delivery_time(s: GameStateData) -> float:
	return INF if s.training_queue.is_empty() else s.training_queue[0].next_delivery_time()


## Sıradaki birliği köye teslim eder. Sipariş bittiyse kuyruktan çıkarır ve onu döndürür, bitmediyse null.
static func deliver_next(s: GameStateData) -> TrainingBatch:
	var batch: TrainingBatch = s.training_queue[0]
	batch.remaining -= 1
	s.troops[batch.unit_id] = s.troops.get(batch.unit_id, 0) + 1
	if batch.remaining > 0:
		return null
	s.training_queue.pop_front()
	return batch


## Kuyrukta bu türden bekleyen (henüz teslim edilmemiş) birlik sayısı.
static func queued_count(s: GameStateData, unit_id: String) -> int:
	var total := 0
	for batch in s.training_queue:
		if batch.unit_id == unit_id:
			total += batch.remaining
	return total
