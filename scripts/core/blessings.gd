class_name Blessings
extends RefCounted
## İbadethane güçlendirmeleri (Görkem'in kararları, 2026-12-11; CLAUDE.md §4.38): Cami / Templum / Hof'un medeniyete
## göre güçlendirmeleri (buildings.json › civ_effects) Silahhane donanımı gibi tek tek araştırılır. Seviyeler KÖY
## başına (VillageState.blessing_levels) ve o köyün ibadethane seviyesini geçemez; her köyde aynı anda tek araştırma
## (VillageState.blessing_job), iptalde tam iade. Bir güçlendirme birden çok etki taşıyabilir (civ_effects
## girdisinin `blessing` kimliği; yoksa etkinin türü): Sadakat = toparlanma + düşüş, Tanrıların lütfu = diriltme +
## iyileşme. Bedel = ibadethanenin taban bedeli × cost_multiplier × cost_growth^seviye, süre = taban süre ×
## time_multiplier × time_growth^seviye ÷ hız (kurallar binanın `blessings` etkisinde). Saf; bağlam oyuncusu ve köyü
## GameStateData'dan (bedel bağlam köyünden).

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_BUSY := "busy"
const FAIL_MAX_LEVEL := "max_level"
const FAIL_BUILDING_LEVEL := "building_level"
const FAIL_CAPACITY := "capacity"
const FAIL_RESOURCES := "resources"


## Güçlendirmeleri araştırılan bina (civ_effects ve blessings etkili); yoksa null.
static func building(db: GameDb) -> BuildingDef:
	for b in db.buildings_with_effect("blessings"):
		if b.has_effect("civ_effects"):
			return b
	return null


static func rules(db: GameDb) -> Dictionary:
	var b := building(db)
	return b.effects["blessings"] if b != null else {}


## Medeniyetin güçlendirme kimlikleri (veri sırasıyla, tekrarsız).
static func ids(db: GameDb, civ: String) -> Array[String]:
	var result: Array[String] = []
	var b := building(db)
	if b == null:
		return result
	for e: Dictionary in CivEffects.entries(db, b, civ):
		var id := blessing_of(e)
		if id not in result:
			result.append(id)
	return result


## Etki girdisinin güçlendirme kimliği.
static func blessing_of(entry: Dictionary) -> String:
	return str(entry.get("blessing", entry["type"]))


## Güçlendirmenin etkileri ([{type, per_level}]).
static func entries_of(db: GameDb, civ: String, blessing: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var b := building(db)
	if b == null:
		return result
	for e: Dictionary in CivEffects.entries(db, b, civ):
		if blessing_of(e) == blessing:
			result.append(e)
	return result


static func max_level(db: GameDb) -> int:
	var b := building(db)
	return b.max_level if b != null else 0


## Köydeki seviye (ibadethanenin seviyesiyle sınırlı: bina düşerse etki de düşer).
static func level_in(db: GameDb, v: VillageState, blessing: String) -> int:
	var b := building(db)
	if v == null or b == null:
		return 0
	return mini(int(v.blessing_levels.get(blessing, 0)), int(v.building_levels.get(b.id, 0)))


## Bağlam köyündeki seviye.
static func level(db: GameDb, s: GameStateData, blessing: String) -> int:
	return level_in(db, s.village, blessing)


## Bir sonraki seviyenin bedeli (bağlam köyü).
static func cost(db: GameDb, s: GameStateData, blessing: String) -> Dictionary[String, int]:
	var r := rules(db)
	var b := building(db)
	var result: Dictionary[String, int] = {}
	if b == null:
		return result
	var multiplier: float = float(r["cost_multiplier"]) * pow(float(r["cost_growth"]), level(db, s, blessing))
	for res_id in db.resource_ids:
		result[res_id] = Construction.round_cost(b.base_cost.get(res_id, 0) * multiplier, db.balance.cost_rounding)
	return result


## Bir sonraki seviyenin süresi (saniye).
static func time(db: GameDb, s: GameStateData, blessing: String) -> float:
	var r := rules(db)
	var b := building(db)
	if b == null:
		return 0.0
	return b.base_time_sec * float(r["time_multiplier"]) * pow(float(r["time_growth"]), level(db, s, blessing)) / s.speed


static func check(db: GameDb, s: GameStateData, blessing: String) -> String:
	var b := building(db)
	if b == null or blessing not in ids(db, s.civilization):
		return FAIL_INVALID
	if s.village.blessing_job != null:
		return FAIL_BUSY
	var current := level(db, s, blessing)
	if current >= max_level(db):
		return FAIL_MAX_LEVEL
	if current >= s.building_level(b.id):
		return FAIL_BUILDING_LEVEL
	var price := cost(db, s, blessing)
	if not Economy.fits_capacity(db, s, price):
		return FAIL_CAPACITY
	if not Economy.can_afford(s, price):
		return FAIL_RESOURCES
	return RESULT_OK


## Araştırmayı bağlam köyünde başlatır ve bedelini öder.
static func start(db: GameDb, s: GameStateData, blessing: String, now: float) -> String:
	var result := check(db, s, blessing)
	if result != RESULT_OK:
		return result
	var job := BlessingJob.new()
	job.blessing = blessing
	job.to_level = level(db, s, blessing) + 1
	job.cost = cost(db, s, blessing)
	job.start_time = now
	job.end_time = now + time(db, s, blessing)
	Economy.pay(s, job.cost)
	s.village.blessing_job = job
	return RESULT_OK


## Bağlam köyündeki araştırmayı iptal eder, bedelin tamamını iade eder. Araştırma yoksa false.
static func cancel(db: GameDb, s: GameStateData) -> bool:
	var job := s.village.blessing_job
	if job == null:
		return false
	s.village.blessing_job = null
	Economy.gain(db, s, job.cost)
	return true


## Köyde süren araştırmanın bitiş anı; yoksa INF.
static func next_time(v: VillageState) -> float:
	return v.blessing_job.end_time if v.blessing_job != null else INF


## Köydeki araştırmayı tamamlar. Biten işi döndürür.
static func complete(v: VillageState) -> BlessingJob:
	var job := v.blessing_job
	v.blessing_levels[job.blessing] = job.to_level
	v.blessing_job = null
	return job
