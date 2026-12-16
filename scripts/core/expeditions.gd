class_name Expeditions
extends RefCounted
## Sefer kuralları: gönderme, yol süresi, varış (keşif / yağma), dönüş ve raporlar. Saf fonksiyonlar.
##   Yol süresi = uzaklık ÷ en yavaş birliğin hızı × 3600 ÷ oyun hızı; dönüş aynı süre.
##   Keşif: yalnızca keşifçi (scout) birliklerden oluşur; birlikleri ve ganimeti rapor eder, kayıp yok.
##   Yağma: savaş; zaferde hayatta kalanlar taşıyabildiği kadar ganimeti orantılı alır.
##          Zaferde düşenlerin bir kısmı iyileşir (Combat.heal_ratio, Hamam) ve orduyla döner;
##          iyileşenler ganimet taşımaz.
##   Fetih: orduda Reis olan yağma zaferinde rakip tabi edilmez, sadakati düşer (Rivals.reduce_loyalty);
##          beylik fethedilirse seferin Reisleri harcanır, diğer sağ kalanlar döner. Reis'li saldırı
##          rakibe ancak köy hakkı varken gönderilir (Villages.FAIL_NO_SLOT).
##   Oyuncu köyü (çok oyunculu): keşif/yağma kuralları ve başlangıç koruması Pvp'de.

const RESULT_OK := ""
const FAIL_INVALID_TARGET := "invalid_target"
const FAIL_ANNEXED := "annexed"
const FAIL_NO_TROOPS := "no_troops"
const FAIL_NOT_ENOUGH := "not_enough"
const FAIL_SCOUT_ONLY := "scout_only"
const FAIL_HERO_UNAVAILABLE := "hero_unavailable"
const FAIL_HERO_ONLY := "hero_only"
const FAIL_VASSAL := "vassal"
const FAIL_NOT_OWN_VILLAGE := "not_own_village"
const FAIL_SETTLER_ONLY := "settler_only"
## Hükümdar başkentte değil (seferde, düşmüş ya da hiç yetiştirilmemiş).
const FAIL_RULER_UNAVAILABLE := "ruler_unavailable"
## Hükümdar yalnızca başkentten çıkan, askerli yağma seferine katılır.
const FAIL_RULER_ARMY := "ruler_army"

const REPORT_SCOUT := "scout"
const REPORT_ATTACK := "attack"
## Faz 5: köye baskın raporu.
const REPORT_DEFENSE := "defense"
## Kahramanın macerası.
const REPORT_ADVENTURE := "adventure"
## Tabi beyliğin isyanı.
const REPORT_REBELLION := "rebellion"


static func slowest_speed(db: GameDb, troops: Dictionary[String, int]) -> float:
	var slowest := INF
	for unit_id: String in troops:
		if troops[unit_id] > 0:
			slowest = minf(slowest, db.units[unit_id].speed)
	return slowest


## Bağlam köyünden (x, y) karesine gidiş süresi (saniye; Medrese › Yol bilgisi hızlandırır). Birlik ve kahraman
## yoksa 0.
static func travel_time(db: GameDb, s: GameStateData, troops: Dictionary[String, int], x: int, y: int,
		with_hero: bool = false, rulers: Array[String] = []) -> float:
	var speed := slowest_speed(db, troops)
	if with_hero:
		speed = minf(speed, Hero.speed(db, s))
	if speed == INF or speed <= 0.0:
		return 0.0
	var army := Rulers.begin_army(s, rulers)   # hükümdarın ordu hızı yalnızca katıldığı orduya
	speed *= 1.0 + march_bonus(db, s) + (hero_march_bonus(db, s) if with_hero else 0.0)
	Rulers.end_army(s, army)
	return World.travel_distance(db, s, s.village.x, s.village.y, x, y) / speed * 3600.0 / s.speed \
			* Seasons.travel_factor(db, s)


## Ordu hızı artışı (oran): Medrese › Yol bilgisi + hükümdar (Yavuz / Caesar / Ragnar; yalnızca katıldığı ordu,
## Rulers.begin_army) + medeniyet (Vikingler).
static func march_bonus(db: GameDb, s: GameStateData) -> float:
	return ResearchTree.bonus(db, s, ResearchTree.MARCH_SPEED) + Rulers.bonus(db, s, RulersDef.MARCH_SPEED) \
			+ Civilizations.bonus(db, s, "march_speed")


## Kahramanın ayakkabısının ordu hızı artışı (army_speed_pct; Görkem, 2026-12-16): kahraman orduya katılınca ya da tek
## başına giderken.
static func hero_march_bonus(db: GameDb, s: GameStateData) -> float:
	return HeroItems.bonus(db, s, "army_speed_pct") if Hero.is_alive(s) else 0.0


static func only_scouts(db: GameDb, troops: Dictionary[String, int]) -> bool:
	for unit_id: String in troops:
		if troops[unit_id] > 0 and not db.units[unit_id].scout:
			return false
	return true


## Gönderilecek birlikler (sıfırlar atılmış). Yağma seferi yalnızca keşifçilerden oluşuyorsa (kahraman
## yoksa) keşfe döner.
static func resolve_type(db: GameDb, type: String, troops: Dictionary[String, int], with_hero: bool = false) -> String:
	if type == Expedition.TYPE_ATTACK and not with_hero and Combat.total(troops) > 0 and only_scouts(db, troops):
		return Expedition.TYPE_SCOUT
	return type


static func check_send(db: GameDb, s: GameStateData, type: String, x: int, y: int,
		troops: Dictionary[String, int], with_hero: bool = false, rulers: Array[String] = []) -> String:
	var result := _check_send(db, s, type, x, y, troops, with_hero)
	if result != RESULT_OK or rulers.is_empty():
		return result
	return _check_rulers(db, s, type, troops, with_hero, rulers)


## Hükümdarlar: başkentten çıkan, en az bir savaşçı askeri olan yağma seferi; her biri başkentte, tekrarsız.
static func _check_rulers(db: GameDb, s: GameStateData, type: String, troops: Dictionary[String, int],
		with_hero: bool, rulers: Array[String]) -> String:
	if type not in [Expedition.TYPE_ATTACK, Expedition.TYPE_JOIN] or s.village != s.capital() \
			or Combat.total(troops) <= 0 or resolve_type(db, type, troops, with_hero) != type or only_scouts(db, troops):
		return FAIL_RULER_ARMY
	var seen: Array[String] = []
	for ruler_id in rulers:
		if ruler_id in seen or not Rulers.is_home(s, ruler_id):
			return FAIL_RULER_UNAVAILABLE
		seen.append(ruler_id)
	return RESULT_OK


static func _check_send(db: GameDb, s: GameStateData, type: String, x: int, y: int,
		troops: Dictionary[String, int], with_hero: bool) -> String:
	if type == Expedition.TYPE_ADVENTURE:
		return _check_adventure(s, x, y, troops, with_hero)
	if type == Expedition.TYPE_REINFORCE:
		return _check_reinforce(db, s, x, y, troops, with_hero)
	if type == Expedition.TYPE_SETTLE:
		return _check_settle(db, s, x, y, troops, with_hero)
	if type == Expedition.TYPE_SUPPORT:
		return Support.check_send(db, s, x, y, troops, with_hero)
	if type == Expedition.TYPE_JOIN:
		return JointAttacks.check_join(db, s, x, y, troops, with_hero)
	if type != Expedition.TYPE_ATTACK and type != Expedition.TYPE_SCOUT:
		return FAIL_INVALID_TARGET
	var site := s.site_at(x, y)
	var player_target := Pvp.target_village(s, x, y) if site == null else null
	var camp: JointAttack = JointAttacks.camp_at(s, x, y) if site == null and player_target == null else null
	if camp != null:
		# Rakip takımın ortak saldırı kampı (bkz. JointAttacks.attack_camp).
		if JointAttacks.is_member(s, camp, s.player.id):
			return Pvp.FAIL_ALLIED
		return _check_troops(db, s, type, troops, with_hero)
	if (site == null and player_target == null) or not World.in_bounds(db, s, x, y):
		return FAIL_INVALID_TARGET
	if player_target != null:
		var troop_check := _check_troops(db, s, type, troops, with_hero)
		return troop_check if troop_check != RESULT_OK \
				else Pvp.check_target(db, s, player_target, type, troops, with_hero)
	if site.annexed:
		return FAIL_ANNEXED
	if site.vassal:
		return FAIL_VASSAL
	var troop_result := _check_troops(db, s, type, troops, with_hero)
	if troop_result != RESULT_OK:
		return troop_result
	return RESULT_OK


## Keşif/yağma birlikleri: kahraman köyde, birlik var ve köyde yeterli, keşif yalnızca keşifçilerle.
static func _check_troops(db: GameDb, s: GameStateData, type: String, troops: Dictionary[String, int],
		with_hero: bool) -> String:
	if with_hero and not Hero.is_home(s):
		return FAIL_HERO_UNAVAILABLE
	if Combat.total(troops) <= 0 and not with_hero:
		return FAIL_NO_TROOPS
	for unit_id: String in troops:
		if not db.units.has(unit_id) or not db.units[unit_id].trainable or troops[unit_id] < 0:
			return FAIL_NO_TROOPS
		if troops[unit_id] > s.troops.get(unit_id, 0):
			return FAIL_NOT_ENOUGH
	if resolve_type(db, type, troops, with_hero) == Expedition.TYPE_SCOUT \
			and (with_hero or not only_scouts(db, troops)):
		return FAIL_SCOUT_ONLY
	return RESULT_OK


## Göç: yalnızca bir Göçmen (kahramansız), bu köyde bulunmalı; kare boş ve köy hakkı olmalı.
static func _check_settle(db: GameDb, s: GameStateData, x: int, y: int, troops: Dictionary[String, int],
		with_hero: bool) -> String:
	if with_hero or not Villages.is_settler_party(db, troops):
		return FAIL_SETTLER_ONLY
	for unit_id: String in troops:
		if troops[unit_id] > s.troops.get(unit_id, 0):
			return FAIL_NOT_ENOUGH
	return Villages.check_found(db, s, x, y)


## Takviye: hedef başka bir kendi köyün; birlikler bu köyde bulunmalı; kahraman bu köydeyse katılabilir.
static func _check_reinforce(db: GameDb, s: GameStateData, x: int, y: int, troops: Dictionary[String, int],
		with_hero: bool) -> String:
	var target := s.village_at(x, y)
	if target == null or target == s.village:
		return FAIL_NOT_OWN_VILLAGE
	if with_hero and not Hero.is_home(s):
		return FAIL_HERO_UNAVAILABLE
	if Combat.total(troops) <= 0 and not with_hero:
		return FAIL_NO_TROOPS
	for unit_id: String in troops:
		if not db.units.has(unit_id) or not db.units[unit_id].trainable or troops[unit_id] < 0:
			return FAIL_NO_TROOPS
		if troops[unit_id] > s.troops.get(unit_id, 0):
			return FAIL_NOT_ENOUGH
	return RESULT_OK


## Macera: yalnızca kahraman, köyde olmalı, karede bir macera bulunmalı.
static func _check_adventure(s: GameStateData, x: int, y: int, troops: Dictionary[String, int], with_hero: bool) -> String:
	if Adventures.at(s, x, y) == null:
		return FAIL_INVALID_TARGET
	if not with_hero or Combat.total(troops) > 0:
		return FAIL_HERO_ONLY
	if not Hero.is_home(s):
		return FAIL_HERO_UNAVAILABLE
	return RESULT_OK


## Seferi yola çıkarır: birlikler (ve kahraman) köyden düşer. Sonuç kodu döner.
static func send(db: GameDb, s: GameStateData, type: String, x: int, y: int,
		troops: Dictionary[String, int], now: float, with_hero: bool = false, rulers: Array[String] = [],
		siege_target: String = "") -> String:
	var clean: Dictionary[String, int] = {}
	for unit_id: String in troops:
		if troops[unit_id] > 0:
			clean[unit_id] = troops[unit_id]
	var result := check_send(db, s, type, x, y, clean, with_hero, rulers)
	if result != RESULT_OK:
		return result
	for unit_id: String in clean:
		s.troops[unit_id] -= clean[unit_id]
	var move := Expedition.new()
	move.id = s.take_id()
	move.type = resolve_type(db, type, clean, with_hero)
	move.x = x
	move.y = y
	move.troops = clean
	move.hero = with_hero
	move.rulers = rulers.duplicate()
	# Mancınık hedefi yalnızca mancınıklı yağmada (bkz. Siege; geçersiz kimlik rastgele sayılır).
	if move.type == Expedition.TYPE_ATTACK and Siege.count(db, clean, UnitDef.SIEGE_BUILDING) > 0 \
			and Siege.targetable(db, siege_target):
		move.siege_target = siege_target
	move.from_village = s.village.id
	if type == Expedition.TYPE_ADVENTURE:
		move.target_id = Adventures.at(s, x, y).id
	if type == Expedition.TYPE_JOIN:
		move.target_id = JointAttacks.camp_at(s, x, y).id
	move.start_time = now
	move.end_time = now + travel_time(db, s, clean, x, y, with_hero, rulers)
	s.moves.append(move)
	Pvp.on_sent(s, move)
	return RESULT_OK


## En erken varacak seferin varış anı; sefer yoksa INF.
static func next_arrival_time(s: GameStateData) -> float:
	var best := INF
	for move in s.moves:
		best = minf(best, move.end_time)
	return best


## En erken varacak sefer (yoksa null).
static func next_arrival(s: GameStateData) -> Expedition:
	var best: Expedition = null
	for move in s.moves:
		if best == null or move.end_time < best.end_time:
			best = move
	return best


## Seferi varış anında sonuçlandırır ve kuyruktan çıkarır. Olayları döndürür:
##   {"kind": "returned", "move": Expedition, "lost": float}           köye dönüş (lost: depoya sığmayan)
##   {"kind": "report", "move": Expedition, "report": Dictionary}      keşif veya yağma
##   {"kind": "bounced", "move": Expedition}                            hedef yok/ilhaklı, geri dönüyor
##   {"kind": "reinforced", "move": Expedition, "village": VillageState} takviye hedef köye katıldı
##   {"kind": "founded", "move": Expedition, "village": VillageState}    Göçmen yeni köyü kurdu
##   {"kind": "conquered", "move": Expedition, "village": VillageState}  beylik fethedildi (raporun ardından)
##   {"kind": "defended", "move": Expedition, "player": int, "report": Dictionary}  oyuncu köyü savundu (Pvp;
##                                                                       olay savunan oyuncuya aittir)
##   {"kind": "village_lost", "move": Expedition, "player": int, "village": VillageState}  oyuncunun köyü
##                                                                       fethedildi (olay kaybedene aittir)
## Seferin çıkış köyünün bağlamında işler (takviyede hedef köyün); çağıranın bağlamı geri konur.
static func arrive(db: GameDb, s: GameStateData, move: Expedition) -> Array[Dictionary]:
	var previous := s.use_village(s.village_or_capital(move.from_village))
	var army := Rulers.begin_army(s, move.rulers)   # hükümdarların savaş etkileri bu orduya
	var results := _arrive(db, s, move)
	Rulers.end_army(s, army)
	s.use_village(previous)
	return results


static func _arrive(db: GameDb, s: GameStateData, move: Expedition) -> Array[Dictionary]:
	s.moves.erase(move)
	var t := move.end_time
	var results: Array[Dictionary] = []
	if move.type == Expedition.TYPE_REINFORCE:
		var target := s.village_at(move.x, move.y)
		if target == null:
			send_back(s, move, move.troops, {}, move.hero)
			results.append({"kind": "bounced", "move": move})
			return results
		for unit_id: String in move.troops:
			target.troops[unit_id] = target.troops.get(unit_id, 0) + move.troops[unit_id]
		if move.hero:
			s.hero_village = target.id
		results.append({"kind": "reinforced", "move": move, "village": target})
		return results
	if move.type == Expedition.TYPE_SUPPORT:
		return Support.arrive(s, move)
	if move.type == Expedition.TYPE_CARAVAN:
		return Caravans.arrive(db, s, move)
	if move.type == Expedition.TYPE_JOIN:
		return JointAttacks.arrive_join(db, s, move)
	if move.type == Expedition.TYPE_SETTLE:
		if Villages.check_found(db, s, move.x, move.y) != Villages.RESULT_OK:
			send_back(s, move, move.troops, {}, false)
			results.append({"kind": "bounced", "move": move})
			return results
		results.append({"kind": "founded", "move": move, "village": Villages.found(db, s, move.x, move.y)})
		return results
	if move.is_return():
		for unit_id: String in move.troops:
			s.troops[unit_id] = s.troops.get(unit_id, 0) + move.troops[unit_id]
		var lost := Economy.gain(db, s, move.loot) if not move.loot.is_empty() else 0.0
		results.append({"kind": "returned", "move": move, "lost": lost})
		return results

	if move.type == Expedition.TYPE_ADVENTURE:
		var adventure := Adventures.by_id(s, move.target_id)
		if adventure == null:
			send_back(s, move, {} as Dictionary[String, int], {}, move.hero)
			results.append({"kind": "bounced", "move": move})
			return results
		var adventure_report := Adventures.resolve(db, s, adventure, t)
		add_report(db, s, adventure_report)
		if not adventure_report["hero"]["died"]:
			send_back(s, move, {} as Dictionary[String, int], adventure_report["loot"], true)
		results.append({"kind": "report", "move": move, "report": adventure_report})
		return results

	var player_target := Pvp.target_village(s, move.x, move.y)
	if player_target != null and (move.type == Expedition.TYPE_ATTACK or move.type == Expedition.TYPE_SCOUT):
		if Alliances.are_allied(s, s.player.id, s.owner_of(player_target).id):
			send_back(s, move, move.troops, {}, move.hero)   # yoldayken müttefik oldular: savaşmadan döner
			results.append({"kind": "bounced", "move": move})
			return results
		return Pvp.arrive(db, s, move, player_target)
	var camp: JointAttack = JointAttacks.camp_at(s, move.x, move.y)
	if camp != null and (move.type == Expedition.TYPE_ATTACK or move.type == Expedition.TYPE_SCOUT) \
			and s.site_at(move.x, move.y) == null:
		if JointAttacks.is_member(s, camp, s.player.id):
			send_back(s, move, move.troops, {}, move.hero)
			results.append({"kind": "bounced", "move": move})
			return results
		return JointAttacks.attack_camp(db, s, move, camp)
	var site := s.site_at(move.x, move.y)
	if site == null or site.annexed or site.vassal:
		send_back(s, move, move.troops, {}, move.hero)
		results.append({"kind": "bounced", "move": move})
		return results
	World.update_site(db, s, site, t)
	if site.is_rival():
		RivalMind.note_grudge(db, s, site, t)   # keşfeden ya da saldıran oyuncuya kin tutar

	if move.type == Expedition.TYPE_SCOUT:
		var duel := Scouting.duel(db, move.troops, site.troops)
		var site_lost := Scouting.apply_defender_losses(db, site.troops, duel["defender_ratio"])
		if not duel["success"]:
			var failed := make_report(REPORT_SCOUT, t, site)
			failed["win"] = false
			failed["sent"] = move.troops.duplicate()
			failed["lost"] = duel["attacker_losses"]
			failed["defender_losses"] = site_lost
			failed["attack"] = roundi(duel["attack"])
			failed["defense"] = roundi(duel["defense"])
			add_report(db, s, failed)
			results.append({"kind": "report", "move": move, "report": failed})
			return results
		site.intel = _intel(db, site, t)
		s.flags["scouted"] = true
		Quests.count(s, Quests.COUNTER_SCOUTS)
		var report := make_report(REPORT_SCOUT, t, site)
		report["win"] = true
		report["sent"] = move.troops.duplicate()
		report["defenders"] = site.troops.duplicate()
		report["stash"] = site.intel["stash"].duplicate()
		report["lost"] = duel["attacker_losses"]
		add_report(db, s, report)
		send_back(s, move, Combat.minus(move.troops, duel["attacker_losses"]), {}, move.hero)
		results.append({"kind": "report", "move": move, "report": report})
		return results

	var defenders := site.troops.duplicate()
	# Rakip beyliğin suru var (Rivals.defense); obalar ve vahalar surusuz. Koçbaşılar savaştan önce rakibin surunu
	# yıkar (Siege; geçici, zamanla onarılır).
	var siege_wall := Siege.rival_wall_strike(db, s, site, Siege.count(db, move.troops, UnitDef.SIEGE_WALL), t) \
			if site.is_rival() else {}
	var wall_level := Siege.rival_wall_level(db, s, site, t) if site.is_rival() else 0
	var wall := Rivals.defense(db, site, wall_level) if site.is_rival() else Vector2(0.0, 1.0)
	# Hükümdar (Fatih / Traianus): surlu hedefe (rakip) saldırı +.
	var walled := Rulers.bonus(db, s, RulersDef.WALLED_ATTACK) if site.is_rival() else 0.0
	var fight := Combat.fight(db, move.troops, site.troops, wall.y, wall.x, Research.factors(db, s, move.troops, true), {},
			1.0 + (Hero.attack_bonus(db, s) if move.hero else 0.0) + walled, Hero.attack(db, s) if move.hero else 0.0)
	var wall_flat: Array = [{"key": BattlePower.RIVAL_WALL, "level": wall_level, "gain": wall.x}] if site.is_rival() else []
	var wall_bonus: Array = [{"key": BattlePower.RIVAL_WALL, "level": wall_level, "value": wall.y - 1.0}] \
			if site.is_rival() else []
	var power := {"attack": BattlePower.reconcile(BattlePower.attack_side(db, s, move.troops, move.hero, site.is_rival()),
			float(fight["attack"])), "defense": BattlePower.reconcile(BattlePower.defense_side(wall_flat,
			BattlePower.defense_unit_lines(db, s, [[null, defenders]], float(fight["cavalry_share"])), 0.0, wall_bonus),
			float(fight["defense"]))}
	site.troops = Combat.minus(site.troops, fight["defender_losses"])
	var survivors := Combat.minus(move.troops, fight["attacker_losses"])
	# Sıralama: oyuncu öldürdüklerinden saldırı puanı; beylik öldürdüklerinden savunma puanı.
	var gained := Victory.battle_points(db, fight["defender_losses"])
	s.attack_points += gained
	if site.is_rival():
		site.defense_points += Victory.battle_points(db, fight["attacker_losses"])
	World.schedule_respawn(db, s, site, t)
	var loot: Dictionary[String, int] = {}
	var healed: Dictionary[String, int] = {}
	if fight["attacker_won"]:
		loot = Combat.take_loot(db, site.stash, Combat.carry_capacity(db, survivors, Combat.carry_factor(db, s, move.hero),
				Hero.carry(db, s) if move.hero else 0))
		healed = Combat.healed(fight["attacker_losses"], Combat.heal_ratio(db, s))
		Quests.count(s, Quests.COUNTER_HEALED, Combat.total(healed))
		if site.is_camp():
			s.flags["camp_won"] = true
			Quests.count(s, Quests.COUNTER_CAMPS)
			if move.hero:
				s.flags["hero_camp_won"] = true
				Quests.count(s, Quests.COUNTER_HERO_CAMPS)
		site.intel = _intel(db, site, t)
	# Rakip beylik: zaferde (savunanların tamamı düşer) orduda Reis varsa sadakat düşer (fetih), yoksa boş
	# hak varsa tabi olur.
	var vassal_result := ""
	var conquest := {}
	if site.is_rival() and fight["attacker_won"] and site.troop_count() == 0:
		if Rivals.conqueror_count(db, move.troops) > 0:
			conquest = Rivals.reduce_loyalty(db, s, site, survivors, t)
		else:
			vassal_result = "vassal" if Rivals.subjugate(db, s, site, t) else "no_slot"
	var hero_alive := move.hero
	var report := make_report(REPORT_ATTACK, t, site)
	if move.hero:
		report["hero"] = Hero.after_battle(db, s, fight["defender_losses"], fight["attacker_ratio"])
		hero_alive = not report["hero"]["died"]
	Rulers.after_battle(s, move, survivors, report)
	# Vaha ilhakı (Görkem'in kararı, 2026-12-11): kahramanın katıldığı seferde vahada savunan kalmadıysa ve kahraman
	# sağsa, ilhak hakkı varsa vaha çıkış köyüne ilhak edilir (önceden temizlenmiş vahaya tıklayarak ilhak ediliyordu).
	if site.is_oasis() and hero_alive and fight["attacker_won"] and site.troop_count() == 0:
		var annex_result := World.annex(db, s, site.key(), t)
		report["annex"] = "annexed" if annex_result == World.RESULT_OK else annex_result
	report["win"] = fight["attacker_won"]
	report["sent"] = move.troops.duplicate()
	report["lost"] = fight["attacker_losses"]
	report["healed"] = healed
	report["defenders"] = defenders
	report["defender_losses"] = fight["defender_losses"]
	report["loot"] = loot
	if Combat.carry_factor(db, s, move.hero) != 1.0:
		report["carry_factor"] = Combat.carry_factor(db, s, move.hero)
	report["attack"] = roundi(fight["attack"])
	report["defense"] = roundi(fight["defense"])
	report["power"] = power
	report["points"] = {"attack": gained}
	if not siege_wall.is_empty():
		report["siege"] = {"wall": siege_wall}
	if not vassal_result.is_empty():
		report["vassal"] = vassal_result
	if not conquest.is_empty():
		report["conquest"] = {"before": conquest["before"], "after": conquest["after"], "result": conquest["result"]}
		if conquest.has("village"):
			report["conquest"]["village"] = conquest["village"].id
	add_report(db, s, report)
	var returning := Combat.plus(survivors, healed)
	if conquest.get("result", "") == "conquered":
		for unit_id in Rivals.conqueror_units(db):
			returning.erase(unit_id)
	if Combat.total(returning) > 0 or hero_alive:
		send_back(s, move, returning, loot, hero_alive)
	results.append({"kind": "report", "move": move, "report": report})
	if conquest.has("village"):
		results.append({"kind": "conquered", "move": move, "village": conquest["village"]})
	return results


## Rapor iskeleti. Başlık metni arayüzde (UiText) kurulur.
static func make_report(kind: String, t: float, site: MapSite) -> Dictionary:
	return {
		"id": 0, "time": t, "kind": kind, "read": false,
		"x": site.x if site else 0, "y": site.y if site else 0,
		"site_kind": site.kind if site else "", "site_resource": site.resource if site else "",
		"site_name": site.name if site else "",
		"win": false, "sent": {}, "lost": {}, "healed": {}, "defenders": {}, "defender_losses": {},
		"loot": {}, "stash": {}, "attack": 0, "defense": 0, "hero": {},
	}


## Raporu en başa ekler, en fazla world.max_reports tutar. Keşif, yağma ve macera raporlarına çıkış köyünün adı
## (`own_village_name`; bağlam köyü çıkış köyüdür) yazılır.
static func add_report(db: GameDb, s: GameStateData, report: Dictionary) -> void:
	report["id"] = s.take_id()
	if str(report.get("kind", "")) in [REPORT_SCOUT, REPORT_ATTACK, REPORT_ADVENTURE] and s.village != null:
		report["own_village_name"] = s.village.name
	s.reports.push_front(report)
	while s.reports.size() > db.world.max_reports:
		s.reports.pop_back()


static func unread_count(s: GameStateData) -> int:
	var n := 0
	for report in s.reports:
		if not report.get("read", false):
			n += 1
	return n


static func mark_all_read(s: GameStateData) -> void:
	for report in s.reports:
		report["read"] = true


## Bu kareye giden veya oradan dönen seferler.
static func moves_at(s: GameStateData, x: int, y: int) -> Array[Expedition]:
	var result: Array[Expedition] = []
	for move in s.moves:
		if move.x == x and move.y == y:
			result.append(move)
	return result


static func _intel(db: GameDb, site: MapSite, t: float) -> Dictionary:
	var stash := {}
	for res_id in db.resource_ids:
		stash[res_id] = floori(site.stash.get(res_id, 0.0))
	if site.stash.get(Gold.ID, 0.0) >= 1.0:
		stash[Gold.ID] = floori(site.stash[Gold.ID])
	return {"time": t, "troops": site.troops.duplicate(), "stash": stash}


## Yoldaki seferi `now` anında bulunduğu yerden geri döndürür (dönüş, o ana kadar yürüdüğü süre kadar).
static func turn_back(s: GameStateData, move: Expedition, now: float) -> void:
	s.moves.erase(move)
	var back := Expedition.new()
	back.id = s.take_id()
	back.type = Expedition.TYPE_RETURN
	back.x = move.x
	back.y = move.y
	back.troops = move.troops.duplicate()
	back.hero = move.hero
	back.rulers = move.rulers.duplicate()
	back.from_village = move.from_village
	back.start_time = now
	back.end_time = now + maxf(0.0, now - move.start_time)
	s.moves.append(back)


## Seferin dönüşünü yola çıkarır (varış anından gidiş süresi kadar).
static func send_back(s: GameStateData, move: Expedition, troops: Dictionary[String, int],
		loot: Dictionary[String, int], hero: bool = false) -> void:
	var back := Expedition.new()
	back.id = s.take_id()
	back.type = Expedition.TYPE_RETURN
	back.x = move.x
	back.y = move.y
	back.troops = troops.duplicate()
	back.loot = loot.duplicate()
	back.hero = hero
	back.rulers = move.rulers.duplicate()   # düşenler Rulers.fall ile seferden önceden silinir
	back.from_village = move.from_village
	back.auto = move.auto
	back.start_time = move.end_time
	back.end_time = move.end_time + (move.end_time - move.start_time)
	s.moves.append(back)
