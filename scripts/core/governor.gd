class_name Governor
extends RefCounted
## Vali: oyuncu yokken (ör. uyurken) köyü sıraya göre geliştirir. Saf fonksiyonlar.
##   Vali ücretsizdir; governor_plan etkili binadan (Merkez Konak) atanır ve görevden alınabilir.
##   Her inşaat yuvasının (arazi / köy) kendi sırası vardır: en fazla base + taban(bina seviyesi / levels_per_slot) iş.
##   Katı sıra: yuva boşaldığında yalnızca sıranın başı denenir; kaynak yettiği an otomatik başlar.
##   Kaynak ayrılmaz; bedel iş başlarken ödenir. Başı bekleyen (kaynak, gereksinim, kapasite) sıra durur.
##   En yüksek seviyeye ulaşmış bir hedef sıradan düşer.
## Başlangıç anı: kaynaklar mevcut net üretimle biriktiği için olaylar arasında tam hesaplanır
## (Simulation bunu bir olay olarak kullanır; çevrimdışı ilerlemede de aynı an bulunur).

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_NOT_APPOINTED := "not_appointed"
const FAIL_PLAN_FULL := "plan_full"
const FAIL_MAX_LEVEL := "max_level"
const FAIL_REQUIREMENTS := "requirements"

## Kaynak karşılaştırmasında kayan nokta payı (hesaplanan anda biriken miktar bedelin hemen altında kalabilir).
const AFFORD_EPSILON := 0.01
## Başlama anı en az bu kadar ileride hesaplanır (sonsuz döngüye karşı).
const MIN_WAIT_SEC := 0.001


## Valinin atandığı bina (governor_plan etkili ilk bina); yoksa null.
static func building(db: GameDb) -> BuildingDef:
	var found := db.buildings_with_effect("governor_plan")
	return found[0] if not found.is_empty() else null


static func is_appointed(s: GameStateData) -> bool:
	return s.governor


static func appoint(db: GameDb, s: GameStateData) -> bool:
	if s.governor or building(db) == null:
		return false
	s.governor = true
	return true


## Valiyi görevden alır; sıra silinir (kaynak ayrılmadığı için iade yoktur), otomatik geliştirme kapanır.
static func dismiss(s: GameStateData) -> bool:
	if not s.governor:
		return false
	s.governor = false
	s.plan.clear()
	s.village.auto_develop = false
	return true


## Yuvanın sıradaki işi: oyuncunun sırasının başı, sıra boşsa otomatik geliştirmenin seçtiği iş (sıraya
## yazılmaz). Yoksa null.
static func head(db: GameDb, s: GameStateData, slot: String) -> PlanItem:
	var items := items_in(s, slot)
	if not items.is_empty():
		return items[0]
	return AutoBuild.pick(db, s, slot)


## Bir yuvanın sırasında en fazla kaç iş bekleyebilir.
static func plan_limit(db: GameDb, s: GameStateData) -> int:
	var b := building(db)
	if b == null:
		return 0
	var rules: Dictionary = b.effects["governor_plan"]
	return int(rules["base"]) + floori(s.building_level(b.id) / float(rules["levels_per_slot"]))


## Bu yuvanın sırası (dizideki sırayla).
static func items_in(s: GameStateData, slot: String) -> Array[PlanItem]:
	var result: Array[PlanItem] = []
	for item in s.plan:
		if item.slot == slot:
			result.append(item)
	return result


## Hedefin bugünkü seviyesi + süren inşaatı + sıradaki `before` konumundan önceki aynı hedefli işler.
## `before` −1 ise tüm sıra sayılır (sıra bitince ulaşılacak seviye).
static func projected_level(s: GameStateData, slot: String, building_id: String, field_index: int,
		before: int = -1) -> int:
	var level := s.field_levels[field_index] if field_index >= 0 else s.building_level(building_id)
	var job := s.job_in(slot)
	if job != null and job.building_id == building_id and job.field_index == field_index:
		level += 1
	var limit := s.plan.size() if before < 0 else before
	for i in limit:
		if s.plan[i].same_target(slot, building_id, field_index):
			level += 1
	return level


## Sıradaki işin hedef seviyesi (ör. "Depo → 3").
static func target_level(s: GameStateData, item: PlanItem) -> int:
	return projected_level(s, item.slot, item.building_id, item.field_index, s.plan.find(item)) + 1


## Sıraya eklenebilir mi. Gereksinimler sıra bitince ulaşılacak seviyelere göre denetlenir
## (ör. önce Konak 3 sıradaysa Kışla eklenebilir).
static func check_add(db: GameDb, s: GameStateData, item: PlanItem) -> String:
	if not s.governor:
		return FAIL_NOT_APPOINTED
	var max_level := 0
	if item.is_field():
		if item.slot != GameStateData.SLOT_FIELD or not Construction.is_valid_field(s, item.field_index):
			return FAIL_INVALID
		max_level = db.fields.max_level
	else:
		if item.slot != GameStateData.SLOT_VILLAGE or not db.buildings.has(item.building_id):
			return FAIL_INVALID
		max_level = db.buildings[item.building_id].max_level
	if items_in(s, item.slot).size() >= plan_limit(db, s):
		return FAIL_PLAN_FULL
	if projected_level(s, item.slot, item.building_id, item.field_index) >= max_level:
		return FAIL_MAX_LEVEL
	if not item.is_field() and not projected_unmet(db, s, item.building_id).is_empty():
		return FAIL_REQUIREMENTS
	if not item.is_field() and db.buildings[item.building_id].capital_only and not s.village.capital:
		return FAIL_REQUIREMENTS   # Saray yalnızca başkentte
	return RESULT_OK


## Sıra bitince hâlâ karşılanmayacak bina ve arazi gereksinimleri: "b:<bina>" / "f:<arazi türü>" → seviye.
static func projected_unmet(db: GameDb, s: GameStateData, building_id: String) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var def := db.buildings[building_id]
	for req_id: String in def.requires:
		if projected_level(s, GameStateData.SLOT_VILLAGE, req_id, -1) < def.requires[req_id]:
			result["b:" + req_id] = def.requires[req_id]
	for type_id: String in def.requires_fields:
		var best := 0
		for i in s.field_levels.size():
			if db.fields.layout[i] == type_id:
				best = maxi(best, projected_level(s, GameStateData.SLOT_FIELD, "", i))
		if best < def.requires_fields[type_id]:
			result["f:" + type_id] = def.requires_fields[type_id]
	return result


static func add(db: GameDb, s: GameStateData, item: PlanItem) -> String:
	var result := check_add(db, s, item)
	if result == RESULT_OK:
		s.plan.append(item)
	return result


## Yuvanın sırasındaki `index`. işi çıkarır. Geçersizse false.
static func remove(s: GameStateData, slot: String, index: int) -> bool:
	var items := items_in(s, slot)
	if index < 0 or index >= items.size():
		return false
	s.plan.erase(items[index])
	return true


## Sıranın başındaki işin maliyeti.
static func item_cost(db: GameDb, s: GameStateData, item: PlanItem) -> Dictionary[String, int]:
	if item.is_field():
		return Construction.field_cost(db, s, item.field_index)
	return Construction.building_cost(db, s, item.building_id)


## Sıranın başının şu anki durumu: Construction.RESULT_OK (başlayabilir) veya Construction.FAIL_*.
## Kaynak karşılaştırması AFFORD_EPSILON payıyla yapılır.
static func head_status(db: GameDb, s: GameStateData, item: PlanItem) -> String:
	var result := Construction.check_field_upgrade(db, s, item.field_index) if item.is_field() \
			else Construction.check_building_upgrade(db, s, item.building_id)
	if result == Construction.FAIL_RESOURCES and _affordable_with_epsilon(s, item_cost(db, s, item)):
		result = Construction.RESULT_OK
	# Valinin kendi seçtiği işler (oyuncunun sırası değil), vakti gelmiş odak eğitimine (en az bir birlik) yer
	# bırakır (AutoTrain).
	if result == Construction.RESULT_OK and _waits_for_troops(db, s, item) \
			and not _affordable_with_epsilon(s, effective_cost(db, s, item)):
		return Construction.FAIL_RESOURCES
	return result


## Kaynak beklemesinde hesaba katılan bedel: valinin kendi seçtiği işlerde vakti gelmiş odak eğitiminin payı da.
static func effective_cost(db: GameDb, s: GameStateData, item: PlanItem) -> Dictionary[String, int]:
	var cost := item_cost(db, s, item)
	if not _waits_for_troops(db, s, item):
		return cost
	var batch := AutoTrain.due_batch_cost(db, s)
	for res_id: String in batch:
		cost[res_id] = cost.get(res_id, 0) + batch[res_id]
	return cost


static func _waits_for_troops(db: GameDb, s: GameStateData, item: PlanItem) -> bool:
	return not s.plan.has(item) and not AutoTrain.due_batch_cost(db, s).is_empty()


## Kaynaklar mevcut net üretimle bu maliyete kaç saniyede ulaşır (ulaşamazsa INF).
static func seconds_until_affordable(db: GameDb, s: GameStateData, cost: Dictionary[String, int]) -> float:
	var net := Economy.net_per_hour(db, s)
	var wait := 0.0
	for res_id: String in cost:
		var deficit: float = cost[res_id] - s.resources.get(res_id, 0.0)
		if deficit <= AFFORD_EPSILON:
			continue
		var rate: float = net.get(res_id, 0.0)
		if rate <= 0.0:
			return INF
		wait = maxf(wait, deficit / rate * 3600.0)
	return wait


## Valinin bir sonraki işlem anı: boş bir yuvanın sıra başı başlayabilir veya düşmelidir (hemen),
## ya da kaynak yetince başlayacaktır. Vali yoksa veya bekleyecek bir şey yoksa INF.
static func next_action_time(db: GameDb, s: GameStateData) -> float:
	if not s.governor:
		return INF
	var best := INF
	for slot in GameStateData.SLOTS:
		if s.queue.has(slot):
			continue
		var item := head(db, s, slot)
		if item == null:
			continue
		match head_status(db, s, item):
			Construction.RESULT_OK, Construction.FAIL_MAX_LEVEL, Construction.FAIL_INVALID:
				best = minf(best, s.last)
			Construction.FAIL_RESOURCES:
				var wait := seconds_until_affordable(db, s, effective_cost(db, s, item))
				if wait < INF:
					best = minf(best, s.last + maxf(wait, MIN_WAIT_SEC))
	return best


## Boş yuvaların sıra başlarını `now` anında başlatır veya düşürür. Olayları döndürür:
##   {"kind": "started", "job": ConstructionJob}
##   {"kind": "dropped", "item": PlanItem}     en yüksek seviyede veya artık geçersiz
static func act(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if not s.governor:
		return results
	for slot in GameStateData.SLOTS:
		if s.queue.has(slot):
			continue
		var item := head(db, s, slot)
		if item == null:
			continue
		var planned := s.plan.has(item)
		match head_status(db, s, item):
			Construction.RESULT_OK:
				_top_up(s, item_cost(db, s, item))
				var result := Construction.start_field_upgrade(db, s, item.field_index, now) if item.is_field() \
						else Construction.start_building_upgrade(db, s, item.building_id, now)
				if result == Construction.RESULT_OK:
					s.plan.erase(item)
					results.append({"kind": "started", "job": s.job_in(slot), "auto": not planned})
			Construction.FAIL_MAX_LEVEL, Construction.FAIL_INVALID:
				if planned:
					s.plan.erase(item)
					results.append({"kind": "dropped", "item": item})
	return results


static func _affordable_with_epsilon(s: GameStateData, cost: Dictionary[String, int]) -> bool:
	for res_id: String in cost:
		if s.resources.get(res_id, 0.0) < cost[res_id] - AFFORD_EPSILON:
			return false
	return true


## Kayan nokta payı içinde eksik kalan kaynakları bedele tamamlar (en çok AFFORD_EPSILON).
static func _top_up(s: GameStateData, cost: Dictionary[String, int]) -> void:
	for res_id: String in cost:
		if s.resources.get(res_id, 0.0) < cost[res_id]:
			s.resources[res_id] = float(cost[res_id])
