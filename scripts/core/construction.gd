class_name Construction
extends RefCounted
## İnşaat kuralları: maliyet, süre, gereksinimler ve kuyruk. Saf fonksiyonlar.
## Aynı anda bir alan (SLOT_FIELD) ve bir köy (SLOT_VILLAGE) inşaatı paralel yürür.
## Komutlar sonuç kodu döndürür: RESULT_OK ("") başarı, FAIL_* neden. Oyuncuya gösterilecek
## metin arayüz katmanında (UiText) üretilir.

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_QUEUE_BUSY := "queue_busy"
const FAIL_MAX_LEVEL := "max_level"
const FAIL_REQUIREMENTS := "requirements"
const FAIL_CAPACITY := "capacity"
const FAIL_RESOURCES := "resources"
## Bina yalnızca başkentte kurulabilir (BuildingDef.capital_only; Saray).
const FAIL_CAPITAL_ONLY := "capital_only"
## Köyde yeterli hayvan yok (Tarla yükseltmesi öküz harcar; Livestock.field_oxen).
const FAIL_ANIMALS := "animals"


## İnşaat süresi çarpanı: construction_time_factor etkili tüm binalar için değer^seviye × Medrese › Mimarlık
## (1 − toplam).
static func build_time_factor(db: GameDb, s: GameStateData) -> float:
	var factor := ResearchTree.reduction(db, s, ResearchTree.CONSTRUCTION_TIME) \
			* (1.0 - Civilizations.bonus(db, s, "construction_time")) \
			* Rulers.reduction(db, s, RulersDef.CONSTRUCTION_TIME)   # Roma: mühendislik; Augustus
	for b in db.buildings_with_effect("construction_time_factor"):
		factor *= pow(b.effects["construction_time_factor"], s.building_level(b.id))
	return factor


## İnşaat süresini kısaltanlar tek tek (arayüzün ipucu için; çarpımları build_time_factor): [{"kind", "id"?, "factor"}].
## kind: "building" (id: bina), "tree" (Medrese › Mimarlık), "civ" (medeniyet bonusu), "ruler". Etkisizler yazılmaz.
static func build_time_parts(db: GameDb, s: GameStateData) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for b in db.buildings_with_effect("construction_time_factor"):
		var f := pow(float(b.effects["construction_time_factor"]), s.building_level(b.id))
		if f < 1.0:
			parts.append({"kind": "building", "id": b.id, "factor": f})
	for pair: Array in [["tree", ResearchTree.reduction(db, s, ResearchTree.CONSTRUCTION_TIME)],
			["civ", 1.0 - Civilizations.bonus(db, s, "construction_time")],
			["ruler", Rulers.reduction(db, s, RulersDef.CONSTRUCTION_TIME)]]:
		if float(pair[1]) < 1.0:
			parts.append({"kind": pair[0], "factor": float(pair[1])})
	return parts


static func round_cost(value: float, rounding: int) -> int:
	return roundi(value / rounding) * rounding


static func _scaled_cost(db: GameDb, base_cost: Dictionary[String, int], growth: float, level: int) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var multiplier := pow(growth, level)
	for res_id in db.resource_ids:
		result[res_id] = round_cost(base_cost[res_id] * multiplier, db.balance.cost_rounding)
	return result


# --- Alanlar ---

static func is_valid_field(s: GameStateData, index: int) -> bool:
	return index >= 0 and index < s.field_levels.size()


static func field_type(db: GameDb, index: int) -> FieldTypeDef:
	return db.fields.types[db.fields.layout[index]]


## Alanı bir sonraki seviyeye yükseltmenin maliyeti.
static func field_cost(db: GameDb, s: GameStateData, index: int) -> Dictionary[String, int]:
	return field_cost_at(db, index, s.field_levels[index])


## Alanı `from_level` seviyesinden bir üstüne yükseltmenin maliyeti (valinin sırası için).
static func field_cost_at(db: GameDb, index: int, from_level: int) -> Dictionary[String, int]:
	return _scaled_cost(db, field_type(db, index).base_cost, db.fields.cost_growth, from_level)


## Alanı bir sonraki seviyeye yükseltmenin süresi (saniye).
static func field_time(db: GameDb, s: GameStateData, index: int) -> float:
	return field_time_at(db, s, s.field_levels[index])


## `from_level` seviyesinden bir üstüne alan yükseltme süresi (bugünkü Konak etkisiyle).
static func field_time_at(db: GameDb, s: GameStateData, from_level: int) -> float:
	return db.fields.time_base_sec * pow(db.fields.time_growth, from_level) * build_time_factor(db, s) / s.speed


static func check_field_upgrade(db: GameDb, s: GameStateData, index: int) -> String:
	if not is_valid_field(s, index):
		return FAIL_INVALID
	if s.queue.has(GameStateData.SLOT_FIELD):
		return FAIL_QUEUE_BUSY
	if s.field_levels[index] >= db.fields.max_level:
		return FAIL_MAX_LEVEL
	var cost_check := _check_cost(db, s, field_cost(db, s, index))
	if cost_check != RESULT_OK:
		return cost_check
	if not Livestock.can_pay(s, Livestock.field_oxen(db, s, index)):
		return FAIL_ANIMALS   # Tarla yükseltmesi öküz harcar (Görkem, 2026-12-16 gece)
	return RESULT_OK


static func start_field_upgrade(db: GameDb, s: GameStateData, index: int, now: float) -> String:
	var result := check_field_upgrade(db, s, index)
	if result != RESULT_OK:
		return result
	var job := ConstructionJob.new()
	job.slot = GameStateData.SLOT_FIELD
	job.field_index = index
	job.to_level = s.field_levels[index] + 1
	var oxen := Livestock.field_oxen(db, s, index)
	_start(s, job, field_cost(db, s, index), field_time(db, s, index), now)
	Livestock.pay(s, oxen)
	for animal: String in oxen:   # iptalde Economy.gain sürüye geri koyar
		job.cost[animal] = oxen[animal]
	return RESULT_OK


# --- Binalar ---

## Binayı bir sonraki seviyeye yükseltmenin maliyeti.
static func building_cost(db: GameDb, s: GameStateData, building_id: String) -> Dictionary[String, int]:
	return building_cost_at(db, building_id, s.building_level(building_id))


## Binayı `from_level` seviyesinden bir üstüne yükseltmenin maliyeti (valinin sırası için).
static func building_cost_at(db: GameDb, building_id: String, from_level: int) -> Dictionary[String, int]:
	return _scaled_cost(db, db.buildings[building_id].base_cost, db.building_cost_growth, from_level)


## Binayı bir sonraki seviyeye yükseltmenin süresi (saniye).
static func building_time(db: GameDb, s: GameStateData, building_id: String) -> float:
	return building_time_at(db, s, building_id, s.building_level(building_id))


## `from_level` seviyesinden bir üstüne bina yükseltme süresi (bugünkü Konak etkisiyle).
static func building_time_at(db: GameDb, s: GameStateData, building_id: String, from_level: int) -> float:
	return db.buildings[building_id].base_time_sec * pow(db.building_time_growth, from_level) \
			* build_time_factor(db, s) / s.speed


## Karşılanmamış gereksinimler: bina kimliği → gereken seviye.
static func unmet_requirements(db: GameDb, s: GameStateData, building_id: String) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var requires := db.buildings[building_id].requires
	for req_id: String in requires:
		if s.building_level(req_id) < requires[req_id]:
			result[req_id] = requires[req_id]
	return result


## Karşılanmamış arazi gereksinimleri: arazi türü → o türden en az bir alanın ulaşması gereken seviye.
static func unmet_field_requirements(db: GameDb, s: GameStateData, building_id: String) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var requires := db.buildings[building_id].requires_fields
	for type_id: String in requires:
		if highest_field_level(db, s, type_id) < requires[type_id]:
			result[type_id] = requires[type_id]
	return result


## Binanın gerektirdiği ama oyuncunun henüz almadığı unvan ("" = yok).
static func missing_title(db: GameDb, s: GameStateData, building_id: String) -> String:
	var title_id := db.buildings[building_id].requires_title
	return "" if Titles.has(db, s, title_id) else title_id


## Bu türdeki alanların en yüksek seviyesi (türde alan yoksa 0).
static func highest_field_level(db: GameDb, s: GameStateData, type_id: String) -> int:
	var best := 0
	for i in s.field_levels.size():
		if db.fields.layout[i] == type_id:
			best = maxi(best, s.field_levels[i])
	return best


static func check_building_upgrade(db: GameDb, s: GameStateData, building_id: String) -> String:
	if not db.buildings.has(building_id):
		return FAIL_INVALID
	if s.queue.has(GameStateData.SLOT_VILLAGE):
		return FAIL_QUEUE_BUSY
	if s.building_level(building_id) >= db.buildings[building_id].max_level:
		return FAIL_MAX_LEVEL
	if db.buildings[building_id].capital_only and not s.village.capital:
		return FAIL_CAPITAL_ONLY
	if not unmet_requirements(db, s, building_id).is_empty() \
			or not unmet_field_requirements(db, s, building_id).is_empty() \
			or not missing_title(db, s, building_id).is_empty():
		return FAIL_REQUIREMENTS
	return _check_cost(db, s, building_cost(db, s, building_id))


static func start_building_upgrade(db: GameDb, s: GameStateData, building_id: String, now: float) -> String:
	var result := check_building_upgrade(db, s, building_id)
	if result != RESULT_OK:
		return result
	var job := ConstructionJob.new()
	job.slot = GameStateData.SLOT_VILLAGE
	job.building_id = building_id
	job.to_level = s.building_level(building_id) + 1
	_start(s, job, building_cost(db, s, building_id), building_time(db, s, building_id), now)
	return RESULT_OK


# --- Kuyruk ---

## İnşaatı iptal eder, maliyetin tamamını iade eder. Yuva boşsa false.
static func cancel(db: GameDb, s: GameStateData, slot: String) -> bool:
	var job := s.job_in(slot)
	if job == null:
		return false
	s.queue.erase(slot)
	Economy.gain(db, s, job.cost)
	return true


## `now` anına kadar bitmiş işlerden en erken biteni (yoksa null).
static func next_due_job(s: GameStateData, now: float) -> ConstructionJob:
	var best: ConstructionJob = null
	for slot: String in s.queue:
		var job := s.queue[slot]
		if job.end_time <= now and (best == null or job.end_time < best.end_time):
			best = job
	return best


## İşi tamamlar: seviyeyi uygular ve kuyruktan çıkarır.
static func complete(s: GameStateData, job: ConstructionJob) -> void:
	if job.is_field():
		s.field_levels[job.field_index] = job.to_level
	else:
		s.building_levels[job.building_id] = job.to_level
	s.queue.erase(job.slot)


static func _check_cost(db: GameDb, s: GameStateData, cost: Dictionary[String, int]) -> String:
	if not Economy.fits_capacity(db, s, cost):
		return FAIL_CAPACITY
	if not Economy.can_afford(s, cost):
		return FAIL_RESOURCES
	return RESULT_OK


static func _start(s: GameStateData, job: ConstructionJob, cost: Dictionary[String, int], duration: float, now: float) -> void:
	Economy.pay(s, cost)
	job.cost = cost
	job.start_time = now
	job.end_time = now + duration
	s.queue[job.slot] = job


## Bina, arazi ve unvan gereksinimlerinin hepsi bağlam köyünde karşılanıyor mu.
static func requirements_met(db: GameDb, s: GameStateData, building_id: String) -> bool:
	return unmet_requirements(db, s, building_id).is_empty() and unmet_field_requirements(db, s, building_id).is_empty() \
			and missing_title(db, s, building_id).is_empty()
