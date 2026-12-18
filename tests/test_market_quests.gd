extends TestCase
## Pazar takası ve görevler (koşullar, ödül, rozet sayısı, veri doğrulaması).


func test_trade_rate_follows_market_level() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Market.rate(db, s), 0.0, "Pazar yokken takas yok")
	check_eq(Market.check_trade(db, s, "wood", "clay", 100), Market.FAIL_NO_MARKET)
	s.building_levels["pazar"] = 5
	check_approx(Market.rate(db, s), 0.8, 0.0001, "0.6 + 0.04 × 5")
	check_eq(Market.received(db, s, 101), 80, "taban(101 × 0.8)")


func test_trade_moves_resources_and_caps() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["pazar"] = 5
	var outcome := Market.trade(db, s, "wood", "clay", 100)
	check_eq(outcome["result"], Market.RESULT_OK)
	check_eq(s.resources["wood"], 650.0)
	# kil 750 + 80 = 830 > 800 kapasite → 30 kaybolur
	check_eq(s.resources["clay"], 800.0)
	check_eq(outcome["received"], 50)
	check_approx(outcome["lost"], 30.0)


func test_trade_checks() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["pazar"] = 1
	check_eq(Market.check_trade(db, s, "wood", "wood", 10), Market.FAIL_SAME_RESOURCE)
	check_eq(Market.check_trade(db, s, "wood", "clay", 0), Market.FAIL_AMOUNT)
	check_eq(Market.check_trade(db, s, "wood", "clay", 751), Market.FAIL_NOT_ENOUGH)
	check_eq(Market.check_trade(db, s, "wood", "clay", 1), Market.FAIL_NOTHING_RECEIVED, "1 × 0,64 → 0: kaynak yanmaz")
	check_eq(Market.check_trade(db, s, "wood", "clay", 750), Market.RESULT_OK)


func test_quests_loaded_in_order() -> void:
	var db := real_db()
	check_eq(db.quests.size(), 224, "prototipin 10 görevi + sonradan eklenen zincir görevleri + Medrese + Cami + Saray + araştırma + Kuşatma Atölyesi + Ağıl + Tabakhane + Aşhane")
	check_eq(db.quests[0].id, "q59", "rehber en kolaydan başlar (Bey'in adı)")
	check_eq(Quests.find(db, "q10").reward_each, 800)
	# 2026-12-16 gece: tarla yükseltmesi öküz istediğinden Nüfus 1600 (q162) Zafer Puanı 100'ün ardına geçti.
	check_eq(db.quests[db.quests.size() - 1].id, "q162", "en zor görev en sonda (Nüfus 1600)")
	var ids := {}
	for quest in db.quests:
		check(not ids.has(quest.id), "kimlik tekil: %s" % quest.id)
		ids[quest.id] = true


func test_late_game_quest_conditions() -> void:
	var db := real_db()
	var s := new_state()
	var zaim := Quests.find(db, "q11")
	var second := Quests.find(db, "q13")
	var region := Quests.find(db, "q16")
	check(not Quests.is_complete(db, s, zaim))
	s.title_rank = db.titles.rank_of("zaim")
	check(Quests.is_complete(db, s, zaim), "unvan koşulu")
	check(not Quests.is_complete(db, s, second))
	s.villages.append(VillageState.create(db, 2, 4, 4, false))
	check(Quests.is_complete(db, s, second), "köy sayısı koşulu")
	check(not Quests.is_complete(db, s, region))
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	site.x = -5
	site.y = 0
	site.level = 1
	s.sites[site.key()] = site
	Victory.ensure_regions(db, s)
	Rivals.conquer(db, s, site)
	Victory.refresh(db, s)
	check(Quests.is_complete(db, s, region), "bölge koşulu")


func test_current_quest_is_first_unclaimed() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Quests.current(db, s).id, db.quests[0].id)
	check_eq(Quests.number(db, Quests.current(db, s)), 1)
	s.quests_claimed[db.quests[0].id] = true
	check_eq(Quests.current(db, s).id, db.quests[1].id)
	for quest in db.quests:
		s.quests_claimed[quest.id] = true
	check(Quests.current(db, s) == null, "hepsi alındıysa rehber yok")


func test_guide_hidden_is_saved() -> void:
	var db := real_db()
	var s := new_state()
	s.guide_hidden = true
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check(loaded.guide_hidden)
	var old := flatten_players(SaveCodec.encode(s))
	old["version"] = 18
	old.erase("guide")
	loaded = SaveCodec.decode(db, old, 1000.0, warnings)
	check(not loaded.guide_hidden, "eski kayıtta rehber görünür")
	check(SaveCodec.CURRENT_VERSION >= 19, "v19 veya sonrası")


func test_field_quests_any_and_all() -> void:
	var db := real_db()
	var s := new_state()
	var q1 := Quests.find(db, "q1")
	var q2 := Quests.find(db, "q2")
	check(not Quests.is_complete(db, s, q1))
	s.field_levels[0] = 1  # ilk alan Ormanlık
	check(Quests.is_complete(db, s, q1), "bir Ormanlık yeter")
	var crops: Array[int] = []
	for i in s.field_levels.size():
		if db.fields.layout[i] == "crop":
			crops.append(i)
	for i in crops.size() - 1:
		s.field_levels[crops[i]] = 1
	check(not Quests.is_complete(db, s, q2), "altı tarladan biri eksik")
	s.field_levels[crops.back()] = 1
	check(Quests.is_complete(db, s, q2))


func test_claim_gives_reward_once() -> void:
	var db := real_db()
	var s := new_state()
	s.resources = {"wood": 100.0, "clay": 100.0, "iron": 100.0, "crop": 780.0}
	check_eq(Quests.claim(db, s, "q3")["result"], Quests.FAIL_INCOMPLETE)
	s.building_levels["depo"] = 1
	check_eq(Quests.claimable_count(db, s), 1)
	var outcome := Quests.claim(db, s, "q3")
	check_eq(outcome["result"], Quests.RESULT_OK)
	check_eq(s.resources["wood"], 250.0)
	check_eq(s.resources["crop"], 800.0, "kapasiteyle sınırlı")
	check_approx(outcome["lost"], 130.0)
	check_eq(Quests.claim(db, s, "q3")["result"], Quests.FAIL_ALREADY_CLAIMED)
	check_eq(Quests.claimable_count(db, s), 0)
	check_eq(Quests.claim(db, s, "q_yok")["result"], Quests.FAIL_UNKNOWN)


func test_unit_flag_and_annex_quests() -> void:
	var db := real_db()
	var s := new_state()
	s.troops["mizrakci"] = 3
	var move := Expedition.new()
	move.troops = {"mizrakci": 2}
	s.moves.append(move)
	check(Quests.is_complete(db, s, Quests.find(db, "q6")), "seferdekiler de sayılır (3 + 2)")
	check(not Quests.is_complete(db, s, Quests.find(db, "q7")))
	s.flags["scouted"] = true
	check(Quests.is_complete(db, s, Quests.find(db, "q7")))
	var oasis := MapSite.new()
	oasis.kind = MapSite.KIND_OASIS
	oasis.annexed = true
	s.sites = {"1,1": oasis}
	check(Quests.is_complete(db, s, Quests.find(db, "q10")))


func test_quest_data_is_validated() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	var list: Array = files["quests"]["quests"]
	var depo := -1   # ilk bina görevi (kimlikle bulunur; sıra yeni görevlerle değişebilir)
	for i in list.size():
		if list[i]["id"] == "q3":
			depo = i
	list[depo]["condition"]["building"] = "kale"
	list[depo + 1]["condition"]["type"] = "gizem"
	list[depo + 2]["id"] = "q1"
	list[depo + 3]["category"] = "sihir"
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["quests.json", "quests[%d].condition.building" % depo, "'kale'"])
	check_error_contains(db.errors, ["quests[%d].condition.type" % (depo + 1), "bilinmeyen koşul türü"])
	check_error_contains(db.errors, ["quests[%d].id" % (depo + 2), "iki kez"])
	check_error_contains(db.errors, ["quests[%d].category" % (depo + 3), "'sihir'"])


func test_help_seen_new_game_and_old_saves() -> void:
	var db := real_db()
	var s := new_state()
	check(not s.help_seen, "yeni oyunda yardım henüz görülmedi")
	s.help_seen = true
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check(loaded.help_seen)
	var old := flatten_players(SaveCodec.encode(new_state()))
	old["version"] = 18
	old.erase("guide")
	loaded = SaveCodec.decode(db, old, 1000.0, warnings)
	check(loaded.help_seen, "rehberden önceki kayıtta yardım kendiliğinden açılmaz")


func test_new_condition_types() -> void:
	var db := real_db()
	var s := new_state()
	var governor := Quests.find(db, "q20")
	check(not Quests.is_complete(db, s, governor))
	s.village.governor = true
	check(Quests.is_complete(db, s, governor), "vali atandı")
	var hero := Quests.find(db, "q31")
	check(not Quests.is_complete(db, s, hero))
	s.hero_xp = Hero.xp_for_level(db, 5)
	check_eq(Hero.level(db, s), 5)
	check(Quests.is_complete(db, s, hero), "kahraman seviye 5")
	var research := Quests.find(db, "q36")
	check(not Quests.is_complete(db, s, research))
	s.unit_levels["kilic"] = 1
	check(Quests.is_complete(db, s, research), "donanım 1")
	var vassal := Quests.find(db, "q37")
	check(not Quests.is_complete(db, s, vassal))
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	site.x = 4
	site.y = 4
	site.vassal = true
	site.owner_village = s.village.id
	s.sites = {site.key(): site}
	check(Quests.is_complete(db, s, vassal), "tabi beylik")
	site.owner_village = s.village.id + 100
	check(not Quests.is_complete(db, s, vassal), "başkasının tabi beyliği sayılmaz")


func test_trade_sets_quest_flag() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["pazar"] = 1
	var quest := Quests.find(db, "q28")
	check(not Quests.is_complete(db, s, quest))
	check_eq(Market.trade(db, s, "wood", "clay", 100)["result"], Market.RESULT_OK)
	check(Quests.is_complete(db, s, quest), "takas işareti")



## Görkem'in kuralı: her bina ilk kurulduğunda ve 3. seviyede bir görev ödülü verir.
func test_every_building_has_build_and_level3_quests() -> void:
	var db := real_db()
	var s := new_state()
	for building_id in db.building_ids:
		var levels := {}
		for quest in db.quests:
			var c := quest.condition
			if c.get("type") == "building_level" and c.get("building") == building_id:
				levels[int(c["level"])] = true
		if s.building_level(building_id) < 1:
			check(levels.has(1), "%s: ilk kurulum görevi" % building_id)
		if db.buildings[building_id].max_level >= 3:
			check(levels.has(3), "%s: seviye 3 görevi" % building_id)
		if db.buildings[building_id].max_level >= 5:
			check(levels.has(5), "%s: seviye 5 görevi" % building_id)


func test_hero_quests() -> void:
	var db := real_db()
	var s := with_hero(new_state())
	var named := Quests.find(db, "q59")
	check(not Quests.is_complete(db, s, named), "varsayılan ad")
	s.hero_name = "Ertuğrul"
	check(Quests.is_complete(db, s, named), "kahramana ad verildi")
	var points := Quests.find(db, "q60")
	check(not Quests.is_complete(db, s, points))
	s.hero_points[HeroDef.POINT_KEYS[0]] = 1
	check(Quests.is_complete(db, s, points), "ilk puan dağıtıldı")
	var adventures := Quests.find(db, "q62")
	s.counters[Adventures.COUNTER] = 4
	check(not Quests.is_complete(db, s, adventures))
	s.counters[Adventures.COUNTER] = 5
	check(Quests.is_complete(db, s, adventures), "5 macera")
	var text := JSON.stringify(SaveCodec.encode(s))
	var restored := SaveCodec.decode(db, JSON.parse_string(text), s.last, PackedStringArray())
	check_eq(int(restored.counters.get(Adventures.COUNTER, 0)), 5, "sayaç kayda yazılır")
	check(Quests.find(db, "q61").category == "kahraman" and Quests.find(db, "q64").category == "kahraman")


func test_economy_quests() -> void:
	var db := real_db()
	var s := new_state()
	var all5 := Quests.find(db, "q71")
	check(not Quests.is_complete(db, s, all5))
	for i in s.field_levels.size():
		s.field_levels[i] = 5
	check(Quests.is_complete(db, s, all5), "tüm araziler 5")
	s.field_levels[3] = 4
	check(not Quests.is_complete(db, s, all5), "biri eksik")
	s.building_levels["pazar"] = 1
	var trader := Quests.find(db, "q70")
	for i in 9:
		Market.trade(db, s, "wood", "clay", 10)
	check(not Quests.is_complete(db, s, trader), "9 takas")
	Market.trade(db, s, "wood", "clay", 10)
	check_eq(int(s.counters.get(Market.COUNTER, 0)), 10)
	check(Quests.is_complete(db, s, trader), "10 takas")
	check_eq(Quests.find(db, "q69").category, "ekonomi")


func test_quest_chains_unlock_in_order() -> void:
	var db := real_db()
	var s := new_state()
	var build := Quests.find(db, "q3")      # Depo kur
	var level3 := Quests.find(db, "q45")    # Depo 3
	var level5 := Quests.find(db, "q74")    # Depo 5
	s.building_levels["depo"] = 5
	check(Quests.is_available(db, s, build))
	check(not Quests.is_available(db, s, level3), "Depo 3, kurulum ödülü alınmadan görünmez")
	check_eq(Quests.check_claim(db, s, "q45"), Quests.FAIL_LOCKED)
	var before := Quests.claimable_count(db, s)
	s.quests_claimed["q3"] = true
	check(Quests.is_available(db, s, level3), "kurulum alınınca Depo 3 açılır")
	check(not Quests.is_available(db, s, level5))
	s.quests_claimed["q45"] = true
	check(Quests.is_available(db, s, level5), "Depo 3 alınınca Depo 5 açılır")
	check(before >= 1)
	check(Quests.is_available(db, s, Quests.find(db, "q7")), "zincirsiz görev her zaman görünür")
	# Unvanlar sırayla: Alaybeyi, Zaim alınmadan görünmez.
	check(not Quests.is_available(db, s, Quests.find(db, "q14")))
	s.quests_claimed["q11"] = true
	check(Quests.is_available(db, s, Quests.find(db, "q14")))


func test_counter_chains() -> void:
	var db := real_db()
	var s := new_state()
	var first := Quests.find(db, "q8")       # ilk oba (işaret) = sayaç zincirinin ilk adımı
	var three := Quests.find(db, "q104")     # 3 oba
	check_eq(Quests.chain_key(db, first), Quests.chain_key(db, three))
	check(not Quests.is_available(db, s, three), "ilk oba ödülü alınmadan 3 oba görünmez")
	s.quests_claimed["q8"] = true
	check(Quests.is_available(db, s, three))
	check(not Quests.is_complete(db, s, three))
	for i in 3:
		Quests.count(s, Quests.COUNTER_CAMPS)
	check(Quests.is_complete(db, s, three), "3 oba sayıldı")
	# Birlik zinciri: 5 → 10 → 15 Mızrakçı
	s.troops["mizrakci"] = 12
	var ten := Quests.find(db, "q87")
	check(not Quests.is_available(db, s, ten), "5 Mızrakçı ödülü alınmadan 10 görünmez")
	s.quests_claimed["q6"] = true
	check(Quests.is_available(db, s, ten) and Quests.is_complete(db, s, ten))
	# Zincirlerde ödül azalmaz.
	var by_chain := {}
	for quest in db.quests:
		var key := Quests.chain_key(db, quest)
		if key.is_empty():
			continue
		if not by_chain.has(key):
			by_chain[key] = []
		by_chain[key].append(quest)
	for key: String in by_chain:
		var list: Array = by_chain[key]
		list.sort_custom(func(a: QuestDef, b: QuestDef) -> bool:
			return Quests.chain_threshold(db, a) < Quests.chain_threshold(db, b))
		for i in range(1, list.size()):
			check(list[i].reward_each >= list[i - 1].reward_each, "%s: %s ödülü azalmamalı" % [key, list[i].id])


func test_population_vp_and_hero_chains() -> void:
	var db := real_db()
	var s := new_state()
	var pop50: QuestDef = null
	var vp10: QuestDef = null
	var hero2: QuestDef = null
	for quest in db.quests:
		var c := quest.condition
		if c["type"] == "population" and int(c["count"]) == 55:
			pop50 = quest
		if c["type"] == "vp" and int(c["count"]) == 10:
			vp10 = quest
		if c["type"] == "hero_level" and int(c["level"]) == 2:
			hero2 = quest
	check(pop50 != null and vp10 != null and hero2 != null)
	check(not Quests.is_complete(db, s, pop50))
	for i in s.field_levels.size():
		s.field_levels[i] = 3
	check(Quests.is_complete(db, s, pop50), "nüfus 55 ≥ 55")
	check(Quests.is_available(db, s, hero2), "kahraman 2 zincirin ilk adımı")
	check(not Quests.is_available(db, s, Quests.find(db, "q31")), "seviye 5, seviye 2–4 alınmadan görünmez")
	check_eq(Quests.chain_key(db, Quests.find(db, "q61")), "counter:hero_camps", "beyle ganimet sayaç zincirinin ilk adımı")
	Quests.count(s, Quests.COUNTER_HEALED, 3)
	Quests.count(s, Quests.COUNTER_HEALED, 0)
	check_eq(int(s.counters[Quests.COUNTER_HEALED]), 3, "iyileşen sayacı")



## Rehber sırası (dosya sırası) yeni oyuncuyu takmamalı: bina ve birlik görevlerinin bina/arazi gereksinimleri,
## başlangıç seviyeleri ve listede DAHA ÖNCE gelen görevlerle karşılanmış olmalı.
## Rehber en kolaydan en zora dizili (tools/quest_order.gd ile; yeni görev eklenince `-- --write` çalıştır).
func test_guide_is_sorted_by_difficulty() -> void:
	var db := real_db()
	var est: Variant = load("res://tools/quest_difficulty.gd").new(db)
	var days := {}
	for q in db.quests:
		days[q.id] = est.day(q)
	var order: Array = load("res://tools/quest_order.gd").sorted_order(db, days)
	var expected := PackedStringArray()
	for q: QuestDef in order:
		expected.append(q.id)
	var actual := PackedStringArray()
	for q in db.quests:
		actual.append(q.id)
	check_eq(actual, expected, "quests.json sırası: godot --headless --path . -s res://tools/quest_order.gd -- --write")
	check(Quests.number(db, Quests.find(db, "q2")) > 10, "altı tarlanın hepsi seviye 1 erken bir görev değil")


func test_guide_order_respects_requirements() -> void:
	var db := real_db()
	var levels: Dictionary[String, int] = {}
	for building_id in db.building_ids:
		levels[building_id] = db.balance.start_building_levels.get(building_id, 0)
	var fields: Dictionary = {}   # arazi türü → listede ulaşılan en yüksek "en az bir alan" seviyesi
	var problems := PackedStringArray()
	for quest in db.quests:
		var c := quest.condition
		match str(c.get("type", "")):
			"building_level":
				var b: BuildingDef = db.buildings[str(c["building"])]
				for req: String in b.requires:
					if levels.get(req, 0) < b.requires[req]:
						problems.append("%s (%s): %s %d gerekir, önce yalnızca %d" % [quest.id, quest.title, req,
								b.requires[req], levels.get(req, 0)])
				for field_type: String in b.requires_fields:
					if int(fields.get(field_type, 0)) < b.requires_fields[field_type]:
						problems.append("%s (%s): bir %s %d gerekir" % [quest.id, quest.title, field_type,
								b.requires_fields[field_type]])
				levels[b.id] = maxi(levels[b.id], int(c["level"]))
			"unit_total":
				var unit := db.units[str(c["unit"])]
				for req: String in unit.requires:
					if levels.get(req, 0) < unit.requires[req]:
						problems.append("%s (%s): %s %d gerekir, önce yalnızca %d" % [quest.id, quest.title, req,
								unit.requires[req], levels.get(req, 0)])
			"field_level":
				fields[c["field_type"]] = maxi(int(fields.get(c["field_type"], 0)), int(c["level"]))
			"fields_all":
				for field_type in db.fields.types:
					fields[field_type] = maxi(int(fields.get(field_type, 0)), int(c["level"]))
	check(problems.is_empty(), "rehber sırası:\n" + "\n".join(problems))


# --- Pazar enflasyonu ---

func _market_state() -> GameStateData:
	var s := new_state(1000.0)
	s.building_levels["pazar"] = 5   # oran 0,8
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in s.resources:
		s.resources[res_id] = 10000.0
	return s


func test_buying_same_resource_raises_its_price() -> void:
	var db := real_db()
	var s := _market_state()
	check_approx(Market.price_factor(db, s, "crop"), 1.0)
	check_eq(Market.trade(db, s, "wood", "crop", 625)["received"], 500, "ilk alım tam oran")
	check_approx(Market.price_factor(db, s, "crop"), 0.96, 0.0001, "500 tahıl: −%4")
	check_approx(Market.price_factor(db, s, "clay"), 1.0, 0.0001, "başka kaynak etkilenmez")
	check_eq(Market.received(db, s, 625, "crop"), 480, "ikinci alım daha pahalı")
	s.resources["wood"] = 1.0e6
	for i in 60:
		Market.trade(db, s, "wood", "crop", 500)
	check_approx(Market.price_factor(db, s, "crop"), 0.5, 0.0001, "en çok yarıya iner")


func test_price_recovers_over_time() -> void:
	var db := real_db()
	var s := _market_state()
	Market.trade(db, s, "wood", "crop", 2500)   # 2.000 tahıl: −%16
	check_approx(Market.price_factor(db, s, "crop"), 0.84, 0.0001)
	s.last += 6.0 * 3600.0 / s.speed   # 6 oyun saati: baskı yarıya
	check_approx(Market.price_factor(db, s, "crop"), 0.92, 0.0001)
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, PackedStringArray())
	check_approx(Market.price_factor(db, loaded, "crop"), 0.92, 0.0001, "kayıtta saklanır")


## Araştırma sekmesi (Görkem'in isteği, 2026-12-11): donanım, ağaç ve ibadethane güçlendirme görevleri.
func test_research_category_quests() -> void:
	var db := real_db()
	check(db.quest_category_ids.has("arastirma"))
	for qid: String in ["q36", "q178", "q199", "q204"]:
		check_eq(_quest(db, qid).category, "arastirma", qid)
	var s := new_state(1000.0)
	s.building_levels["konak"] = 5
	s.building_levels["cami"] = 3
	check(not Quests.is_complete(db, s, _quest(db, "q199")))
	s.village.blessing_levels["attack"] = 1
	check(Quests.is_complete(db, s, _quest(db, "q199")), "ilk güçlendirme")
	s.village.blessing_levels["production"] = 3
	s.village.blessing_levels["heal"] = 3
	check_eq(Quests.blessing_total(db, s), 7)
	check(Quests.is_complete(db, s, _quest(db, "q204")), "toplam 4")
	check(Quests.is_complete(db, s, _quest(db, "q200")), "biri 3. seviyede")
	s.building_levels["cami"] = 2
	check(not Quests.is_complete(db, s, _quest(db, "q200")), "seviye ibadethaneyle sınırlı")


func _quest(db: GameDb, quest_id: String) -> QuestDef:
	for q in db.quests:
		if q.id == quest_id:
			return q
	return null
