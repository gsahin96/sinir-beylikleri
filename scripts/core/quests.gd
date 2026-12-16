class_name Quests
extends RefCounted
## Görevler: koşul kontrolü ve ödül alma. Saf fonksiyonlar. Koşullar data/quests.json'dan.

const RESULT_OK := ""
const FAIL_UNKNOWN := "unknown"
const FAIL_ALREADY_CLAIMED := "already_claimed"
const FAIL_INCOMPLETE := "incomplete"
## Zincirdeki önceki adımın ödülü alınmadı (görev henüz görünmüyor).
const FAIL_LOCKED := "locked"
const COUNTER_CAMPS := "camps_won"
const COUNTER_SCOUTS := "scouts"
const COUNTER_RAIDS := "raids_repelled"
## Hamamda iyileşen asker sayısı (gösterim; görev koşulu değil).
const COUNTER_HEALED := "healed"
const COUNTER_HERO_CAMPS := "hero_camps"
## Tabakhane'de yapılan eşya ve Aşhane'de pişen yemek sayısı (Workshop).
const COUNTER_CRAFTED := "crafted"
const COUNTER_COOKED := "cooked"
## İşaret görevleri sayaç zincirinin ilk adımıdır (ör. "ilk oba" → 3 → 10 oba): işaret → sayaç.
const FLAG_COUNTERS := {"camp_won": "camps_won", "scouted": "scouts", "raid_repelled": "raids_repelled",
		"traded": "trades", "adventure_done": "adventures", "hero_camp_won": "hero_camps"}


static func find(db: GameDb, quest_id: String) -> QuestDef:
	for quest in db.quests:
		if quest.id == quest_id:
			return quest
	return null


## Bina/arazi koşulları herhangi bir köyde sağlanınca tamamdır; birlikler tüm köylerden ve seferlerden sayılır.
static func is_complete(db: GameDb, s: GameStateData, quest: QuestDef) -> bool:
	var c := quest.condition
	if str(c.get("type", "")) in ["field_level", "building_level", "fields_all"]:
		var previous := s.village
		var done := false
		for v in s.villages:
			s.use_village(v)
			if _village_condition(db, s, c):
				done = true
				break
		s.use_village(previous)
		return done
	match str(c.get("type", "")):
		"field_level":
			var matching := 0
			var reached := 0
			for i in s.field_levels.size():
				if db.fields.layout[i] == c["field_type"]:
					matching += 1
					if s.field_levels[i] >= int(c["level"]):
						reached += 1
			return reached > 0 if c["count"] == "any" else (matching > 0 and reached == matching)
		"building_level":
			return s.building_level(c["building"]) >= int(c["level"])
		"unit_total":
			return unit_total(db, s, c["unit"]) >= int(c["count"])
		"flag":
			return s.flags.get(c["flag"], false)
		"annexed":
			return World.annexed_total(s) >= int(c["count"])
		"title":
			return Titles.has(db, s, c["title"])
		"villages":
			return s.villages.size() >= int(c["count"])
		"regions":
			return Titles.regions_held(s) >= int(c["count"])
		"governor":
			for v in s.villages:
				if v.governor:
					return true
			return false
		"hero_level":
			return Hero.level(db, s) >= int(c["level"])
		"research_level":
			for unit_id: String in s.unit_levels:
				if s.unit_levels[unit_id] >= int(c["level"]):
					return true
			return false
		"vassals":
			return own_vassals(s) >= int(c["count"])
		"tree_total":
			var total := 0
			for node_id: String in s.tree_levels:
				total += s.tree_levels[node_id]
			return total >= int(c["count"])
		"blessing_level":
			for v in s.villages:
				for blessing: String in v.blessing_levels:
					if Blessings.level_in(db, v, blessing) >= int(c["level"]):
						return true
			return false
		"blessing_total":
			return blessing_total(db, s) >= int(c["count"])
		"hero_named":
			return s.hero_name != db.hero.name
		"hero_points":
			var spent := 0
			for key: String in s.hero_points:
				spent += s.hero_points[key]
			return spent >= int(c["count"])
		"adventures":
			return int(s.counters.get(Adventures.COUNTER, 0)) >= int(c["count"])
		"trades":
			return int(s.counters.get(Market.COUNTER, 0)) >= int(c["count"])
		"counter":
			return int(s.counters.get(str(c["counter"]), 0)) >= int(c["count"])
		"population":
			return Titles.total_population(db, s) >= int(c["count"])
		"vp":
			return Victory.player_vp(s) >= float(c["count"])
	return false


## Bağlam oyuncusunun köylerine bağlı tabi beylik sayısı.
static func own_vassals(s: GameStateData) -> int:
	var own: Dictionary = {}
	for v in s.villages:
		own[v.id] = true
	var n := 0
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and site.vassal and own.has(site.owner_village):
			n += 1
	return n


## Rehberin gösterdiği görev: ödülü alınmamış ilk görev (hepsi alındıysa null).
static func current(db: GameDb, s: GameStateData) -> QuestDef:
	for quest in db.quests:
		if not is_claimed(s, quest.id) and is_available(db, s, quest):
			return quest
	return null


## Görev zinciri: aynı binanın / birliğin / arazi türünün / sayacın görevleri eşikleri sırasıyla açılır
## (Depo kur → Depo 3 → Depo 5 → Depo 8). Zincirsiz görevde "".
static func chain_key(db: GameDb, quest: QuestDef) -> String:
	var c := quest.condition
	var type := str(c.get("type", ""))
	match type:
		"building_level":
			return "building:" + str(c["building"])
		"field_level":
			return "field:%s:%s" % [c["field_type"], c["count"]]
		"unit_total":
			return "unit:" + str(c["unit"])
		"hero_level", "research_level", "fields_all", "annexed", "villages", "regions", "vassals", "hero_points", "title", \
				"population", "vp", "tree_total", "blessing_level", "blessing_total":
			return type
		"adventures", "trades":
			return "counter:" + type
		"counter":
			return "counter:" + str(c["counter"])
		"flag":
			var counter: String = FLAG_COUNTERS.get(str(c["flag"]), "")
			return "counter:" + counter if not counter.is_empty() else ""
	return ""


## Zincirdeki eşik (seviye, adet veya unvan sırası).
static func chain_threshold(db: GameDb, quest: QuestDef) -> int:
	var c := quest.condition
	if c.has("level"):
		return int(c["level"])
	if str(c.get("type", "")) == "title":
		return db.titles.rank_of(str(c["title"]))
	if str(c.get("type", "")) == "flag":
		return 1   # işaret = sayacın ilk adımı
	return int(c.get("count", 0)) if str(c.get("count", "")).is_valid_int() else 0


## Görev görünür mü: zincirdeki daha düşük eşikli adımların hepsinin ödülü alınmış olmalı.
static func is_available(db: GameDb, s: GameStateData, quest: QuestDef) -> bool:
	var chains := _chains(db)
	var key: String = chains["key"].get(quest.id, "")
	if key.is_empty():
		return true
	var threshold: int = chains["threshold"][quest.id]
	for other: QuestDef in chains["members"][key]:
		if other != quest and int(chains["threshold"][other.id]) < threshold and not is_claimed(s, other.id):
			return false
	return true


## Zincir bilgisi önbelleği (veri değişmez; her görev için anahtar/eşiği her çağrıda metinle yeniden üretmek rozet
## yenilemesini 202 görevde ~25 ms yapıyordu, ×200 hızda saniyede 4 kez takılma).
static var _chain_db: GameDb = null
static var _chain_count := -1
static var _chain_cache := {}


static func _chains(db: GameDb) -> Dictionary:
	if db == _chain_db and db.quests.size() == _chain_count:
		return _chain_cache
	var keys := {}
	var thresholds := {}
	var members := {}
	for quest in db.quests:
		var key := chain_key(db, quest)
		if key.is_empty():
			continue
		keys[quest.id] = key
		thresholds[quest.id] = chain_threshold(db, quest)
		if not members.has(key):
			members[key] = []
		(members[key] as Array).append(quest)
	_chain_db = db
	_chain_count = db.quests.size()
	_chain_cache = {"key": keys, "threshold": thresholds, "members": members}
	return _chain_cache


## Görevin listedeki sırası (1'den başlar; yoksa 0).
static func number(db: GameDb, quest: QuestDef) -> int:
	return db.quests.find(quest) + 1


## Bağlam köyünde bina/arazi koşulu.
static func _village_condition(db: GameDb, s: GameStateData, c: Dictionary) -> bool:
	match str(c.get("type", "")):
		"field_level":
			var matching := 0
			var reached := 0
			for i in s.field_levels.size():
				if db.fields.layout[i] == c["field_type"]:
					matching += 1
					if s.field_levels[i] >= int(c["level"]):
						reached += 1
			return reached > 0 if c["count"] == "any" else (matching > 0 and reached == matching)
		"building_level":
			return s.building_level(c["building"]) >= int(c["level"])
		"fields_all":
			for level in s.field_levels:
				if level < int(c["level"]):
					return false
			return true
	return false


## Tüm köylerdeki ve seferdeki toplam birlik. Görevler birimi rolüyle tanır (rol = varsayılan medeniyetteki
## kimlik): Roma oyuncusunda "mizrakci" Triarius'u sayar.
static func unit_total(db: GameDb, s: GameStateData, role: String) -> int:
	var total := 0
	for v in s.villages:
		total += Civilizations.role_count(db, v.troops, role)
	for move in s.moves:
		total += Civilizations.role_count(db, move.troops, role)
	return total


static func is_claimed(s: GameStateData, quest_id: String) -> bool:
	return s.quests_claimed.get(quest_id, false)


## Tamamlanmış ama ödülü alınmamış görev sayısı (sekme rozeti).
static func claimable_count(db: GameDb, s: GameStateData) -> int:
	var n := 0
	for quest in db.quests:
		if not is_claimed(s, quest.id) and is_available(db, s, quest) and is_complete(db, s, quest):
			n += 1
	return n


static func check_claim(db: GameDb, s: GameStateData, quest_id: String) -> String:
	var quest := find(db, quest_id)
	if quest == null:
		return FAIL_UNKNOWN
	if is_claimed(s, quest_id):
		return FAIL_ALREADY_CLAIMED
	if not is_available(db, s, quest):
		return FAIL_LOCKED
	if not is_complete(db, s, quest):
		return FAIL_INCOMPLETE
	return RESULT_OK


## Ödülü verir (kapasiteyle sınırlı). Sonuç: {"result": kod, "lost": depoya sığmayan toplam}
static func claim(db: GameDb, s: GameStateData, quest_id: String) -> Dictionary:
	var result := check_claim(db, s, quest_id)
	if result != RESULT_OK:
		return {"result": result, "lost": 0.0}
	var quest := find(db, quest_id)
	var reward: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		reward[res_id] = quest.reward_each
	s.quests_claimed[quest_id] = true
	return {"result": RESULT_OK, "lost": Economy.gain(db, s, reward)}


## Bağlam oyuncusunun görev sayacını bir artırır.
static func count(s: GameStateData, counter: String, amount: int = 1) -> void:
	if amount > 0:
		s.counters[counter] = int(s.counters.get(counter, 0)) + amount


## İbadethane güçlendirmelerinin tüm köylerdeki seviyelerinin toplamı (bina seviyesiyle sınırlı).
static func blessing_total(db: GameDb, s: GameStateData) -> int:
	var total := 0
	for v in s.villages:
		for blessing: String in v.blessing_levels:
			total += Blessings.level_in(db, v, blessing)
	return total
