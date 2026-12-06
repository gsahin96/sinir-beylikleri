class_name Market
extends RefCounted
## Pazar takası: bir kaynaktan X ver, başka bir kaynaktan taban(X × takas oranı) al.
## Takas oranı trade_rate etkili binalardan (Pazar): base + per_level × seviye (seviye ≥ 1).

## Yapılan takas sayısı (s.counters; görevler).
const COUNTER := "trades"
const RESULT_OK := ""
const FAIL_NO_MARKET := "no_market"
const FAIL_SAME_RESOURCE := "same_resource"
const FAIL_AMOUNT := "amount"
const FAIL_NOT_ENOUGH := "not_enough"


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


## `amount` verince alınacak miktar.
static func received(db: GameDb, s: GameStateData, amount: int) -> int:
	return floori(amount * rate(db, s))


static func check_trade(db: GameDb, s: GameStateData, give: String, get_res: String, amount: int) -> String:
	if rate(db, s) <= 0.0:
		return FAIL_NO_MARKET
	if give == get_res or give not in db.resource_ids or get_res not in db.resource_ids:
		return FAIL_SAME_RESOURCE
	if amount <= 0:
		return FAIL_AMOUNT
	if s.resources.get(give, 0.0) < amount:
		return FAIL_NOT_ENOUGH
	return RESULT_OK


## Takası yapar. Sonuç: {"result": kod, "received": depoya giren, "lost": sığmayan}
static func trade(db: GameDb, s: GameStateData, give: String, get_res: String, amount: int) -> Dictionary:
	var result := check_trade(db, s, give, get_res, amount)
	if result != RESULT_OK:
		return {"result": result, "received": 0, "lost": 0.0}
	var out := received(db, s, amount)
	s.resources[give] -= amount
	var lost := Economy.gain(db, s, {get_res: out} as Dictionary[String, int])
	s.flags["traded"] = true
	s.counters[COUNTER] = int(s.counters.get(COUNTER, 0)) + 1
	return {"result": RESULT_OK, "received": out - roundi(lost), "lost": lost}
