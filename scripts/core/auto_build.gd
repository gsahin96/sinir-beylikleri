class_name AutoBuild
extends RefCounted
## Otomatik geliştirme (Görkem'in isteği, 2026-12-06): vali atanmış ve köyde "otomatik geliştir" açıksa, bir inşaat
## yuvasının sırası boşken vali sıradaki işi kendisi seçer (oyuncunun sırası hep önce gelir; bkz. Governor).
## Kurallar tools/tempo_sim.gd'deki ölçülmüş açgözlü oyuncuyla aynı; sayılar governor_plan etkisinin `auto`
## alanında (buildings.json):
##   Arazi: en düşük seviyeli alan (eşitlikte en ucuz); net tahıl saatte crop_margin_per_hour × hız'ın altındaysa
##     tahıl alanları crop_field_priority seviye önde sayılır.
##   Köy: başlayabilecek veya yalnızca kaynak bekleyen binalar arasında ağırlıklı maliyeti en düşük olan
##     (inşaatı hızlandıran bina × konak_weight; depolama × storage_weight, bir kaynak storage_full_ratio'ya
##     dolduysa veya seçilen arazi depoya sığmıyorsa × storage_urgent_weight). Tüm binalar en yüksek seviyeye kadar.
##   Kasabada (Towns) başka bir köyün Sur'u daha yüksekse bu köyde Sur kurulmaz.
## Saf ve belirlenimci: aynı durumda aynı işi seçer; seçim sıraya yazılmaz, her seferinde yeniden hesaplanır.


## Köyde otomatik geliştirme etkin mi (vali atanmış ve açık).
static func is_active(s: GameStateData) -> bool:
	return s.governor and s.village.auto_develop


## governor_plan etkisinin otomatik geliştirme kuralları (yoksa boş).
static func rules(db: GameDb) -> Dictionary:
	var b := Governor.building(db)
	return b.effects["governor_plan"].get("auto", {}) if b != null else {}


## Yuva için otomatik seçilen iş (yoksa null).
static func pick(db: GameDb, s: GameStateData, slot: String) -> PlanItem:
	if not is_active(s) or rules(db).is_empty():
		return null
	if slot == GameStateData.SLOT_FIELD:
		var field := _pick_field(db, s)
		return PlanItem.for_field(field) if field >= 0 else null
	var building_id := _pick_building(db, s)
	return PlanItem.for_building(building_id) if not building_id.is_empty() else null


static func _pick_field(db: GameDb, s: GameStateData) -> int:
	var r := rules(db)
	var crop_tight: bool = Economy.net_per_hour(db, s)[db.balance.upkeep_resource] / maxf(s.speed, 0.001) \
			< float(r["crop_margin_per_hour"])
	var best := -1
	var best_key := Vector2(INF, INF)
	for i in s.field_levels.size():
		if s.field_levels[i] >= db.fields.max_level:
			continue
		var is_crop := Construction.field_type(db, i).resource == db.balance.upkeep_resource
		var key := Vector2(s.field_levels[i] - (float(r["crop_field_priority"]) if crop_tight and is_crop else 0.0),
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
	if field >= 0 and Construction.check_field_upgrade(db, s, field) == Construction.FAIL_CAPACITY:
		urgent = true
	var best := ""
	var best_score := INF
	for building_id in db.building_ids:
		var result := Construction.check_building_upgrade(db, s, building_id)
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
