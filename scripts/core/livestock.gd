class_name Livestock
extends RefCounted
## Hayvancılık (Görkem'in isteği ve sayıları, 2026-12-16; data/livestock.json, docs/TASARIM_HAYVANCILIK.md).
## Saf fonksiyonlar; bağlam köyü (s.village) üzerinden çalışır.
##   - Sürü köyündür (VillageState.herd: hayvan → adet, doğum kesirli biriktiği için float). Yeni köy `start` ile başlar.
##   - Doğum: barınağın (etkisi herd olan bina: Ağıl koyun/sığır, Ahır at) seviyesine göre saatlik tablo × mevsim
##     çarpanı × hız, kapasiteye kadar (Economy.accumulate).
##   - Kış yemi: season_feed'deki mevsimlerde hayvan başına winter_feed × hız tahıl (Economy.upkeep_per_hour).
##     Tahıl açığı önce hayvanları öldürür (starve_order), sonra birlikleri (Economy.accumulate).
##   - 2. sürüm (2026-12-16 gece): koyun yıl boyu tahıl yer, süt verir (ürünler köyde birikir, Ağıl'a göre kapasite);
##     kesimle deri ve et (Tabakhane, Aşhane: Workshop); tarla yükseltmesi öküz harcar (field_oxen; Construction).
##     Birinci sürümün bonusları (koyun indirimi, sığır tahılı) veriden kalktı; kod `bonus` alanını hâlâ okur.
##   - Birlikler hayvan harcar (UnitDef.animals; Training). Çarşı'da satılır (sell). Kazanılan saldırıda hedef köyün
##     sürüsünden loot_share sürülür (steal; Raids.defend), ganimetle eve döner (Economy.gain → add).

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
## Satış için gereken bina (sell_requires, oyuncunun herhangi bir köyünde) yok.
const FAIL_LOCKED := "locked"
## Satılacak kadar hayvan yok / adet geçersiz.
const FAIL_COUNT := "count"
## Eğitimde hayvan yetmiyor (Training.FAIL_ANIMALS ile aynı).
const FAIL_ANIMALS := "animals"


static func is_animal(db: GameDb, id: String) -> bool:
	return db.livestock.has(id)


## Yeni köyün sürüsü.
static func start_herd(db: GameDb) -> Dictionary[String, float]:
	var herd: Dictionary[String, float] = {}
	for id in db.livestock.ids:
		herd[id] = float(db.livestock.animals[id]["start"])
	return herd


## Hayvanın barınağı olan bina ("" yoksa; GameDb her hayvanın tek barınağı olduğunu doğrular).
static func housing(db: GameDb, animal: String) -> String:
	for b in db.buildings_with_effect("herd"):
		if animal in (b.effects["herd"] as Array):
			return b.id
	return ""


## Barınağın bağlam köyündeki seviyesi (tablo sırası; bina yoksa 0).
static func level(db: GameDb, s: GameStateData, animal: String) -> int:
	var building_id := housing(db, animal)
	var table: Array = db.livestock.animals[animal]["capacity"]
	return clampi(s.building_level(building_id) if not building_id.is_empty() else 0, 0, table.size() - 1)


static func capacity(db: GameDb, s: GameStateData, animal: String) -> int:
	var table: Array = db.livestock.animals[animal]["capacity"]
	return int(table[level(db, s, animal)])


## Şu anki mevsimin doğum çarpanı (tabloda olmayan mevsim 1).
static func season_birth_factor(db: GameDb, s: GameStateData) -> float:
	return float(db.livestock.season_births.get(str(Seasons.current(db, s).get("id", "")), 1.0))


## Şu anki mevsimin kış yemi çarpanı (tabloda olmayan mevsim 0: hayvanlar otlar).
static func season_feed_factor(db: GameDb, s: GameStateData) -> float:
	return float(db.livestock.season_feed.get(str(Seasons.current(db, s).get("id", "")), 0.0))


## Saatlik doğum (hız ve mevsim dahil).
static func births_per_hour(db: GameDb, s: GameStateData, animal: String) -> float:
	var table: Array = db.livestock.animals[animal]["births"]
	return float(table[level(db, s, animal)]) * season_birth_factor(db, s) * s.speed


## Bağlam köyündeki adet (tam sayı).
static func count(s: GameStateData, animal: String) -> int:
	return floori(s.village.herd.get(animal, 0.0) + 1e-6)


## Bağlam köyündeki toplam hayvan.
static func total(db: GameDb, s: GameStateData) -> int:
	var n := 0
	for id in db.livestock.ids:
		n += count(s, id)
	return n


## Hayvanların yediği tahıl, saatlik (hız dahil): yıl boyu `upkeep` (koyun) + mevsimine göre `winter_feed` (kışın
## öküz ve at).
static func feed_per_hour(db: GameDb, s: GameStateData) -> float:
	var factor := season_feed_factor(db, s)
	var total_feed := 0.0
	for id in db.livestock.ids:
		var a: Dictionary = db.livestock.animals[id]
		total_feed += s.village.herd.get(id, 0.0) * (float(a["upkeep"]) + float(a["winter_feed"]) * factor)
	return total_feed * s.speed


## Yalnızca kış yemi (arayüz dökümü için; yıl boyu yiyenler hariç).
static func winter_feed_per_hour(db: GameDb, s: GameStateData) -> float:
	var factor := season_feed_factor(db, s)
	var total_feed := 0.0
	for id in db.livestock.ids:
		total_feed += s.village.herd.get(id, 0.0) * float(db.livestock.animals[id]["winter_feed"]) * factor
	return total_feed * s.speed


# --- Ürünler (süt, deri, et; 2. sürüm) ---

## Şu anki mevsimin ürün çarpanı (tabloda olmayan 1).
static func season_product_factor(db: GameDb, s: GameStateData) -> float:
	return float(db.livestock.season_products.get(str(Seasons.current(db, s).get("id", "")), 1.0))


## Ürün kapasitesi: kesilen hayvanın barınağının (Ağıl) seviyesine göre.
static func product_capacity(db: GameDb, s: GameStateData) -> int:
	var table := db.livestock.product_capacity
	if table.is_empty():
		return 0
	var building_id := housing(db, db.livestock.slaughter_animal)
	var lvl := s.building_level(building_id) if not building_id.is_empty() else 0
	return table[clampi(lvl, 0, table.size() - 1)]


## Bağlam köyündeki ürün miktarı (tam sayı).
static func product(s: GameStateData, id: String) -> int:
	return floori(s.village.products.get(id, 0.0) + 1e-6)


## Ürünün saatlik üretimi (hız ve mevsim dahil): Σ hayvan × hayvan başına üretim.
static func product_per_hour(db: GameDb, s: GameStateData, id: String) -> float:
	var total_rate := 0.0
	for animal in db.livestock.ids:
		var per: float = (db.livestock.animals[animal]["products"] as Dictionary).get(id, 0.0)
		if per > 0.0:
			total_rate += s.village.herd.get(animal, 0.0) * per
	return total_rate * season_product_factor(db, s) * s.speed


## Ürün ekler, kapasiteyi aşanı keser. Kaybolan miktarı döndürür.
static func add_product(db: GameDb, s: GameStateData, id: String, amount: float) -> float:
	var now_amount: float = s.village.products.get(id, 0.0)
	var limit := float(product_capacity(db, s))
	var kept := clampf(limit - now_amount, 0.0, maxf(0.0, amount))
	s.village.products[id] = now_amount + kept
	return maxf(0.0, amount) - kept


## Ürün harcar (yetmiyorsa false, hiçbir şey düşmez).
static func pay_products(s: GameStateData, cost: Dictionary) -> bool:
	for id: String in cost:
		if product(s, id) < int(cost[id]):
			return false
	for id: String in cost:
		s.village.products[id] = maxf(0.0, s.village.products.get(id, 0.0) - int(cost[id]))
	return true


# --- Kesim ---

## Kesim için gereken bina var mı.
static func can_slaughter_here(db: GameDb, s: GameStateData) -> bool:
	for building_id: String in db.livestock.slaughter_requires:
		if s.building_level(building_id) < db.livestock.slaughter_requires[building_id]:
			return false
	return true


static func check_slaughter(db: GameDb, s: GameStateData, n: int) -> String:
	if not can_slaughter_here(db, s):
		return FAIL_LOCKED
	if n <= 0 or count(s, db.livestock.slaughter_animal) < n:
		return FAIL_COUNT
	return RESULT_OK


## `n` hayvan keser: her biri slaughter_yield ürün (kapasiteye kadar). Dönen: {"code", "gained": {ürün: adet},
## "lost": {ürün: adet}}.
static func slaughter(db: GameDb, s: GameStateData, n: int) -> Dictionary:
	var code := check_slaughter(db, s, n)
	if code != RESULT_OK:
		return {"code": code}
	var animal := db.livestock.slaughter_animal
	s.village.herd[animal] = s.village.herd[animal] - n
	var gained := {}
	var lost := {}
	for id: String in db.livestock.slaughter_yield:
		var amount: int = db.livestock.slaughter_yield[id] * n
		var wasted := roundi(add_product(db, s, id, amount))
		gained[id] = amount - wasted
		if wasted > 0:
			lost[id] = wasted
	return {"code": RESULT_OK, "gained": gained, "lost": lost}


# --- Öküzle tarla ---

## Arazinin bir sonraki yükseltmesinin hayvan bedeli (field_oxen; türü uymuyorsa ya da en yüksek seviyedeyse boş).
static func field_oxen(db: GameDb, s: GameStateData, index: int) -> Dictionary[String, int]:
	if index < 0 or index >= s.field_levels.size():
		return {} as Dictionary[String, int]
	return field_oxen_at(db, index, s.field_levels[index])


## `from_level`'dan bir üste yükseltmenin hayvan bedeli.
static func field_oxen_at(db: GameDb, index: int, from_level: int) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var l := db.livestock
	if l.field_oxen_animal.is_empty() or index < 0 or index >= db.fields.layout.size() \
			or db.fields.layout[index] != l.field_oxen_type:
		return result
	var target := from_level + 1
	if target < 1 or target > l.field_oxen_by_level.size():
		return result
	var n := l.field_oxen_by_level[target - 1]
	if n > 0:
		result[l.field_oxen_animal] = n
	return result


## Bu hayvan bedeli doğana kadar kalan saniye (yetiyorsa 0; doğum yoksa INF).
static func seconds_until_animals(db: GameDb, s: GameStateData, cost: Dictionary[String, int]) -> float:
	var wait := 0.0
	for id: String in cost:
		var have: float = s.village.herd.get(id, 0.0)
		if have + 1e-6 >= cost[id]:
			continue
		var rate := births_per_hour(db, s, id)
		if rate <= 0.0 or cost[id] > capacity(db, s, id):
			return INF
		wait = maxf(wait, (cost[id] - have) / rate * 3600.0)
	return wait


## Bir hayvanın bu adetteki bonusu: her per_animals hayvan value, en çok max.
static func bonus_value(db: GameDb, animal: String, n: int) -> float:
	var bonus: Dictionary = db.livestock.animals[animal]["bonus"]
	if bonus.is_empty():
		return 0.0
	return minf(float(bonus["max"]), floori(n / float(bonus["per_animals"])) * float(bonus["value"]))


## Nüfusun tahıl tüketimindeki indirim (0..1; koyun).
static func upkeep_reduction(db: GameDb, s: GameStateData) -> float:
	var total_reduction := 0.0
	for id in db.livestock.ids:
		var bonus: Dictionary = db.livestock.animals[id]["bonus"]
		if not bonus.is_empty() and bonus["type"] == LivestockDef.BONUS_POPULATION_UPKEEP:
			total_reduction += bonus_value(db, id, count(s, id))
	return clampf(total_reduction, 0.0, 1.0)


## Kaynak → üretim bonusu (sığır: tahıl).
static func production_bonus(db: GameDb, s: GameStateData) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	for id in db.livestock.ids:
		var bonus: Dictionary = db.livestock.animals[id]["bonus"]
		if not bonus.is_empty() and bonus["type"] == LivestockDef.BONUS_PRODUCTION:
			var value := bonus_value(db, id, count(s, id))
			if value > 0.0:
				result[bonus["resource"]] = result.get(bonus["resource"], 0.0) + value
	return result


## Economy.village_rates'in sürü kısmı: {"births": {hayvan: saatlik}, "cap": {hayvan: kapasite}}.
static func rates(db: GameDb, s: GameStateData) -> Dictionary:
	var births := {}
	var cap := {}
	for id in db.livestock.ids:
		births[id] = births_per_hour(db, s, id)
		cap[id] = capacity(db, s, id)
	var made := {}
	for id in db.livestock.product_ids:
		made[id] = product_per_hour(db, s, id)
	return {"births": births, "cap": cap, "products": made, "product_cap": product_capacity(db, s)}


## `hours` boyunca doğum. Kapasiteyi aşan doğum kaybolur; kapasitenin üstündeki sürü (ganimet, yıkılan bina)
## ölmez, yalnızca büyümez.
static func accumulate(db: GameDb, s: GameStateData, hours: float, herd_rates: Dictionary) -> void:
	if hours <= 0.0:
		return
	var births: Dictionary = herd_rates["births"]
	var cap: Dictionary = herd_rates["cap"]
	for id in db.livestock.ids:
		var now_count: float = s.village.herd.get(id, 0.0)
		var limit := float(cap.get(id, 0))
		if now_count < limit:
			s.village.herd[id] = minf(limit, now_count + float(births.get(id, 0.0)) * hours)
	var made: Dictionary = herd_rates.get("products", {})
	var product_limit := float(herd_rates.get("product_cap", 0))
	for id: String in made:
		var have: float = s.village.products.get(id, 0.0)
		if have < product_limit:
			s.village.products[id] = minf(product_limit, have + float(made[id]) * hours)


## Açlık: sayaçtaki açığın her starvation_per_animal birimi bir hayvanı öldürür (starve_order sırasıyla). Ölenleri
## {hayvan: adet} döndürür; sayaç hayvan kalmayınca birliklere kalır (Economy.accumulate).
static func starve(db: GameDb, s: GameStateData) -> Dictionary[String, int]:
	var died: Dictionary[String, int] = {}
	var per := db.livestock.starvation_per_animal
	for id in db.livestock.starve_order:
		while s.starvation >= per and count(s, id) > 0:
			s.village.herd[id] = s.village.herd[id] - 1.0
			s.starvation -= per
			died[id] = died.get(id, 0) + 1
		if s.starvation < per:
			break
	return died


## Hayvan ekler (ganimet), kapasiteyi aşanı keser. Kaybolan adedi döndürür.
static func add(db: GameDb, s: GameStateData, animal: String, amount: int) -> int:
	if amount <= 0 or not is_animal(db, animal):
		return 0
	var now_count: float = s.village.herd.get(animal, 0.0)
	var limit := float(capacity(db, s, animal))
	var room := maxf(0.0, limit - now_count)
	var kept := mini(amount, floori(room + 1e-6))
	s.village.herd[animal] = now_count + kept
	return amount - kept


## Kazanılan saldırı: hedef köyün (bağlam) her hayvan türünden loot_share'i çıkarır, {hayvan: adet} döndürür
## (yalnızca sıfırdan büyükler).
static func steal(db: GameDb, s: GameStateData) -> Dictionary[String, int]:
	var taken: Dictionary[String, int] = {}
	for id in db.livestock.ids:
		var n := floori(count(s, id) * db.livestock.loot_share + 1e-6)
		if n > 0:
			s.village.herd[id] = s.village.herd[id] - n
			taken[id] = n
	return taken


## Birliğin `n` adedinin hayvan bedeli.
static func unit_cost(db: GameDb, unit_id: String, n: int) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for id: String in db.units[unit_id].animals:
		result[id] = db.units[unit_id].animals[id] * n
	return result


static func can_pay(s: GameStateData, cost: Dictionary[String, int]) -> bool:
	for id: String in cost:
		if count(s, id) < cost[id]:
			return false
	return true


static func pay(s: GameStateData, cost: Dictionary[String, int]) -> void:
	for id: String in cost:
		s.village.herd[id] = maxf(0.0, s.village.herd.get(id, 0.0) - cost[id])


## Hayvanlarla en çok kaç birlik eğitilebilir (hayvan istemiyorsa −1: sınır yok).
static func max_units(s: GameStateData, db: GameDb, unit_id: String) -> int:
	var best := -1
	for id: String in db.units[unit_id].animals:
		var per: int = db.units[unit_id].animals[id]
		if per > 0:
			var n := floori(count(s, id) / float(per))
			best = n if best < 0 else mini(best, n)
	return best


## `n` birliğin hayvanları doğana kadar kalan saniye (yetiyorsa 0; doğum yoksa ya da kapasite yetmiyorsa INF).
## Doğum hızı şu anki mevsimle (vali ve köy emri için yaklaşık bekleme).
static func seconds_until(db: GameDb, s: GameStateData, unit_id: String, n: int = 1) -> float:
	var wait := 0.0
	for id: String in db.units[unit_id].animals:
		var need: int = db.units[unit_id].animals[id] * n
		var have: float = s.village.herd.get(id, 0.0)
		if have + 1e-6 >= need:
			continue
		var rate := births_per_hour(db, s, id)
		if rate <= 0.0 or need > capacity(db, s, id):
			return INF
		wait = maxf(wait, (need - have) / rate * 3600.0)
	return wait


## Satış için gereken bina oyuncunun bir köyünde var mı.
static func can_sell_anywhere(db: GameDb, s: GameStateData) -> bool:
	for v in s.player.villages:
		var ok := true
		for building_id: String in db.livestock.sell_requires:
			if v.building_levels.get(building_id, 0) < db.livestock.sell_requires[building_id]:
				ok = false
				break
		if ok:
			return true
	return false


## Satılabilir mal mı: hayvan ya da satış fiyatı olan ürün (süt).
static func is_sellable(db: GameDb, id: String) -> bool:
	return is_animal(db, id) or (db.livestock.products.has(id) and int(db.livestock.products[id]["sell_gold"]) > 0)


## `batches` parti (her biri sell_batch hayvan ya da ürün) satışının getireceği altın.
static func sale_gold(db: GameDb, id: String, batches: int) -> int:
	var per := int(db.livestock.animals[id]["sell_gold"]) if is_animal(db, id) \
			else int(db.livestock.products.get(id, {}).get("sell_gold", 0))
	return per * maxi(0, batches)


## Köydeki satılabilir miktar (hayvan ya da ürün).
static func stock(s: GameStateData, db: GameDb, id: String) -> int:
	return count(s, id) if is_animal(db, id) else product(s, id)


static func check_sell(db: GameDb, s: GameStateData, id: String, batches: int) -> String:
	if not is_sellable(db, id):
		return FAIL_INVALID
	if not can_sell_anywhere(db, s):
		return FAIL_LOCKED
	if batches <= 0 or stock(s, db, id) < batches * db.livestock.sell_batch:
		return FAIL_COUNT
	return RESULT_OK


## Bağlam köyünün sürüsünden ya da ürününden satar; altın hazineye.
static func sell(db: GameDb, s: GameStateData, id: String, batches: int) -> String:
	var result := check_sell(db, s, id, batches)
	if result != RESULT_OK:
		return result
	if is_animal(db, id):
		s.village.herd[id] = s.village.herd[id] - batches * db.livestock.sell_batch
	else:
		s.village.products[id] = s.village.products[id] - batches * db.livestock.sell_batch
	Gold.add(s, sale_gold(db, id, batches))
	return RESULT_OK
