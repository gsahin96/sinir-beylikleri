class_name Pvp
extends RefCounted
## Oyuncular arası savaş (çok oyunculu tasarım §6; adım 4c). Saf fonksiyonlar.
##   Hedef: başka bir oyuncunun köyü (target_village). Keşif: köydeki birlikler, Sığınak'ın üstündeki
##   (çalınabilir) kaynaklar ve savunma binaları rapor edilir; kayıp yok, savunana rapor gitmez.
##   Yağma: savunma eşkıya baskını ve rakip saldırısıyla aynı (Raids.defend: köydeki birlikler, Sur, isteğe bağlı
##   kahraman, Hamam, Sığınak); saldıranın donanımı ve kahramanı sayılır. İki tarafa rapor, savaş puanları
##   (saldıran öldürdüğünden saldırı, savunan öldürdüğünden savunma puanı).
##   Başlangıç koruması: çok oyunculu dünyada her oyuncu katılınca protection_days oyun günü korunur
##   (PlayerState.protected_until). Korumalı oyuncunun köyüne yağma gönderilemez (keşif serbest); korumalı oyuncu
##   başka bir oyuncuya yağma gönderirse koruması biter; rakip beylikler korumalı oyuncuya saldırmaz.
##   Fetih (adım 4d): oyuncu köylerinde sadakat (VillageState.loyalty; kurallar rivals.json › conquest, beyliklerle
##   aynı: tam loyalty_max, saatte loyalty_regen_per_hour × hız toparlanır). Orduda Reis olan yağma zaferinde
##   hayatta kalan her Reis sadakati düşürür; 0'da köy hakkı varsa köy saldırana geçer: birlikleri yok, inşaat ve
##   eğitim kuyrukları ile vali sırası iadesiz silinir, level_loss (Konak, Sur) düşer, sadakat tam başlar;
##   kaybedenin o köyden çıkmış seferleri ve oradaki kahramanı başkentine bağlanır. Başkent fethedilemez
##   (Reis'li saldırı gönderilemez: FAIL_CAPITAL); Reis'li saldırı ancak boş köy hakkı varken gönderilir.
##   İstemcideki yerel tahminde (s.remote) oyuncuya varış çözülmez: savunanın gizli verisi orada yok, sonucu
##   sunucunun görüntüsü getirir.

const FAIL_PROTECTED := "protected"
const FAIL_CAPITAL := "capital"
## Hedef müttefik (keşif dahil hiçbir sefer gönderilemez; bkz. Alliances).
const FAIL_ALLIED := "allied"
## Oyuncu köyüne ilişkin raporlarda site_kind.
const SITE_KIND_PLAYER := "player"


## (x, y)'deki başka bir oyuncunun köyü (bağlam oyuncusunun değilse; yoksa null).
static func target_village(s: GameStateData, x: int, y: int) -> VillageState:
	var v := s.any_village_at(x, y)
	if v == null or s.player.villages.has(v):
		return null
	return v


## Başlangıç korumasının süresi (gerçek saniye).
static func protection_seconds(db: GameDb, s: GameStateData) -> float:
	return db.world.mp_protection_days * 86400.0 / maxf(s.speed, 0.001)


static func is_protected(p: PlayerState, t: float) -> bool:
	return p != null and p.protected_until > t


## Oyuncu köyüne gönderme denetimi (birlik denetimleri Expeditions.check_send'de, bundan önce).
static func check_target(db: GameDb, s: GameStateData, target: VillageState, type: String,
		troops: Dictionary[String, int], with_hero: bool) -> String:
	if Alliances.are_allied(s, s.player.id, s.owner_of(target).id):
		return FAIL_ALLIED
	if Expeditions.resolve_type(db, type, troops, with_hero) == Expedition.TYPE_SCOUT:
		return Expeditions.RESULT_OK
	if is_protected(s.owner_of(target), s.last):
		return FAIL_PROTECTED
	if Rivals.conqueror_count(db, troops) > 0 and target.capital:
		return FAIL_CAPITAL
	return Expeditions.RESULT_OK


## Köyün `t` anındaki sadakati (durumu değiştirmeden).
static func loyalty_at(db: GameDb, s: GameStateData, v: VillageState, t: float) -> float:
	var hours := maxf(0.0, t - v.loyalty_time) / 3600.0
	var owner := s.owner_of(v)
	var civ_factor := 1.0 + (CivEffects.in_village(db, owner.civilization, v, CivEffects.LOYALTY_REGEN) if owner != null else 0.0)
	return minf(db.rivals.loyalty_max, v.loyalty + db.rivals.loyalty_regen_per_hour * civ_factor * s.speed * hours)


## Sefer yola çıkınca: başka oyuncuya yağma gönderen korumalı oyuncunun koruması biter. Bittiyse true.
static func on_sent(s: GameStateData, move: Expedition) -> bool:
	var hostile := (move.type == Expedition.TYPE_ATTACK and target_village(s, move.x, move.y) != null) \
			or move.type == Expedition.TYPE_JOIN   # ortak saldırıya katılmak da saldırıdır
	if not hostile:
		return false
	if not is_protected(s.player, move.start_time):
		return false
	s.player.protected_until = 0.0
	return true


## Oyuncu köyüne varış (bağlam: saldıranın çıkış köyü). Olaylar Expeditions.arrive biçiminde; savunana:
##   {"kind": "defended", "move": Expedition, "player": int, "report": Dictionary}
static func arrive(db: GameDb, s: GameStateData, move: Expedition, target: VillageState) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if s.remote:
		return results   # yerel tahmin: sonucu sunucu getirir
	var t := move.end_time
	var defender := s.owner_of(target)
	if move.type == Expedition.TYPE_SCOUT:
		var report := _scout(db, s, move, target, defender)
		results.append({"kind": "report", "move": move, "report": report})
		return results
	# Çevrimiçinde iki insan oyuncu arasında savaş turludur (Battles; Görkem 2026-12-15).
	if Battles.applies(s, s.player, defender):
		return Battles.begin(db, s, move, target)

	var attacker_name := display_name(s.player)
	var attacker_village := s.village.name
	var attacker := {"factors": Research.factors(db, s, move.troops, true),
			"multiplier": 1.0 + (Hero.attack_bonus(db, s) if move.hero else 0.0)
					+ Rulers.bonus(db, s, RulersDef.WALLED_ATTACK),   # Fatih / Traianus: oyuncu köyü surlu sayılır
			"hero_attack": Hero.attack(db, s) if move.hero else 0.0, "carry": Combat.carry_factor(db, s),
			"hero_carry": Hero.carry(db, s) if move.hero else 0, "siege_target": move.siege_target}
	# Saldıranın gücünün dökümü saldıranın bağlamında (ordu ve hükümdarlar açık; BattlePower).
	attacker["power"] = BattlePower.attack_side(db, s, move.troops, move.hero, true)
	var previous_player := s.use_player(defender)
	var previous_village := s.use_village(target)
	var outcome := Raids.defend(db, s, t, move.troops, null, attacker)
	var defense_report: Dictionary = outcome["report"]
	defense_report["x"] = target.x
	defense_report["y"] = target.y
	defense_report["site_kind"] = SITE_KIND_PLAYER
	defense_report["site_name"] = attacker_name
	defense_report["attacker_village_name"] = attacker_village
	defense_report["village"] = target.id
	defense_report["village_name"] = target.name
	Support.share_report(db, s, defense_report)
	Alliances.share_report(db, s, defense_report)
	s.use_village(previous_village)
	s.use_player(previous_player)

	var fight: Dictionary = outcome["fight"]
	var attacker_losses: Dictionary[String, int] = fight["attacker_losses"]
	var defender_losses: Dictionary[String, int] = fight["defender_losses"]
	var survivors: Dictionary[String, int] = outcome["survivors"]
	var loot: Dictionary[String, int] = outcome["stolen"]
	var healed: Dictionary[String, int] = {}
	if fight["attacker_won"]:
		healed = Combat.healed(attacker_losses, Combat.heal_ratio(db, s))
		Quests.count(s, Quests.COUNTER_HEALED, Combat.total(healed))
	var gained := Victory.battle_points(db, defender_losses)
	s.attack_points += gained
	var report := _report(Expeditions.REPORT_ATTACK, t, target, defender)
	var hero_alive := move.hero
	if move.hero:
		report["hero"] = Hero.after_battle(db, s, defender_losses, fight["attacker_ratio"])
		hero_alive = not report["hero"]["died"]
	Rulers.after_battle(s, move, survivors, report)
	report["win"] = fight["attacker_won"]
	report["sent"] = move.troops.duplicate()
	report["lost"] = attacker_losses
	report["healed"] = healed
	report["defenders"] = defense_report["defenders"]
	report["defender_losses"] = defender_losses
	report["loot"] = loot
	if Combat.carry_factor(db, s) != 1.0:
		report["carry_factor"] = Combat.carry_factor(db, s)
	report["attack"] = roundi(fight["attack"])
	report["defense"] = roundi(fight["defense"])
	report["power"] = (defense_report["power"] as Dictionary).duplicate(true)
	report["points"] = {"attack": gained}
	if defense_report.has("siege"):
		report["siege"] = (defense_report["siege"] as Dictionary).duplicate(true)
	var conquest := {}
	if fight["attacker_won"] and Rivals.conqueror_count(db, move.troops) > 0:
		conquest = _reduce_loyalty(db, s, target, defender, survivors, t)
		var note := {"before": conquest["before"], "after": conquest["after"], "result": conquest["result"],
				"village": target.id}
		report["conquest"] = note
		defense_report["conquest"] = note.duplicate()
	Expeditions.add_report(db, s, report)
	var returning := Combat.plus(survivors, healed)
	if conquest.get("result", "") == "conquered":
		for unit_id in Rivals.conqueror_units(db):
			returning.erase(unit_id)   # Reisler köyün yönetimine geçer
	if Combat.total(returning) > 0 or hero_alive:
		Expeditions.send_back(s, move, returning, loot, hero_alive)
	results.append({"kind": "report", "move": move, "report": report})
	results.append({"kind": "defended", "move": move, "player": defender.id, "report": defense_report})
	if conquest.get("result", "") == "conquered":
		results.append({"kind": "conquered", "move": move, "village": target})
		results.append({"kind": "village_lost", "move": move, "player": defender.id, "village": target})
	return results


## Yağma zaferinden sonra (savunanlar sıfır; bağlam saldıran): hayatta kalan her Reis sadakati düşürür; 0'da ve
## fetih (köy hakkı gerekmez). Dönen: {"before": int, "after": int, "result": "dropped" | "conquered" |
## "no_conqueror"} (eski raporlarda "no_slot")
static func _reduce_loyalty(db: GameDb, s: GameStateData, target: VillageState, defender: PlayerState,
		survivors: Dictionary[String, int], t: float) -> Dictionary:
	var before := loyalty_at(db, s, target, t)
	var result := {"before": ceili(before), "after": ceili(before), "result": "no_conqueror"}
	var n := Rivals.conqueror_count(db, survivors)
	if n <= 0 or target.capital:
		return result
	var drop := 0
	for i in n:
		drop += Rivals.roll_loyalty_drop(db, s)
	drop = roundi(drop * (1.0 + Rulers.bonus(db, s, RulersDef.CONQUEST_LOYALTY)))   # saldıranın hükümdarı
	# Cami › Sadakat: savunan köyün düşüşü azalır.
	drop = roundi(drop * CivEffects.reduction(CivEffects.in_village(db, defender.civilization, target, CivEffects.LOYALTY_DROP)))
	target.loyalty = maxf(0.0, before - drop)
	target.loyalty_time = t
	result["result"] = "dropped"
	if target.loyalty <= 0.0:   # fetih köy hakkı istemez (Villages)
		result["result"] = "conquered"
		result["after"] = 0
		conquer(db, s, target, defender, t)   # yeni sahibinde sadakat tam başlar
		return result
	result["after"] = ceili(target.loyalty)
	return result


## Köyü bağlam oyuncusuna (saldıran) geçirir. Kaybedenin o köye bağlı seferleri, kahramanı, baskın hedefi ve etkin
## köyü başkentine döner; köyün birlikleri, kuyrukları ve vali sırası silinir; level_loss düşer; sadakat tam.
static func conquer(db: GameDb, s: GameStateData, target: VillageState, defender: PlayerState, t: float) -> void:
	var capital: VillageState = null
	for v in defender.villages:
		if v.capital:
			capital = v
	defender.villages.erase(target)
	target.conquered = true   # yeni sahibinin köy hakkını kullanmaz
	for move in defender.moves:
		if move.from_village == target.id:
			move.from_village = capital.id
	# Köydeki destekler evine döner; bu köyden başka köylere çıkmış destekler kaybedenin başkentine bağlanır.
	Support.send_all_home(db, s, target, t)
	for pair in Support.abroad(s, defender.id, target.id):
		(pair[1] as SupportGroup).from_village = capital.id
	for pair in JointAttacks.groups_of(s, defender.id, target.id):   # ortak saldırıdaki grupları da
		(pair[1] as JointGroup).from_village = capital.id
	if defender.hero_village == target.id:
		defender.hero_village = capital.id
	if defender.raid_target == target.id:
		defender.raid_target = capital.id
	if defender.raid_march != null and defender.raid_march.target_id == target.id:
		defender.raid_march.target_id = capital.id   # yoldaki eşkıyalar başkente yönelir
	if defender.active_village == target.id:
		defender.active_village = capital.id
	if defender.village == target:
		defender.village = capital
	target.queue.clear()
	target.training_queue.clear()
	target.plan.clear()
	target.blessing_job = null   # ibadethane araştırması da iadesiz
	target.governor = false
	for unit_id: String in target.troops:
		target.troops[unit_id] = 0
	target.starvation = 0.0
	Rivals.apply_level_loss(db, target)
	target.capital = false
	target.loyalty = db.rivals.loyalty_max
	target.loyalty_time = t
	s.player.villages.append(target)


## Keşif: savunanın köyü o anki haliyle (savunanlar kasabanın tüm köylerindeki askerler; Towns) (savunanın bağlamında okunur); rapor yalnızca saldırana.
static func _scout(db: GameDb, s: GameStateData, move: Expedition, target: VillageState,
		defender: PlayerState) -> Dictionary:
	var t := move.end_time
	var previous_player := s.use_player(defender)
	var previous_village := s.use_village(target)
	var home: Dictionary[String, int] = {}
	for member in Towns.members(s, target):
		for unit_id: String in member.troops:
			if member.troops[unit_id] > 0:
				home[unit_id] = home.get(unit_id, 0) + member.troops[unit_id]
	# Gözcüler karşılaşır (Scouting): kasabanın ve köydeki desteklerin gözcüleri savunur.
	var watchers := Scouting.scouts_of(db, home)
	for group in target.support:
		for unit_id: String in Scouting.scouts_of(db, group.troops):
			watchers[unit_id] = watchers.get(unit_id, 0) + group.troops[unit_id]
	var duel := Scouting.duel(db, move.troops, watchers)
	var defender_lost: Dictionary[String, int] = {}
	for member in Towns.members(s, target):
		defender_lost = Combat.plus(defender_lost, Scouting.apply_defender_losses(db, member.troops, duel["defender_ratio"]))
	for group in target.support:
		defender_lost = Combat.plus(defender_lost, Scouting.apply_defender_losses(db, group.troops, duel["defender_ratio"]))
	var survivors := Combat.minus(move.troops, duel["attacker_losses"])
	if duel["defense"] > 0.0:
		# Savunana rapor: keşif püskürtüldü ya da köy keşfedildi.
		var watch := _report(Expeditions.REPORT_DEFENSE, t, target, defender)
		watch["scout"] = true
		watch["win"] = not duel["success"]
		watch["site_kind"] = SITE_KIND_PLAYER
		watch["site_name"] = display_name(previous_player)
		watch["attacker_village_name"] = previous_village.name
		watch["village"] = target.id
		watch["village_name"] = target.name
		watch["sent"] = move.troops.duplicate()
		watch["lost"] = duel["attacker_losses"]
		watch["defenders"] = watchers
		watch["defender_losses"] = defender_lost
		watch["attack"] = roundi(duel["attack"])
		watch["defense"] = roundi(duel["defense"])
		Expeditions.add_report(db, s, watch)
	if not duel["success"]:
		s.use_village(previous_village)
		s.use_player(previous_player)
		var failed := _report(Expeditions.REPORT_SCOUT, t, target, defender)
		failed["win"] = false
		failed["sent"] = move.troops.duplicate()
		failed["lost"] = duel["attacker_losses"]
		failed["defenders"] = watchers
		failed["defender_losses"] = defender_lost
		failed["attack"] = roundi(duel["attack"])
		failed["defense"] = roundi(duel["defense"])
		Expeditions.add_report(db, s, failed)
		return failed
	for unit_id: String in defender_lost:
		home[unit_id] = maxi(0, home.get(unit_id, 0) - defender_lost[unit_id])
	var hidden := Raids.hidden_per_resource(db, s)
	var stash := {}
	for res_id in db.resource_ids:
		stash[res_id] = maxi(0, floori(s.resources[res_id] - hidden))
	var defense_buildings := {}
	var town_walls := Towns.defense_levels(db, s, target)
	for b in db.buildings_with_effect("defense"):
		defense_buildings[b.id] = town_walls.get(b.id, 0)
	var hero_defends := Hero.defends_raid(s)
	s.use_village(previous_village)
	s.use_player(previous_player)

	s.flags["scouted"] = true
	Quests.count(s, Quests.COUNTER_SCOUTS)
	var report := _report(Expeditions.REPORT_SCOUT, t, target, defender)
	report["win"] = true
	report["sent"] = move.troops.duplicate()
	report["lost"] = duel["attacker_losses"]
	report["defenders"] = home
	report["defender_losses"] = defender_lost
	if duel["defense"] > 0.0:
		report["attack"] = roundi(duel["attack"])
		report["defense"] = roundi(duel["defense"])
	report["stash"] = stash
	report["hidden"] = hidden
	report["buildings"] = defense_buildings
	report["hero_defends"] = hero_defends
	Expeditions.add_report(db, s, report)
	Expeditions.send_back(s, move, survivors, {}, move.hero)
	return report


static func _report(kind: String, t: float, target: VillageState, defender: PlayerState) -> Dictionary:
	var report := Expeditions.make_report(kind, t, null)
	report["x"] = target.x
	report["y"] = target.y
	report["site_kind"] = SITE_KIND_PLAYER
	report["site_name"] = "%s · %s" % [target.name, display_name(defender)]
	report["village_name"] = target.name
	report["player_name"] = display_name(defender)
	return report


## Bağlam oyuncusunun köylerine yürüyen başka oyuncuların yağma seferleri (savunana uyarı; keşifler gizli,
## birlikler ve kahraman gizli). İstemcide (s.remote) sunucu görüntüsündeki liste. Elemanlar:
## {"id": int, "attacker": String, "player_id": int, "from_x": int, "from_y": int, "x": int, "y": int,
##  "village_name": String, "start_time": float, "end_time": float}
static func incoming(s: GameStateData) -> Array[Dictionary]:
	if s.remote:
		return s.incoming_view
	var result: Array[Dictionary] = []
	for p in s.players:
		if p == s.player:
			continue
		for move in p.moves:
			if move.type != Expedition.TYPE_ATTACK:
				continue
			var target := s.village_at(move.x, move.y)
			if target == null:
				continue
			var origin := s.any_village_by_id(move.from_village)
			result.append({"id": move.id, "attacker": display_name(p), "player_id": p.id,
					"from_x": origin.x if origin != null else move.x, "from_y": origin.y if origin != null else move.y,
					"x": move.x, "y": move.y, "village_name": target.name,
					"start_time": move.start_time, "end_time": move.end_time})
	result.append_array(JointAttacks.incoming(s))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["end_time"]) < float(b["end_time"]))
	return result


## Oyuncunun raporlarda görünen adı (adsızsa başkentinin adı).
static func display_name(p: PlayerState) -> String:
	if not p.name.is_empty():
		return p.name
	for v in p.villages:
		if v.capital:
			return v.name
	return "Oyuncu %d" % p.id
