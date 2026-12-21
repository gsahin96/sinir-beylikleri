class_name Caravans
extends RefCounted
## Köyler arası otomatik hammadde (Görkem'in isteği, 2026-12-06). Saf fonksiyonlar.
##   Gönderen: Pazar'ı (caravan etkili bina) olan ve "diğer köylere otomatik hammadde yolla" açık köy
##     (VillageState.auto_supply). Her kaynakta deposunun reserve_ratio'sunun üstündekini gönderebilir.
##   Alıcı: aynı oyuncunun valisi kaynak bekleyen köyü (vali sırasının başı veya otomatik geliştirmenin seçtiği iş
##     yalnızca kaynak yüzünden bekliyor: Governor.head + head_status FAIL_RESOURCES). Eksik kalan miktarı ister;
##     yolda kendisine kervan varsa istemez.
##   Kervan: oyuncunun seferi (Expedition.TYPE_CARAVAN; x, y alıcı köy, target_id alıcı köy, loot yük, from_village
##     gönderen); bir seferde en fazla capacity_per_level × Pazar seviyesi × √oyun hızı; yol süresi uzaklık ÷ speed (kare/sa)
##     × 3600 ÷ oyun hızı. Varınca yük alıcının deposuna girer (sığmayan kaybolur); dönüşü yoktur. Alıcı köy
##     artık oyuncunun değilse yük gönderen köye geri konur.
##   Denetim: oyuncu başına her check_interval_hours oyun saatinde bir (PlayerState.caravan_check_at), yalnızca
##     gönderen köy varken (Simulation.EVENT_CARAVAN). Gönderen en yakın köyden seçilir.
##   Elle gönderim (Görkem'in isteği, 2026-12-11; send): Pazar'dan kendi başka köyüne istenen miktarlar. Kervan
##     kapasitesi köyün yoldaki tüm kervanlarıyla (otomatik dahil) paylaşılır: yoldaki yük + yeni yük ≤ kapasite;
##     kervan varınca kapasite boşalır.

const RESULT_OK := ""
const FAIL_NO_MARKET := "no_market"
const FAIL_TARGET := "target"
const FAIL_EMPTY := "empty"
const FAIL_CAPACITY := "capacity"
const FAIL_RESOURCES := "resources"


## Kervan kurallarını taşıyan bina (Pazar; yoksa null).
static func building(db: GameDb) -> BuildingDef:
	var list := db.buildings_with_effect("caravan")
	return list[0] if not list.is_empty() else null


static func rules(db: GameDb) -> Dictionary:
	var b := building(db)
	return b.effects["caravan"] if b != null else {}


## Köy gönderen olabilir mi (açık ve Pazar'ı var).
static func is_supplier(db: GameDb, v: VillageState) -> bool:
	var b := building(db)
	return v.auto_supply and b != null and int(v.building_levels.get(b.id, 0)) > 0


## Bir kervanın taşıyabileceği toplam (gönderen köyün Pazar seviyesiyle).
static func capacity(db: GameDb, s: GameStateData, v: VillageState) -> int:
	var b := building(db)
	if b == null:
		return 0
	var base := int(rules(db)["capacity_per_level"]) * int(v.building_levels.get(b.id, 0))
	# Medrese › Kervan yolları (bağlam: köyün sahibi); oyun hızının kareköküyle artar (Görkem, 2026-12-21).
	return roundi(base * ResearchTree.factor(db, s, ResearchTree.CARAVAN_CAPACITY) * Combat.speed_carry(s))


## Köyden çıkmış, yoldaki kervanların toplam yükü.
static func in_transit(s: GameStateData, v: VillageState) -> int:
	var total := 0
	for move in s.moves:
		if move.type == Expedition.TYPE_CARAVAN and move.from_village == v.id:
			for res_id: String in move.loot:
				total += int(move.loot[res_id])
	return total


## Köyün şimdi gönderebileceği yük (kapasite − yoldaki yük, en az 0).
static func free_capacity(db: GameDb, s: GameStateData, v: VillageState) -> int:
	return maxi(0, capacity(db, s, v) - in_transit(s, v))


## Elle gönderim denetimi: bağlam köyünden `target_id` köyüne `amounts` (kaynak → miktar).
static func check_send(db: GameDb, s: GameStateData, target_id: int, amounts: Dictionary) -> String:
	var b := building(db)
	if b == null or s.building_level(b.id) <= 0:
		return FAIL_NO_MARKET
	var target := s.village_by_id(target_id)
	if target == null or target == s.village:
		return FAIL_TARGET
	var total := 0
	for res_id: Variant in amounts:
		if str(res_id) not in db.resource_ids or int(amounts[res_id]) < 0:
			return FAIL_EMPTY
		total += int(amounts[res_id])
	if total <= 0:
		return FAIL_EMPTY
	if total > free_capacity(db, s, s.village):
		return FAIL_CAPACITY
	for res_id: Variant in amounts:
		if s.resources.get(str(res_id), 0.0) + Governor.AFFORD_EPSILON < int(amounts[res_id]):
			return FAIL_RESOURCES
	return RESULT_OK


## Bağlam köyünden elle kervan gönderir (yük hemen düşer). Başarılıysa RESULT_OK.
static func send(db: GameDb, s: GameStateData, target_id: int, amounts: Dictionary, now: float) -> String:
	var result := check_send(db, s, target_id, amounts)
	if result != RESULT_OK:
		return result
	var target := s.village_by_id(target_id)
	var load: Dictionary[String, int] = {}
	for res_id: Variant in amounts:
		if int(amounts[res_id]) > 0:
			load[str(res_id)] = int(amounts[res_id])
			s.resources[str(res_id)] = maxf(0.0, s.resources[str(res_id)] - int(amounts[res_id]))
	var move := Expedition.new()
	move.id = s.take_id()
	move.type = Expedition.TYPE_CARAVAN
	move.x = target.x
	move.y = target.y
	move.target_id = target.id
	move.from_village = s.village.id
	move.loot = load
	move.start_time = now
	move.end_time = now + travel_time(db, s, s.village, target)
	s.moves.append(move)
	return RESULT_OK


## Bağlam oyuncusunun bir sonraki kervan denetimi anı (gönderen köy yoksa veya tek köy varsa INF).
static func next_check_time(db: GameDb, s: GameStateData) -> float:
	if s.villages.size() < 2:
		return INF
	for v in s.villages:
		if is_supplier(db, v):
			return s.player.caravan_check_at
	return INF


## Yolda alıcıya giden kervan var mı.
static func en_route(s: GameStateData, receiver: VillageState) -> Expedition:
	for move in s.moves:
		if move.type == Expedition.TYPE_CARAVAN and move.target_id == receiver.id:
			return move
	return null


## Köyün valisinin beklediği eksik kaynaklar (kaynak → miktar; beklemiyorsa boş). Bağlam geri konur.
static func needs(db: GameDb, s: GameStateData, v: VillageState) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var previous := s.use_village(v)
	if Governor.is_appointed(s):
		# Yalnızca kaynak yüzünden bekleyen adayların en ucuzunun eksiği (bir seferde bir iş).
		var best: Dictionary[String, int] = {}
		var best_total := INF
		var memo := {}
		for slot in Governor.PLAN_SLOTS:
			for item in Governor.candidates(db, s, slot, memo):
				if Governor.head_status(db, s, item) != Construction.FAIL_RESOURCES:
					continue
				var cost := Governor.item_cost(db, s, item)
				var total := Governor.total_cost(cost)
				if total < best_total:
					best = cost
					best_total = total
		for res_id: String in best:
			var missing := ceili(best[res_id] - s.resources.get(res_id, 0.0))
			if missing > 0:
				result[res_id] = missing
	s.use_village(previous)
	return result


## Gönderenin kendine ayırdığı depo oranı (oyuncunun seçtiği; seçmediyse veri varsayılanı).
static func reserve_of(db: GameDb, v: VillageState) -> float:
	return v.supply_reserve if v.supply_reserve >= 0.0 else float(rules(db).get("reserve_ratio", 0.5))


## Seçilebilecek oranlar (caravan.reserve_options).
static func reserve_options(db: GameDb) -> Array[float]:
	var options: Array[float] = []
	options.assign(rules(db).get("reserve_options", [0.5]))
	return options


## Gönderenin verebileceği (deposunun seçili oranının üstü).
static func spare(db: GameDb, s: GameStateData, v: VillageState) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var previous := s.use_village(v)
	var ratio := reserve_of(db, v)
	for res_id in db.resource_ids:
		var amount := floori(s.resources[res_id] - ratio * Economy.capacity(db, s, res_id))
		if amount > 0:
			result[res_id] = amount
	s.use_village(previous)
	return result


## Denetim: kaynak bekleyen her köye en yakın uygun gönderenden kervan yollar; sonraki denetimi kurar.
## Dönen: [{"kind": "caravan_sent", "move": Expedition, "village": alıcı}]
static func tick(db: GameDb, s: GameStateData, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	s.player.caravan_check_at = t + float(rules(db).get("check_interval_hours", 1.0)) * 3600.0 / maxf(s.speed, 0.001)
	for receiver in s.villages:
		if en_route(s, receiver) != null:
			continue
		var wanted := needs(db, s, receiver)
		if wanted.is_empty():
			continue
		var move := _dispatch(db, s, receiver, wanted, t)
		if move != null:
			results.append({"kind": "caravan_sent", "move": move, "village": receiver})
	return results


static func _dispatch(db: GameDb, s: GameStateData, receiver: VillageState, wanted: Dictionary[String, int],
		t: float) -> Expedition:
	var suppliers: Array[VillageState] = []
	for v in s.villages:
		if v != receiver and is_supplier(db, v):
			suppliers.append(v)
	suppliers.sort_custom(func(a: VillageState, b: VillageState) -> bool:
		return Vector2(a.x - receiver.x, a.y - receiver.y).length() < Vector2(b.x - receiver.x, b.y - receiver.y).length())
	for supplier in suppliers:
		var available := spare(db, s, supplier)
		var load: Dictionary[String, int] = {}
		var total := 0
		for res_id: String in wanted:
			var amount := mini(wanted[res_id], available.get(res_id, 0))
			if amount > 0:
				load[res_id] = amount
				total += amount
		if total <= 0:
			continue
		var cap := free_capacity(db, s, supplier)   # elle gönderilenlerle paylaşılır
		if cap <= 0:
			continue
		if total > cap:
			var scale := float(cap) / total
			for res_id: String in load.keys():
				load[res_id] = floori(load[res_id] * scale)
				if load[res_id] <= 0:
					load.erase(res_id)
		if load.is_empty():
			continue
		for res_id: String in load:
			supplier.resources[res_id] -= load[res_id]
		var move := Expedition.new()
		move.id = s.take_id()
		move.type = Expedition.TYPE_CARAVAN
		move.x = receiver.x
		move.y = receiver.y
		move.target_id = receiver.id
		move.from_village = supplier.id
		move.loot = load
		move.start_time = t
		move.end_time = t + travel_time(db, s, supplier, receiver)
		s.moves.append(move)
		return move
	return null


## Kervanın hızı (kare/sa): Medrese › Yol bilgisi ve Ulak hızlandırır (medeniyet hızı almaz).
static func speed(db: GameDb, s: GameStateData) -> float:
	return float(rules(db).get("speed", 1.0)) * (1.0 + ResearchTree.bonus(db, s, ResearchTree.MARCH_SPEED)
			+ ResearchTree.bonus(db, s, ResearchTree.CARAVAN_SPEED))


## Kervanın yol süresi (gerçek saniye; March.seconds).
static func travel_time(db: GameDb, s: GameStateData, from: VillageState, to: VillageState) -> float:
	return March.seconds(db, s, from.x, from.y, to.x, to.y, speed(db, s))


## Varış (bağlam: oyuncu). Dönen olay: {"kind": "caravan_arrived", "move", "village", "lost"}.
static func arrive(db: GameDb, s: GameStateData, move: Expedition) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var receiver := s.village_by_id(move.target_id)
	var destination := receiver if receiver != null else s.village_or_capital(move.from_village)
	var previous := s.use_village(destination)
	var lost := Economy.gain(db, s, move.loot)
	s.use_village(previous)
	results.append({"kind": "caravan_arrived", "move": move, "village": destination, "lost": lost})
	return results
