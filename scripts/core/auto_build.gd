class_name AutoBuild
extends RefCounted
## Otomatik geliştirme (Görkem'in isteği, 2026-12-06): vali atanmış ve köyde "otomatik geliştir" açıksa, bir inşaat
## yuvasının sırası boşken vali sıradaki işi kendisi seçer (oyuncunun sırası hep önce gelir; bkz. Governor).
## Önce rehber (Görkem'in isteği, 2026-12-07): görevler rehber sırasıyla (quests.json) taranır; ödülü alınmamış ve
## tamamlanmamış ilk görevin bu yuvaya düşen işi seçilir (guide_job). Görevin bina/arazi hedefi yoksa veya o yuvaya
## iş çıkarmıyorsa sıradaki göreve bakılır. Hedefin gereksinimi eksikse önce gereksinim (bina, arazi), bedeli depoya
## sığmıyorsa önce o kaynağın deposu kurulur. Birlik, ticaret, araştırma, vaha/tabiiyet hakkı ve köy kurma görevleri
## de gerektirdikleri binayı ister (ör. "10 Kılıç Ustası" → Kışla 3). Tahıl darken arazi yuvası; bir kaynak deposu
## tamamen dolduysa veya rehberin işi kaynak bekliyorken dolmak üzereyse köy yuvası aşağıdaki açgözlü kurala döner;
## rehberde iş kalmayınca da o kural:
## Kurallar tools/tempo_sim.gd'deki ölçülmüş açgözlü oyuncuyla aynı; sayılar governor_plan etkisinin `auto`
## alanında (buildings.json):
##   Arazi: en düşük seviyeli alan (eşitlikte en ucuz); net tahıl saatte crop_margin_per_hour × hız'ın altındaysa
##     tahıl alanları crop_field_priority seviye önde sayılır.
##   Köy: başlayabilecek veya yalnızca kaynak bekleyen binalar arasında ağırlıklı maliyeti en düşük olan
##     (inşaatı hızlandıran bina × konak_weight; depolama × storage_weight, bir kaynak storage_full_ratio'ya
##     dolduysa veya seçilen arazi depoya sığmıyorsa × storage_urgent_weight). Tüm binalar en yüksek seviyeye kadar.
##   Kasabada (Towns) başka bir köyün Sur'u daha yüksekse bu köyde Sur kurulmaz.
## Odak (Görkem'in isteği, 2026-12-07; docs/TASARIM_VALI_ODAK.md): köy başına guide (yukarıdaki rehber kuralı),
## economy, defense veya attack (governor_plan.auto.focus.modes). Rehber dışındaki odaklarda arazi yuvası en düşük
## araziyi yükseltir (tahıl darken tarlalar crop_lead seviye önde); köy yuvası önce depo (bir kaynak storage_ratio'ya
## dolunca veya sıradaki arazi sığmayınca), sonra odağın bina listesindeki ilk yükseltilebilen bina (Konak dışındakiler
## en fazla köyün Konak seviyesine kadar; gereksinim eksikse önce gereksinim), sonra açgözlü kural (focus_job).
## Saf ve belirlenimci: aynı durumda aynı işi seçer; seçim sıraya yazılmaz, her seferinde yeniden hesaplanır.


## Köyde otomatik geliştirme etkin mi (vali atanmış, açık ve bu köyde izinli).
static func is_active(s: GameStateData) -> bool:
	return s.governor and s.village.auto_develop and allowed(s)


## Bağlam köyünde otomatik geliştirme açılabilir mi: çevrimiçi oyunda insan oyuncunun başkentinde (oyuna başladığı
## ilk köy) yok (Görkem, 2026-12-15); yeni köylerinde ve yapay zekâ oyuncularda var.
static func allowed(s: GameStateData) -> bool:
	return not (s.is_multiplayer() and s.village.capital and not s.player.ai)


## governor_plan etkisinin otomatik geliştirme kuralları (yoksa boş).
static func rules(db: GameDb) -> Dictionary:
	var b := Governor.building(db)
	return b.effects["governor_plan"].get("auto", {}) if b != null else {}


const FOCUS_GUIDE := "guide"


## Odak kuralları (governor_plan.auto.focus; yoksa {}).
static func focus_config(db: GameDb) -> Dictionary:
	return rules(db).get("focus", {})


## Odağın kuralları (modes içindeki kayıt; yoksa {}).
static func focus_rules(db: GameDb, mode: String) -> Dictionary:
	for entry: Dictionary in focus_config(db).get("modes", []):
		if entry["id"] == mode:
			return entry
	return {}


## Bağlam köyünün odağı (seçilmemişse veri varsayılanı; odak verisi yoksa rehber).
static func focus(db: GameDb, s: GameStateData) -> String:
	if not s.village.auto_focus.is_empty() and not focus_rules(db, s.village.auto_focus).is_empty():
		return s.village.auto_focus
	return str(focus_config(db).get("default", FOCUS_GUIDE))


## Yuva için otomatik seçilen iş (yoksa null).
## `memo` (Governor.candidates): yuva seçimi iki yuvada aynı olduğu için bir kez hesaplanır.
static func pick(db: GameDb, s: GameStateData, slot: String, memo: Variant = null) -> PlanItem:
	if not is_active(s) or rules(db).is_empty():
		return null
	var mode := focus(db, s)
	var job: Dictionary
	if memo is Dictionary and (memo as Dictionary).has("auto_job"):
		job = memo["auto_job"]
	else:
		job = guide_job(db, s) if mode == FOCUS_GUIDE else focus_job(db, s)
		if memo is Dictionary:
			memo["auto_job"] = job
	if slot == GameStateData.SLOT_FIELD:
		var lead := float(focus_rules(db, mode).get("crop_lead", rules(db)["crop_field_priority"]))
		var field := -1 if _crop_tight(db, s) else int(job["field"])
		if field < 0:
			field = _pick_field(db, s, lead)
		return PlanItem.for_field(field) if field >= 0 else null
	var building_id := str(job["village"])
	# Üretim boşa gitmesin: bir kaynak deposu tamamen dolduysa veya rehberin işi kaynak bekliyorken dolmak üzereyse
	# açgözlü kural (depo önde).
	if not building_id.is_empty() and (_storage_urgent(db, s, 1.0) or (_storage_urgent(db, s)
			and _building_status(db, s, building_id) != Construction.RESULT_OK)):
		building_id = ""
	if building_id.is_empty():
		building_id = _pick_building(db, s)
	return PlanItem.for_building(building_id) if not building_id.is_empty() else null


# --- Odak ---

## Odağın işleri: {"village": bina kimliği ("" = yok), "field": alan sırası (-1 = yok)}.
static func focus_job(db: GameDb, s: GameStateData) -> Dictionary:
	var out := {"village": "", "field": -1}
	var config := focus_config(db)
	var mode := focus_rules(db, focus(db, s))
	# Arazi yuvası: en düşük arazi (sığmıyorsa deposu köy yuvasına). Binaların arazi gereksinimi de böylece gelir.
	var lowest := db.fields.max_level
	for level in s.field_levels:
		lowest = mini(lowest, level)
	if lowest < db.fields.max_level:
		_plan_need(db, s, {"kind": "fields_all", "level": lowest + 1}, out, 0)
	# Depo: dolmak üzere olan kaynağın deposu.
	var ratio := float(config.get("storage_ratio", 1.0))
	for res_id in db.resource_ids:
		if s.resources[res_id] >= ratio * Economy.capacity(db, s, res_id) - 0.5:
			for b in db.buildings_with_effect("storage"):
				if res_id in (b.effects["storage"]["resources"] as Array):
					_plan_need(db, s, {"kind": "building", "id": b.id, "level": s.building_level(b.id) + 1}, out, 0)
	# Odağın binaları sırayla (Konak dışındakiler köyün Konak seviyesine kadar).
	var konak_level := 0
	for b in db.buildings_with_effect("construction_time_factor"):
		konak_level = maxi(konak_level, s.building_level(b.id))
	for id: String in mode.get("buildings", []):
		var b := db.buildings[id]
		var cap := b.max_level if b.has_effect("construction_time_factor") else mini(b.max_level, konak_level)
		if s.building_level(id) < cap:
			_plan_need(db, s, {"kind": "building", "id": id, "level": cap}, out, 0)
		if not str(out["village"]).is_empty():
			break
	return out


# --- Rehber ---

## Rehber sırasındaki ilk uygun işler: {"village": bina kimliği ("" = yok), "field": alan sırası (-1 = yok)}.
static func guide_job(db: GameDb, s: GameStateData) -> Dictionary:
	var out := {"village": "", "field": -1}
	for quest in db.quests:
		if Quests.is_claimed(s, quest.id):
			continue
		var needs := quest_needs(db, quest)
		if needs.is_empty() or Quests.is_complete(db, s, quest):
			continue
		for need: Dictionary in needs:
			_plan_need(db, s, need, out, 0)
		if not str(out["village"]).is_empty() and int(out["field"]) >= 0:
			break
	return out


## Görevin köyde inşaatla karşılanan hedefleri: {"kind": "building", "id", "level"} | {"kind": "field", "type",
## "level", "all"} | {"kind": "fields_all", "level"}. İnşaatla ilgisi yoksa boş.
static func quest_needs(db: GameDb, quest: QuestDef) -> Array[Dictionary]:
	var c := quest.condition
	var needs: Array[Dictionary] = []
	match str(c.get("type", "")):
		"building_level":
			needs.append({"kind": "building", "id": str(c["building"]), "level": int(c["level"])})
		"field_level":
			needs.append({"kind": "field", "type": str(c["field_type"]), "level": int(c["level"]),
					"all": c["count"] == "all"})
		"fields_all":
			needs.append({"kind": "fields_all", "level": int(c["level"])})
		"unit_total":
			_unit_needs(db, str(c["unit"]), needs)
		"flag":
			match str(c["flag"]):
				"scouted":
					_unit_needs(db, _unit_with(db, "scout"), needs)
				"traded":
					_effect_need(db, "trade_rate", 1, needs)
		"counter":
			match str(c["counter"]):
				"scouts":
					_unit_needs(db, _unit_with(db, "scout"), needs)
				"trades":
					_effect_need(db, "trade_rate", 1, needs)
		"trades":
			_effect_need(db, "trade_rate", 1, needs)
		"research_level":
			_effect_need(db, "unit_upgrades", int(c["level"]), needs)
		"tree_total":
			_effect_need(db, "research_tree", 1, needs)
		"blessing_level":
			_effect_need(db, "blessings", int(c["level"]), needs)
		"blessing_total":
			_effect_need(db, "blessings", 1, needs)
		"annexed":
			_slot_need(db, "annex_levels_per_slot", int(c["count"]), needs)
		"vassals":
			_slot_need(db, "vassal_levels_per_slot", int(c["count"]), needs)
		"villages":
			if int(c["count"]) > 1:
				_unit_needs(db, _unit_with(db, "settler"), needs)
		"regions":
			_unit_needs(db, _unit_with(db, "conqueror"), needs)
	return needs


static func _unit_needs(db: GameDb, unit_id: String, needs: Array[Dictionary]) -> void:
	if unit_id.is_empty():
		return
	var requires := db.units[unit_id].requires
	for building_id: String in requires:
		needs.append({"kind": "building", "id": building_id, "level": requires[building_id]})


static func _unit_with(db: GameDb, flag: String) -> String:
	for unit_id in db.unit_ids:
		var unit := db.units[unit_id]
		if (flag == "scout" and unit.scout) or (flag == "settler" and unit.settler) \
				or (flag == "conqueror" and unit.conqueror):
			return unit_id
	return ""


static func _effect_need(db: GameDb, effect: String, level: int, needs: Array[Dictionary]) -> void:
	var found := db.buildings_with_effect(effect)
	if not found.is_empty():
		needs.append({"kind": "building", "id": found[0].id, "level": level})


static func _slot_need(db: GameDb, effect: String, count: int, needs: Array[Dictionary]) -> void:
	var found := db.buildings_with_effect(effect)
	if not found.is_empty():
		needs.append({"kind": "building", "id": found[0].id, "level": count * int(found[0].effects[effect])})


## Bir hedefi yuvalara dağıtır: yapılabilen iş boş yuvaya yazılır; gereksinim ve depo eksikleri önce gelir.
static func _plan_need(db: GameDb, s: GameStateData, need: Dictionary, out: Dictionary, depth: int) -> void:
	if depth > 6:
		return
	match str(need["kind"]):
		"building":
			var id := str(need["id"])
			if not db.buildings.has(id) or s.building_level(id) >= mini(int(need["level"]), db.buildings[id].max_level):
				return
			if db.buildings[id].has_effect("defense") and Towns.wall_from_elsewhere(db, s) > s.building_level(id):
				return   # kasabadaki daha yüksek Sur bu köyü de korur
			match _building_status(db, s, id):
				Construction.FAIL_REQUIREMENTS:
					var unmet := Construction.unmet_requirements(db, s, id)
					for req: String in unmet:
						_plan_need(db, s, {"kind": "building", "id": req, "level": unmet[req]}, out, depth + 1)
					var unmet_fields := Construction.unmet_field_requirements(db, s, id)
					for type_id: String in unmet_fields:
						_plan_need(db, s, {"kind": "field", "type": type_id, "level": unmet_fields[type_id], "all": false},
								out, depth + 1)
				Construction.FAIL_CAPACITY:
					_storage_need(db, s, Construction.building_cost(db, s, id), out, depth)
				Construction.RESULT_OK, Construction.FAIL_RESOURCES:
					if str(out["village"]).is_empty():
						out["village"] = id
		"field", "fields_all":
			var index := _field_target(db, s, need)
			if index < 0:
				return
			if _field_status(db, s, index) == Construction.FAIL_CAPACITY:
				_storage_need(db, s, Construction.field_cost(db, s, index), out, depth)
			elif int(out["field"]) < 0:
				out["field"] = index


## Bedeli depoya sığmayan kaynağın deposunu bir seviye ister.
static func _storage_need(db: GameDb, s: GameStateData, cost: Dictionary[String, int], out: Dictionary,
		depth: int) -> void:
	for res_id: String in cost:
		if cost[res_id] <= Economy.capacity(db, s, res_id):
			continue
		for b in db.buildings_with_effect("storage"):
			if res_id in (b.effects["storage"]["resources"] as Array):
				_plan_need(db, s, {"kind": "building", "id": b.id, "level": s.building_level(b.id) + 1}, out, depth + 1)
				return


## Hedefe en yakın alan: "en az bir" ise hedefin altındaki en yüksek seviyeli, "hepsi" ise en düşük seviyeli
## (eşitlikte en ucuz). Hedefe ulaşıldıysa -1.
static func _field_target(db: GameDb, s: GameStateData, need: Dictionary) -> int:
	var level := int(need["level"])
	var any_type: bool = need["kind"] == "fields_all"
	var want_highest: bool = not any_type and not bool(need["all"])
	var best := -1
	for i in s.field_levels.size():
		if not any_type and db.fields.layout[i] != need["type"]:
			continue
		if want_highest and s.field_levels[i] >= level:
			return -1   # "en az bir" zaten karşılandı
		if s.field_levels[i] >= level or s.field_levels[i] >= db.fields.max_level:
			continue
		if best < 0:
			best = i
			continue
		var better: bool = s.field_levels[i] > s.field_levels[best] if want_highest \
				else s.field_levels[i] < s.field_levels[best]
		var tie: bool = s.field_levels[i] == s.field_levels[best] \
				and _sum(Construction.field_cost(db, s, i)) < _sum(Construction.field_cost(db, s, best))
		if better or tie:
			best = i
	return best


## İnşaat kuyruğuna bakmadan binanın durumu (yuva doluyken de vali sıradaki işi bilsin).
static func _building_status(db: GameDb, s: GameStateData, building_id: String) -> String:
	if s.building_level(building_id) >= db.buildings[building_id].max_level:
		return Construction.FAIL_MAX_LEVEL
	if db.buildings[building_id].capital_only and not s.village.capital:
		return Construction.FAIL_CAPITAL_ONLY
	if not Construction.requirements_met(db, s, building_id):
		return Construction.FAIL_REQUIREMENTS
	return Construction._check_cost(db, s, Construction.building_cost(db, s, building_id))


static func _field_status(db: GameDb, s: GameStateData, index: int) -> String:
	if s.field_levels[index] >= db.fields.max_level:
		return Construction.FAIL_MAX_LEVEL
	return Construction._check_cost(db, s, Construction.field_cost(db, s, index))


## Net tahıl saatte crop_margin_per_hour × hızın altında mı.
static func _crop_tight(db: GameDb, s: GameStateData) -> bool:
	return Economy.net_per_hour(db, s)[db.balance.upkeep_resource] / maxf(s.speed, 0.001) \
			< float(rules(db)["crop_margin_per_hour"])


## Bir kaynak deposunun `ratio`suna (varsayılan storage_full_ratio) dolmuş mu.
static func _storage_urgent(db: GameDb, s: GameStateData, ratio: float = -1.0) -> bool:
	if ratio < 0.0:
		ratio = float(rules(db)["storage_full_ratio"])
	for res_id in db.resource_ids:
		if s.resources[res_id] >= ratio * Economy.capacity(db, s, res_id) - 0.5:
			return true
	return false


static func _pick_field(db: GameDb, s: GameStateData, lead: float = -1.0) -> int:
	var r := rules(db)
	if lead < 0.0:
		lead = float(r["crop_field_priority"])
	var crop_tight := _crop_tight(db, s)
	var best := -1
	var best_key := Vector2(INF, INF)
	for i in s.field_levels.size():
		if s.field_levels[i] >= db.fields.max_level:
			continue
		var is_crop := Construction.field_type(db, i).resource == db.balance.upkeep_resource
		# Öküzü yetmeyen tarla sona kalır (öbür araziler önce; hepsi beklerse vali öküzü bekler).
		var no_oxen := 0.0 if Livestock.can_pay(s, Livestock.field_oxen(db, s, i)) else 100.0
		var key := Vector2(s.field_levels[i] - (lead if crop_tight and is_crop else 0.0) + no_oxen,
				_sum(Construction.field_cost(db, s, i)))
		if key < best_key:
			best_key = key
			best = i
	return best


static func _pick_building(db: GameDb, s: GameStateData) -> String:
	var r := rules(db)
	var urgent := false
	for res_id in db.resource_ids:
		if s.resources[res_id] >= float(r["storage_full_ratio"]) * Economy.capacity(db, s, res_id):
			urgent = true
	var field := _pick_field(db, s)
	if field >= 0 and _field_status(db, s, field) == Construction.FAIL_CAPACITY:
		urgent = true
	var best := ""
	var best_score := INF
	for building_id in db.building_ids:
		var result := _building_status(db, s, building_id)
		if result != Construction.RESULT_OK and result != Construction.FAIL_RESOURCES:
			continue
		var b := db.buildings[building_id]
		if b.has_effect("defense") and Towns.wall_from_elsewhere(db, s) > s.building_level(building_id):
			continue   # kasabadaki daha yüksek Sur bu köyü de korur
		var score := _sum(Construction.building_cost(db, s, building_id))
		if b.has_effect("construction_time_factor"):
			score *= float(r["konak_weight"])
		if b.has_effect("storage"):
			score *= float(r["storage_urgent_weight"]) if urgent else float(r["storage_weight"])
		if score < best_score:
			best_score = score
			best = building_id
	return best


static func _sum(cost: Dictionary[String, int]) -> float:
	var total := 0.0
	for k: String in cost:
		total += cost[k]
	return total
