extends RefCounted
## Görev zorluğu tahmini (geliştirme aracı; oyuna dahil değil). Rehber sırası "en kolaydan en zora" bu ölçüye göre
## dizilir (tools/quest_order.gd) ve test edilir (test_market_quests.gd › test_guide_is_sorted_by_difficulty).
##
## Ölçü: tahmini oyun günü = max(kaynak günü, süre kapısı).
##   Kaynak günü: görevi yeni oyundan karşılamak için gereken EN AZ kaynak (dört kaynağın toplamı): hedef binalar ve
##     araziler + gereksinim zinciri (binalar, arazi gereksinimleri, unvanın istediği nüfus için en ucuz seviyeler,
##     gerekirse yeni köyler) + birlikler, ordular (hedefi 2 kat güçle yenecek en ucuz birlik), araştırma bedelleri.
##     Toplam, tempo ölçümünün (CLAUDE.md §4.26) nüfus kilometre taşlarıyla aynı ölçüyle güne çevrilir.
##   Süre kapısı: kaynakla hızlanmayan işler (kahraman deneyimi = macera sayısı, maceralar, baskınlar, ZP birikimi,
##     keşif sayısı: her ek keşif bir oba dolma süresi).
## Kaba bir tahmindir; amacı görevleri birbirine göre sıralamak.

## Tempo ölçümünden (2. tur, oyun günü): toplam nüfus → gün. Kaynak ölçüsü bu nüfusların ölçüsüyle eşlenir.
const POP_MILESTONES := [[100, 8.0], [200, 16.6], [350, 21.5], [600, 30.5]]
## Orduyu hedefin savunmasının kaç katı saldırıyla kurarız; tekrarlanan savaşta kayıp payı ((1/oran)^1,5).
const ARMY_RATIO := 2.0
const REPEAT_LOSS := 0.35
## Bir macera (yürüyüş + iyileşme) ortalama oyun saati ve ortalama uzaklık.
const ADVENTURE_HOURS := 4.5
const ADVENTURE_DISTANCE := 3.0
## Fetihte harcanan Reis sayısı (sadakat 100, Reis başına ~25).
const SUBASI_PER_CONQUEST := 4
## Baskın hesabında köyün nüfusu (saldıranları büyütür).
const RAID_POPULATION := 40
## Bölgenin günlük ZP'si (ortalama).
const VP_PER_DAY := 2.0

var db: GameDb
var _calibration: Array = []   # [[kaynak, gün], ...]


func _init(p_db: GameDb) -> void:
	db = p_db
	_calibration = [[0.0, 0.0]]
	for m: Array in POP_MILESTONES:
		var plan := _new_plan()
		plan["pop"] = int(m[0])
		_calibration.append([cost_of(plan), float(m[1])])


## Görevin tahmini oyun günü.
func day(quest: QuestDef) -> float:
	var c := quest.condition
	if str(c.get("type", "")) == "vp":
		var regions := _new_plan()
		_add_regions(regions, 1)
		return maxf(_cost_day(cost_of(regions)), regions["hours"] / 24.0) + float(c["count"]) / VP_PER_DAY
	var plan := plan_for(quest)
	var result := maxf(_cost_day(cost_of(plan)), float(plan["hours"]) / 24.0)
	# Köy hakkı unvandan: köy ve bölge görevi, hakkı veren unvandan önce bitemez.
	var slots := 0
	match str(c.get("type", "")):
		"villages":
			slots = int(c["count"])
		"regions":
			slots = int(c["count"]) + 1
	if slots > 1:
		for t: Dictionary in db.titles.titles:
			if int(t["village_slots"]) >= slots:
				var title_plan := _new_plan()
				_title(title_plan, str(t["id"]))
				result = maxf(result, _cost_day(cost_of(title_plan)) + 0.01)
				break
	return result


## Görevin en az kaynak ölçüsü (dört kaynağın toplamı).
func cost(quest: QuestDef) -> float:
	return cost_of(plan_for(quest))


# --- Plan: köylerin hedef seviyeleri + ek bedeller + süre kapısı ---

func _new_plan() -> Dictionary:
	var fields: Array[int] = []
	fields.resize(db.fields.layout.size())
	fields.fill(db.balance.start_field_level)
	var buildings: Dictionary[String, int] = {}
	for id in db.building_ids:
		buildings[id] = int(db.balance.start_building_levels.get(id, 0))
	# pop_villages: nüfus şartı kaç köyle karşılanmalı (köy kurma görevinde son köy unvandan sonra kurulur).
	return {"b": buildings, "f": fields, "extra": 0.0, "pop": 0, "hours": 0.0, "villages": 1, "pop_villages": 1}


func plan_for(quest: QuestDef) -> Dictionary:
	var plan := _new_plan()
	var c := quest.condition
	match str(c.get("type", "")):
		"field_level":
			var level := int(c["level"])
			for i in db.fields.layout.size():
				if db.fields.layout[i] == c["field_type"]:
					plan["f"][i] = maxi(plan["f"][i], level)
					if c["count"] == "any":
						break
		"fields_all":
			for i in db.fields.layout.size():
				plan["f"][i] = maxi(plan["f"][i], int(c["level"]))
		"building_level":
			_building(plan, str(c["building"]), int(c["level"]))
		"unit_total":
			_units(plan, str(c["unit"]), int(c["count"]))
		"flag":
			match str(c["flag"]):
				"scouted":
					_units(plan, _scout_unit(), 1)
				"camp_won", "hero_camp_won":
					_army(plan, _camp_defense(1), 1)
				"raid_repelled":
					_raids(plan, 1)
				"traded":
					_effect_building(plan, "trade_rate", 1)
				"adventure_done":
					plan["hours"] = _adventure_hours(1)
		"counter":
			var n := int(c["count"])
			match str(c["counter"]):
				"camps_won", "hero_camps":
					_army(plan, _camp_defense(1 if n <= 3 else (2 if n <= 10 else 3)), n)
				"scouts":
					# Bir yer ancak yeniden dolunca (respawn_hours) yeniden gözlemeye değer: her ek keşif bir dolma süresi.
					_units(plan, _scout_unit(), 1)
					plan["hours"] = (n - 1) * db.world.respawn_hours
				"raids_repelled":
					_raids(plan, n)
				"trades":
					_trades(plan, n)
				"adventures":
					plan["hours"] = _adventure_hours(n)
				"crafted":
					_effect_building(plan, "crafting", 1)
				"cooked":
					_effect_building(plan, "cooking", 1)
		"annexed":
			var n := int(c["count"])
			_effect_building(plan, "annex_levels_per_slot", 0, n)
			_army(plan, _oasis_defense(mini(n, 3)), n)
		"vassals":
			var n := int(c["count"])
			_effect_building(plan, "vassal_levels_per_slot", 0, n)
			_army(plan, _rival_defense(3 + n), 1)
		"title":
			_title(plan, str(c["title"]))
		"villages":
			_villages(plan, int(c["count"]))
		"regions":
			_add_regions(plan, int(c["count"]))
		"population":
			plan["pop"] = maxi(plan["pop"], int(c["count"]))
		"governor", "hero_named":
			pass
		"hero_level":
			plan["hours"] = _adventure_hours(_adventures_for_level(int(c["level"])))
		"hero_points":
			plan["hours"] = _adventure_hours(_adventures_for_level(
					ceili(int(c["count"]) / float(db.hero.points_per_level))))
		"adventures":
			plan["hours"] = _adventure_hours(int(c["count"]))
		"trades":
			_trades(plan, int(c["count"]))
		"research_level":
			_research(plan, int(c["level"]))
		"tree_total":
			_tree(plan, int(c["count"]))
		"blessing_level":
			_blessings(plan, 1, int(c["level"]))
		"blessing_total":
			_blessings(plan, ceili(int(c["count"]) / float(maxi(1, Blessings.ids(db, db.civilizations.default_id).size()))),
					0, int(c["count"]))
	return plan


## Plan bedeli: başkentin hedefleri + nüfus için en ucuz ek seviyeler (gerekirse yeni köyler) + ek bedeller.
func cost_of(plan: Dictionary) -> float:
	var villages: Array = [{"b": (plan["b"] as Dictionary).duplicate(), "f": (plan["f"] as Array).duplicate()}]
	var total := float(plan["extra"])
	total += _levels_cost(villages[0])
	for i in range(1, int(plan["pop_villages"])):
		villages.append(_new_village())
	var target := int(plan["pop"])
	while _population(villages) < target:
		var step := _cheapest_step(villages)
		if step.is_empty():
			# Köyler doldu: yeni köy (Göçmen) gerekir.
			var settler := _settler_unit()
			total += _sum(db.units[settler].cost)
			var capital: Dictionary = villages[0]
			for req: String in db.units[settler].requires:
				while capital["b"][req] < db.units[settler].requires[req]:
					total += _sum(Construction.building_cost_at(db, req, capital["b"][req]))
					capital["b"][req] += 1
			villages.append(_new_village())
			continue
		total += float(step["cost"])
		var v: Dictionary = villages[int(step["village"])]
		if step["kind"] == "b":
			v["b"][step["id"]] += 1
		else:
			v["f"][int(step["id"])] += 1
	return total


func _new_village() -> Dictionary:
	var plan := _new_plan()
	return {"b": plan["b"], "f": plan["f"]}


## Başlangıçtan hedef seviyelere bina ve arazi bedeli.
func _levels_cost(v: Dictionary) -> float:
	var total := 0.0
	for id: String in v["b"]:
		for lvl in range(int(db.balance.start_building_levels.get(id, 0)), int(v["b"][id])):
			total += _sum(Construction.building_cost_at(db, id, lvl))
	for i in (v["f"] as Array).size():
		for lvl in range(db.balance.start_field_level, int(v["f"][i])):
			total += _sum(Construction.field_cost_at(db, i, lvl))
	return total


func _population(villages: Array) -> int:
	var total := 0
	for v: Dictionary in villages:
		for lvl: int in v["f"]:
			total += db.balance.population_at(lvl)
		for id: String in v["b"]:
			total += db.balance.population_at(int(v["b"][id]))
	return total


## Gereksinimi karşılanmış en ucuz tek seviye (herhangi bir köyde); yoksa {}.
func _cheapest_step(villages: Array) -> Dictionary:
	var best := {}
	var best_cost := INF
	for vi in villages.size():
		var v: Dictionary = villages[vi]
		for i in (v["f"] as Array).size():
			if v["f"][i] < db.fields.max_level:
				var c := _sum(Construction.field_cost_at(db, i, v["f"][i]))
				if c < best_cost:
					best_cost = c
					best = {"village": vi, "kind": "f", "id": i, "cost": c}
		for id: String in v["b"]:
			var b := db.buildings[id]
			if v["b"][id] >= b.max_level or not _requirements_met(v, b):
				continue
			var c := _sum(Construction.building_cost_at(db, id, v["b"][id]))
			if c < best_cost:
				best_cost = c
				best = {"village": vi, "kind": "b", "id": id, "cost": c}
	return best


func _requirements_met(v: Dictionary, b: BuildingDef) -> bool:
	for req: String in b.requires:
		if v["b"][req] < b.requires[req]:
			return false
	for type_id: String in b.requires_fields:
		var ok := false
		for i in db.fields.layout.size():
			if db.fields.layout[i] == type_id and v["f"][i] >= b.requires_fields[type_id]:
				ok = true
		if not ok:
			return false
	return true


# --- Gereksinim zinciri ---

func _building(plan: Dictionary, id: String, level: int) -> void:
	var b := db.buildings[id]
	level = mini(level, b.max_level)
	if plan["b"][id] >= level:
		return
	plan["b"][id] = level
	for req: String in b.requires:
		_building(plan, req, b.requires[req])
	for type_id: String in b.requires_fields:
		_field_of_type(plan, type_id, b.requires_fields[type_id])
	if not b.requires_title.is_empty():
		_title(plan, b.requires_title)


func _field_of_type(plan: Dictionary, type_id: String, level: int) -> void:
	var best := -1
	for i in db.fields.layout.size():
		if db.fields.layout[i] == type_id and (best < 0 or plan["f"][i] > plan["f"][best]):
			best = i
	if best >= 0:
		plan["f"][best] = maxi(plan["f"][best], level)


func _unit_requirements(plan: Dictionary, unit_id: String) -> void:
	var unit := db.units[unit_id]
	for req: String in unit.requires:
		_building(plan, req, unit.requires[req])
	if not unit.requires_title.is_empty():
		_title(plan, unit.requires_title)


func _units(plan: Dictionary, unit_id: String, count: int) -> void:
	_unit_requirements(plan, unit_id)
	plan["extra"] += count * _sum(db.units[unit_id].cost)


func _title(plan: Dictionary, title_id: String) -> void:
	var t: Dictionary = db.titles.titles[db.titles.rank_of(title_id)]
	plan["pop"] = maxi(plan["pop"], int(t["min_population"]))
	if int(t["min_regions"]) > 0:
		_add_regions(plan, int(t["min_regions"]))


func _effect_building(plan: Dictionary, effect: String, level: int, slots: int = 0) -> void:
	var found := db.buildings_with_effect(effect)
	if found.is_empty():
		return
	var b := found[0]
	if slots > 0:
		level = slots * int(b.effects[effect])
	_building(plan, b.id, level)


func _villages(plan: Dictionary, count: int) -> void:
	if count <= 1:
		return
	_units(plan, _settler_unit(), count - 1)
	plan["villages"] = maxi(plan["villages"], count)
	plan["pop_villages"] = maxi(plan["pop_villages"], count - 1)
	_title_for_slots(plan, count)


func _title_for_slots(plan: Dictionary, slots: int) -> void:
	for t: Dictionary in db.titles.titles:
		if int(t["village_slots"]) >= slots:
			_title(plan, str(t["id"]))
			return


func _add_regions(plan: Dictionary, count: int) -> void:
	if int(plan.get("regions", 0)) >= count:
		return
	plan["regions"] = count
	var conqueror := ""
	for unit_id in _civ_units():
		if db.units[unit_id].conqueror:
			conqueror = unit_id
	_units(plan, conqueror, SUBASI_PER_CONQUEST * count)
	_army(plan, _rival_defense(4 + count), count)
	_title_for_slots(plan, count + 1)


# --- Savaş ---

## Hedefi ARMY_RATIO kat saldırıyla yenecek en ucuz tek tür ordu; `battles` kez savaşılır (kayıplar yenilenir).
func _army(plan: Dictionary, defense: Vector2, battles: int) -> void:
	var best_extra := INF
	var best_plan := {}
	for unit_id in _civ_units():
		var unit := db.units[unit_id]
		if unit.attack <= 0 or unit.settler or unit.conqueror:
			continue
		var trial := plan.duplicate(true)
		var d := defense.y if unit.cavalry else defense.x
		var count := ceili(ARMY_RATIO * d / unit.attack)
		_units(trial, unit_id, ceili(count * (1.0 + REPEAT_LOSS * (battles - 1))))
		var c := cost_of(trial)
		if c < best_extra:
			best_extra = c
			best_plan = trial
	plan.merge(best_plan, true)


## Seviye L eşkıya obasının savunması: Vector2(piyadeye, atlıya).
func _camp_defense(level: int) -> Vector2:
	return _troops_defense(World.troops_for(db.world.camps.troops, level, null), 0.0, 1.0, 1.5)


func _oasis_defense(level: int) -> Vector2:
	return _troops_defense(World.troops_for(db.world.oases.troops, level, null), 0.0, 1.0, 1.5)


func _rival_defense(level: int) -> Vector2:
	var troops := World.troops_for(db.rivals.troops, level, null)
	return _troops_defense(troops, db.rivals.defense_flat_per_level * level,
			1.0 + db.rivals.defense_bonus_per_level * level, 0.0)


## `random_avg`: rastgele payın ortalaması (her birlik türüne eklenir).
func _troops_defense(troops: Dictionary[String, int], flat: float, bonus: float, random_avg: float) -> Vector2:
	var inf := flat
	var cav := flat
	for unit_id: String in troops:
		var n := troops[unit_id] + random_avg
		inf += n * db.units[unit_id].defense_infantry
		cav += n * db.units[unit_id].defense_cavalry
	return Vector2(inf, cav) * bonus


## N. eşkıya baskınını püskürtecek savunma (en ucuz savunma birliği) ve baskının zamanı.
func _raids(plan: Dictionary, n: int) -> void:
	var k := mini(n, db.raids.max_raid_count)
	var attack := 0.0
	for entry in db.raids.attackers:
		if n < int(entry["min_raid"]):
			continue
		var count_n: float = entry["base"] + entry["per_raid"] * k
		if float(entry["population_divisor"]) > 0.0:
			count_n += floorf(RAID_POPULATION / float(entry["population_divisor"]))
		attack += floorf(count_n) * db.units[str(entry["unit"])].attack
	var best := ""
	var best_cost := INF
	for unit_id in _civ_units():
		var unit := db.units[unit_id]
		if unit.settler or unit.conqueror or unit.defense_infantry <= 0:
			continue
		var count := ceili(maxf(0.0, ARMY_RATIO * attack - db.raids.village_base_defense) / unit.defense_infantry)
		var trial := plan.duplicate(true)
		_units(trial, unit_id, count)
		var c := cost_of(trial)
		if c < best_cost:
			best_cost = c
			best = unit_id
	var count := ceili(maxf(0.0, ARMY_RATIO * attack - db.raids.village_base_defense)
			/ db.units[best].defense_infantry)
	_units(plan, best, count)
	plan["hours"] = maxf(plan["hours"], db.raids.first_after_hours
			+ (n - 1) * (db.raids.interval_hours + db.raids.interval_random_hours / 2.0))


# --- Araştırma ---

func _research(plan: Dictionary, level: int) -> void:
	var b := Research.building(db)
	_building(plan, b.id, level)
	var unit_id := _civ_units()[0]
	_unit_requirements(plan, unit_id)
	var r: Dictionary = b.effects["unit_upgrades"]
	for lvl in level:
		plan["extra"] += _sum(db.units[unit_id].cost) * float(r["cost_multiplier"]) * pow(float(r["cost_growth"]), lvl)


func _tree(plan: Dictionary, total: int) -> void:
	var b := ResearchTree.building(db)
	_building(plan, b.id, 1)
	# En ucuz seviyeler: 1. kademenin düğümleri sırayla eşit yükseltilir.
	var tier1: Array[String] = []
	for id in db.research_tree.node_ids:
		if db.research_tree.nodes[id].tier == 1:
			tier1.append(id)
	for i in total:
		var lvl := floori(i / float(tier1.size()))
		plan["extra"] += _sum(ResearchTree.cost_at(db, tier1[i % tier1.size()], lvl))


## Güçlendirmeler: ibadethane en az `level` (ya da `per_blessing`) seviyede; bedel her güçlendirmenin seviyeleri
## sırayla (`level`: tek güçlendirme bu seviyeye; `total`: toplam bu kadar seviye, güçlendirmelere eşit dağıtılır).
func _blessings(plan: Dictionary, building_level: int, level: int, total: int = 0) -> void:
	var b := Blessings.building(db)
	var r := Blessings.rules(db)
	_building(plan, b.id, maxi(building_level, level))
	var per_level := _sum(b.base_cost) * float(r["cost_multiplier"])
	var count := Blessings.ids(db, db.civilizations.default_id).size()
	var levels: Array[int] = []
	if total > 0:
		for i in total:
			levels.append(floori(i / float(maxi(1, count))))
	else:
		for lvl in level:
			levels.append(lvl)
	for lvl in levels:
		plan["extra"] += per_level * pow(float(r["cost_growth"]), lvl)


# --- Yardımcılar ---

## Pazar 1 ve takas başına verilen kaynağın kur farkı (hızlı takas miktarı × (1 − oran)).
func _trades(plan: Dictionary, n: int) -> void:
	_effect_building(plan, "trade_rate", 1)
	var b := db.buildings_with_effect("trade_rate")[0]
	var rate: Dictionary = b.effects["trade_rate"]
	var amount := float(rate.get("quick_amount", 500))
	plan["extra"] += n * amount * (1.0 - (float(rate["base"]) + float(rate["per_level"])))


## n macera: ilki köyün yakınında (yalnızca yürüyüş), sonrakiler ADVENTURE_HOURS (yürüyüş + iyileşme).
func _adventure_hours(n: float) -> float:
	if n <= 0:
		return 0.0
	var first := 2.0 * db.hero.adventures.first_max_distance / db.hero.speed
	return first + (n - 1) * ADVENTURE_HOURS

func _adventures_for_level(level: int) -> float:
	var xp := Hero.xp_for_level(db, level)
	var per := db.hero.adventures.xp_base + db.hero.adventures.xp_per_distance * ADVENTURE_DISTANCE
	return ceilf(xp / per)


func _scout_unit() -> String:
	for unit_id in _civ_units():
		if db.units[unit_id].scout:
			return unit_id
	return _civ_units()[0]


func _settler_unit() -> String:
	for unit_id in _civ_units():
		if db.units[unit_id].settler:
			return unit_id
	return _civ_units()[0]


## Kaynak ölçüsünü güne çevirir (kilometre taşları arasında doğrusal; sonrası son eğimle).
func _cost_day(c: float) -> float:
	for i in range(1, _calibration.size()):
		var a: Array = _calibration[i - 1]
		var b: Array = _calibration[i]
		if c <= float(b[0]) or i == _calibration.size() - 1:
			var span := maxf(float(b[0]) - float(a[0]), 1.0)
			return float(a[1]) + (c - float(a[0])) / span * (float(b[1]) - float(a[1]))
	return 0.0


static func _sum(amounts: Dictionary) -> float:
	var total := 0.0
	for k: Variant in amounts:
		total += float(amounts[k])
	return total


## Rehber sırası varsayılan medeniyete (Osmanlı) göre ölçülür; görevler birimi rolüyle tanır.
func _civ_units() -> Array[String]:
	return db.units_of(db.civilizations.default_id)
