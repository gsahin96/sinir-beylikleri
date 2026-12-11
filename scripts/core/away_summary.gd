class_name AwaySummary
extends RefCounted
## "Sen yokken neler oldu?" (Görkem'in isteği, 2026-12-11): oyun açılırken çevrimdışı ilerlemeden önce bağlam
## oyuncusunun durumunun kısa bir kopyası alınır (`snapshot`), ilerlemeden sonra olaylarla birlikte karşılaştırılıp
## özet çıkarılır (`build`). Saf veri; metni UiText.away_summary_sections yazar, pencere AwaySummaryWindow gösterir.


## İlerlemeden önceki durum: köylerin bina/arazi seviyeleri, kahramanın seviyesi, unvan, en büyük rapor kimliği.
static func snapshot(db: GameDb, s: GameStateData) -> Dictionary:
	var villages := {}
	for v in s.villages:
		villages[v.id] = {"buildings": v.building_levels.duplicate(), "fields": v.field_levels.duplicate()}
	var last_report := 0
	for r: Dictionary in s.reports:
		last_report = maxi(last_report, int(r.get("id", 0)))
	return {"villages": villages, "hero_level": Hero.level(db, s), "title_rank": s.title_rank,
			"last_report": last_report, "village_ids": s.villages.map(func(v: VillageState) -> int: return v.id)}


## Özet (boşsa hiçbir şey olmamış sayılır, bkz. is_empty):
##   away: saniye
##   buildings: [{village, village_name, building, from, to}]   (yeni köyler hariç)
##   fields: [{village, village_name, field_type, count, highest}]   (yükselen alan sayısı, ulaşılan en yüksek seviye)
##   trained: {birim: adet}, deserted: {birim: adet}
##   research: [{unit, level}], tree: [{node, level}], blessings: [{village_name, blessing, level}], rulers: [kimlik]
##   new_villages: [ad], title_rank: yeni unvan sırası veya -1, hero: {from, to} veya {}
##   reports: {"defense_won", "defense_lost", "attack_won", "attack_lost", "scouts", "adventures": adet}
##   governor_started: valinin başlattığı inşaat sayısı
static func build(db: GameDb, s: GameStateData, before: Dictionary, events: Array[Dictionary], away: float) -> Dictionary:
	var me := s.player.id
	var result := {"away": away, "buildings": [], "fields": [], "trained": {}, "deserted": {}, "research": [],
			"tree": [], "blessings": [], "rulers": [], "new_villages": [], "title_rank": -1, "hero": {},
			"reports": {"defense_won": 0, "defense_lost": 0, "attack_won": 0, "attack_lost": 0, "scouts": 0,
			"adventures": 0}, "governor_started": 0}
	var old_villages: Dictionary = before.get("villages", {})
	for v in s.villages:
		if not old_villages.has(v.id):
			result["new_villages"].append(v.name)
			continue
		var old: Dictionary = old_villages[v.id]
		var old_buildings: Dictionary = old["buildings"]
		for id: String in db.building_ids:
			var from := int(old_buildings.get(id, 0))
			var to := int(v.building_levels.get(id, 0))
			if to > from:
				result["buildings"].append({"village": v.id, "village_name": v.name, "building": id, "from": from, "to": to})
		var old_fields: Array = old["fields"]
		var by_type := {}
		for i in mini(old_fields.size(), v.field_levels.size()):
			if v.field_levels[i] > int(old_fields[i]):
				var type_id: String = db.fields.layout[i]
				var entry: Dictionary = by_type.get(type_id, {"count": 0, "highest": 0})
				entry["count"] += 1
				entry["highest"] = maxi(int(entry["highest"]), v.field_levels[i])
				by_type[type_id] = entry
		for type_id: String in db.fields.type_ids:
			if by_type.has(type_id):
				result["fields"].append({"village": v.id, "village_name": v.name, "field_type": type_id,
						"count": by_type[type_id]["count"], "highest": by_type[type_id]["highest"]})
	for e: Dictionary in events:
		if int(e.get("player", me)) != me:
			continue
		match str(e["type"]):
			Simulation.EVENT_UNIT_TRAINED:
				_add(result["trained"], str(e["unit_id"]))
			Simulation.EVENT_DESERTION:
				_add(result["deserted"], str(e["unit_id"]))
			Simulation.EVENT_RESEARCH_FINISHED:
				var job: ResearchJob = e["job"]
				result["research"].append({"unit": job.unit_id, "level": job.to_level})
			Simulation.EVENT_TREE_FINISHED:
				var tree_job: TreeJob = e["job"]
				result["tree"].append({"node": tree_job.node_id, "level": tree_job.to_level})
			Simulation.EVENT_BLESSING_FINISHED:
				var blessing_job: BlessingJob = e["job"]
				var village := s.village_by_id(int(e.get("village", -1)))
				result["blessings"].append({"village_name": village.name if village != null else "",
						"blessing": blessing_job.blessing, "level": blessing_job.to_level})
			Simulation.EVENT_RULER:
				var ruler_job: RulerJob = e["job"]
				result["rulers"].append(ruler_job.ruler_id)
			Simulation.EVENT_GOVERNOR:
				if str(e["result"].get("kind", "")) == "started":
					result["governor_started"] += 1
	if s.title_rank > int(before.get("title_rank", s.title_rank)):
		result["title_rank"] = s.title_rank
	var hero_level := Hero.level(db, s)
	if hero_level > int(before.get("hero_level", hero_level)):
		result["hero"] = {"from": int(before["hero_level"]), "to": hero_level}
	var last_report := int(before.get("last_report", 0))
	var counts: Dictionary = result["reports"]
	for r: Dictionary in s.reports:
		if int(r.get("id", 0)) <= last_report or r.get("support_copy", false) or r.get("ally_copy", false):
			continue
		var win := bool(r.get("win", false))
		match str(r.get("kind", "")):
			Expeditions.REPORT_DEFENSE:
				counts["defense_won" if win else "defense_lost"] += 1
			Expeditions.REPORT_ATTACK:
				counts["attack_won" if win else "attack_lost"] += 1
			Expeditions.REPORT_SCOUT:
				counts["scouts"] += 1
			Expeditions.REPORT_ADVENTURE:
				counts["adventures"] += 1
	return result


## Hiçbir şey olmadıysa true (pencere açılmaz).
static func is_empty(summary: Dictionary) -> bool:
	for key: String in ["buildings", "fields", "research", "tree", "blessings", "rulers", "new_villages"]:
		if not (summary.get(key, []) as Array).is_empty():
			return false
	for key: String in ["trained", "deserted"]:
		if not (summary.get(key, {}) as Dictionary).is_empty():
			return false
	for n: int in (summary.get("reports", {}) as Dictionary).values():
		if n > 0:
			return false
	return int(summary.get("title_rank", -1)) < 0 and (summary.get("hero", {}) as Dictionary).is_empty()


static func _add(counts: Dictionary, key: String) -> void:
	counts[key] = int(counts.get(key, 0)) + 1
