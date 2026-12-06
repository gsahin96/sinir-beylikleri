class_name AutoTrain
extends RefCounted
## Köy emri: sürekli birlik üretimi (Görkem'in isteği, 2026-12-06; ör. "yalnız Mızrakçı üret"). Saf fonksiyonlar.
##   Köy başına tek tür (VillageState.auto_train; "" = emir yok); eğitilebilir sıradan birimler (Göçer ve Subaşı
##   değil). Birimin eğitim binasının sırası boşken kaynak yettiği kadar birlik sipariş edilir:
##   - valinin sıradaki işleri (her yuvanın Governor.head'i) için gereken kaynağa dokunulmaz;
##   - köyün saatlik net tahılı yeni birliklerle sıfırın altına inmez (inmiyorsa en az bir birlik).
##   Olay adımlıdır (Simulation.EVENT_AUTO_TRAIN): sıra boşken ve sipariş verilebiliyorsa hemen, yalnız kaynak
##   bekleniyorsa yeteceği an; tahıl sınırı veya kilit varsa beklenmez (bir sonraki olayda yeniden bakılır).

const RESULT_OK := ""
const FAIL_INVALID := "invalid"


## Emir verilebilecek birim mi.
static func is_orderable(db: GameDb, unit_id: String) -> bool:
	if not db.units.has(unit_id):
		return false
	var unit := db.units[unit_id]
	return unit.trainable and not unit.settler and not unit.conqueror


## Emri ayarlar ("" kapatır). Bağlam köyü.
static func set_order(db: GameDb, s: GameStateData, unit_id: String) -> String:
	if not unit_id.is_empty() and not is_orderable(db, unit_id):
		return FAIL_INVALID
	s.village.auto_train = unit_id
	return RESULT_OK


## Valinin sıradaki işleri için ayrılan kaynak (vali yoksa boş).
static func reserve(db: GameDb, s: GameStateData) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	if not Governor.is_appointed(s):
		return result
	for slot in GameStateData.SLOTS:
		var item := Governor.head(db, s, slot)
		if item == null:
			continue
		var cost := Governor.item_cost(db, s, item)
		for res_id: String in cost:
			result[res_id] = result.get(res_id, 0) + cost[res_id]
	return result


## Eğitim binasının sırası boş mu (emir yalnız o zaman sipariş verir).
static func is_idle(db: GameDb, s: GameStateData, unit_id: String) -> bool:
	return Training.queue_for(db, s, Training.training_building(db, unit_id)).is_empty()


## Tahıl sınırına göre en fazla kaç birlik (net tahıl saatte ≥ 0 kalacak şekilde).
static func crop_limit(db: GameDb, s: GameStateData, unit_id: String) -> int:
	var upkeep := Economy.unit_upkeep(db, s, unit_id) * s.speed
	if upkeep <= 0.0:
		return 1 << 30
	var net: float = Economy.net_per_hour(db, s)[db.balance.upkeep_resource]
	return maxi(0, floori(net / upkeep))


## Şimdi sipariş edilebilecek adet (sıra doluysa, kilitliyse veya sınırlar izin vermiyorsa 0).
static func count(db: GameDb, s: GameStateData) -> int:
	var unit_id := s.village.auto_train
	if unit_id.is_empty() or not is_orderable(db, unit_id) or not Training.is_unlocked(db, s, unit_id):
		return 0
	if not is_idle(db, s, unit_id):
		return 0
	var kept := reserve(db, s)
	var cost := db.units[unit_id].cost
	var n := crop_limit(db, s, unit_id)
	for res_id: String in cost:
		if cost[res_id] <= 0:
			continue
		# Kayan nokta payı: kaynağın yeteceği hesaplanan anda miktar bedelin hemen altında kalabilir.
		var free: float = s.resources.get(res_id, 0.0) - kept.get(res_id, 0) + Governor.AFFORD_EPSILON
		n = mini(n, floori(free / cost[res_id]))
	return maxi(n, 0)


## Bağlam köyünde emrin bir sonraki işlem anı (bekleyecek bir şey yoksa INF).
static func next_action_time(db: GameDb, s: GameStateData) -> float:
	var unit_id := s.village.auto_train
	if unit_id.is_empty() or not is_orderable(db, unit_id) or not Training.is_unlocked(db, s, unit_id):
		return INF
	if not is_idle(db, s, unit_id) or s.village.auto_train_hold >= s.last:
		return INF   # sıra boşalınca (teslim olayı) yeniden bakılır
	if count(db, s) >= 1:
		return s.last
	if crop_limit(db, s, unit_id) < 1:
		return INF
	var need: Dictionary[String, int] = reserve(db, s)
	for res_id: String in db.units[unit_id].cost:
		need[res_id] = need.get(res_id, 0) + db.units[unit_id].cost[res_id]
	var wait := Governor.seconds_until_affordable(db, s, need)
	return s.last + maxf(wait, Governor.MIN_WAIT_SEC) if wait < INF else INF


## Sipariş verir. Dönen: {"unit_id", "count"} veya boş.
static func act(db: GameDb, s: GameStateData, now: float) -> Dictionary:
	var n := count(db, s)
	if n < 1:
		return {}
	var unit_id := s.village.auto_train
	var total := Training.total_cost(db, unit_id, n)
	for res_id: String in total:   # payın içindeki eksik tamamlanır (en çok AFFORD_EPSILON)
		if s.resources.get(res_id, 0.0) < total[res_id]:
			s.resources[res_id] = float(total[res_id])
	if Training.start(db, s, unit_id, n, now) != Training.RESULT_OK:
		return {}
	return {"unit_id": unit_id, "count": n}
