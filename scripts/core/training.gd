class_name Training
extends RefCounted
## Birlik eğitimi kuralları: kilit, maliyet, süre ve kuyruk. Saf fonksiyonlar.
## Her eğitim binasının kendi sırası vardır (Kışla ve Ahır paralel çalışır). Tüm siparişler tek dizide
## (s.training_queue) tutulur; bir binanın sırası o binada eğitilen siparişlerin dizideki sırasıdır.
## Aynı binada bir sipariş bitmeden sonraki başlamaz; birlikler tek tek teslim edilir.
## Komutlar sonuç kodu döndürür (Construction ile aynı düzen).

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_LOCKED := "locked"
const FAIL_COUNT := "count"
const FAIL_RESOURCES := "resources"
## Hazinede yeterli altın yok (seçkin birlikler; UnitDef.gold).
const FAIL_GOLD := "gold"
## Köyde yeterli hayvan yok (atlılar at, kuşatma makineleri sığır ister; UnitDef.animals, Livestock).
const FAIL_ANIMALS := "animals"


## Birliğin eğitim süresi çarpanı: yalnızca eğitildiği binanın training_time_factor^(seviye − 1).
static func time_factor(db: GameDb, s: GameStateData, unit_id: String) -> float:
	var building_id := training_building(db, unit_id)
	if building_id.is_empty() or not db.buildings[building_id].has_effect("training_time_factor"):
		return 1.0
	return pow(db.buildings[building_id].effects["training_time_factor"], maxi(s.building_level(building_id) - 1, 0))


## Birim başına eğitim süresi (saniye); Medrese › Talimhane tüm birlikleri kısaltır, medeniyet bonusu
## (Osmanlı) göçmeni kısaltır.
static func unit_time(db: GameDb, s: GameStateData, unit_id: String) -> float:
	var time := float(db.units[unit_id].train_time_sec)
	for part in time_parts(db, s, unit_id):
		time *= float(part["value"])
	return time / s.speed


## Eğitim süresinin çarpanları (değer kaynakları; 1 olanlar yok): building (eğitim binasının seviyesi), settler_civ
## (medeniyet, Göçmen), settler_ruler (Osman Gazi), blessing (Cami › Asker toplama, piyade), infantry_civ (Japonya ›
## Buşido, piyade), tree (Medrese › Talimhane).
static func time_parts(db: GameDb, s: GameStateData, unit_id: String) -> Array[Dictionary]:
	var unit := db.units[unit_id]
	var infantry := not (unit.cavalry or unit.settler or unit.conqueror)
	return Combat.nonzero([["building", time_factor(db, s, unit_id)],
			["settler_civ", 1.0 - Civilizations.bonus(db, s, "settler_training_time") if unit.settler else 1.0],
			["settler_ruler", Rulers.reduction(db, s, RulersDef.SETTLER_TRAINING_TIME) if unit.settler else 1.0],
			["blessing", CivEffects.reduction(CivEffects.village(db, s, CivEffects.INFANTRY_TRAINING)) if infantry else 1.0],
			["infantry_civ", 1.0 - Civilizations.bonus(db, s, "infantry_training_time") if infantry else 1.0],
			["tree", ResearchTree.reduction(db, s, ResearchTree.TRAINING_TIME)]], 1.0)


## Karşılanmamış gereksinimler: bina kimliği → gereken seviye.
static func unmet_requirements(db: GameDb, s: GameStateData, unit_id: String) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var requires := db.units[unit_id].requires
	for req_id: String in requires:
		if s.building_level(req_id) < requires[req_id]:
			result[req_id] = requires[req_id]
	return result


## Bu binada eğitilen birlikler: medeniyetin, gereksinimlerinde ilk bina bu olan birimleri (verideki sırayla;
## "" = varsayılan medeniyet).
static func units_trained_at(db: GameDb, building_id: String, civ: String = "") -> Array[String]:
	var result: Array[String] = []
	for unit_id in db.units_of(civ):
		if training_building(db, unit_id) == building_id:
			result.append(unit_id)
	return result


## Birliğin eğitildiği bina: gereksinimlerindeki ilk bina ("" yoksa).
static func training_building(db: GameDb, unit_id: String) -> String:
	var requires := db.units[unit_id].requires
	return requires.keys()[0] if not requires.is_empty() else ""


static func is_unlocked(db: GameDb, s: GameStateData, unit_id: String) -> bool:
	return unmet_requirements(db, s, unit_id).is_empty() and missing_title(db, s, unit_id).is_empty()


## Birimin gerektirdiği ama oyuncunun henüz almadığı unvan ("" = yok).
static func missing_title(db: GameDb, s: GameStateData, unit_id: String) -> String:
	var title_id := db.units[unit_id].requires_title
	return "" if Titles.has(db, s, title_id) else title_id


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
	var gold := db.units[unit_id].gold
	if gold > 0:
		var n := floori((s.gold + 1e-6) / gold)
		best = n if best < 0 else mini(best, n)
	var by_animals := Livestock.max_units(s, db, unit_id)
	if by_animals >= 0:
		best = by_animals if best < 0 else mini(best, by_animals)
	return maxi(best, 0)


static func check_train(db: GameDb, s: GameStateData, unit_id: String, count: int) -> String:
	if not db.units.has(unit_id) or not db.units[unit_id].trainable or unit_id not in Civilizations.units(db, s):
		return FAIL_INVALID
	if not is_unlocked(db, s, unit_id):
		return FAIL_LOCKED
	if count <= 0:
		return FAIL_COUNT
	if not Economy.can_afford(s, total_cost(db, unit_id, count)):
		return FAIL_RESOURCES
	if not Gold.can_pay(s, db.units[unit_id].gold * count):
		return FAIL_GOLD
	if not Livestock.can_pay(s, Livestock.unit_cost(db, unit_id, count)):
		return FAIL_ANIMALS
	return RESULT_OK


## Siparişi kuyruğun sonuna ekler ve bedelini öder.
static func start(db: GameDb, s: GameStateData, unit_id: String, count: int, now: float) -> String:
	var result := check_train(db, s, unit_id, count)
	if result != RESULT_OK:
		return result
	Economy.pay(s, total_cost(db, unit_id, count))
	Gold.pay(s, db.units[unit_id].gold * count)
	Livestock.pay(s, Livestock.unit_cost(db, unit_id, count))
	var batch := TrainingBatch.new()
	batch.unit_id = unit_id
	batch.count = count
	batch.remaining = count
	batch.each_sec = unit_time(db, s, unit_id)
	batch.unit_cost = db.units[unit_id].cost.duplicate()
	var building_queue := queue_for(db, s, training_building(db, unit_id))
	batch.start_time = now if building_queue.is_empty() else maxf(now, building_queue.back().end_time())
	s.training_queue.append(batch)
	return RESULT_OK


## Bu binanın sırası (dizideki sırayla).
static func queue_for(db: GameDb, s: GameStateData, building_id: String) -> Array[TrainingBatch]:
	var result: Array[TrainingBatch] = []
	for batch in s.training_queue:
		if training_building(db, batch.unit_id) == building_id:
			result.append(batch)
	return result


## Sipariş kendi binasının sırasında ilk mi (şu an eğitiliyor mu).
static func is_active(db: GameDb, s: GameStateData, batch: TrainingBatch) -> bool:
	var building_id := training_building(db, batch.unit_id)
	for other in s.training_queue:
		if training_building(db, other.unit_id) == building_id:
			return other == batch
	return false


## Teslim anı en erken olan etkin sipariş (kuyruk boşsa null).
static func next_batch(db: GameDb, s: GameStateData) -> TrainingBatch:
	var best: TrainingBatch = null
	var seen: Dictionary[String, bool] = {}
	for batch in s.training_queue:
		var building_id := training_building(db, batch.unit_id)
		if seen.has(building_id):
			continue
		seen[building_id] = true
		if best == null or batch.next_delivery_time() < best.next_delivery_time():
			best = batch
	return best


## Sıradaki birliğin teslim anı; kuyruk boşsa INF.
static func next_delivery_time(db: GameDb, s: GameStateData) -> float:
	var batch := next_batch(db, s)
	return INF if batch == null else batch.next_delivery_time()


## Sıradaki birliği köye teslim eder. Sipariş bittiyse kuyruktan çıkarır ve onu döndürür, bitmediyse null.
static func deliver_next(db: GameDb, s: GameStateData) -> TrainingBatch:
	var batch := next_batch(db, s)
	batch.remaining -= 1
	s.troops[batch.unit_id] = s.troops.get(batch.unit_id, 0) + 1
	if batch.remaining > 0:
		return null
	s.training_queue.erase(batch)
	return batch


## Kuyrukta bu türden bekleyen (henüz teslim edilmemiş) birlik sayısı.
static func queued_count(s: GameStateData, unit_id: String) -> int:
	var total := 0
	for batch in s.training_queue:
		if batch.unit_id == unit_id:
			total += batch.remaining
	return total
