class_name Bots
extends RefCounted
## Yapay zekâ oyuncular (Görkem'in isteği, 2026-12-12; deneme için, yalnızca çevrimiçi dünyada). Saf fonksiyonlar.
## Kurallar data/bots.json (BotsDef). Yapay zekâ sıradan bir oyuncudur (`PlayerState.ai`): köylerinde vali atanmış ve
## otomatik geliştirme açıktır, valinin odağıyla (focus_cycle) gelişir, asker eğitir ve oba/vaha yağmalar (AutoBuild,
## AutoTrain, AutoRaid). Bu dosya bunun üstüne, her check_hours oyun saatinde bir (`next_time`, `tick`):
##   - yeni köylerine de vali atar,
##   - takım arkadaşının köyüne başka oyuncunun yağması yürüyorsa destek yollar (`_support`),
##   - rakip oyuncuların köylerinden yenebileceği en yakınına yağma gönderir (`_attack`, tüm savaş birlikleriyle);
##     savunmayı köyün gerçek
##     durumundan tahmin eder (`estimate_defense`: köydeki ve kasabadaki askerler, destekler, Sur, evdeki kahraman).

## Dünyaya `count` yapay zekâ ekler (takımlı modda boş yeri en çok olan takımlara). Eklenenleri döndürür.
static func add_bots(db: GameDb, s: GameStateData, count: int, now: float) -> Array[PlayerState]:
	var added: Array[PlayerState] = []
	if not s.is_multiplayer():
		return added
	for i in count:
		var team := _team_for_new_bot(db, s)
		if Alliances.has_teams(db, s) and team < 0:
			break
		var p := add_bot(db, s, team, "", now)
		if p == null:
			break
		added.append(p)
	return added


## Tek yapay zekâ: `team`. takıma (herkes tekte −1), medeniyeti `civ` (boşsa sırayla), adı `bot_name` (boşsa sıradaki
## ad + name_suffix). Yer yoksa null.
static func add_bot(db: GameDb, s: GameStateData, team: int, civ: String, now: float,
		bot_name: String = "") -> PlayerState:
	var tile := World.spawn_tile(db, s, maxi(team, 0))
	if tile == World.NO_TILE:
		return null
	var index := bot_count(s)
	var civs := db.civilizations.ids
	if civ.is_empty() and not civs.is_empty():
		civ = civs[(s.map_seed + index) % civs.size()]
	var p := GameStateData.add_player(db, s, tile.x, tile.y, now, civ)
	p.ai = true
	p.name = bot_name if not bot_name.is_empty() else bot_display_name(db, index)
	if team >= 0 and Alliances.has_teams(db, s):
		Alliances.join(db, s, p.id, team)
	var previous := s.use_player(p)
	_setup_player(db, s, now)
	_setup_villages(db, s, db.bots.focus_cycle[index % db.bots.focus_cycle.size()])
	s.use_player(previous)
	p.bot_check_at = now + check_seconds(db, s)
	return p


## `index`. yapay zekânın adı ("Murad (YZ)").
static func bot_display_name(db: GameDb, index: int) -> String:
	return db.bots.names[index % db.bots.names.size()] + db.bots.name_suffix


static func bot_count(s: GameStateData) -> int:
	var n := 0
	for p in s.players:
		if p.ai:
			n += 1
	return n


static func check_seconds(db: GameDb, s: GameStateData) -> float:
	return db.bots.check_hours * 3600.0 / maxf(s.speed, 0.001)


## Bağlam oyuncusu yapay zekâysa bir sonraki karar anı, değilse INF.
static func next_time(s: GameStateData) -> float:
	return s.player.bot_check_at if s.player != null and s.player.ai else INF


## Kararlar (bağlam: yapay zekâ oyuncu). Dönen: [{"kind": "attack"|"support", "move": Expedition, "target": köy}].
static func tick(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	s.player.bot_check_at = now + check_seconds(db, s)
	var previous_village := s.village
	_setup_player(db, s, now)
	_setup_villages(db, s, "")
	_claim_quests(db, s)
	_recall_supports(db, s, now)
	results.append_array(_settle(db, s, now))
	results.append_array(_support(db, s, now))
	results.append_array(_attack(db, s, now))
	s.use_village(previous_village)
	return results


## YZ oyuncunun ayarları (Görkem, 2026-12-22; QA denemesinde askerlerinin çoğu eşkıya baskınlarında ölüyor,
## kahramanı 30 gün 1. seviyede saklanıyordu): kahraman baskınlarda köyü savunur, eşkıya baskını gelmez. Eski
## dünyalardaki YZ'ler için her kararda da uygulanır.
static func _setup_player(db: GameDb, s: GameStateData, now: float) -> void:
	s.hero_defends = true
	if s.raid_enabled:
		Raids.set_enabled(db, s, false, now)
	# Savunurken ölen kahraman dirilir: parşömen varsa onunla, yoksa bedelle (altın yetmezse bekler).
	if s.hero_dead and not Hero.is_reviving(s):
		var previous := s.use_village(s.capital())
		if Hero.check_scroll_revive(db, s) == Hero.RESULT_OK:
			Hero.scroll_revive(db, s)
		elif Hero.check_revive(db, s) == Hero.RESULT_OK:
			Hero.start_revive(db, s, now)
		s.use_village(previous)


## Göçmenle yeni köy (Görkem, 2026-12-22: YZ'ler 30 günde hiç köy kurmuyor, nüfusları ~800'de duruyordu). Köy
## hakkı boşsa ve Göçmen açıksa başkentte bir Göçmen eğitir; kaynak yetmezse başkentin otomatik geliştirmesi (ve ona
## bağlı eğitim ve yağma) bu karar aralığında durur, kaynak birikir (sonraki kararda _setup_villages yeniden açar).
## Göçmen köydeyse başkente en yakın boş kareye gider (önce bitişik: kasaba). Yeni köye sonraki kararda vali atanır.
static func _settle(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var capital := s.capital()
	var settler := ""
	for unit_id in Villages.settler_units(db):
		if unit_id in Civilizations.units(db, s):
			settler = unit_id
	if capital == null or settler.is_empty() or Villages.used(db, s) >= Villages.slots(db, s):
		return results
	var previous := s.use_village(capital)
	if capital.troops.get(settler, 0) > 0:
		var tile := _settle_tile(db, s, capital)
		var party: Dictionary[String, int] = {settler: 1}
		if tile != World.NO_TILE \
				and Expeditions.send(db, s, Expedition.TYPE_SETTLE, tile.x, tile.y, party, now) == Expeditions.RESULT_OK:
			results.append({"kind": "settle", "move": s.moves[s.moves.size() - 1], "target": null})
	elif Training.queued_count(s, settler) == 0:
		match Training.check_train(db, s, settler, 1):
			Training.RESULT_OK:
				Training.start(db, s, settler, 1, now)
			Training.FAIL_RESOURCES:
				capital.auto_develop = false   # Göçmene biriktir
	s.use_village(previous)
	return results


## Başkente en yakın köy kurulabilecek kare (halka halka, settle_radius'a kadar); yoksa NO_TILE.
static func _settle_tile(db: GameDb, s: GameStateData, capital: VillageState) -> Vector2i:
	for r in range(1, db.bots.settle_radius + 1):
		var best := World.NO_TILE
		var best_d := INF
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var x := capital.x + dx
				var y := capital.y + dy
				var d := World.distance_between(capital.x, capital.y, x, y)
				if d < best_d and Villages.check_found(db, s, x, y) == Villages.RESULT_OK:
					best = Vector2i(x, y)
					best_d = d
		if best != World.NO_TILE:
			return best
	return World.NO_TILE


## YZ oyuncunun arazi üretim çarpanı: dünyanın YZ zorluğu (bots.json › difficulties; Görkem 2026-12-21); insan 1.
static func production_factor(db: GameDb, s: GameStateData) -> float:
	return float(db.bots.difficulty(s.bot_difficulty)["production"]) if s.player != null and s.player.ai else 1.0


## Biten görevlerin ödüllerini alır (insan oyuncu gibi; ödül başkente, kapasiteyle sınırlı). Görkem 2026-12-21:
## YZ'ler hiç görev ödülü almıyordu (insan oyuncu 14. günde 134).
static func _claim_quests(db: GameDb, s: GameStateData) -> void:
	var previous := s.use_village(s.capital())
	for quest in db.quests:
		if Quests.check_claim(db, s, quest.id) == Quests.RESULT_OK:
			Quests.claim(db, s, quest.id)
	s.use_village(previous)


## Köylerde vali ve otomatik geliştirme (odak boşsa `focus`; "" ise başkentin odağı).
static func _setup_villages(db: GameDb, s: GameStateData, focus: String) -> void:
	var capital_focus := focus
	if capital_focus.is_empty() and s.capital() != null:
		capital_focus = s.capital().auto_focus
	var previous := s.village
	for v in s.villages:
		s.use_village(v)
		Governor.appoint(db, s)
		v.auto_develop = true
		if v.auto_focus.is_empty():
			v.auto_focus = capital_focus
	s.use_village(previous)


## Takımlı modda boş yeri en çok olan takım (eşitlikte küçük sıra); yer yoksa −1. Herkes tekte −1.
static func _team_for_new_bot(db: GameDb, s: GameStateData) -> int:
	if not Alliances.has_teams(db, s):
		return -1
	var best := -1
	var best_free := 0
	for i in s.alliances.size():
		var free := Alliances.capacity(db, s) - s.alliances[i].members.size()
		if free > best_free:
			best = i
			best_free = free
	return best


## Rakip oyuncunun köyünün tahmini savunması: Vector2(piyadeye, atlıya), Sur bonusu ve sabiti ve evdeki kahraman dahil.
static func estimate_defense(db: GameDb, s: GameStateData, target: VillageState) -> Vector2:
	var owner := s.owner_of(target)
	if owner == null:
		return Vector2.ZERO
	var previous_player := s.use_player(owner)
	var previous_village := s.use_village(target)
	var troops: Dictionary[String, int] = {}
	for v in Towns.members(s, target):
		troops = Combat.plus(troops, v.troops)
		for group in v.support:
			troops = Combat.plus(troops, group.troops)
	var factors := Research.factors(db, s, troops, false)
	var inf := 0.0
	var cav := 0.0
	for unit_id: String in troops:
		var unit: UnitDef = db.units.get(unit_id)
		if unit == null:
			continue
		var f: float = factors.get(unit_id, 1.0)
		inf += unit.defense_infantry * troops[unit_id] * f
		cav += unit.defense_cavalry * troops[unit_id] * f
	var wall := Raids.village_defense(db, s)
	# Evdeki kahraman Raids.defend'deki gibi: kendi savunması ve savunma bonusu (önceden sayılmıyordu; YZ askersiz ama
	# kahramanlı köye 2–4 askerle defalarca saldırıp kaybediyordu, Görkem 2026-12-21).
	var hero_home := Hero.defends_raid(s)
	var flat := float(wall["flat"]) + (Hero.defense(db, s) if hero_home else 0.0)
	var bonus := float(wall["bonus"]) + (Hero.defense_bonus(db, s) if hero_home else 0.0)
	s.use_village(previous_village)
	s.use_player(previous_player)
	return Vector2((inf + flat) * bonus, (cav + flat) * bonus)


## Oyuncu köylerine yoldaki yağmaları (gidiş).
static func _active_attacks(s: GameStateData) -> int:
	var n := 0
	for move in s.moves:
		if move.type == Expedition.TYPE_ATTACK and not move.is_return() and Pvp.target_village(s, move.x, move.y) != null:
			n += 1
	return n


## Rakip oyuncuların köylerinden birine yağma (her karar anında en fazla bir).
static func _attack(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if _active_attacks(s) >= db.bots.attack_max_active:
		return results
	var best := {}
	var best_distance := INF
	for v in s.villages:
		s.use_village(v)
		var pool := _attack_pool(db, s)
		if pool.is_empty():
			continue
		for other in s.players:
			if other == s.player or Alliances.are_allied(s, s.player.id, other.id) or Pvp.is_protected(other, now):
				continue
			for target in other.villages:
				var d := World.distance_between(v.x, v.y, target.x, target.y)
				if d > db.bots.attack_radius or d >= best_distance:
					continue
				var troops := AutoRaid.army_for(db, s, pool, estimate_defense(db, s, target), db.bots.attack_power_ratio,
						true)
				if troops.is_empty():
					continue
				best = {"village": v, "target": target, "troops": troops}
				best_distance = d
	if best.is_empty():
		return results
	var target: VillageState = best["target"]
	s.use_village(best["village"])
	var troops: Dictionary[String, int] = best["troops"]
	if Expeditions.send(db, s, Expedition.TYPE_ATTACK, target.x, target.y, troops, now) == Expeditions.RESULT_OK:
		results.append({"kind": "attack", "move": s.moves[s.moves.size() - 1], "target": target})
	return results


## Yağmaya gönderilebilecek birlikler: saldırısı savunmasından yüksek savaş birlikleri (Gözcü, Göçmen, Reis,
## kuşatma ve savunma birlikleri değil; bots.json), her türün keep_share'i köyde kalır. Ordu yine de army_for ile
## hedefin savunmasına yetecek ve sağ kalan çıkaracak en küçük paydır.
static func _attack_pool(db: GameDb, s: GameStateData) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for unit_id: String in s.troops:
		var unit: UnitDef = db.units.get(unit_id)
		if unit == null or not unit.trainable or unit.scout or unit.settler or unit.conqueror \
				or unit.attack <= maxi(unit.defense_infantry, unit.defense_cavalry) or not unit.siege.is_empty():
			continue
		var n := floori(s.troops[unit_id] * (1.0 - db.bots.attack_keep_share))
		if n > 0:
			result[unit_id] = n
	return result


## Takım arkadaşının köyüne yürüyen yağmalara destek: hedef başına bir kez (orada desteği yoksa), yağmadan önce
## varabilen en yakın köyden savunma birliklerinin `share`'i.
static func _support(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var team := Alliances.of(s, s.player.id)
	if team == null:
		return results
	for other in s.players:
		if other == s.player or Alliances.are_allied(s, s.player.id, other.id):
			continue
		for move in other.moves:
			if move.type != Expedition.TYPE_ATTACK or move.is_return():
				continue
			var host := s.any_village_at(move.x, move.y)
			var owner := s.owner_of(host) if host != null else null
			if owner == null or owner == s.player or not Alliances.are_allied(s, s.player.id, owner.id):
				continue
			if _attack_power(db, move.troops) <= _mixed(estimate_defense(db, s, host), db, move.troops):
				continue   # köyün kendi savunması yeter (Görkem, 2026-12-22: küçük saldırılara ordunun yarısı gidiyordu)
			var sent := _send_support(db, s, host, move.end_time, now)
			if not sent.is_empty():
				results.append(sent)
	return results


## Ordunun ham saldırı gücü (donanımsız; destek kararı için kaba tahmin).
static func _attack_power(db: GameDb, troops: Dictionary[String, int]) -> float:
	var total := 0.0
	for unit_id: String in troops:
		if db.units.has(unit_id):
			total += db.units[unit_id].attack * troops[unit_id]
	return total


## Savunma tahmininin (piyadeye, atlıya) bu orduya karşı karışımı (atlı payı ordunun saldırısından).
static func _mixed(defense: Vector2, db: GameDb, troops: Dictionary[String, int]) -> float:
	var total := _attack_power(db, troops)
	var cavalry := 0.0
	for unit_id: String in troops:
		if db.units.has(unit_id) and db.units[unit_id].cavalry:
			cavalry += db.units[unit_id].attack * troops[unit_id]
	var share := cavalry / total if total > 0.0 else 0.0
	return defense.x * (1.0 - share) + defense.y * share


## Köyüne başka oyuncunun ya da beyliğin saldırısı yürümeyen takım arkadaşlarındaki desteklerini geri çağırır
## (Görkem, 2026-12-22: destekler hiç dönmüyor, takım arkadaşının köyünde eriyordu).
static func _recall_supports(db: GameDb, s: GameStateData, now: float) -> void:
	var previous := s.village
	for entry in Support.abroad(s, s.player.id):
		var host: VillageState = entry[0]
		var group: SupportGroup = entry[1]
		if _under_attack(s, host):
			continue
		s.use_village(s.village_or_capital(group.from_village))
		Support.recall(db, s, host.id, now)
	s.use_village(previous)


## Köye bir oyuncunun yağması ya da beyliğin saldırısı yürüyor mu.
static func _under_attack(s: GameStateData, host: VillageState) -> bool:
	for other in s.players:
		for move in other.moves:
			if move.type == Expedition.TYPE_ATTACK and not move.is_return() and move.x == host.x and move.y == host.y:
				return true
	for army in s.rival_attacks:
		if army.target_id == host.id:
			return true
	return false


static func _send_support(db: GameDb, s: GameStateData, host: VillageState, deadline: float, now: float) -> Dictionary:
	for move in s.moves:
		if move.type == Expedition.TYPE_SUPPORT and not move.is_return() and move.x == host.x and move.y == host.y:
			return {}   # desteği zaten yolda (aynı kararda ya da önceki saldırı için)
	var best: VillageState = null
	var best_distance := INF
	var best_troops: Dictionary[String, int] = {}
	for v in s.villages:
		if Support.find(host, s.player.id, v.id) != null:
			return {}   # zaten orada desteği var
		var d := World.distance_between(v.x, v.y, host.x, host.y)
		if d > db.bots.support_radius or d >= best_distance:
			continue
		var troops: Dictionary[String, int] = {}
		for unit_id: String in v.troops:
			var unit: UnitDef = db.units.get(unit_id)
			if unit == null or not Support.is_supportable(db, unit_id) or unit.scout:
				continue
			if unit.attack > maxi(unit.defense_infantry, unit.defense_cavalry):
				continue   # saldırı birliği değil, savunma birliği yollanır
			var n := floori(v.troops[unit_id] * db.bots.support_share)
			if n > 0:
				troops[unit_id] = n
		if troops.is_empty():
			continue
		s.use_village(v)
		if now + March.army_seconds(db, s, troops, host.x, host.y) >= deadline:
			continue
		best = v
		best_distance = d
		best_troops = troops
	if best == null:
		return {}
	s.use_village(best)
	if Expeditions.send(db, s, Expedition.TYPE_SUPPORT, host.x, host.y, best_troops, now) != Expeditions.RESULT_OK:
		return {}
	return {"kind": "support", "move": s.moves[s.moves.size() - 1], "target": host}
