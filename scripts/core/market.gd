class_name Market
extends RefCounted
## Pazar takası: bir kaynaktan X ver, başka bir kaynaktan taban(X × takas oranı × alınan kaynağın çarpanı) al.
## Takas oranı trade_rate etkili binalardan (Pazar): base + per_level × seviye (seviye ≥ 1).
## Enflasyon (Görkem'in isteği, 2026-12-08; trade_rate.inflation): oyuncunun bir kaynaktan aldığı miktar o kaynağın
## alım baskısına eklenir; çarpan = en az min_factor, 1 − step × baskı / per_amount. Baskı her half_life_hours oyun
## saatinde yarıya iner (s.market_pressure: kaynak → {value, time}; tembel hesap).

## Yapılan takas sayısı (s.counters; görevler).
const COUNTER := "trades"
const RESULT_OK := ""
const FAIL_NO_MARKET := "no_market"
const FAIL_SAME_RESOURCE := "same_resource"
const FAIL_AMOUNT := "amount"
const FAIL_NOT_ENOUGH := "not_enough"
## Verilen miktar karşılığında hiç kaynak gelmez (oran × miktar 1'den az): kaynak boşuna yanardı.
const FAIL_NOTHING_RECEIVED := "nothing_received"


## Takas oranı; takas yapan bina yoksa 0.
## Tek tıkla takasın miktarı (trade_rate.quick_amount; tanımlı değilse 0).
static func quick_amount(db: GameDb) -> int:
	for b in db.buildings_with_effect("trade_rate"):
		if b.effects["trade_rate"].has("quick_amount"):
			return int(b.effects["trade_rate"]["quick_amount"])
	return 0


static func rate(db: GameDb, s: GameStateData) -> float:
	var best := 0.0
	for b in db.buildings_with_effect("trade_rate"):
		var level := s.building_level(b.id)
		if level > 0:
			var trade: Dictionary = b.effects["trade_rate"]
			best = maxf(best, float(trade["base"]) + float(trade["per_level"]) * level)
	return best


## Enflasyon kuralları (trade_rate.inflation; yoksa {}).
static func inflation(db: GameDb) -> Dictionary:
	for b in db.buildings_with_effect("trade_rate"):
		if b.effects["trade_rate"].has("inflation"):
			return b.effects["trade_rate"]["inflation"]
	return {}


## Kaynağın şu anki alım baskısı (zamanla yarılanır).
static func pressure(db: GameDb, s: GameStateData, res_id: String) -> float:
	var rules := inflation(db)
	var entry: Dictionary = s.market_pressure.get(res_id, {})
	if rules.is_empty() or entry.is_empty():
		return 0.0
	var hours := maxf(0.0, s.last - float(entry["time"])) * s.speed / 3600.0
	return float(entry["value"]) * pow(0.5, hours / float(rules["half_life_hours"]))


## Kaynağın fiyat çarpanı (1 = enflasyon yok).
static func price_factor(db: GameDb, s: GameStateData, res_id: String) -> float:
	var rules := inflation(db)
	if rules.is_empty():
		return 1.0
	var drop := float(rules["step"]) * pressure(db, s, res_id) / float(rules["per_amount"])
	return maxf(float(rules["min_factor"]), 1.0 - drop)


## `amount` verince alınacak miktar (`get_res` verilirse onun enflasyon çarpanıyla).
static func received(db: GameDb, s: GameStateData, amount: int, get_res: String = "") -> int:
	var factor := price_factor(db, s, get_res) if not get_res.is_empty() else 1.0
	return floori(amount * rate(db, s) * factor + 0.0001)


static func check_trade(db: GameDb, s: GameStateData, give: String, get_res: String, amount: int) -> String:
	if rate(db, s) <= 0.0:
		return FAIL_NO_MARKET
	if give == get_res or give not in db.resource_ids or get_res not in db.resource_ids:
		return FAIL_SAME_RESOURCE
	if amount <= 0:
		return FAIL_AMOUNT
	if s.resources.get(give, 0.0) < amount:
		return FAIL_NOT_ENOUGH
	if received(db, s, amount, get_res) <= 0:
		return FAIL_NOTHING_RECEIVED
	return RESULT_OK


## Takası yapar. Sonuç: {"result": kod, "received": depoya giren, "lost": sığmayan}
static func trade(db: GameDb, s: GameStateData, give: String, get_res: String, amount: int) -> Dictionary:
	var result := check_trade(db, s, give, get_res, amount)
	if result != RESULT_OK:
		return {"result": result, "received": 0, "lost": 0.0}
	var out := received(db, s, amount, get_res)
	s.resources[give] -= amount
	if not inflation(db).is_empty():
		s.market_pressure[get_res] = {"value": pressure(db, s, get_res) + out, "time": s.last}
	var lost := Economy.gain(db, s, {get_res: out} as Dictionary[String, int])
	s.flags["traded"] = true
	s.counters[COUNTER] = int(s.counters.get(COUNTER, 0)) + 1
	return {"result": RESULT_OK, "received": out - roundi(lost), "lost": lost}
