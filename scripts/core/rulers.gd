class_name Rulers
extends RefCounted
## Hükümdarlar (Görkem'in isteği, 2026-12-11; CLAUDE.md §4.39): Sarayda (ruler etkili bina, yalnızca başkentte)
## unlock_level seviyesinden itibaren birer birer eğitilir; yetiştirilen her hükümdar kalır ve etkileri toplanır
## (Görkem'in kararı, 2026-12-11; önceden yenisi eskisinin yerini alırdı).
## Orduyla yürür (Görkem'in kararları, 2026-12-13; önceden başkentte oturur, savaşa girmez, ölmezdi): başkentten çıkan,
## askerli yağma seferine katılır (Expedition.rulers). Savaş etkileri (RulersDef.ARMY_TYPES: saldırı, ordu hızı,
## surlu hedef, fetih sadakati, iyileşme) yalnızca katıldığı orduda; diğer etkileri sağ olduğu sürece her yerde.
## Kendi gücü yoktur; ordusunun hiçbir askeri sağ kalmazsa düşer (sahip olunanlardan çıkar) ve Sarayda ilk
## yetiştirmeyle aynı bedel ve süreyle yeniden yetiştirilir.
## Bedel başkentten ödenir, iptalde tamamı başkente döner. Saf; bağlam oyuncusu GameStateData'dan.

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_LEVEL := "level"            # başkentte Saray yok veya seviyesi yetmiyor
const FAIL_BUSY := "busy"              # başka bir hükümdar eğitiliyor
const FAIL_CURRENT := "current"        # zaten sahip olunan hükümdar
const FAIL_CAPACITY := "capacity"
const FAIL_RESOURCES := "resources"
const FAIL_GOLD := "gold"              # hazinede altın yetmiyor (rulers.json › gold_cost)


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
	if ruler_id in s.rulers:
		return FAIL_CURRENT
	var previous := s.use_village(s.capital())
	var price := cost(db)
	var result := RESULT_OK
	if not Economy.fits_capacity(db, s, price):
		result = FAIL_CAPACITY
	elif not Economy.can_afford(s, price):
		result = FAIL_RESOURCES
	elif not Gold.can_pay(s, db.rulers.gold_cost):
		result = FAIL_GOLD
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
	if db.rulers.gold_cost > 0:   # altın işe yazılır: iptalde Economy.gain hazineye iade eder
		Gold.pay(s, db.rulers.gold_cost)
		job.cost[Gold.ID] = db.rulers.gold_cost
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


## Eğitimi tamamlar: yeni hükümdar sahip olunanlara katılır (etkileri toplanır). Biten işi döndürür.
static func complete(s: GameStateData) -> RulerJob:
	var job := s.ruler_job
	if job.ruler_id not in s.rulers:
		s.rulers.append(job.ruler_id)
	s.ruler_job = null
	return job


## Bağlam oyuncusunun hükümdarlarının bu türdeki etkilerinin toplamı (yoksa 0). Savaş etkileri (ARMY_TYPES) yalnızca
## hesabı yapılan ordunun hükümdarlarından (begin_army; bağlam oyuncusu o ordunun sahibiyse), diğerleri sahip olunan
## tüm hükümdarlardan.
static func bonus(db: GameDb, s: GameStateData, type: String) -> float:
	var army := type in RulersDef.ARMY_TYPES
	if army and (s.army_player == null or s.army_player != s.player):
		return 0.0
	var total := 0.0
	for ruler_id in (s.army_rulers if army else s.rulers):
		if ruler_id in s.rulers:
			total += effect_of(db, ruler_id, type)
	return total


## Sahip olunan tüm hükümdarların bu türdeki etkilerinin toplamı (savaş etkileri dahil; arayüzde "orduya
## katılırsa" göstermek için).
static func owned_bonus(db: GameDb, s: GameStateData, type: String) -> float:
	var total := 0.0
	for ruler_id in s.rulers:
		total += effect_of(db, ruler_id, type)
	return total


## Bir ordunun hesabı için hükümdarlarını bağlama koyar (sahibi bağlam oyuncusu); öncekini döndürür (end_army'ye).
static func begin_army(s: GameStateData, rulers: Array[String]) -> Array:
	var previous := [s.army_rulers, s.army_player]
	s.army_rulers = rulers.duplicate()
	s.army_player = s.player
	return previous


static func end_army(s: GameStateData, previous: Array) -> void:
	s.army_rulers = previous[0]
	s.army_player = previous[1]


## Bağlam oyuncusunun yoldaki seferlerindeki hükümdarlar.
static func marching(s: GameStateData) -> Array[String]:
	var result: Array[String] = []
	for move in s.moves:
		result.append_array(move.rulers)
	result.append_array(JointAttacks.rulers_away(s))   # ortak saldırıdakiler
	return result


## Hükümdar sahip olunuyor ve seferde değil (başkentte).
static func is_home(s: GameStateData, ruler_id: String) -> bool:
	return ruler_id in s.rulers and ruler_id not in marching(s)


## Başkentteki (seferde olmayan) hükümdarlar, yetiştirilme sırasıyla.
static func at_home(s: GameStateData) -> Array[String]:
	var away := marching(s)
	var result: Array[String] = []
	for ruler_id in s.rulers:
		if ruler_id not in away:
			result.append(ruler_id)
	return result


## Ordusu yok olan seferin hükümdarları düşer: sahip olunanlardan çıkar, seferden silinir. Düşenleri döndürür.
static func fall(s: GameStateData, move: Expedition) -> Array[String]:
	var fallen: Array[String] = []
	for ruler_id in move.rulers:
		if ruler_id in s.rulers:
			s.rulers.erase(ruler_id)
			fallen.append(ruler_id)
	move.rulers = [] as Array[String]
	return fallen


## Savaştan sonra: hükümdar katıldıysa rapora {"joined", "fallen"} yazar; sağ kalan asker yoksa hükümdarlar düşer.
static func after_battle(s: GameStateData, move: Expedition, survivors: Dictionary[String, int], report: Dictionary) -> void:
	if move.rulers.is_empty():
		return
	var joined := move.rulers.duplicate()
	var fallen: Array[String] = fall(s, move) if Combat.total(survivors) <= 0 else ([] as Array[String])
	report["rulers"] = {"joined": joined, "fallen": fallen}


static func effect_of(db: GameDb, ruler_id: String, type: String) -> float:
	if not db.rulers.has(ruler_id):
		return 0.0
	return float(db.rulers.rulers[ruler_id]["effects"].get(type, 0.0))


## Azaltan etkinin çarpanı (1 − değer, en az 0).
static func reduction(db: GameDb, s: GameStateData, type: String) -> float:
	return maxf(0.0, 1.0 - bonus(db, s, type))


static func name_of(db: GameDb, ruler_id: String) -> String:
	return str(db.rulers.rulers[ruler_id]["name"]) if db.rulers.has(ruler_id) else ""
