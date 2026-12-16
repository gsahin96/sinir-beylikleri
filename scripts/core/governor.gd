class_name Governor
extends RefCounted
## Vali: oyuncu yokken (ör. uyurken) köyü sıraya göre geliştirir. Saf fonksiyonlar.
##   Vali ücretsizdir; governor_plan etkili binadan (Merkez Konak) atanır ve görevden alınabilir.
##   Her yuvanın (arazi, köy, araştırma ağacı, donanım, güçlendirme, asker eğitimi) kendi sırası vardır: en fazla
##   base + taban(bina seviyesi / levels_per_slot) iş.
##   Tek havuz, en ucuz yapılabilen (Görkem'in kararı, 2026-12-11; önceden katı sıra): her yuvada her hedefin ilk işi
##   aday olur (aynı binanın seviyeleri sırayla); şu an başlayabilen adaylardan en az hammadde isteyeni başlar, sonra
##   kalan kaynakla yine en ucuzu… Kaynak bekleyen iş arkasındakileri durdurmaz. Arazi ve köy sırası boşsa otomatik
##   geliştirmenin seçtiği iş aday olur. Kaynak ayrılmaz; bedel iş başlarken ödenir.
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
## İnşaat dışı sıralar (yuvalar): Medrese ağacı, Silahhane donanımı, ibadethane güçlendirmesi. (Asker eğitimi de
## sıraya giriyordu; Görkem'in isteğiyle kaldırıldı, 2026-12-11.)
const SLOT_TREE := "tree"
const SLOT_RESEARCH := "research"
const SLOT_BLESSING := "blessing"
const PLAN_SLOTS: Array[String] = [GameStateData.SLOT_FIELD, GameStateData.SLOT_VILLAGE, SLOT_TREE, SLOT_RESEARCH,
		SLOT_BLESSING]
## Bir act çağrısında en fazla kaç iş başlar (sonsuz döngüye karşı).
const MAX_STARTS_PER_ACT := 32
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
static func head(db: GameDb, s: GameStateData, slot: String, memo: Variant = null) -> PlanItem:
	Economy.begin_memo()
	var best := _head(db, s, slot, memo)
	Economy.end_memo()
	return best


static func _head(db: GameDb, s: GameStateData, slot: String, memo: Variant) -> PlanItem:
	var options := candidates(db, s, slot, memo)
	var best: PlanItem = null
	var best_cost := INF
	var best_ok := false
	for item in options:
		var ok := head_status(db, s, item) == Construction.RESULT_OK
		var cost := total_cost(item_cost(db, s, item))
		if best == null or (ok and not best_ok) or (ok == best_ok and cost < best_cost):
			best = item
			best_cost = cost
			best_ok = ok
	return best


## Yuvanın adayları: oyuncunun sırasında her hedefin ilk işi (aynı hedefin sonraki seviyeleri öncekini bekler);
## arazi/köy sırası boşsa otomatik geliştirmenin seçtiği iş.
## `memo`: aynı durumda birden çok yuvaya bakan çağıran boş bir sözlük verir; otomatik geliştirmenin seçimi (rehber
## taraması) yuvalar arasında paylaşılır (AutoBuild.pick).
static func candidates(db: GameDb, s: GameStateData, slot: String, memo: Variant = null) -> Array[PlanItem]:
	var result: Array[PlanItem] = []
	for item in items_in(s, slot):
		var first := true
		for other in result:
			if other.same_as(item):
				first = false
				break
		if first:
			result.append(item)
	if result.is_empty() and (slot == GameStateData.SLOT_FIELD or slot == GameStateData.SLOT_VILLAGE):
		var auto := AutoBuild.pick(db, s, slot, memo)
		if auto != null:
			result.append(auto)
	return result


## Bedelin toplamı (en ucuz işi seçmek için).
static func total_cost(cost: Dictionary) -> float:
	var total := 0.0
	for res_id: String in cost:
		total += float(cost[res_id])
	return total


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
		before: int = -1, target: String = "") -> int:
	var level := 0
	match slot:
		SLOT_TREE:
			level = int(s.tree_levels.get(target, 0)) + (1 if s.tree_job != null and s.tree_job.node_id == target else 0)
		SLOT_RESEARCH:
			level = int(s.unit_levels.get(target, 0)) + (1 if s.research != null and s.research.unit_id == target else 0)
		SLOT_BLESSING:
			var job := s.village.blessing_job
			level = int(s.village.blessing_levels.get(target, 0)) + (1 if job != null and job.blessing == target else 0)
		_:
			level = s.field_levels[field_index] if field_index >= 0 else s.building_level(building_id)
			var job := s.job_in(slot)
			if job != null and job.building_id == building_id and job.field_index == field_index:
				level += 1
	var limit := s.plan.size() if before < 0 else before
	for i in limit:
		if s.plan[i].same_target(slot, building_id, field_index, target):
			level += 1
	return level


## İşin hedefinin sıra bitince (`before` −1) veya sıradaki konumundan önce ulaşacağı seviye.
static func projected_item_level(s: GameStateData, item: PlanItem, before: int = -1) -> int:
	return projected_level(s, item.slot, item.building_id, item.field_index, before, item.target)


## Sıradaki işin hedef seviyesi (ör. "Depo → 3").
static func target_level(s: GameStateData, item: PlanItem) -> int:
	return projected_item_level(s, item, s.plan.find(item)) + 1


## Sıraya eklenebilir mi. Gereksinimler sıra bitince ulaşılacak seviyelere göre denetlenir
## (ör. önce Konak 3 sıradaysa Kışla eklenebilir).
static func check_add(db: GameDb, s: GameStateData, item: PlanItem) -> String:
	if not s.governor:
		return FAIL_NOT_APPOINTED
	if not item.is_construction():
		return _check_add_other(db, s, item)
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


## Araştırma, donanım, güçlendirme ve eğitim işlerinin sıraya eklenip eklenemeyeceği. Gereksinimler (kademe, bina
## seviyesi) iş başlarken denetlenir; o zamana dek iş "gereksinim bekleniyor" olarak durur.
static func _check_add_other(db: GameDb, s: GameStateData, item: PlanItem) -> String:
	var max_level := 0
	match item.slot:
		SLOT_TREE:
			if not db.research_tree.nodes.has(item.target) or ResearchTree.building(db) == null:
				return FAIL_INVALID
			max_level = db.research_tree.nodes[item.target].max_level
		SLOT_RESEARCH:
			var b := Research.building(db)
			if b == null or not db.units.has(item.target) or not db.units[item.target].upgradable() \
					or item.target not in Civilizations.units(db, s):
				return FAIL_INVALID
			max_level = int(b.effects["unit_upgrades"]["max_level"])
		SLOT_BLESSING:
			if item.target not in Blessings.ids(db, s.civilization):
				return FAIL_INVALID
			max_level = Blessings.max_level(db)
		_:
			return FAIL_INVALID
	if items_in(s, item.slot).size() >= plan_limit(db, s):
		return FAIL_PLAN_FULL
	if projected_item_level(s, item) >= max_level:
		return FAIL_MAX_LEVEL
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
	match item.slot:
		GameStateData.SLOT_FIELD:
			return Construction.field_cost(db, s, item.field_index)
		SLOT_TREE:
			return ResearchTree.cost(db, s, item.target)
		SLOT_RESEARCH:
			return Research.cost(db, s, item.target)
		SLOT_BLESSING:
			return Blessings.cost(db, s, item.target)
	return Construction.building_cost(db, s, item.building_id)


## İşin şu anki denetimi (kaynak payı olmadan): her modülün kendi denetimi; ortak kodlar ("" , "resources",
## "max_level", "invalid", "capacity", "requirements", meşgul).
static func _check(db: GameDb, s: GameStateData, item: PlanItem) -> String:
	match item.slot:
		GameStateData.SLOT_FIELD:
			return Construction.check_field_upgrade(db, s, item.field_index)
		SLOT_TREE:
			return ResearchTree.check(db, s, item.target)
		SLOT_RESEARCH:
			return Research.check(db, s, item.target)
		SLOT_BLESSING:
			return Blessings.check(db, s, item.target)
	return Construction.check_building_upgrade(db, s, item.building_id)


## İşi başlatır (bedel ödenir). Sonuç modülün kodu.
static func _start(db: GameDb, s: GameStateData, item: PlanItem, now: float) -> String:
	match item.slot:
		GameStateData.SLOT_FIELD:
			return Construction.start_field_upgrade(db, s, item.field_index, now)
		SLOT_TREE:
			return ResearchTree.start(db, s, item.target, now)
		SLOT_RESEARCH:
			return Research.start(db, s, item.target, now)
		SLOT_BLESSING:
			return Blessings.start(db, s, item.target, now)
	return Construction.start_building_upgrade(db, s, item.building_id, now)


## Sıranın başının şu anki durumu: Construction.RESULT_OK (başlayabilir) veya Construction.FAIL_*.
## Kaynak karşılaştırması AFFORD_EPSILON payıyla yapılır.
static func head_status(db: GameDb, s: GameStateData, item: PlanItem) -> String:
	var result := _check(db, s, item)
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
	Economy.begin_memo()   # saf hesap: net üretim ve kapasite bir kez
	var best := _next_action_time(db, s)
	Economy.end_memo()
	return best


static func _next_action_time(db: GameDb, s: GameStateData) -> float:
	var best := INF
	var memo := {}
	for slot in PLAN_SLOTS:
		for item in candidates(db, s, slot, memo):
			match head_status(db, s, item):
				Construction.RESULT_OK:
					return s.last
				Construction.FAIL_MAX_LEVEL, Construction.FAIL_INVALID:
					if s.plan.has(item):
						return s.last
				Construction.FAIL_RESOURCES, Construction.FAIL_ANIMALS:
					var wait := seconds_until_affordable(db, s, effective_cost(db, s, item))
					if item.slot == GameStateData.SLOT_FIELD:   # tarla öküz bekler (Livestock.field_oxen)
						wait = maxf(wait, Livestock.seconds_until_animals(db, s, Livestock.field_oxen(db, s,
								item.field_index)))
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
	for _step in MAX_STARTS_PER_ACT:
		var best: PlanItem = null
		var best_cost := INF
		var drops: Array[PlanItem] = []
		var memo := {}   # her adımda yeniden: önceki adımda iş başlamış olabilir
		Economy.begin_memo()   # adımın seçimi saf; iş başlamadan önce kapanır
		for slot in PLAN_SLOTS:
			for item in candidates(db, s, slot, memo):
				match head_status(db, s, item):
					Construction.RESULT_OK:
						var cost := total_cost(effective_cost(db, s, item))
						if cost < best_cost:
							best = item
							best_cost = cost
					Construction.FAIL_MAX_LEVEL, Construction.FAIL_INVALID:
						if s.plan.has(item):
							drops.append(item)
		Economy.end_memo()
		for item in drops:
			s.plan.erase(item)
			results.append({"kind": "dropped", "item": item})
		if best == null:
			break
		var planned := s.plan.has(best)
		var level := target_level(s, best) if planned else 0
		_top_up(s, item_cost(db, s, best))
		if _start(db, s, best, now) != Construction.RESULT_OK:
			break
		s.plan.erase(best)
		if best.is_construction():
			results.append({"kind": "started", "job": s.job_in(best.slot), "auto": not planned})
		else:
			results.append({"kind": "started", "item": best, "level": level, "auto": false})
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
