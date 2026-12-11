class_name Rulers
extends RefCounted
## Hükümdarlar (Görkem'in isteği, 2026-12-11; CLAUDE.md §4.39): Sarayda (ruler etkili bina, yalnızca başkentte)
## unlock_level seviyesinden itibaren eğitilir; oyuncunun aynı anda tek hükümdarı olur, yenisi eskisinin yerini
## alır. Hükümdar savaşa girmez, ölmez; etkileri (data/rulers.json) oyuncunun tüm köylerinde ve ordularında.
## Bedel başkentten ödenir, iptalde tamamı başkente döner. Saf; bağlam oyuncusu GameStateData'dan.

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_LEVEL := "level"            # başkentte Saray yok veya seviyesi yetmiyor
const FAIL_BUSY := "busy"              # başka bir hükümdar eğitiliyor
const FAIL_CURRENT := "current"        # zaten hükümdar
const FAIL_CAPACITY := "capacity"
const FAIL_RESOURCES := "resources"


## Hükümdarın eğitildiği bina (ruler etkisi); yoksa null.
static func building(db: GameDb) -> BuildingDef:
	var list := db.buildings_with_effect("ruler")
	return list[0] if not list.is_empty() else null


static func unlock_level(db: GameDb) -> int:
	var b := building(db)
	return int(b.effects["ruler"]["unlock_level"]) if b != null else 0


## Başkentteki Saray seviyesi.
static func palace_level(db: GameDb, s: GameStateData) -> int:
	var b := building(db)
	var capital := s.capital()
	return capital.building_levels.get(b.id, 0) if b != null and capital != null else 0


## Bağlam oyuncusunun medeniyetinin hükümdarları.
static func ids(db: GameDb, s: GameStateData) -> Array[String]:
	return db.rulers.ids_of(db.civilizations.valid_or_default(s.civilization))


static func cost(db: GameDb) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		result[res_id] = db.rulers.cost_each
	return result


static func time(db: GameDb, s: GameStateData) -> float:
	return db.rulers.train_hours * 3600.0 / s.speed


static func check(db: GameDb, s: GameStateData, ruler_id: String) -> String:
	if building(db) == null or ruler_id not in ids(db, s):
		return FAIL_INVALID
	if palace_level(db, s) < unlock_level(db):
		return FAIL_LEVEL
	if s.ruler_job != null:
		return FAIL_BUSY
	if s.ruler == ruler_id:
		return FAIL_CURRENT
	var previous := s.use_village(s.capital())
	var price := cost(db)
	var result := RESULT_OK
	if not Economy.fits_capacity(db, s, price):
		result = FAIL_CAPACITY
	elif not Economy.can_afford(s, price):
		result = FAIL_RESOURCES
	s.use_village(previous)
	return result


## Eğitimi başlatır, bedeli başkentten öder.
static func start(db: GameDb, s: GameStateData, ruler_id: String, now: float) -> String:
	var result := check(db, s, ruler_id)
	if result != RESULT_OK:
		return result
	var job := RulerJob.new()
	job.ruler_id = ruler_id
	job.cost = cost(db)
	job.start_time = now
	job.end_time = now + time(db, s)
	var previous := s.use_village(s.capital())
	Economy.pay(s, job.cost)
	s.use_village(previous)
	s.ruler_job = job
	return RESULT_OK


## Eğitimi iptal eder, bedelin tamamını başkente iade eder. Eğitim yoksa false.
static func cancel(db: GameDb, s: GameStateData) -> bool:
	if s.ruler_job == null:
		return false
	var job := s.ruler_job
	s.ruler_job = null
	var previous := s.use_village(s.capital())
	Economy.gain(db, s, job.cost)
	s.use_village(previous)
	return true


## Süren eğitimin bitiş anı; yoksa INF.
static func next_time(s: GameStateData) -> float:
	return s.ruler_job.end_time if s.ruler_job != null else INF


## Eğitimi tamamlar: yeni hükümdar eskisinin yerini alır. Biten işi döndürür.
static func complete(s: GameStateData) -> RulerJob:
	var job := s.ruler_job
	s.ruler = job.ruler_id
	s.ruler_job = null
	return job


## Bağlam oyuncusunun hükümdarının bu türdeki etkisi (yoksa 0).
static func bonus(db: GameDb, s: GameStateData, type: String) -> float:
	return effect_of(db, s.ruler, type)


static func effect_of(db: GameDb, ruler_id: String, type: String) -> float:
	if not db.rulers.has(ruler_id):
		return 0.0
	return float(db.rulers.rulers[ruler_id]["effects"].get(type, 0.0))


## Azaltan etkinin çarpanı (1 − değer, en az 0).
static func reduction(db: GameDb, s: GameStateData, type: String) -> float:
	return maxf(0.0, 1.0 - bonus(db, s, type))


static func name_of(db: GameDb, ruler_id: String) -> String:
	return str(db.rulers.rulers[ruler_id]["name"]) if db.rulers.has(ruler_id) else ""
