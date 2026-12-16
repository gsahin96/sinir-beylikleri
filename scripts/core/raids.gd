class_name Raids
extends RefCounted
## Oyuncu köyüne eşkıya baskınları. Saf fonksiyonlar. Aralıklar OYUN saatidir (÷ oyun hızı); en az aralık
## (min_gap), uyarı ve aç/kapa süreleri gerçek zamandır.
##   Saldıranlar: data/raids.json › attackers (baskın sayısı — en fazla max_raid_count — ve nüfusa göre).
##   Savunma: köydeki birlikler; sabit = köy taban savunması + Σ defense.flat_per_level × seviye;
##            bonus = 1 + Σ defense.bonus_per_level × seviye (Sur).
##   Kahraman köydeyse ve oyuncu seçeneği açtıysa (Hero.defends_raid) savunmaya katılır: savunması eklenir, savunma bonusu Sur bonusuyla toplanır;
##   deneyim kazanır ve köyün kayıp oranı kadar can kaybeder (köy yenilirse ölür).
##   Köy kazanırsa düşen savunucuların bir kısmı iyileşip köyde kalır (Combat.heal_ratio, Hamam).
##   Eşkıyalar kazanırsa: gizlenen miktarın (Σ hide_by_level, Sığınak) üstündeki kaynaklardan
##   taşıyabildikleri kadarını orantılı çalarlar.
##   Sonraki baskın: en erken (baskın anı + aralık + rastgele), ama şimdiden en az min_gap sonra.
##   Kaynak (Görkem'in isteği, 2026-12-06): baskın haritadaki gerçek bir eşkıya obasından gelir — hedef köye en yakın,
##   askerleri olan (veya yeniden dolma anı gelmiş) oba (source). Uyarı, rapor ve harita sancağı obanın konumunu
##   gösterir. Askerli oba yoksa baskın olmaz, bir aralık sonraya ertelenir (obaları temizlemek baskınları durdurur).
##   Yürüyen ordu (Görkem'in isteği, 2026-12-10): `raid_next` varış anıdır; baskın ordusu bundan yürüyüş süresi
##   (march_seconds: uzaklık ÷ march_speed, ÷ oyun hızı, en az min_warning_seconds) önce obadan yola çıkar
##   (`raid_march`, Expedition.TYPE_BANDIT_RAID: x/y oba, target_id hedef köy, troops saldıranlar). Kalkışta oba, köy
##   ve saldıranlar sabitlenir: oba sonradan temizlense de aynı ordu gelir. Yürüyüşün tamamı uyarıdır.
##   Yolda karşılaşma: hedef köyden aynı obaya giden yağma seferi baskın ordusuyla aynı yolun iki ucundan yürür;
##   ilerlemelerinin toplamı 1 olduğu an (meeting_time) savaşırlar (yağma kuralları, sur yok). Oyuncu kazanırsa
##   baskın biter (püskürtülmüş sayılır), sağ kalanlar obaya devam eder; kaybederse eşkıyalar kalanlarla yürür.


## Yeni oyunda (veya zamanlayıcısı olmayan eski kayıtta) ilk baskına kadar (gerçek saniye).
static func first_delay(db: GameDb, s: GameStateData) -> float:
	return db.raids.first_after_hours * 3600.0 / maxf(s.speed, 0.001)


## İki baskın arası (gerçek saniye), `roll` 0..1.
static func interval(db: GameDb, s: GameStateData, roll: float) -> float:
	return (db.raids.interval_hours + roll * db.raids.interval_random_hours) * 3600.0 / maxf(s.speed, 0.001)


## Sıradaki baskının hedef köyü (raid_target; yoksa başkent).
static func target(s: GameStateData) -> VillageState:
	return s.village_or_capital(s.raid_target)


## Sıradaki baskının saldıranları (hedef köyün nüfusuna göre).
static func attackers(db: GameDb, s: GameStateData) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var previous := s.use_village(target(s))
	var population := Economy.population(db, s)
	s.use_village(previous)
	for entry in db.raids.attackers:
		if s.raid_count < int(entry["min_raid"]):
			continue
		var n: float = entry["base"] + entry["per_raid"] * mini(s.raid_count, db.raids.max_raid_count)
		var divisor: float = entry["population_divisor"]
		if divisor > 0.0:
			n += floorf(population / divisor)
		var count := floori(n)
		if count > 0:
			result[entry["unit"]] = result.get(entry["unit"], 0) + count
	return result


## Köyün savunması: {"flat": float, "bonus": float}
## Sur kasabanın en yüksek seviyelisidir (Towns).
static func village_defense(db: GameDb, s: GameStateData) -> Dictionary:
	var flat := db.raids.village_base_defense
	var bonus := 1.0
	var levels := Towns.defense_levels(db, s, s.village)
	for b in db.buildings_with_effect("defense"):
		var level: int = levels.get(b.id, 0)
		flat += float(b.effects["defense"]["flat_per_level"]) * level
		bonus += float(b.effects["defense"]["bonus_per_level"]) * level
		if float(b.effects["defense"]["bonus_per_level"]) > 0.0:
			bonus += Civilizations.bonus(db, s, "wall_bonus_per_level") * level   # Roma: güçlü sur (köyün sahibi)
	bonus += ResearchTree.bonus(db, s, ResearchTree.VILLAGE_DEFENSE)   # Medrese › Nöbet (köyün sahibi)
	bonus += CivEffects.village(db, s, CivEffects.VILLAGE_DEFENSE)   # Templum › Kutsal koruma (bu köy)
	bonus += Rulers.bonus(db, s, RulersDef.DEFENSE)   # hükümdar (Kanuni / Marcus Aurelius; köyün sahibi)
	return {"flat": flat, "bonus": bonus}


## Baskında kaynak başına gizlenen miktar (Medrese › Gizli mahzen × (1 + toplam)).
static func hidden_per_resource(db: GameDb, s: GameStateData) -> int:
	var hidden := 0
	for b in db.buildings_with_effect("hide_by_level"):
		var table: Array[int] = b.effects["hide_by_level"]
		hidden += table[clampi(s.building_level(b.id), 0, table.size() - 1)]
	return floori(hidden * ResearchTree.factor(db, s, ResearchTree.HIDE) + 0.0001)


## Uyarı süresinde miyiz: baskın ordusu yolda (baskın açık).
static func warning_active(_db: GameDb, s: GameStateData, now: float) -> bool:
	return s.raid_enabled and s.raid_march != null and now < s.raid_march.end_time


## Obadan köye yürüyüş süresi (gerçek saniye): uzaklık ÷ march_speed × 3600 ÷ oyun hızı, en az min_warning_seconds.
static func march_seconds(db: GameDb, s: GameStateData, camp: MapSite, home: VillageState) -> float:
	var d := World.travel_distance(db, s, camp.x, camp.y, home.x, home.y)
	return maxf(d / db.raids.march_speed * 3600.0 / maxf(s.speed, 0.001) * Seasons.travel_factor(db, s),
			db.raids.min_warning_seconds)


## Baskın ordusunun yola çıkacağı an: varıştan (raid_next) yürüyüş süresi önce. Ordu yoldaysa veya askerli oba
## yoksa INF (o zaman varış anında baskın ertelenir).
static func departure_time(db: GameDb, s: GameStateData) -> float:
	if s.raid_march != null:
		return INF
	var camp := source(db, s, s.raid_next)
	if camp == null:
		return INF
	var departure := s.raid_next - march_seconds(db, s, camp, target(s))
	# Oba varışta dolmuş olacak ama çıkış anında boşsa (temizlenmiş, yeniden dolmayı bekliyor) ordu oba dolunca çıkar
	# ve geç varır. Önceden çıkış anında askersiz obadan ordu kurulamıyor, aynı an sonsuza kadar işleniyordu (sunucu
	# donuyordu, Görkem'in çevrimiçi oyunu 2026-12-13).
	if camp.troop_count() <= 0 and camp.respawn_at > departure:
		departure = camp.respawn_at
	return departure


## Sıradaki baskın olayının anı (kalkış, yolda karşılaşma veya varış); baskın kapalıysa INF.
static func next_event_time(db: GameDb, s: GameStateData) -> float:
	if not s.raid_enabled:
		return INF
	if s.raid_march != null:
		return minf(s.raid_march.end_time, next_intercept(s)[0])
	return minf(departure_time(db, s), s.raid_next)


## Baskın olayını `t` anında işler (durum o ana ilerletilmiş olmalı). Sonuç:
##   {"kind": "departed"}                                   ordu obadan yola çıktı
##   {"kind": "intercepted", "report": …, "over": bool}     yolda oyuncu seferiyle savaştı (over: baskın bitti)
##   {"kind": "arrived", "report": …}                       köyde savaş (rapor boşsa: askerli oba yok, ertelendi)
static func tick(db: GameDb, s: GameStateData, t: float, now: float) -> Dictionary:
	if s.raid_march != null:
		var meet := next_intercept(s)
		if meet[1] != null and float(meet[0]) <= t and float(meet[0]) < s.raid_march.end_time:
			return _intercept(db, s, meet[1], t, now)
		return {"kind": "arrived", "report": resolve(db, s, t, now)}
	if departure_time(db, s) <= t and t < s.raid_next:
		if _depart(db, s, t):
			return {"kind": "departed"}
		# Ordu kurulamadı (o an askerli oba yok): baskın ertelenir; aynı an bir daha işlenmez.
	return {"kind": "arrived", "report": resolve(db, s, t, now)}


## Baskın ordusunu `t` anında obadan yola çıkarır: oba, hedef köy ve saldıranlar sabitlenir. Ordu saldıran formülü
## kadardır ama birim birim en fazla obadaki askerler kadar (Görkem'in kararı, 2026-12-11: 15 askerli obadan 61
## eşkıya geliyordu); çıkanlar obadan eksilir, sağ kalanlar varışta obaya döner (_return_to_camp).
static func _depart(db: GameDb, s: GameStateData, t: float) -> bool:
	var camp := source(db, s, t)
	if camp == null:
		return false
	World.update_site(db, s, camp, t)
	var home := target(s)
	var march := Expedition.new()
	march.id = s.take_id()
	march.type = Expedition.TYPE_BANDIT_RAID
	march.x = camp.x
	march.y = camp.y
	march.target_id = home.id
	march.troops = take_from_camp(attackers(db, s), camp)
	World.schedule_respawn(db, s, camp, t)   # bütün askerleri çıktıysa oba yeniden dolar
	march.start_time = t
	march.end_time = maxf(s.raid_next, t + march_seconds(db, s, camp, home))
	s.raid_march = march
	return true


## Yoldaki baskın ordusuyla ilk karşılaşacak oyuncu seferi: [an, sefer] (yoksa [INF, null]). Yalnızca hedef köyden
## kaynak obaya giden yağma seferleri (aynı yolun iki ucu) karşılaşır.
static func next_intercept(s: GameStateData) -> Array:
	var march := s.raid_march
	var best := INF
	var best_move: Expedition = null
	if march == null:
		return [best, best_move]
	for move in s.moves:
		if move.type != Expedition.TYPE_ATTACK or move.x != march.x or move.y != march.y \
				or move.from_village != march.target_id:
			continue
		var meet := meeting_time(move.start_time, move.end_time, march.start_time, march.end_time)
		if meet < best:
			best = meet
			best_move = move
	return [best, best_move]


## Aynı yolun iki ucundan birbirine yürüyen iki ordunun karşılaşma anı: ilerlemelerinin toplamı 1 olduğu an
## ((t − a0)/(a1 − a0) + (t − b0)/(b1 − b0) = 1); ikisi de yoldayken değilse INF.
static func meeting_time(a0: float, a1: float, b0: float, b1: float) -> float:
	var la := a1 - a0
	var lb := b1 - b0
	if la <= 0.0 or lb <= 0.0:
		return INF
	# Sayısal kararlılık için anlar a0'a göre.
	var rel := (1.0 + (b0 - a0) / lb) / (1.0 / la + 1.0 / lb)
	var t := a0 + rel
	if t < maxf(a0, b0) or t > minf(a1, b1):
		return INF
	return t


## Oyuncu seferi ile baskın ordusu yolda savaşır (`t` anında). Saldıran oyuncu: donanım, kahraman; sur yok.
static func _intercept(db: GameDb, s: GameStateData, move: Expedition, t: float, now: float) -> Dictionary:
	var march := s.raid_march
	var previous := s.use_village(s.village_or_capital(move.from_village))
	var army := Rulers.begin_army(s, move.rulers)
	var raiders := march.troops.duplicate()
	var fight := Combat.fight(db, move.troops, raiders, 1.0, 0.0, Research.factors(db, s, move.troops, true), {},
			1.0 + (Hero.attack_bonus(db, s) if move.hero else 0.0), Hero.attack(db, s) if move.hero else 0.0)
	var power := {"attack": BattlePower.reconcile(BattlePower.attack_side(db, s, move.troops, move.hero, false),
			float(fight["attack"])), "defense": BattlePower.reconcile(BattlePower.defense_side([],
			BattlePower.defense_unit_lines(db, s, [[null, raiders]], float(fight["cavalry_share"])), 0.0, []),
			float(fight["defense"]))}
	var survivors := Combat.minus(move.troops, fight["attacker_losses"])
	march.troops = Combat.minus(march.troops, fight["defender_losses"])
	var gained := Victory.battle_points(db, fight["defender_losses"])
	s.attack_points += gained
	var healed: Dictionary[String, int] = {}
	if fight["attacker_won"]:
		healed = Combat.healed(fight["attacker_losses"], Combat.heal_ratio(db, s))
		Quests.count(s, Quests.COUNTER_HEALED, Combat.total(healed))
	var report := Expeditions.make_report(Expeditions.REPORT_ATTACK, t, s.site_at(march.x, march.y))
	report["x"] = march.x
	report["y"] = march.y
	report["intercept"] = true
	var hero_alive := move.hero
	if move.hero:
		report["hero"] = Hero.after_battle(db, s, fight["defender_losses"], fight["attacker_ratio"])
		hero_alive = not report["hero"]["died"]
	Rulers.after_battle(s, move, survivors, report)
	report["win"] = fight["attacker_won"]
	report["sent"] = move.troops.duplicate()
	report["lost"] = fight["attacker_losses"]
	report["healed"] = healed
	report["defenders"] = raiders
	report["defender_losses"] = fight["defender_losses"]
	report["attack"] = roundi(fight["attack"])
	report["defense"] = roundi(fight["defense"])
	report["power"] = power
	report["points"] = {"attack": gained}
	Expeditions.add_report(db, s, report)
	# Sefer kalanlarla obaya devam eder (iyileşenler katılır); kimse kalmadıysa yoldan kalkar.
	move.troops = Combat.plus(survivors, healed)
	move.hero = hero_alive
	if Combat.total(move.troops) == 0 and not hero_alive:
		s.moves.erase(move)
	var over := Combat.total(march.troops) == 0
	if over:
		s.raid_march = null
		s.flags["raid_repelled"] = true
		Quests.count(s, Quests.COUNTER_RAIDS)
		_schedule_next(db, s, t, now)
	Rulers.end_army(s, army)
	s.use_village(previous)
	return {"kind": "intercepted", "report": report, "over": over, "move": move}


## Sıradaki baskının çıkacağı oba: hedef köye en yakın, `t` anında askerleri olan eşkıya obası (yoksa null).
static func source(_db: GameDb, s: GameStateData, t: float) -> MapSite:
	var home := target(s)
	var best: MapSite = null
	var best_distance := INF
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if not site.is_camp():
			continue
		var ready := site.troop_count() > 0 or (site.respawn_at > 0.0 and t >= site.respawn_at)
		if not ready:
			continue
		var d := Vector2(site.x - home.x, site.y - home.y).length()
		if d < best_distance:
			best_distance = d
			best = site
	return best


## Baskını `t` anında sonuçlandırır (köy o ana ilerletilmiş olmalı). Savunma raporunu döndürür.
## `now`: gerçek şimdiki an (sonraki baskının en erken zamanı buna göre).
## Hedef köy (raid_target) savunur; sonraki baskının hedefi nüfusla ağırlıklı seçilir.
## Yolda baskın ordusu varsa (raid_march) onun obası, hedef köyü ve kalan saldıranları savaşır; yoksa (eski kayıt,
## doğrudan çağrı) o anki en yakın askerli oba ve saldıran formülü.
static func resolve(db: GameDb, s: GameStateData, t: float, now: float) -> Dictionary:
	var march := s.raid_march
	s.raid_march = null
	var camp: MapSite = s.site_at(march.x, march.y) if march != null else null
	if camp == null:
		camp = source(db, s, t)
	if camp == null:
		# Askerli oba yok: baskın olmaz, bir aralık sonraya ertelenir (boş sözlük döner).
		var wait_rng := SeededRandom.new(s.raid_rng)
		s.raid_next = maxf(t + interval(db, s, wait_rng.next_float()), now + db.raids.min_gap_minutes * 60.0)
		s.raid_rng = wait_rng.state()
		return {}
	World.update_site(db, s, camp, t)
	var attacking := march.troops if march != null else take_from_camp(attackers(db, s), camp)
	World.schedule_respawn(db, s, camp, t)
	var home := s.village_or_capital(march.target_id) if march != null else target(s)
	var previous := s.use_village(home)
	var result: Dictionary = defend(db, s, t, attacking, camp)
	var report: Dictionary = result["report"]
	return_to_camp(camp, result["survivors"])
	if report.get("win", false):
		s.flags["raid_repelled"] = true
		Quests.count(s, Quests.COUNTER_RAIDS)
	report["village"] = s.village.id
	report["village_name"] = s.village.name
	Support.share_report(db, s, report)
	s.use_village(previous)
	_schedule_next(db, s, t, now)
	return report


## Obadan baskına çıkacak askerler: istenen kadar, birim birim en fazla obadakiler kadar; obadan düşülür. İstenen
## birimlerden obada hiç yoksa obanın tüm askerleri çıkar.
static func take_from_camp(wanted: Dictionary[String, int], camp: MapSite) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for unit_id: String in wanted:
		var n := mini(wanted[unit_id], int(camp.troops.get(unit_id, 0)))
		if n > 0:
			result[unit_id] = n
	if result.is_empty():
		for unit_id: String in camp.troops:
			if camp.troops[unit_id] > 0:
				result[unit_id] = camp.troops[unit_id]
	for unit_id: String in result:
		camp.troops[unit_id] = camp.troops[unit_id] - result[unit_id]
	return result


## Baskından sağ dönenler obaya katılır (obanın tam gücünü aşmaz: bu arada yeniden dolmuş olabilir). Oba yeniden
## askerliyse bekleyen yeniden dolma iptal olur.
static func return_to_camp(camp: MapSite, survivors: Dictionary) -> void:
	if camp == null:
		return
	for unit_id: Variant in survivors:
		var id := str(unit_id)
		var base: int = camp.base_troops.get(id, 0)
		camp.troops[id] = mini(int(camp.troops.get(id, 0)) + int(survivors[unit_id]), maxi(base, int(camp.troops.get(id, 0))))
	if camp.troop_count() > 0:
		camp.respawn_at = 0.0


## Baskın bitti (köyde ya da yolda): sayaç artar, sonraki baskının aralığı ve hedef köyü seçilir.
static func _schedule_next(db: GameDb, s: GameStateData, t: float, now: float) -> void:
	s.raid_count += 1
	var rng := SeededRandom.new(s.raid_rng)
	var gap := interval(db, s, rng.next_float())
	s.raid_target = _pick_target(db, s, rng.next_float())
	s.raid_rng = rng.state()
	s.raid_next = maxf(t + gap, now + db.raids.min_gap_minutes * 60.0)


## Nüfusla ağırlıklı köy seçimi (`roll` 0..1). Tek köyde her zaman o köy.
static func _pick_target(db: GameDb, s: GameStateData, roll: float) -> int:
	var weights: Array[float] = []
	var total := 0.0
	var previous := s.village
	for v in s.villages:
		s.use_village(v)
		var w := float(maxi(1, Economy.population(db, s)))
		weights.append(w)
		total += w
	s.use_village(previous)
	var pick := roll * total
	for i in s.villages.size():
		pick -= weights[i]
		if pick <= 0.0:
			return s.villages[i].id
	return s.villages[s.villages.size() - 1].id


## Köyün `attacking` birliklere karşı savunması (eşkıya baskını ve rakip saldırısı ortak): köydeki birlikler,
## Sur, isteğe bağlı kahraman, Hamam iyileşmesi; saldıran kazanırsa Sığınak'ın üstündeki kaynaklardan
## taşıyabildiği kadarı çalınır. Savunma raporu yazılır (`site`: saldıranın yeri, eşkıyada ve oyuncuda null).
## `attacker` (oyuncu saldırısı, Pvp): {"factors": birim güç çarpanları, "multiplier": kahraman saldırı bonusu,
## "hero_attack": kahramanın saldırısı, "carry": taşıma çarpanı}.
## `battle_round` (turlu savaş, Battles): {"rounds_left", "first": ilk tur mu, "attacker_dead", "defender_dead"}:
## koçbaşı yalnızca ilk turda vurur; kayıplar turun payı (Combat.fight); ganimet ve mancınık yalnızca savaş bitince
## (bu turda bir taraf tükendi ya da son tur) ve saldıran kazandıysa; rapor yazılmaz (Battles birleştirir).
## Dönen: {"report": Dictionary, "survivors": {birim: adet}, "stolen": {kaynak: adet}, "fight": Combat.fight sonucu,
##         "over": savaş bitti mi, "attacker_won": savaşı saldıran mı kazandı}
static func defend(db: GameDb, s: GameStateData, t: float, attacking: Dictionary[String, int],
		site: MapSite, attacker: Dictionary = {}, battle_round: Dictionary = {}) -> Dictionary:
	var in_battle := not battle_round.is_empty()
	var home: Dictionary[String, int] = {}
	for unit_id: String in s.troops:
		if s.troops[unit_id] > 0:
			home[unit_id] = s.troops[unit_id]
	# Kuşatma (Siege): koçbaşılar savaş başlamadan Suru yıkar; savaş düşmüş Surla yapılır.
	var siege := {}
	if not in_battle or bool(battle_round.get("first", false)):
		var wall_hit := Siege.wall_strike(db, s, Siege.count(db, attacking, UnitDef.SIEGE_WALL))
		if not wall_hit.is_empty():
			siege["wall"] = wall_hit
	var defense := village_defense(db, s)
	var hero_home := Hero.defends_raid(s)
	var bonus: float = defense["bonus"] + (Hero.defense_bonus(db, s) if hero_home else 0.0)
	var attacker_factors: Dictionary[String, float] = {}
	if attacker.get("factors") is Dictionary:
		attacker_factors.assign(attacker["factors"])
	# Kasabanın (bitişik kendi köyler; Towns) diğer köylerindeki askerler ve tüm kasabadaki müttefik destekleri
	# köydekilerle birlikte savaşır (bkz. Support).
	var town := Towns.others(s, s.village)
	var own_side := home.duplicate()
	for member in town:
		own_side = Combat.plus(own_side, member.troops)
	var groups: Array[SupportGroup] = []
	var group_hosts: Array[VillageState] = []
	for host in [s.village] + town:
		for group in (host as VillageState).support:
			groups.append(group)
			group_hosts.append(host)
	var all_defenders := own_side.duplicate()
	for group in groups:
		all_defenders = Combat.plus(all_defenders, group.troops)
	var fight := Combat.fight(db, attacking, all_defenders, bonus, defense["flat"], attacker_factors,
			Support.defender_factors(db, s, own_side, groups), float(attacker.get("multiplier", 1.0)),
			float(attacker.get("hero_attack", 0.0)), Hero.defense(db, s) if hero_home else 0.0,
			int(battle_round.get("rounds_left", 1)), battle_round.get("attacker_dead", {}),
			battle_round.get("defender_dead", {}), int(battle_round.get("rounds_total", 0)))
	# Gücün dökümü (raporda "power"; BattlePower): savunan köyün kalemleri; saldıran tarafı çağıran verebilir
	# (attacker["power"]), yoksa yalnızca askerler.
	var village_lines := BattlePower.village_lines(db, s)
	var bonus_lines: Array = (village_lines["bonus"] as Array).duplicate()
	if hero_home:
		bonus_lines.append({"key": BattlePower.HERO_BONUS, "value": Hero.defense_bonus(db, s)})
	var power_parts: Array = [[s.player, own_side]]
	for group in groups:
		power_parts.append([s.player_by_id(group.owner), group.troops])
	var power := {"defense": BattlePower.reconcile(BattlePower.defense_side(village_lines["flat"],
			BattlePower.defense_unit_lines(db, s, power_parts, float(fight["cavalry_share"])),
			Hero.defense(db, s) if hero_home else 0.0, bonus_lines), float(fight["defense"])),
			"attack": BattlePower.reconcile((attacker["power"] as Dictionary).duplicate(true) if attacker.get("power") is Dictionary
				else BattlePower.attack_side_plain(db, attacking), float(fight["attack"]))}
	var defender_losses := Support.part_losses(home, fight)
	var heal_ratio := Combat.heal_ratio(db, s)
	var healed: Dictionary[String, int] = {}
	if not fight["attacker_won"]:
		healed = Combat.healed(defender_losses, heal_ratio)
		Quests.count(s, Quests.COUNTER_HEALED, Combat.total(healed))
	for unit_id: String in defender_losses:
		s.troops[unit_id] = maxi(0, s.troops.get(unit_id, 0) - defender_losses[unit_id] + healed.get(unit_id, 0))

	# Sıralama: oyuncu öldürdüklerinden savunma puanı (destek sahipleriyle birlik sayısı payına göre bölünür);
	# beylik öldürdüklerinden saldırı puanı.
	var town_entries: Array = []
	for member in town:
		var member_troops: Dictionary[String, int] = {}
		for unit_id: String in member.troops:
			if member.troops[unit_id] > 0:
				member_troops[unit_id] = member.troops[unit_id]
		if member_troops.is_empty():
			continue
		var member_losses := Support.part_losses(member_troops, fight)
		var member_healed: Dictionary[String, int] = {}
		if not fight["attacker_won"]:
			member_healed = Combat.healed(member_losses, heal_ratio)
		for unit_id: String in member_losses:
			member.troops[unit_id] = maxi(0, member.troops.get(unit_id, 0) - member_losses[unit_id]
					+ member_healed.get(unit_id, 0))
		town_entries.append({"village": member.id, "village_name": member.name, "troops": member_troops,
				"losses": member_losses, "healed": member_healed})
	var gained := Victory.battle_points(db, fight["attacker_losses"])
	var defender_count := Combat.total(all_defenders)
	var own_gain := gained * (float(Combat.total(own_side)) / defender_count if defender_count > 0 else 1.0)
	s.defense_points += own_gain
	if site != null and site.is_rival():
		site.attack_points += Victory.battle_points(db, fight["defender_losses"])
	var support_entries: Array = []
	for gi in groups.size():
		var group := groups[gi]
		var group_losses := Support.part_losses(group.troops, fight)
		var group_healed: Dictionary[String, int] = {}
		if not fight["attacker_won"]:
			group_healed = Combat.healed(group_losses, heal_ratio)
		var share := gained * float(Combat.total(group.troops)) / defender_count if defender_count > 0 else 0.0
		var owner := s.player_by_id(group.owner)
		if owner != null:
			owner.defense_points += share
		support_entries.append({"owner": group.owner, "owner_name": Pvp.display_name(owner) if owner != null else "",
				"from_village": group.from_village, "troops": group.troops.duplicate(), "losses": group_losses,
				"healed": group_healed, "points": share})
		for unit_id: String in group_losses:
			group.troops[unit_id] = maxi(0, group.troops.get(unit_id, 0) - group_losses[unit_id]
					+ group_healed.get(unit_id, 0))
		if Combat.total(group.troops) <= 0:
			group_hosts[gi].support.erase(group)

	var stolen: Dictionary[String, int] = {}
	var survivors := Combat.minus(attacking, fight["attacker_losses"])
	# Savaş bitti mi, kim kazandı: anlık savaşta hep biter; turlu savaşta son turda ya da bir taraf tükenince.
	var over := true
	var attacker_won: bool = fight["attacker_won"]
	if in_battle:
		var defenders_left := Combat.total(all_defenders) - Combat.total(fight["defender_losses"])
		over = int(battle_round.get("rounds_left", 1)) <= 1 or Combat.total(survivors) <= 0 or defenders_left <= 0
		if over and Combat.total(survivors) <= 0:
			attacker_won = false
		elif over and defenders_left <= 0:
			attacker_won = true
	# Kuşatma: kazanılan saldırıdan sonra sağ kalan mancınıklar bir binayı vurur (hedef attacker["siege_target"]).
	if over and attacker_won:
		var building_hit := Siege.building_strike(db, s, Siege.count(db, survivors, UnitDef.SIEGE_BUILDING),
				str(attacker.get("siege_target", "")))
		if not building_hit.is_empty():
			siege["building"] = building_hit
	if over and attacker_won:
		var hidden := hidden_per_resource(db, s)
		var available: Dictionary[String, float] = {}
		for res_id in db.resource_ids:
			available[res_id] = maxf(0.0, s.resources[res_id] - hidden)
		stolen = Combat.take_loot(db, available, Combat.carry_capacity(db, survivors, float(attacker.get("carry", 1.0)),
				int(attacker.get("hero_carry", 0))))
		for res_id: String in stolen:
			s.resources[res_id] -= stolen[res_id]
		# Sürü (Görkem, 2026-12-16): her türden loot_share sürülür; taşıma kapasitesi harcamaz, Sığınak saklamaz.
		var herd := Livestock.steal(db, s)
		for animal: String in herd:
			stolen[animal] = herd[animal]

	var report := Expeditions.make_report(Expeditions.REPORT_DEFENSE, t, site)
	if hero_home:
		report["hero"] = Hero.after_battle(db, s, fight["attacker_losses"], fight["defender_ratio"])
	report["win"] = not fight["attacker_won"]
	report["sent"] = attacking
	report["lost"] = fight["attacker_losses"]
	report["defenders"] = home
	report["defender_losses"] = defender_losses
	report["healed"] = healed
	report["loot"] = stolen
	if float(attacker.get("carry", 1.0)) != 1.0:
		report["carry_factor"] = float(attacker["carry"])
	report["attack"] = roundi(fight["attack"])
	report["defense"] = roundi(fight["defense"])
	report["power"] = power
	report["points"] = {"defense": roundi(own_gain)}
	if not siege.is_empty():
		report["siege"] = siege
	if not support_entries.is_empty():
		report["support"] = support_entries
	if not town_entries.is_empty():
		report["town"] = town_entries
	# Saldırılan köy (bağlam köyü): raporda "Ad · köyü: X"; kasabada askerler komşu köydeyse Bey ayrı görünmesin diye
	# hangi köyün savunulduğu belli olur (rakip saldırısı raporlarında eksikti).
	report["village"] = s.village.id
	report["village_name"] = s.village.name
	if in_battle:
		report["win"] = not attacker_won
		return {"report": report, "survivors": survivors, "stolen": stolen, "fight": fight, "over": over,
				"attacker_won": attacker_won}
	Expeditions.add_report(db, s, report)
	return {"report": report, "survivors": survivors, "stolen": stolen, "fight": fight, "over": true,
			"attacker_won": attacker_won}


## Baskınlar kapalıyken zamanlayıcıyı ileri kaydırır (yeniden açılınca hemen baskın olmasın).
static func postpone_if_disabled(db: GameDb, s: GameStateData, now: float) -> void:
	if not s.raid_enabled and now >= s.raid_next:
		s.raid_next = now + db.raids.disabled_check_minutes * 60.0


## Baskınları açar/kapar. Yeniden açınca sonraki baskın, baskınlar arası olağan aralık kadar sonra (oyun saati ÷ hız):
## önceden en erken 5 gerçek dakika sonraydı ve kapalıyken zamanlayıcı 10 gerçek dakika ileri itiliyordu; hızlı
## oyunda (×200'de baskın ~1 dakikada bir) açtıktan sonra baskın uzun süre gelmiyordu (Görkem, 2026-12-11).
static func set_enabled(db: GameDb, s: GameStateData, enabled: bool, now: float) -> void:
	if not enabled and s.is_multiplayer():
		return   # çevrimiçi oyunda baskınlar kapatılamaz (Görkem, 2026-12-15)
	if enabled and not s.raid_enabled:
		var rng := SeededRandom.new(s.raid_rng)
		s.raid_next = now + interval(db, s, rng.next_float())
		s.raid_rng = rng.state()
	if not enabled:
		if s.raid_march != null:   # yoldaki eşkıyalar obalarına döner
			return_to_camp(s.site_at(s.raid_march.x, s.raid_march.y), s.raid_march.troops)
		s.raid_march = null
	s.raid_enabled = enabled
