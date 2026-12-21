class_name Economy
extends RefCounted
## Kaynak, kapasite, üretim, nüfus ve tüketim kuralları. Saf fonksiyonlar.


## Saf hesap kapsamı (performans): `begin_memo` ile `end_memo` arasında durum DEĞİŞMEZ; bu sürede net üretim ve
## kapasite köy başına bir kez hesaplanır. Vali ve emirlerin "sıradaki an" taraması (Simulation, her olayda tüm
## köyler) net üretimi köy başına 3–6 kez hesaplıyordu (her biri ~0,2 ms); ×200 hızda sunucu tick'inin ve istemci
## simülasyon adımının çoğu buydu. Kapsamlar iç içe olabilir; en dıştaki bitince önbellek silinir.
static var _memo_depth := 0
static var _net_memo: Dictionary = {}        # VillageState → [PlayerState, Dictionary]
static var _capacity_memo: Dictionary = {}   # VillageState → [PlayerState, {kaynak: int}]


static func begin_memo() -> void:
	_memo_depth += 1


static func end_memo() -> void:
	_memo_depth = maxi(0, _memo_depth - 1)
	if _memo_depth == 0:
		_net_memo.clear()
		_capacity_memo.clear()


## Bir kaynağın depolama kapasitesi (o kaynağı depolayan binanın seviyesine göre).
static func capacity(db: GameDb, s: GameStateData, res_id: String) -> int:
	if _memo_depth > 0 and s.village != null:
		var entry: Array = _capacity_memo.get(s.village, [])
		if entry.is_empty() or entry[0] != s.player:
			entry = [s.player, {}]
			_capacity_memo[s.village] = entry
		var values: Dictionary = entry[1]
		if not values.has(res_id):
			values[res_id] = _capacity(db, s, res_id)
		return values[res_id]
	return _capacity(db, s, res_id)


static func _capacity(db: GameDb, s: GameStateData, res_id: String) -> int:
	for b in db.buildings_with_effect("storage"):
		var storage: Dictionary = b.effects["storage"]
		var stored: Array[String] = storage["resources"]
		if res_id in stored:
			var table: Array[int] = storage["capacity_by_level"]
			var base := table[clampi(s.building_level(b.id), 0, table.size() - 1)]
			# Medrese › Ambarcılık: kapasite × (1 + toplam).
			return roundi(base * ResearchTree.factor(db, s, ResearchTree.STORAGE))
	return 0


## Nüfus = alan ve binaların seviyelerine göre nüfusu (balance.population_at; seviye arttıkça kazanç artar).
static func population(db: GameDb, s: GameStateData) -> int:
	return village_population(db, s.village)


## Bir köyün nüfusu (bağlamdan bağımsız; başka oyuncuların köyleri için de).
static func village_population(db: GameDb, v: VillageState) -> int:
	var total := 0
	for level in v.field_levels:
		total += db.balance.population_at(level)
	for building_id: String in v.building_levels:
		total += db.balance.population_at(v.building_levels[building_id])
	return total


## Tek bir alanın verilen seviyedeki saatlik üretimi: tablo × hız × (1 + bonus) × YZ zorluğu (insanda 1).
## `level` −1 ise alanın mevcut seviyesi kullanılır. Çok alanı birden hesaplayan `bonuses`'a production_bonus'u bir kez
## hesaplayıp verir (her alanda yeniden hesaplamak net üretimi ~1,3 ms yapıyordu; vali bunu adım başına birçok kez
## çağırır, ×200 hızda istemci takılıyordu).
static func field_production_per_hour(db: GameDb, s: GameStateData, index: int, level: int = -1,
		bonuses: Variant = null) -> float:
	var table := db.fields.production_per_hour
	var lvl := s.field_levels[index] if level < 0 else level
	var resource := db.fields.types[db.fields.layout[index]].resource
	var all: Dictionary = bonuses if bonuses is Dictionary else production_bonus(db, s)
	var bonus: float = all.get(resource, 0.0)
	return table[clampi(lvl, 0, table.size() - 1)] * s.speed * (1.0 + bonus) * Bots.production_factor(db, s)


## Kaynak başına toplam üretim bonusu: ilhaklı vahalar + production_bonus etkili binalar
## + kahramanın üretim puanları (yaşıyorsa; tüm kaynaklara). Hepsi toplanır. Vahalar ilhak eden köye,
## kahramanın bonusu bulunduğu köye.
static func production_bonus(db: GameDb, s: GameStateData) -> Dictionary[String, float]:
	var bonus := World.production_bonus(db, s)
	for b in db.buildings_with_effect("production_bonus"):
		var fx: Dictionary = b.effects["production_bonus"]
		bonus[fx["resource"]] = bonus.get(fx["resource"], 0.0) + fx["per_level"] * s.building_level(b.id)
	# Medrese (Bereket, Baltacılık, …): oyuncunun tüm köylerinde.
	for res_id in db.resource_ids:
		var tree_bonus := ResearchTree.bonus(db, s, ResearchTree.PRODUCTION, res_id)
		if tree_bonus > 0.0:
			bonus[res_id] = bonus.get(res_id, 0.0) + tree_bonus
	# Templum › Pax Romana: köyün tüm kaynakları.
	var civ_bonus := CivEffects.village(db, s, CivEffects.PRODUCTION) + Rulers.bonus(db, s, RulersDef.PRODUCTION)
	if civ_bonus > 0.0:
		for res_id in db.resource_ids:
			bonus[res_id] = bonus.get(res_id, 0.0) + civ_bonus
	var hero_bonus := Hero.production_bonus(db, s) if Hero.belongs_here(s) else 0.0
	if hero_bonus > 0.0:
		for res_id in db.resource_ids:
			bonus[res_id] = bonus.get(res_id, 0.0) + hero_bonus
	# Mevsim (Görkem, 2026-12-15): ör. yaz tahıl +%15, kış −%25.
	var season: Dictionary = Seasons.production_bonus(db, s)
	for res_id: String in season:
		bonus[res_id] = bonus.get(res_id, 0.0) + float(season[res_id])
	# Sürü (Görkem, 2026-12-16): sığırlar tahıla.
	var herd := Livestock.production_bonus(db, s)
	for res_id: String in herd:
		bonus[res_id] = bonus.get(res_id, 0.0) + herd[res_id]
	return bonus


## Saatlik brüt üretim (oyun hızı dahil): alanlar + tabi beyliklerin haracı (Rivals.tribute_per_hour).
static func production_per_hour(db: GameDb, s: GameStateData) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	for res_id in db.resource_ids:
		result[res_id] = 0.0
	var bonuses := production_bonus(db, s)
	for i in s.field_levels.size():
		result[db.fields.types[db.fields.layout[i]].resource] += field_production_per_hour(db, s, i, -1, bonuses)
	var tribute := Rivals.tribute_per_hour(db, s)
	if tribute > 0.0:
		for res_id in db.resource_ids:
			result[res_id] += tribute
	return result


## Üretimin kaynakları (üst çubuktaki ipucu için; toplamı production_per_hour ile aynı): kaynak başına
## [{"source", "amount" (saatlik, hız dahil), "id"?, "count"?}]. Kaynak türleri: SOURCE_* (araziler hep var, diğerleri
## yalnızca sıfırdan büyükse). Yüzde bonuslar arazilerin üretimine toplanarak uygulanır (production_bonus).
const SOURCE_FIELDS := "fields"
const SOURCE_OASES := "oases"
const SOURCE_BUILDING := "building"
const SOURCE_TREE := "tree"
const SOURCE_CIV_BUILDING := "civ_building"
const SOURCE_RULER := "ruler"
const SOURCE_HERO := "hero"
const SOURCE_SEASON := "season"
const SOURCE_HERD := "herd"
const SOURCE_TRIBUTE := "tribute"


static func production_breakdown(db: GameDb, s: GameStateData) -> Dictionary[String, Array]:
	var result: Dictionary[String, Array] = {}
	var base: Dictionary[String, float] = {}
	for res_id in db.resource_ids:
		base[res_id] = 0.0
	var table := db.fields.production_per_hour
	for i in s.field_levels.size():
		var res: String = db.fields.types[db.fields.layout[i]].resource
		base[res] += table[clampi(s.field_levels[i], 0, table.size() - 1)] * s.speed
	var oases := World.production_bonus(db, s)
	var civ_building := CivEffects.village(db, s, CivEffects.PRODUCTION)
	var ruler := Rulers.bonus(db, s, RulersDef.PRODUCTION)
	var hero := Hero.production_bonus(db, s) if Hero.belongs_here(s) else 0.0
	var tribute := Rivals.tribute_per_hour(db, s)
	for res_id in db.resource_ids:
		var b := base[res_id]
		var parts: Array = [{"source": SOURCE_FIELDS, "amount": b}]
		if oases.get(res_id, 0.0) > 0.0:
			var count := roundi(oases[res_id] / db.world.oases.production_bonus) if db.world.oases.production_bonus > 0.0 else 0
			parts.append({"source": SOURCE_OASES, "amount": b * oases[res_id], "count": count})
		for building in db.buildings_with_effect("production_bonus"):
			var fx: Dictionary = building.effects["production_bonus"]
			var share: float = fx["per_level"] * s.building_level(building.id)
			if fx["resource"] == res_id and share > 0.0:
				parts.append({"source": SOURCE_BUILDING, "id": building.id, "amount": b * share})
		var tree := ResearchTree.bonus(db, s, ResearchTree.PRODUCTION, res_id)
		for pair: Array in [[SOURCE_TREE, tree], [SOURCE_CIV_BUILDING, civ_building], [SOURCE_RULER, ruler],
				[SOURCE_HERO, hero]]:
			if float(pair[1]) > 0.0:
				parts.append({"source": pair[0], "amount": b * float(pair[1])})
		var season := float(Seasons.production_bonus(db, s).get(res_id, 0.0))
		if season != 0.0:
			parts.append({"source": SOURCE_SEASON, "amount": b * season})
		var herd := float(Livestock.production_bonus(db, s).get(res_id, 0.0))
		if herd > 0.0:
			parts.append({"source": SOURCE_HERD, "amount": b * herd})
		if tribute > 0.0:
			parts.append({"source": SOURCE_TRIBUTE, "amount": tribute})
		result[res_id] = parts
	return result


## Bir birimin saatlik tüketimi, oyun hızı hariç. Atlılar için
## × (1 − Σ cavalry_upkeep_reduction × seviye), en az 0 (Ahır).
static func unit_upkeep(db: GameDb, s: GameStateData, unit_id: String) -> float:
	var upkeep := float(db.units[unit_id].upkeep)
	for part in upkeep_parts(db, s, unit_id):
		upkeep *= float(part["value"])
	return upkeep


## Birim tüketiminin çarpanları (değer kaynakları; 1 olanlar yok): stable (Ahır, atlılar), tree (Medrese › Erzak, eğitilebilen
## birlikler).
static func upkeep_parts(db: GameDb, s: GameStateData, unit_id: String) -> Array[Dictionary]:
	var unit := db.units[unit_id]
	var reduction := 0.0
	if unit.cavalry:
		for b in db.buildings_with_effect("cavalry_upkeep_reduction"):
			reduction += float(b.effects["cavalry_upkeep_reduction"]) * s.building_level(b.id)
	return Combat.nonzero([["stable", maxf(0.0, 1.0 - reduction)],
			["tree", ResearchTree.reduction(db, s, ResearchTree.UPKEEP) if unit.trainable else 1.0]], 1.0)


## Ordunun saatlik tüketimi, oyun hızı hariç: Σ adet × birim tüketimi + kahraman (yaşıyorsa).
## Köydeki birlikler ve bu köyden çıkmış seferler sayılır; eğitimdekiler sayılmaz. Kahraman kendi köyünden
## beslenir.
static func army_upkeep(db: GameDb, s: GameStateData) -> float:
	var total := _troops_upkeep(db, s, s.troops)
	if Hero.belongs_here(s):
		total += Hero.upkeep(db, s)
	for move in s.moves:
		if s.village_or_capital(move.from_village) == s.village:
			total += _troops_upkeep(db, s, move.troops)
	# Müttefik köylerinde duran destekler: tahıllarını çıktıkları köy öder.
	for pair in Support.abroad(s, s.player.id, s.village.id):
		total += _troops_upkeep(db, s, (pair[1] as SupportGroup).troops)
	# Ortak saldırının kampındaki ve yürüyen ordusundaki gruplar da.
	for pair in JointAttacks.groups_of(s, s.player.id, s.village.id):
		total += _troops_upkeep(db, s, (pair[1] as JointGroup).troops)
	return total


static func _troops_upkeep(db: GameDb, s: GameStateData, troops: Dictionary[String, int]) -> float:
	var total := 0.0
	for unit_id: String in troops:
		if db.units.has(unit_id):
			total += troops[unit_id] * unit_upkeep(db, s, unit_id)
	return total


## Saatlik toplam tüketim: (nüfus × Cami › İmaret indirimi × koyun indirimi + ordu) × oyun hızı + kış yemi.
static func upkeep_per_hour(db: GameDb, s: GameStateData) -> float:
	var people := population(db, s) * CivEffects.reduction(CivEffects.village(db, s, CivEffects.POPULATION_UPKEEP)) \
			* (1.0 - Livestock.upkeep_reduction(db, s))
	return (people + army_upkeep(db, s)) * Rulers.reduction(db, s, RulersDef.UPKEEP) * s.speed \
			+ Livestock.feed_per_hour(db, s)   # Kanuni; kışın hayvanlar tahıl yer


## Saatlik net değişim: üretim − tüketim (tüketim yalnızca upkeep_resource'tan düşer).
static func net_per_hour(db: GameDb, s: GameStateData) -> Dictionary[String, float]:
	if _memo_depth > 0 and s.village != null:
		var entry: Array = _net_memo.get(s.village, [])
		if entry.is_empty() or entry[0] != s.player:
			entry = [s.player, _net_per_hour(db, s)]
			_net_memo[s.village] = entry
		return (entry[1] as Dictionary[String, float]).duplicate()
	return _net_per_hour(db, s)


static func _net_per_hour(db: GameDb, s: GameStateData) -> Dictionary[String, float]:
	var result := production_per_hour(db, s)
	result[db.balance.upkeep_resource] -= upkeep_per_hour(db, s)
	return result


## `dt` saniye boyunca kaynakları üretir/tüketir. Kapasiteyi aşan üretim kaybolur.
## Bu süre içinde seviyeler değişmemelidir (Simulation olayları ayrı ayrı adımlar).
## Açlık: tüketilen kaynak 0'ın altına inerse açık sayaca eklenir; sayaç her
## starvation_deficit_per_desertion birimde köydeki en çok tüketen birlikten biri köyü terk eder.
## Köyü terk eden birliklerin kimliklerini (sırayla) döndürür.
## `rates`: isteğe bağlı önceden hesaplanmış {"net": net_per_hour, "cap": {kaynak: kapasite}} (Simulation, köyde bir
## şey değişmedikçe olaydan olaya saklar; yoksa burada hesaplanır).
## `starved`: verilirse açlıktan ölen hayvanlar buna eklenir ({hayvan: adet}; açık önce hayvanları öldürür).
static func accumulate(db: GameDb, s: GameStateData, dt: float, rates: Dictionary = {},
		starved: Dictionary = {}) -> Array[String]:
	var deserted: Array[String] = []
	if dt <= 0.0:
		return deserted
	if rates.is_empty():
		rates = village_rates(db, s)
	Livestock.accumulate(db, s, dt / 3600.0, rates["herd"])
	var net: Dictionary = rates["net"]
	var cap: Dictionary = rates["cap"]
	var hours := dt / 3600.0
	for res_id in db.resource_ids:
		var value: float = s.resources[res_id] + net[res_id] * hours
		if value < 0.0 and res_id == db.balance.upkeep_resource:
			s.starvation += -value
		s.resources[res_id] = clampf(value, 0.0, cap[res_id])
	if s.starvation > 0.0:
		var died := Livestock.starve(db, s)
		for animal: String in died:
			starved[animal] = int(starved.get(animal, 0)) + died[animal]
	var per := db.balance.starvation_deficit_per_desertion
	while s.starvation >= per:
		var unit_id := _hungriest_unit(db, s)
		if unit_id.is_empty():
			# Köyde birlik yoksa bu köyün müttefik köylerindeki desteklerinden biri terk eder.
			if not _desert_from_support(db, s, deserted):
				s.starvation = 0.0
				break
			s.starvation -= per
			continue
		s.troops[unit_id] -= 1
		s.starvation -= per
		deserted.append(unit_id)
	return deserted


## Bağlam köyünün net üretimi ve kapasiteleri (accumulate'in `rates`'i).
static func village_rates(db: GameDb, s: GameStateData) -> Dictionary:
	var cap := {}
	for res_id in db.resource_ids:
		cap[res_id] = capacity(db, s, res_id)
	return {"net": net_per_hour(db, s), "cap": cap, "herd": Livestock.rates(db, s)}


## Bu köyden çıkmış desteklerden birim başına en çok tüketen bir birlik terk eder. Terk eden olduysa true.
static func _desert_from_support(db: GameDb, s: GameStateData, deserted: Array[String]) -> bool:
	var best_group: SupportGroup = null
	var best_host: VillageState = null
	var best_unit := ""
	for pair in Support.abroad(s, s.player.id, s.village.id):
		var group: SupportGroup = pair[1]
		for unit_id: String in group.troops:
			if group.troops[unit_id] > 0 and (best_unit.is_empty()
					or unit_upkeep(db, s, unit_id) > unit_upkeep(db, s, best_unit)):
				best_group = group
				best_host = pair[0]
				best_unit = unit_id
	if best_group == null:
		return false
	best_group.troops[best_unit] -= 1
	if Combat.total(best_group.troops) <= 0:
		best_host.support.erase(best_group)
	deserted.append(best_unit)
	return true


## Köydeki birlikler içinde birim başına en çok tüketeni (eşitlikte verideki ilk sıradaki); yoksa "".
static func _hungriest_unit(db: GameDb, s: GameStateData) -> String:
	var best := ""
	for unit_id in db.unit_ids:
		if s.troops.get(unit_id, 0) > 0 and (best.is_empty() or unit_upkeep(db, s, unit_id) > unit_upkeep(db, s, best)):
			best = unit_id
	return best


## Test aracı: her kaynağı kapasitesine kadar doldurur. Eklenen toplamı döndürür.
static func fill_to_capacity(db: GameDb, s: GameStateData) -> float:
	var added := 0.0
	for res_id in db.resource_ids:
		var cap := float(capacity(db, s, res_id))
		added += maxf(0.0, cap - s.resources[res_id])
		s.resources[res_id] = maxf(s.resources[res_id], cap)
	return added


static func can_afford(s: GameStateData, cost: Dictionary[String, int]) -> bool:
	for res_id: String in cost:
		if s.resources.get(res_id, 0.0) < cost[res_id]:
			return false
	return true


## Maliyetin her kalemi kapasiteye sığıyor mu (sığmayan şey hiç biriktirilemez).
static func fits_capacity(db: GameDb, s: GameStateData, cost: Dictionary[String, int]) -> bool:
	for res_id: String in cost:
		if cost[res_id] > capacity(db, s, res_id):
			return false
	return true


static func pay(s: GameStateData, cost: Dictionary[String, int]) -> void:
	for res_id: String in cost:
		s.resources[res_id] -= cost[res_id]


## Kaynak ekler, kapasiteyi aşanı keser. Kaybolan toplam miktarı döndürür.
static func gain(db: GameDb, s: GameStateData, amounts: Dictionary[String, int]) -> float:
	var lost := 0.0
	for res_id: String in amounts:
		if res_id == Gold.ID:   # altın köy deposuna değil hazineye (sınırsız)
			Gold.add(s, amounts[res_id])
			continue
		if Livestock.is_animal(db, res_id):   # ganimetteki hayvanlar sürüye (Ağıl/Ahır kapasitesine kadar)
			Livestock.add(db, s, res_id, amounts[res_id])
			continue
		var cap := float(capacity(db, s, res_id))
		var value: float = s.resources.get(res_id, 0.0) + amounts[res_id]
		lost += maxf(0.0, value - cap)
		s.resources[res_id] = minf(value, cap)
	return lost
