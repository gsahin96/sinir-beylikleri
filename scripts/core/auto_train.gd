class_name AutoTrain
extends RefCounted
## Köy emri: sürekli birlik üretimi (Görkem'in isteği, 2026-12-06; ör. "yalnız Mızrakçı üret"). Saf fonksiyonlar.
##   Köy başına tek tür (VillageState.auto_train; "" = emir yok); eğitilebilir sıradan birimler (Göçmen ve Reis
##   değil). Birimin eğitim binasının sırası boşken kaynak yettiği kadar birlik sipariş edilir:
##   - valinin sıradaki işleri (her yuvanın Governor.head'i) için gereken kaynağa dokunulmaz;
##   - köyün saatlik net tahılı yeni birliklerle sıfırın altına inmez (inmiyorsa en az bir birlik);
##   - eşik (VillageState.auto_train_threshold): her kaynağın depo kapasitesinin bu oranı ayrılır, yalnızca üstündeki
##     kısım harcanır ("hammaddeler %50'yi geçince üret"; yalnızca oyuncunun emrinde, valinin odağında değil).
##   Olay adımlıdır (Simulation.EVENT_AUTO_TRAIN): sıra boşken ve sipariş verilebiliyorsa hemen, yalnız kaynak
##   bekleniyorsa yeteceği an; tahıl sınırı veya kilit varsa beklenmez (bir sonraki olayda yeniden bakılır).
## Valinin odağı (AutoBuild.focus; Savunma/Saldırı): oyuncunun köy emri yoksa odağın `train` listesinden her eğitim
## binası için ilk açılmış birim sipariş edilir (binalar paralel). Odak siparişlerinde ordunun tahıl tüketimi
## tarlaların brüt tahılının army_crop_share'ini geçmez (army_limit). Odak eğitimi her eğitim binasında
## train_batch_hours oyun saatinde bir sipariş verir; sipariş en fazla köyün saatlik gelirinin train_share'i kadardır
## (en az 1 birlik); vakti gelince valinin kendi seçtiği inşaatlar ona yer bırakır (Governor.effective_cost).

const RESULT_OK := ""
const FAIL_INVALID := "invalid"


## Emir verilebilecek birim mi.
static func is_orderable(db: GameDb, unit_id: String) -> bool:
	if not db.units.has(unit_id):
		return false
	var unit := db.units[unit_id]
	return unit.trainable and not unit.settler and not unit.conqueror


## Emrin eşiğini ayarlar (balance.auto_train_thresholds'tan biri). Bağlam köyü.
static func set_threshold(db: GameDb, s: GameStateData, ratio: float) -> String:
	for option in db.balance.auto_train_thresholds:
		if is_equal_approx(option, ratio):
			s.village.auto_train_threshold = option
			return RESULT_OK
	return FAIL_INVALID


## Emri ayarlar ("" kapatır). Bağlam köyü.
static func set_order(db: GameDb, s: GameStateData, unit_id: String) -> String:
	if not unit_id.is_empty() and (not is_orderable(db, unit_id) or unit_id not in Civilizations.units(db, s)):
		return FAIL_INVALID
	s.village.auto_train = unit_id
	return RESULT_OK


## Ayrılan kaynak: valinin sıradaki işleri (odak siparişlerinde yalnız oyuncunun sırası) ve oyuncunun emrinde eşik.
static func reserve(db: GameDb, s: GameStateData, focus_order: bool = false) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	if not focus_order and s.village.auto_train_threshold > 0.0:
		for res_id in db.resource_ids:
			result[res_id] = ceili(Economy.capacity(db, s, res_id) * s.village.auto_train_threshold)
	if not Governor.is_appointed(s):
		return result
	# Eşik seçildiyse eşiğin üstü askere gider: otomatik geliştirmede valinin kendi seçtiği işler (hep kaynak beklediği
	# için) ayrılmaz, yalnızca oyuncunun sıraya eklediği işler ayrılır (Görkem, 2026-12-11: %25'te hiç asker çıkmıyordu).
	# Tek havuz (Görkem, 2026-12-11): sürekli üretim, valinin sırasında başlayacak sıradaki işe (adayların en ucuzu)
	# yer bırakır; o iş başlayınca pay bir sonrakine geçer.
	var player_only := not focus_order and s.village.auto_train_threshold > 0.0
	var next: Dictionary[String, int] = {}
	var next_total := INF
	var memo := {}
	for slot: String in Governor.PLAN_SLOTS:
		if focus_order and s.queue.has(slot):
			continue   # odak eğitimi: inşaatı süren yuvanın işine ayırmaz
		for item in Governor.candidates(db, s, slot, memo):
			if (player_only or focus_order) and not s.plan.has(item):
				continue   # valinin kendi seçtiği işler ayrılmaz
			var cost := Governor.item_cost(db, s, item)
			var total := Governor.total_cost(cost)
			if total < next_total:
				next = cost
				next_total = total
	for res_id: String in next:
		result[res_id] = result.get(res_id, 0) + next[res_id]
	return result


## Eğitim binasının sırası boş mu (emir yalnız o zaman sipariş verir).
static func is_idle(db: GameDb, s: GameStateData, unit_id: String) -> bool:
	return Training.queue_for(db, s, Training.training_building(db, unit_id)).is_empty()


## Bağlam köyünde verilecek emirler: oyuncunun köy emri, yoksa (otomatik geliştirmede) odağın birimleri (her eğitim
## binası için listede ilk açılmış birim).
static func orders(db: GameDb, s: GameStateData) -> Array[String]:
	var result: Array[String] = []
	if not s.village.auto_train.is_empty():
		if is_orderable(db, s.village.auto_train) and s.village.auto_train in Civilizations.units(db, s):
			result.append(s.village.auto_train)
		return result
	if not AutoBuild.is_active(s):
		return result
	var used_buildings := {}
	for role: String in AutoBuild.focus_rules(db, AutoBuild.focus(db, s)).get("train", []):
		var unit_id := Civilizations.unit_for_role(db, s, role)   # odak listesi rolleri yazar (Osmanlı kimlikleri)
		if not is_orderable(db, unit_id) or not Training.is_unlocked(db, s, unit_id):
			continue
		var building := Training.training_building(db, unit_id)
		if used_buildings.has(building):
			continue
		used_buildings[building] = true
		result.append(unit_id)
	return result


## Odak siparişi mi (ordu üst sınırı yalnız bunlarda).
static func _is_focus_order(s: GameStateData) -> bool:
	return s.village.auto_train.is_empty()


## Ordu üst sınırı: ordunun tahıl tüketimi tarlaların brüt tahıl üretiminin army_crop_share'ini geçmez.
static func army_limit(db: GameDb, s: GameStateData, unit_id: String) -> int:
	var share := float(AutoBuild.focus_config(db).get("army_crop_share", 1.0))
	var fields_crop := 0.0
	var bonuses := Economy.production_bonus(db, s)
	for i in s.field_levels.size():
		if Construction.field_type(db, i).resource == db.balance.upkeep_resource:
			fields_crop += Economy.field_production_per_hour(db, s, i, -1, bonuses)
	var room := share * fields_crop - Economy.army_upkeep(db, s) * s.speed
	var upkeep := Economy.unit_upkeep(db, s, unit_id) * s.speed
	if upkeep <= 0.0:
		return 1 << 30
	return maxi(0, floori(room / upkeep))


## Odak eğitiminde bu birimin bir sonraki sipariş anı: son siparişten train_batch_hours oyun saati sonra; bir birliğin
## bedeli gelir payıyla (train_share) o sürede birikmiyorsa biriktiği süre sonra (sipariş en az 1 birliktir; önceden
## zayıf köy her oyun saatinde gelirinden pahalı bir birlik ısmarlıyor, araziye kaynak kalmıyordu; Görkem 2026-12-21).
static func next_batch_time(db: GameDb, s: GameStateData, unit_id: String) -> float:
	if not s.village.auto_train_last.has(unit_id):
		return -INF
	var hours := maxf(float(AutoBuild.focus_config(db).get("train_batch_hours", 1.0)), unit_hours(db, s, unit_id))
	return s.village.auto_train_last[unit_id] + hours * 3600.0 / maxf(s.speed, 0.001)


## Bir birliğin bedelinin gelir payıyla (train_share × oyun saati başına gelir) biriktiği oyun saati (gelir yoksa INF).
static func unit_hours(db: GameDb, s: GameStateData, unit_id: String) -> float:
	var share := float(AutoBuild.focus_config(db).get("train_share", 1.0))
	var income := Economy.production_per_hour(db, s)
	var hours := 0.0
	for res_id: String in db.units[unit_id].cost:
		var c: int = db.units[unit_id].cost[res_id]
		if c <= 0:
			continue
		var per_game_hour := float(income.get(res_id, 0.0)) / maxf(s.speed, 0.001) * share
		hours = maxf(hours, c / per_game_hour if per_game_hour > 0.0 else INF)
	return hours


## Vakti gelmiş (sıra boş, süre doldu, sınırlar izin veriyor) odak siparişlerinin birer birliklik bedeli; köy
## yuvasındaki vali işi bunu bırakır (Governor.effective_cost). Odak siparişi yoksa boş.
static func due_batch_cost(db: GameDb, s: GameStateData) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	if not _is_focus_order(s):
		return result
	for unit_id in orders(db, s):
		if not is_idle(db, s, unit_id) or s.last < next_batch_time(db, s, unit_id):
			continue
		if crop_limit(db, s, unit_id) < 1 or army_limit(db, s, unit_id) < 1:
			continue
		for res_id: String in db.units[unit_id].cost:
			result[res_id] = result.get(res_id, 0) + db.units[unit_id].cost[res_id]
	return result


## Odak siparişinin gelir payı sınırı: her kaynakta train_share × oyun saati başına gelir × train_batch_hours (en az 1).
## Gelir oyun saati başına (production_per_hour gerçek saat başınadır, hız dahil): sipariş her oyun saatinde verildiği
## için önceden bütçe oyun hızı kadar büyüyordu (×200'de gelirin 80 katı); saldırı/savunma odaklı vali araziye hiç
## kaynak bırakmıyordu (Görkem 2026-12-21: "YZ'ler çok yavaş gelişiyor").
static func share_limit(db: GameDb, s: GameStateData, unit_id: String) -> int:
	var config := AutoBuild.focus_config(db)
	var budget_hours := float(config.get("train_share", 1.0)) * float(config.get("train_batch_hours", 1.0)) \
			/ maxf(s.speed, 0.001)
	var income := Economy.production_per_hour(db, s)
	var n := 1 << 30
	for res_id: String in db.units[unit_id].cost:
		var c: int = db.units[unit_id].cost[res_id]
		if c > 0:
			n = mini(n, floori(float(income.get(res_id, 0.0)) * budget_hours / c))
	return maxi(1, n)


## Tahıl sınırına göre en fazla kaç birlik (net tahıl saatte ≥ 0 kalacak şekilde).
static func crop_limit(db: GameDb, s: GameStateData, unit_id: String) -> int:
	var upkeep := Economy.unit_upkeep(db, s, unit_id) * s.speed
	if upkeep <= 0.0:
		return 1 << 30
	var net: float = Economy.net_per_hour(db, s)[db.balance.upkeep_resource]
	return maxi(0, floori(net / upkeep))


## Şimdi sipariş edilebilecek adet (sıra doluysa, kilitliyse veya sınırlar izin vermiyorsa 0). `unit_id` boşsa
## ilk emir.
static func count(db: GameDb, s: GameStateData, unit_id: String = "") -> int:
	if unit_id.is_empty():
		var list := orders(db, s)
		unit_id = list[0] if not list.is_empty() else ""
	if unit_id.is_empty() or not is_orderable(db, unit_id) or not Training.is_unlocked(db, s, unit_id):
		return 0
	if not is_idle(db, s, unit_id):
		return 0
	var kept := reserve(db, s, _is_focus_order(s))
	var cost := db.units[unit_id].cost
	var n := crop_limit(db, s, unit_id)
	if _is_focus_order(s):
		n = mini(n, mini(army_limit(db, s, unit_id), share_limit(db, s, unit_id)))
		if s.last < next_batch_time(db, s, unit_id):
			return 0
	for res_id: String in cost:
		if cost[res_id] <= 0:
			continue
		# Kayan nokta payı: kaynağın yeteceği hesaplanan anda miktar bedelin hemen altında kalabilir.
		var free: float = s.resources.get(res_id, 0.0) - kept.get(res_id, 0) + Governor.AFFORD_EPSILON
		n = mini(n, floori(free / cost[res_id]))
	var by_animals := Livestock.max_units(s, db, unit_id)   # atlı at, kuşatma makinesi sığır ister
	if by_animals >= 0:
		n = mini(n, by_animals)
	return maxi(n, 0)


## Bağlam köyünde emirlerin en erken işlem anı (bekleyecek bir şey yoksa INF).
static func next_action_time(db: GameDb, s: GameStateData) -> float:
	if s.village.auto_train_hold >= s.last:
		return INF   # sipariş verilemedi: bir sonraki olayda yeniden bakılır
	var best := INF
	for unit_id in orders(db, s):
		best = minf(best, _next_time_for(db, s, unit_id))
	return best


static func _next_time_for(db: GameDb, s: GameStateData, unit_id: String) -> float:
	if not Training.is_unlocked(db, s, unit_id) or not is_idle(db, s, unit_id):
		return INF   # sıra boşalınca (teslim olayı) yeniden bakılır
	if _is_focus_order(s) and s.last < next_batch_time(db, s, unit_id):
		return next_batch_time(db, s, unit_id)
	if count(db, s, unit_id) >= 1:
		return s.last
	if crop_limit(db, s, unit_id) < 1 or (_is_focus_order(s) and army_limit(db, s, unit_id) < 1):
		return INF
	var need: Dictionary[String, int] = reserve(db, s, _is_focus_order(s))
	for res_id: String in db.units[unit_id].cost:
		need[res_id] = need.get(res_id, 0) + db.units[unit_id].cost[res_id]
	var wait := maxf(Governor.seconds_until_affordable(db, s, need), Livestock.seconds_until(db, s, unit_id))
	return s.last + maxf(wait, Governor.MIN_WAIT_SEC) if wait < INF else INF


## Sipariş verir (şimdi verilebilen ilk emir). Dönen: {"unit_id", "count"} veya boş.
static func act(db: GameDb, s: GameStateData, now: float) -> Dictionary:
	var unit_id := ""
	var n := 0
	for candidate in orders(db, s):
		n = count(db, s, candidate)
		if n >= 1:
			unit_id = candidate
			break
	if n < 1:
		return {}
	var total := Training.total_cost(db, unit_id, n)
	for res_id: String in total:   # payın içindeki eksik tamamlanır (en çok AFFORD_EPSILON)
		if s.resources.get(res_id, 0.0) < total[res_id]:
			s.resources[res_id] = float(total[res_id])
	if Training.start(db, s, unit_id, n, now) != Training.RESULT_OK:
		return {}
	if _is_focus_order(s):
		s.village.auto_train_last[unit_id] = now
	return {"unit_id": unit_id, "count": n}
