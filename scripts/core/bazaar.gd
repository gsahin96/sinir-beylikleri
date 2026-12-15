class_name Bazaar
extends RefCounted
## Çarşı (Görkem'in isteği ve kararları, 2026-12-15; Albion Online'daki pazar gibi; kurallar data/bazaar.json).
## Saf fonksiyonlar. Dünyada tek çarşı: ilanlar s.bazaar_listings (herkes görür; çevrimiçinde görüntüyle gider).
## İlan: {"id", "seller": oyuncu kimliği (0 = gezgin tüccar), "good": eşya kimliği ("pala+3") veya GOOD_SCROLL,
##        "price": altın, "listed": an, "expires": an (0 = süresiz; tüccar ilanları), "buy_at": tüccarın bu oyuncu
##        ilanını alacağı an (0 = almayacak)}.
## Oyuncu çantasındaki eşyayı veya bir parşömeni ilana koyar (ücretsiz, süresiz; geri çekince çantaya döner). Alan
## oyuncu altını öder; satıcı oyuncuysa fiyatın (1 − vergi)'si onun hazinesine, vergi oyundan çıkar. Gezgin tüccarlar
## her aralıkta birkaç ilan getirir (değer × markup) ve ucuz (değer × buy_max_ratio'ya kadar) oyuncu ilanlarını bir
## süre sonra alır. Satışlar satıcının defterine yazılır (PlayerState.bazaar_log, son LOG_SIZE).

const RESULT_OK := ""
const FAIL_CLOSED := "closed"           # oyuncunun hiçbir köyünde Pazar yok
const FAIL_INVALID := "invalid"
const FAIL_PRICE := "price"
const FAIL_LIMIT := "limit"             # en çok ilan
const FAIL_GOLD := "gold"
const FAIL_BAG_FULL := "bag_full"
const FAIL_OWN := "own"                 # kendi ilanını alamaz
const FAIL_NOT_OWNER := "not_owner"
const GOOD_SCROLL := "scroll"
const MERCHANT := 0
const LOG_SIZE := 20


## Bağlam oyuncusunun herhangi bir köyü şartı (Pazar 1) sağlıyor mu.
static func is_open(db: GameDb, s: GameStateData) -> bool:
	for v in s.villages:
		var ok := true
		for building_id: String in db.bazaar.requires:
			if int(v.building_levels.get(building_id, 0)) < db.bazaar.requires[building_id]:
				ok = false
				break
		if ok:
			return true
	return false


## Malın değeri (altın): eşya derece değeri × artı çarpanı^artı; parşömen sabit.
static func value(db: GameDb, good: String) -> float:
	if good == GOOD_SCROLL:
		return db.bazaar.scroll_value
	var it := HeroItems.item(db, good)
	if it.is_empty():
		return 0.0
	return db.bazaar.tier_values[int(it["tier"])] * pow(db.bazaar.plus_factor, HeroItems.plus_of(good))


## Tüccarın satış fiyatı.
static func merchant_price(db: GameDb, good: String) -> int:
	return maxi(db.bazaar.min_price, roundi(value(db, good) * db.bazaar.merchant_markup))


## Tüccarın bir oyuncu ilanı için ödeyeceği en yüksek fiyat (bundan pahalısını almaz).
static func merchant_limit(db: GameDb, good: String) -> int:
	return floori(value(db, good) * db.bazaar.buy_max_ratio + 1e-6)


## Satıştan satıcıya kalan (vergi düşülmüş).
static func income(db: GameDb, price: int) -> int:
	return floori(price * (1.0 - db.bazaar.tax) + 1e-6)


static func find(s: GameStateData, listing_id: int) -> Dictionary:
	for listing in s.bazaar_listings:
		if int(listing["id"]) == listing_id:
			return listing
	return {}


static func listings_of(s: GameStateData, player_id: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for listing in s.bazaar_listings:
		if int(listing["seller"]) == player_id:
			result.append(listing)
	return result


## Çantadaki `index`. eşyayı (index < 0 ise bir parşömeni) `price` altına ilana koyar. Dönen: {"code", "listing"}.
static func list_good(db: GameDb, s: GameStateData, index: int, price: int, now: float) -> Dictionary:
	var result := {"code": RESULT_OK, "listing": {}}
	if not is_open(db, s):
		result["code"] = FAIL_CLOSED
		return result
	var good := ""
	if index < 0:
		good = GOOD_SCROLL if s.hero_scrolls > 0 else ""
	elif index < s.hero_items.size():
		good = s.hero_items[index]
	if good.is_empty() or (good != GOOD_SCROLL and HeroItems.item(db, good).is_empty()):
		result["code"] = FAIL_INVALID
		return result
	if price < db.bazaar.min_price or price > db.bazaar.max_price:
		result["code"] = FAIL_PRICE
		return result
	if listings_of(s, s.player.id).size() >= db.bazaar.max_listings:
		result["code"] = FAIL_LIMIT
		return result
	if good == GOOD_SCROLL:
		s.hero_scrolls -= 1
	else:
		s.hero_items.remove_at(index)
	var listing := {"id": s.take_id(), "seller": s.player.id, "good": good, "price": price, "listed": now,
			"expires": 0.0, "buy_at": 0.0}
	if price <= merchant_limit(db, good) and db.bazaar.buy_wait_max_hours > 0.0:
		var rng := SeededRandom.new(s.bazaar_rng)
		var hours := db.bazaar.buy_wait_min_hours + rng.next_float() * (db.bazaar.buy_wait_max_hours
				- db.bazaar.buy_wait_min_hours)
		s.bazaar_rng = rng.state()
		listing["buy_at"] = now + hours * 3600.0 / maxf(s.speed, 0.001)
	s.bazaar_listings.append(listing)
	result["listing"] = listing
	return result


## Bağlam oyuncusu kendi ilanını geri çeker: mal çantasına (parşömen sayacına) döner.
static func cancel(db: GameDb, s: GameStateData, listing_id: int) -> String:
	var listing := find(s, listing_id)
	if listing.is_empty():
		return FAIL_INVALID
	if int(listing["seller"]) != s.player.id:
		return FAIL_NOT_OWNER
	var good := str(listing["good"])
	if good != GOOD_SCROLL and HeroItems.bag_full(db, s):
		return FAIL_BAG_FULL
	_give(db, s, good)
	s.bazaar_listings.erase(listing)
	return RESULT_OK


## Bağlam oyuncusu ilanı satın alır. Dönen: {"code", "good", "price", "seller"}.
static func buy(db: GameDb, s: GameStateData, listing_id: int, now: float) -> Dictionary:
	var listing := find(s, listing_id)
	var result := {"code": RESULT_OK, "good": str(listing.get("good", "")), "price": int(listing.get("price", 0)),
			"seller": int(listing.get("seller", -1))}
	if listing.is_empty():
		result["code"] = FAIL_INVALID
	elif not is_open(db, s):
		result["code"] = FAIL_CLOSED
	elif int(listing["seller"]) == s.player.id:
		result["code"] = FAIL_OWN
	elif not Gold.can_pay(s, int(listing["price"])):
		result["code"] = FAIL_GOLD
	elif str(listing["good"]) != GOOD_SCROLL and HeroItems.bag_full(db, s):
		result["code"] = FAIL_BAG_FULL
	if result["code"] != RESULT_OK:
		return result
	Gold.pay(s, int(listing["price"]))
	_give(db, s, str(listing["good"]))
	s.bazaar_listings.erase(listing)
	_pay_seller(db, s, listing, s.player.name, now)
	return result


## Malı bağlam oyuncusuna verir (eşya çantaya, birleşme denetlenir; parşömen sayaca).
static func _give(db: GameDb, s: GameStateData, good: String) -> void:
	if good == GOOD_SCROLL:
		s.hero_scrolls += 1
	else:
		s.hero_items.append(good)
		HeroItems.merge(db, s)


## Satıcı oyuncuysa hazinesine vergisi düşülmüş bedel ve defterine kayıt. Tüccarın sattığı malın parası oyundan çıkar.
static func _pay_seller(db: GameDb, s: GameStateData, listing: Dictionary, buyer: String, now: float) -> void:
	var seller := s.player_by_id(int(listing["seller"]))
	if seller == null:
		return
	var gain := income(db, int(listing["price"]))
	seller.gold += gain
	seller.bazaar_log.push_front({"time": now, "good": listing["good"], "price": listing["price"], "income": gain,
			"buyer": buyer})
	if seller.bazaar_log.size() > LOG_SIZE:
		seller.bazaar_log.resize(LOG_SIZE)


## Sıradaki çarşı olayının anı (tüccar gelişi, tüccar ilanının süresi, tüccarın alımı); yoksa INF. İstemcide
## (s.remote) hiç yok.
static func next_event_time(db: GameDb, s: GameStateData) -> float:
	if s.remote:
		return INF   # istemcinin yerel tahmininde tüccarlar gelmez, almaz: sunucunun görüntüsü getirir
	var t := s.bazaar_next if s.bazaar_next > 0.0 and db.bazaar.merchant_interval_hours > 0.0 else INF
	for listing in s.bazaar_listings:
		if float(listing["expires"]) > 0.0:
			t = minf(t, float(listing["expires"]))
		if float(listing["buy_at"]) > 0.0:
			t = minf(t, float(listing["buy_at"]))
	return t


## `t` anında vadesi gelen çarşı olaylarını işler. Dönen: [{"kind": "sold", "player": satıcı, "good", "price",
## "income"} | {"kind": "arrived", "player": 0, "count"} | {"kind": "left", "player": 0, "count"}].
static func tick(db: GameDb, s: GameStateData, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var left := 0
	for listing in s.bazaar_listings.duplicate():
		if float(listing["expires"]) > 0.0 and float(listing["expires"]) <= t:
			s.bazaar_listings.erase(listing)
			left += 1
		elif float(listing["buy_at"]) > 0.0 and float(listing["buy_at"]) <= t:
			s.bazaar_listings.erase(listing)
			_pay_seller(db, s, listing, "", t)
			results.append({"kind": "sold", "player": int(listing["seller"]), "good": listing["good"],
					"price": listing["price"], "income": income(db, int(listing["price"]))})
	if left > 0:
		results.append({"kind": "left", "player": MERCHANT, "count": left})
	if s.bazaar_next > 0.0 and s.bazaar_next <= t and db.bazaar.merchant_interval_hours > 0.0:
		var count := _merchants_arrive(db, s, s.bazaar_next)
		s.bazaar_next += db.bazaar.merchant_interval_hours * 3600.0 / maxf(s.speed, 0.001)
		if s.bazaar_next <= t:   # uzun boşlukta biriken gelişler: bir sonrakini şimdiden sonraya kur
			s.bazaar_next = t + db.bazaar.merchant_interval_hours * 3600.0 / maxf(s.speed, 0.001)
		if count > 0:
			results.append({"kind": "arrived", "player": MERCHANT, "count": count})
	return results


## Tüccarlar birkaç ilan getirir (çarşıdaki tüccar ilanı sınırına kadar). Eklenen sayıyı döndürür.
static func _merchants_arrive(db: GameDb, s: GameStateData, t: float) -> int:
	var rules := db.bazaar
	var rng := SeededRandom.new(s.bazaar_rng)
	var count := rules.merchant_count_min + rng.next_int(rules.merchant_count_max - rules.merchant_count_min + 1)
	var room := rules.merchant_max_listings - listings_of(s, MERCHANT).size()
	var added := 0
	for i in mini(count, room):
		var good := _merchant_good(db, rng)
		if good.is_empty():
			continue
		s.bazaar_listings.append({"id": s.take_id(), "seller": MERCHANT, "good": good,
				"price": merchant_price(db, good), "listed": t,
				"expires": t + rules.merchant_lifetime_hours * 3600.0 / maxf(s.speed, 0.001), "buy_at": 0.0})
		added += 1
	s.bazaar_rng = rng.state()
	return added


static func _merchant_good(db: GameDb, rng: SeededRandom) -> String:
	var rules := db.bazaar
	if rng.next_float() < rules.merchant_scroll_share:
		return GOOD_SCROLL
	var items := db.hero.items
	var slot := HeroItems._pick_slot(items, rng.next_float())
	var tier := _weighted(rules.merchant_tier_weights, rng.next_float())
	var plus := mini(_weighted(rules.merchant_plus_weights, rng.next_float()), items.max_plus())
	var candidates := items.items_for(slot, tier)
	if candidates.is_empty():
		return ""
	return HeroItems.with_plus(candidates[rng.next_int(candidates.size())], plus)


## Ağırlıklı seçim (`roll` 0..1); sıra numarası.
static func _weighted(weights: Array[float], roll: float) -> int:
	var total := 0.0
	for w in weights:
		total += w
	var pick := roll * total
	for i in weights.size():
		if pick < weights[i]:
			return i
		pick -= weights[i]
	return maxi(0, weights.size() - 1)
