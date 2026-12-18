class_name Battles
extends RefCounted
## Turlu savaş (Görkem'in isteği ve kararları, 2026-12-15; docs/TASARIM_TURLU_SAVAS.md, kurallar balance.json ›
## battle). Saf fonksiyonlar. Yalnızca çevrimiçi dünyada iki insan oyuncu arasındaki köy savaşları (yağma, fetih)
## turludur (applies); keşif, eşkıya, beylik, oba/vaha ve yapay zekâ oyuncuyla savaşlar anlıktır.
##   Varışta savaş açılır (begin) ve ilk tur hemen oynanır; sonraki turlar eşit aralıkla (Simulation olayları:
##   next_time / tick). Süre √(toplam asker) ile uzar; tur sayısı toplam askere göre (battle.rounds).
##   Her tur Raids.defend'in tur kipinde oynanır: savunan köyün o anki askerleri, kasabası, köydeki ve kasabadaki
##   destekler (savaş sürerken gelen destekler ve yeni eğitilen askerler kendiliğinden katılır), Sur (koçbaşı ilk
##   turda), kahraman. Saldıran gruplar birleşir: savaş sürerken aynı köye varan başka bir insan oyuncunun yağması
##   yeni savaş açmaz, saldırana katılır (join).
##   Tur aralarında saldıran grup geri çekilebilir (retreat): kalan askerinin retreat_loss'unu daha kaybeder, ganimet
##   almaz, eve döner. Hepsi çekilirse savunan kazanır.
##   Savaş bitince (son tur ya da bir taraf tükendi): ganimet sağ kalanların taşıma kapasitesine göre paylaşılır,
##   mancınık vurur, Reis sadakati düşürür (fetih), herkese rapor (turların özetiyle), sağ kalanlar eve döner.
##   İstemcinin yerel tahmininde (s.remote) tur oynanmaz; savaşlar sunucunun görüntüsünden gelir.

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_NOT_IN_BATTLE := "not_in_battle"


## Bu iki oyuncu arasındaki köy savaşı turlu mu (çevrimiçi; ikisi de insan).
static func applies(s: GameStateData, attacker: PlayerState, defender: PlayerState) -> bool:
	return s.is_multiplayer() and attacker != null and defender != null and not attacker.ai and not defender.ai \
			and attacker != defender


static func find(s: GameStateData, battle_id: int) -> Battle:
	for b in s.battles:
		if b.id == battle_id:
			return b
	return null


## Köydeki süren savaş (yoksa null).
static func at_village(s: GameStateData, village_id: int) -> Battle:
	for b in s.battles:
		if b.village_id == village_id:
			return b
	return null


## Sıradaki turun anı (yoksa INF; istemcide hiç yok).
static func next_time(s: GameStateData) -> float:
	if s.remote:
		return INF
	var best := INF
	for b in s.battles:
		best = minf(best, b.next_at)
	return best


## Süre ve tur sayısının hesaplandığı asker sayısı: küçük tarafın iki katı, en çok iki tarafın toplamı (Görkem, 2026-12-18;
## QA raporu Y-5: önceden toplam; kalabalık köye gönderilen tek asker köyü 3 saatlik savaşa kilitliyordu). Denk ordularda
## toplamla aynı.
static func battle_units(attackers: int, defenders: int) -> int:
	return mini(attackers + defenders, 2 * mini(attackers, defenders))


## Savaşın süresi (gerçek saniye) ve tur sayısı: {"duration", "rounds"} (`units`: iki tarafın toplam askeri).
static func plan(db: GameDb, s: GameStateData, units: int, siege: bool) -> Dictionary:
	var bal := db.balance
	var minutes := bal.battle_base_minutes + bal.battle_per_sqrt_minutes * sqrt(maxf(0.0, units))
	var seconds := minf(minutes * 60.0, bal.battle_max_hours * 3600.0)
	if siege:
		seconds *= bal.battle_siege_factor
	var rounds := 1
	for row in bal.battle_rounds:
		rounds = int(row["rounds"])
		if units <= int(row["max_units"]):
			break
	return {"duration": seconds / maxf(s.speed, 0.001), "rounds": maxi(1, rounds)}


## Varış (Pvp.arrive; bağlam: saldıran oyuncu ve çıkış köyü). Köyde savaş varsa saldırana katılır, yoksa savaş
## açılır ve ilk tur oynanır. Dönen: Expeditions.arrive biçiminde sonuçlar.
static func begin(db: GameDb, s: GameStateData, move: Expedition, target: VillageState) -> Array[Dictionary]:
	return begin_many(db, s, [[s.player, move]], target, move.end_time)


## Aynı anda varan bir ya da birden çok saldıran (ortak saldırı ordusunun grupları): [[sahip, Expedition], …]. Köyde
## savaş varsa hepsi saldırana katılır; yoksa savaş hepsiyle açılır (tur sayısı ve süre `battle_units`'ten) ve ilk tur
## oynanır. Bağlam geri konur.
static func begin_many(db: GameDb, s: GameStateData, entries: Array, target: VillageState, t: float) -> Array[Dictionary]:
	var defender := s.owner_of(target)
	var results: Array[Dictionary] = []
	var context := s.player
	var existing := at_village(s, target.id)
	var b := existing
	if b == null:
		b = Battle.new()
		b.id = s.take_id()
		b.village_id = target.id
		b.defender = defender.id
		b.x = target.x
		b.y = target.y
		b.start = t
	var defenders := _defender_count(s, defender, target)
	var attackers := 0
	var siege := _has_wall(db, target)
	for entry: Array in entries:
		var owner: PlayerState = entry[0]
		var move: Expedition = entry[1]
		s.use_player(owner)
		b.groups.append(_group(s, move, b.done))
		attackers += Combat.total(move.troops)
		siege = siege or Siege.count(db, move.troops, UnitDef.SIEGE_WALL) \
				+ Siege.count(db, move.troops, UnitDef.SIEGE_BUILDING) > 0
		var kind := "battle_joined" if existing != null else "battle_started"
		results.append({"kind": kind, "battle_id": b.id, "move": move, "player": owner.id})
		results.append({"kind": kind + "_enemy", "battle_id": b.id, "move": move, "player": defender.id})
	s.use_player(context)
	if existing != null:
		return results
	var p := plan(db, s, battle_units(attackers, defenders), siege)
	b.rounds = int(p["rounds"])
	b.interval = float(p["duration"]) / maxf(1.0, b.rounds - 1)
	b.next_at = t
	s.battles.append(b)
	# İlk tur: "battle_round" sonucu varış olaylarına girmez (sefer olayı değildir; savaşın açılışı zaten bildirildi).
	for r in play_round(db, s, b, t):
		if r["kind"] != "battle_round":
			results.append(r)
	return results


## Vadesi gelen ilk savaşın turunu oynar. Dönen: sonuçlar (tur, bitiş raporları).
static func tick(db: GameDb, s: GameStateData, t: float) -> Array[Dictionary]:
	for b in s.battles:
		if b.next_at <= t:
			return play_round(db, s, b, b.next_at)
	return [] as Array[Dictionary]


## Bir tur. Bağlam geri konur.
static func play_round(db: GameDb, s: GameStateData, b: Battle, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var context := s.player
	var snapshot := _snapshot(s)
	var target := s.any_village_by_id(b.village_id)
	var defender := s.player_by_id(b.defender)
	var active := b.active_groups()
	if target == null or defender == null or s.owner_of(target) != defender or active.is_empty():
		results.append_array(_dissolve(db, s, b, t))
		_restore(s, context, snapshot)
		return results
	var attacking: Dictionary[String, int] = {}
	for g in active:
		attacking = Combat.plus(attacking, g["troops"])
	var attacker := _combined_attacker(db, s, active)
	var rounds_left := b.rounds - b.done
	s.use_player(defender)
	s.use_village(target)
	var outcome := Raids.defend(db, s, t, attacking, null, attacker, {"rounds_left": rounds_left, "rounds_total": b.rounds,
			"first": b.done == 0, "attacker_dead": b.attacker_dead, "defender_dead": b.defender_dead})
	var fight: Dictionary = outcome["fight"]
	var report: Dictionary = outcome["report"]
	_add_defense(b, report, fight)
	# Saldıran grupların kayıpları (her grup kendi askerlerinden, turun payı kadar), kahramanları ve puanları.
	var fraction := float(fight["attacker_ratio"])
	var killed: Dictionary[String, int] = fight["defender_losses"]
	var total_attacking := maxi(1, Combat.total(attacking))
	var round_losses := {}
	for g in active:
		var troops: Dictionary[String, int] = g["troops"]
		var share := float(Combat.total(troops)) / total_attacking
		var losses: Dictionary[String, int] = {}
		for unit_id: String in troops:
			var n: int = troops[unit_id] if fraction >= 1.0 else roundi(troops[unit_id] * fraction)
			if n > 0:
				losses[unit_id] = n
		var before := Combat.total(troops)
		g["troops"] = Combat.minus(troops, losses)
		g["lost"] = Combat.plus(g["lost"], losses)
		b.attacker_dead = Combat.plus(b.attacker_dead, losses)
		round_losses[str(g["owner"])] = losses
		var owner := s.player_by_id(int(g["owner"]))
		if owner == null:
			continue
		owner.attack_points += Victory.battle_points(db, killed) * share
		g["points"] = float(g.get("points", 0.0)) + Victory.battle_points(db, killed) * share
		var move := Expedition.from_dict(g["move"])
		if move != null and move.hero:
			var own_ratio := 1.0 if Combat.total(g["troops"]) <= 0 else float(Combat.total(losses)) / maxf(1.0, before)
			s.use_player(owner)
			var hero := Hero.after_battle(db, s, _scaled(killed, share), own_ratio)
			g["hero"] = _sum_hero(g.get("hero", {}), hero)
			if hero["died"]:
				move.hero = false
				g["move"] = move.to_dict()
		if Combat.total(g["troops"]) <= 0 and not (move != null and move.hero):
			g["state"] = Battle.STATE_BEATEN
	# İyileşenler (Hamam) köye döndü: ölüler sayımına girmez, yoksa sonraki turlarda hem canlı hem ölü sayılırlardı.
	b.defender_dead = Combat.plus(b.defender_dead, Combat.minus(killed, _healed_in(report)))
	b.log.append({"round": b.done + 1, "attack": roundi(fight["attack"]), "defense": roundi(fight["defense"]),
			"attacker_won": bool(fight["attacker_won"]), "attacker_losses": round_losses,
			"defender_losses": killed.duplicate(), "time": t})
	b.done += 1
	b.last_report = report.duplicate(true)
	if bool(outcome["over"]):
		results.append_array(_finish(db, s, b, outcome, t))
	else:
		b.next_at = b.start + b.done * b.interval
		results.append({"kind": "battle_round", "battle_id": b.id})
	_restore(s, context, snapshot)
	return results


## Saldıran grubun geri çekilmesi (bağlam oyuncusunun grubu; tur aralarında). Kalan askerlerin retreat_loss'u düşer,
## ganimetsiz eve döner, rapor yazılır. Saldıranların hepsi çekildiyse savunan kazanır. Dönen: {"code", "results"}.
static func retreat(db: GameDb, s: GameStateData, battle_id: int, t: float) -> Dictionary:
	var b := find(s, battle_id)
	if b == null:
		return {"code": FAIL_INVALID, "results": []}
	var g := b.group_of(s.player.id)
	if g.is_empty():
		return {"code": FAIL_NOT_IN_BATTLE, "results": []}
	var results: Array[Dictionary] = []
	var context := s.player
	var snapshot := _snapshot(s)
	var troops: Dictionary[String, int] = g["troops"]
	var losses: Dictionary[String, int] = {}
	for unit_id: String in troops:
		var n := roundi(troops[unit_id] * db.balance.battle_retreat_loss)
		if n > 0:
			losses[unit_id] = n
	g["troops"] = Combat.minus(troops, losses)
	g["lost"] = Combat.plus(g["lost"], losses)
	g["retreat_lost"] = losses
	b.attacker_dead = Combat.plus(b.attacker_dead, losses)
	g["state"] = Battle.STATE_RETREATED
	if not b.log.is_empty():
		var retreated: Array = b.log[b.log.size() - 1].get("retreated", [])
		retreated.append(s.player.id)
		b.log[b.log.size() - 1]["retreated"] = retreated
	var target := s.any_village_by_id(b.village_id)
	var defender := s.player_by_id(b.defender)
	if target != null and defender != null:
		results.append(_attacker_report(db, s, b, g, target, defender, false, {} as Dictionary[String, int],
				{} as Dictionary, t))
	if b.active_groups().is_empty():
		results.append_array(_end_by_retreat(db, s, b, t))
	_restore(s, context, snapshot)
	return {"code": RESULT_OK, "results": results}


# --- iç ---

## Her oyuncunun bağlam köyü (savaş başka oyuncuların bağlamına geçer; sonunda geri konur).
static func _snapshot(s: GameStateData) -> Dictionary:
	var snap := {}
	for p in s.players:
		snap[p] = p.village
	return snap


static func _restore(s: GameStateData, player: PlayerState, snapshot: Dictionary) -> void:
	for p: PlayerState in snapshot:
		var v: VillageState = snapshot[p]
		p.village = v if v != null and p.villages.has(v) else (p.villages[0] if not p.villages.is_empty() else null)
	s.player = player


## Seferden saldıran grup (bağlam: sahibi).
static func _group(s: GameStateData, move: Expedition, joined: int) -> Dictionary:
	return {"owner": s.player.id, "move": move.to_dict(), "troops": move.troops.duplicate(),
			"sent": move.troops.duplicate(), "lost": {} as Dictionary[String, int], "joined": joined,
			"state": Battle.STATE_ACTIVE, "hero": {}, "points": 0.0}


## Savunan tarafın asker sayısı (köy, kasaba, destekler).
static func _defender_count(s: GameStateData, defender: PlayerState, target: VillageState) -> int:
	var previous := s.use_player(defender)
	var previous_village := s.use_village(target)
	var n := Combat.total(target.troops)
	for member in Towns.others(s, target):
		n += Combat.total(member.troops)
	for host in [target] + Towns.others(s, target):
		for group in (host as VillageState).support:
			n += Combat.total(group.troops)
	s.use_village(previous_village)
	s.use_player(previous)
	return n


static func _has_wall(db: GameDb, target: VillageState) -> bool:
	for b in db.buildings_with_effect("defense"):
		if int(target.building_levels.get(b.id, 0)) > 0:
			return true
	return false


## Saldıran grupların birleşik gücü (her biri sahibinin bağlamında: donanım, kahraman, hükümdarlar, taşıma).
## Tek grupta Pvp.arrive'daki saldıranla aynı.
static func _combined_attacker(db: GameDb, s: GameStateData, active: Array[Dictionary]) -> Dictionary:
	var parts: Array[Dictionary] = []
	for g in active:
		var owner := s.player_by_id(int(g["owner"]))
		var move := Expedition.from_dict(g["move"])
		if owner == null or move == null:
			continue
		s.use_player(owner)
		s.use_village(s.village_or_capital(move.from_village))
		var army := Rulers.begin_army(s, move.rulers)
		var troops: Dictionary[String, int] = g["troops"]
		var part := Engagement.attacker_side(db, s, troops, move.hero, true)
		part["troops"] = troops
		part["siege_target"] = move.siege_target
		parts.append(part)
		Rulers.end_army(s, army)
	if parts.size() == 1:
		return parts[0]
	# Birden çok grup: birim çarpanları adet ağırlıklı, ordu çarpanı saldırı ağırlıklı, kahramanlar toplanır,
	# taşıma çarpanı kapasite ağırlıklı.
	var factors: Dictionary[String, float] = {}
	var counts: Dictionary[String, int] = {}
	var weighted_multiplier := 0.0
	var raw_attack := 0.0
	var hero_attack := 0.0
	var hero_carry := 0
	var capacity := 0.0
	var base_capacity := 0.0
	var siege_target := ""
	for part in parts:
		var troops: Dictionary[String, int] = part["troops"]
		var part_factors: Dictionary = part["factors"]
		var attack := 0.0
		for unit_id: String in troops:
			var f := float(part_factors.get(unit_id, 1.0))
			factors[unit_id] = factors.get(unit_id, 0.0) + f * troops[unit_id]
			counts[unit_id] = counts.get(unit_id, 0) + troops[unit_id]
			attack += db.units[unit_id].attack * troops[unit_id] * f
		weighted_multiplier += attack * float(part["multiplier"])
		raw_attack += attack
		hero_attack += float(part["hero_attack"])
		hero_carry += int(part["hero_carry"])
		var base := float(Combat.carry_capacity(db, troops))
		base_capacity += base
		capacity += base * float(part["carry"])
		if siege_target.is_empty():
			siege_target = str(part["siege_target"])
	for unit_id: String in factors:
		factors[unit_id] = factors[unit_id] / maxi(1, counts[unit_id])
	return {"factors": factors, "multiplier": weighted_multiplier / raw_attack if raw_attack > 0.0 else 1.0,
			"hero_attack": hero_attack, "hero_carry": hero_carry,
			"carry": capacity / base_capacity if base_capacity > 0.0 else 1.0,
			"siege_target": siege_target, "power": parts[0]["power"]}


## Turun savunma kayıplarını savaşın toplamlarına ekler.
static func _add_defense(b: Battle, report: Dictionary, fight: Dictionary) -> void:
	if b.done == 0:
		b.defenders_start = _ints(report.get("defenders", {}))
		if report.get("power") is Dictionary:
			b.power = (report["power"] as Dictionary).duplicate(true)
		if report.get("siege") is Dictionary and (report["siege"] as Dictionary).has("wall"):
			b.siege["wall"] = report["siege"]["wall"]
	b.defender_lost = Combat.plus(b.defender_lost, _ints(report.get("defender_losses", {})))
	for entry: Variant in report.get("support", []):
		var e: Dictionary = entry
		var key := "%d|%d" % [int(e["owner"]), int(e.get("from_village", 0))]
		var acc: Dictionary = b.support_lost.get(key, {"owner": e["owner"], "owner_name": e.get("owner_name", ""),
				"from_village": e.get("from_village", 0), "troops": e.get("troops", {}), "losses": {}, "healed": {},
				"points": 0.0})
		acc["losses"] = Combat.plus(_ints(acc["losses"]), _ints(e.get("losses", {})))
		acc["healed"] = Combat.plus(_ints(acc["healed"]), _ints(e.get("healed", {})))
		acc["points"] = float(acc["points"]) + float(e.get("points", 0.0))
		b.support_lost[key] = acc
	for entry: Variant in report.get("town", []):
		var e: Dictionary = entry
		var key := str(int(e["village"]))
		var acc: Dictionary = b.town_lost.get(key, {"village": e["village"], "village_name": e.get("village_name", ""),
				"troops": e.get("troops", {}), "losses": {}, "healed": {}})
		acc["losses"] = Combat.plus(_ints(acc["losses"]), _ints(e.get("losses", {})))
		acc["healed"] = Combat.plus(_ints(acc["healed"]), _ints(e.get("healed", {})))
		b.town_lost[key] = acc
	if report.get("hero") is Dictionary:
		b.defender_hero = _sum_hero(b.defender_hero, report["hero"])
	b.defense_points += float((report.get("points", {}) as Dictionary).get("defense", 0.0))


## Savaş bitti (bu turda): savunma raporu, her saldıran gruba rapor, ganimet payı, fetih, dönüş.
static func _finish(db: GameDb, s: GameStateData, b: Battle, outcome: Dictionary, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var target := s.any_village_by_id(b.village_id)
	var defender := s.player_by_id(b.defender)
	var attacker_won := bool(outcome["attacker_won"])
	var stolen: Dictionary[String, int] = outcome["stolen"]
	var report: Dictionary = outcome["report"]
	if report.get("siege") is Dictionary and (report["siege"] as Dictionary).has("building"):
		b.siege["building"] = report["siege"]["building"]
	# Ganimet payları: sağ kalan grupların taşıma kapasitesine göre.
	var active := b.active_groups()
	var capacities: Array[float] = []
	var total_capacity := 0.0
	for g in active:
		var c := float(Combat.carry_capacity(db, g["troops"]))
		var g_move := Expedition.from_dict(g["move"])
		var g_owner := s.player_by_id(int(g["owner"]))
		if g_move != null and g_move.hero and g_owner != null:
			s.use_player(g_owner)
			c += Hero.carry(db, s)   # kahramanın taşıması da payına sayılır
		capacities.append(c)
		total_capacity += c
	var defense_report := _defense_report(b, report, attacker_won, stolen)
	_name_attackers(s, b, defense_report)
	var conquered := false
	for i in active.size():
		var g := active[i]
		var share: Dictionary[String, int] = {}
		if attacker_won and total_capacity > 0.0:
			for res_id: String in stolen:
				share[res_id] = floori(stolen[res_id] * capacities[i] / total_capacity)
		var r := _attacker_report(db, s, b, g, target, defender, attacker_won and not conquered, share, defense_report, t)
		results.append(r)
		if (r["report"] as Dictionary).has("conquest"):
			defense_report["conquest"] = (r["report"]["conquest"] as Dictionary).duplicate()
		if (r["report"] as Dictionary).get("conquest", {}).get("result", "") == "conquered":
			conquered = true
			results.append({"kind": "conquered", "move": r["move"], "village": target, "player": int(g["owner"])})
			results.append({"kind": "village_lost", "move": r["move"], "player": defender.id, "village": target})
	# Yenilen gruplar (askeri kalmadı) da rapor alır.
	for g in b.groups:
		if str(g["state"]) == Battle.STATE_BEATEN:
			results.append(_attacker_report(db, s, b, g, target, defender, false, {} as Dictionary[String, int],
					defense_report, t))
	s.use_player(defender)
	s.use_village(target if defender.villages.has(target) else defender.village)
	Expeditions.add_report(db, s, defense_report)
	Support.share_report(db, s, defense_report)
	results.append({"kind": "defended", "player": defender.id, "report": defense_report,
			"move": Expedition.from_dict(b.groups[0]["move"])})
	s.battles.erase(b)
	return results


## Saldıranların hepsi çekildi: savunan kazanır (son turun raporundan).
static func _end_by_retreat(db: GameDb, s: GameStateData, b: Battle, _t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var target := s.any_village_by_id(b.village_id)
	var defender := s.player_by_id(b.defender)
	for g in b.groups:
		if str(g["state"]) == Battle.STATE_BEATEN and target != null and defender != null:
			results.append(_attacker_report(db, s, b, g, target, defender, false, {} as Dictionary[String, int], {}, _t))
	if target != null and defender != null:
		var defense_report := _defense_report(b, b.last_report, false, {} as Dictionary[String, int])
		_name_attackers(s, b, defense_report)
		defense_report["retreated"] = true
		s.use_player(defender)
		s.use_village(target if defender.villages.has(target) else defender.village)
		Expeditions.add_report(db, s, defense_report)
		Support.share_report(db, s, defense_report)
		results.append({"kind": "defended", "player": defender.id, "report": defense_report,
				"move": Expedition.from_dict(b.groups[0]["move"])})
	s.battles.erase(b)
	return results


## Köy el değiştirdi ya da kayboldu: savaş biter, saldıranlar savaşmadan döner.
static func _dissolve(db: GameDb, s: GameStateData, b: Battle, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for g in b.active_groups():
		var owner := s.player_by_id(int(g["owner"]))
		var move := Expedition.from_dict(g["move"])
		if owner == null or move == null:
			continue
		s.use_player(owner)
		_send_home(s, move, g["troops"], {} as Dictionary[String, int], move.hero, t)
		results.append({"kind": "bounced", "move": move, "player": owner.id})
	s.battles.erase(b)
	return results


## Grubun sahibine raporu (bağlam: sahibi) ve sağ kalanların dönüşü. Dönen sonuç {"kind": "report", ...}.
static func _attacker_report(db: GameDb, s: GameStateData, b: Battle, g: Dictionary, target: VillageState,
		defender: PlayerState, won: bool, loot: Dictionary[String, int], defense_report: Dictionary,
		t: float) -> Dictionary:
	var owner := s.player_by_id(int(g["owner"]))
	var move := Expedition.from_dict(g["move"])
	s.use_player(owner)
	s.use_village(s.village_or_capital(move.from_village))
	var army := Rulers.begin_army(s, move.rulers)
	var survivors: Dictionary[String, int] = g["troops"]
	var lost: Dictionary[String, int] = g["lost"]
	var defender_lost: Dictionary[String, int] = b.defender_lost.duplicate()
	var report := Pvp._report(Expeditions.REPORT_ATTACK, t, target, defender)
	var o := {"won": won, "sent": g["sent"], "lost": lost, "survivors": survivors,
			"defenders": b.defenders_start.duplicate(), "defender_losses": defender_lost, "loot": loot,
			"carry_with_hero": move.hero, "points": {"attack": float(g.get("points", 0.0))},
			"hero_report": g["hero"] if g.get("hero") is Dictionary else {}, "rulers": move}
	if not b.log.is_empty():
		o["attack"] = int(b.log[b.log.size() - 1]["attack"])
		o["defense"] = int(b.log[b.log.size() - 1]["defense"])
	if not b.power.is_empty():
		o["power"] = b.power.duplicate(true)
	var healed: Dictionary[String, int] = Engagement.settle(db, s, report, o)["healed"]
	if not b.siege.is_empty():
		report["siege"] = b.siege.duplicate(true)
	report["rounds"] = b.log.duplicate(true)
	report["battle_rounds"] = b.rounds
	if str(g["state"]) == Battle.STATE_RETREATED:
		report["retreated"] = true
		report["retreat_lost"] = g.get("retreat_lost", {})
	var conquest := {}
	if won and Rivals.conqueror_count(db, survivors) > 0 and defender.villages.has(target):
		conquest = Pvp._reduce_loyalty(db, s, target, defender, survivors, t)
		report["conquest"] = {"before": conquest["before"], "after": conquest["after"], "result": conquest["result"],
				"village": target.id}
	Expeditions.add_report(db, s, report)
	var returning := Engagement.returning(db, survivors, healed, conquest.get("result", "") == "conquered")
	if Combat.total(returning) > 0 or move.hero:
		_send_home(s, move, returning, loot, move.hero, t)
	Rulers.end_army(s, army)
	return {"kind": "report", "move": move, "report": report, "player": owner.id}


## Seferi `t` anından gidiş süresi kadar eve döndürür.
static func _send_home(s: GameStateData, move: Expedition, troops: Dictionary[String, int],
		loot: Dictionary[String, int], hero: bool, t: float) -> void:
	var travel := maxf(0.0, move.end_time - move.start_time)
	move.end_time = t
	move.start_time = t - travel
	Expeditions.send_back(s, move, troops, loot, hero)


## Savaşın savunma raporu: son turun raporu, toplam kayıplarla ve turlarla.
static func _defense_report(b: Battle, last: Dictionary, attacker_won: bool,
		stolen: Dictionary[String, int]) -> Dictionary:
	var report := last.duplicate(true)
	var sent: Dictionary[String, int] = {}
	var lost: Dictionary[String, int] = {}
	for g in b.groups:
		sent = Combat.plus(sent, g["sent"])
		lost = Combat.plus(lost, g["lost"])
	report["win"] = not attacker_won
	report["sent"] = sent
	report["lost"] = lost
	report["defenders"] = b.defenders_start.duplicate()
	report["defender_losses"] = b.defender_lost.duplicate()
	report["loot"] = stolen.duplicate()
	if not b.support_lost.is_empty():
		report["support"] = b.support_lost.values()
	if not b.town_lost.is_empty():
		report["town"] = b.town_lost.values()
	if not b.defender_hero.is_empty():
		report["hero"] = b.defender_hero.duplicate()
	report["points"] = {"defense": roundi(b.defense_points)}
	if not b.power.is_empty():
		report["power"] = b.power.duplicate(true)
		report["attack"] = roundi(float((b.power.get("attack", {}) as Dictionary).get("total", report.get("attack", 0))))
		report["defense"] = roundi(float((b.power.get("defense", {}) as Dictionary).get("total", report.get("defense", 0))))
	if not b.siege.is_empty():
		report["siege"] = b.siege.duplicate(true)
	else:
		report.erase("siege")
	report["rounds"] = b.log.duplicate(true)
	report["battle_rounds"] = b.rounds
	var attackers: Array = []
	for g in b.groups:
		attackers.append({"owner": g["owner"], "state": g["state"], "joined": g["joined"]})
	report["attackers"] = attackers
	return report


## Savunma raporunda saldıranın adı ve köyü (Pvp.arrive'daki gibi; birden çok saldıranda adlar virgülle).
static func _name_attackers(s: GameStateData, b: Battle, report: Dictionary) -> void:
	var names := PackedStringArray()
	for g in b.groups:
		var name := Pvp.display_name(s.player_by_id(int(g["owner"])))
		if name not in names:
			names.append(name)
	var first := Expedition.from_dict(b.groups[0]["move"])
	var from := s.any_village_by_id(first.from_village) if first != null else null
	report["x"] = b.x
	report["y"] = b.y
	report["site_kind"] = Pvp.SITE_KIND_PLAYER
	report["site_name"] = ", ".join(names)
	report["attacker_village_name"] = from.name if from != null else ""
	report["village"] = b.village_id


static func _sum_hero(acc: Dictionary, h: Dictionary) -> Dictionary:
	if acc.is_empty():
		return h.duplicate()
	var out := acc.duplicate()
	out["xp"] = float(acc.get("xp", 0.0)) + float(h.get("xp", 0.0))
	out["health_lost"] = float(acc.get("health_lost", 0.0)) + float(h.get("health_lost", 0.0))
	out["died"] = bool(acc.get("died", false)) or bool(h.get("died", false))
	out["levels"] = int(acc.get("levels", 0)) + int(h.get("levels", 0))
	out["level"] = h.get("level", acc.get("level", 1))
	return out


static func _scaled(troops: Dictionary[String, int], share: float) -> Dictionary[String, int]:
	if share >= 0.999:
		return troops
	var result: Dictionary[String, int] = {}
	for unit_id: String in troops:
		var n := roundi(troops[unit_id] * share)
		if n > 0:
			result[unit_id] = n
	return result


## Savunma raporunda bu turda iyileşenlerin toplamı (köyün, kasabanın ve desteklerin).
static func _healed_in(report: Dictionary) -> Dictionary[String, int]:
	var healed := _ints(report.get("healed", {}))
	for key: String in ["town", "support"]:
		for entry: Variant in report.get(key, []):
			healed = Combat.plus(healed, _ints((entry as Dictionary).get("healed", {})))
	return healed


static func _ints(v: Variant) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	if v is Dictionary:
		for key: Variant in v:
			if (v[key] is int or v[key] is float) and int(v[key]) > 0:
				result[str(key)] = int(v[key])
	return result
