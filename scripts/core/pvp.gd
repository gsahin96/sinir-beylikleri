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
##   İstemcideki yerel tahminde (s.remote) oyuncuya varış çözülmez: savunanın gizli verisi orada yok, sonucu
##   sunucunun görüntüsü getirir.

const FAIL_PROTECTED := "protected"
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
	if Expeditions.resolve_type(db, type, troops, with_hero) == Expedition.TYPE_SCOUT:
		return Expeditions.RESULT_OK
	if is_protected(s.owner_of(target), s.last):
		return FAIL_PROTECTED
	return Expeditions.RESULT_OK


## Sefer yola çıkınca: başka oyuncuya yağma gönderen korumalı oyuncunun koruması biter. Bittiyse true.
static func on_sent(s: GameStateData, move: Expedition) -> bool:
	if move.type != Expedition.TYPE_ATTACK or target_village(s, move.x, move.y) == null:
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

	var attacker_name := display_name(s.player)
	var attacker := {"factors": Research.factors(db, s, move.troops),
			"multiplier": 1.0 + (Hero.attack_bonus(db, s) if move.hero else 0.0),
			"hero_attack": Hero.attack(db, s) if move.hero else 0.0}
	var previous_player := s.use_player(defender)
	var previous_village := s.use_village(target)
	var outcome := Raids.defend(db, s, t, move.troops, null, attacker)
	var defense_report: Dictionary = outcome["report"]
	defense_report["x"] = target.x
	defense_report["y"] = target.y
	defense_report["site_kind"] = SITE_KIND_PLAYER
	defense_report["site_name"] = attacker_name
	defense_report["village"] = target.id
	defense_report["village_name"] = target.name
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
	var gained := Victory.battle_points(db, defender_losses)
	s.attack_points += gained
	var report := _report(Expeditions.REPORT_ATTACK, t, target, defender)
	var hero_alive := move.hero
	if move.hero:
		report["hero"] = Hero.after_battle(db, s, defender_losses, fight["attacker_ratio"])
		hero_alive = not report["hero"]["died"]
	report["win"] = fight["attacker_won"]
	report["sent"] = move.troops.duplicate()
	report["lost"] = attacker_losses
	report["healed"] = healed
	report["defenders"] = defense_report["defenders"]
	report["defender_losses"] = defender_losses
	report["loot"] = loot
	report["attack"] = roundi(fight["attack"])
	report["defense"] = roundi(fight["defense"])
	report["points"] = {"attack": gained}
	Expeditions.add_report(db, s, report)
	var returning := Combat.plus(survivors, healed)
	if Combat.total(returning) > 0 or hero_alive:
		Expeditions.send_back(s, move, returning, loot, hero_alive)
	results.append({"kind": "report", "move": move, "report": report})
	results.append({"kind": "defended", "move": move, "player": defender.id, "report": defense_report})
	return results


## Keşif: savunanın köyü o anki haliyle (savunanın bağlamında okunur); rapor yalnızca saldırana.
static func _scout(db: GameDb, s: GameStateData, move: Expedition, target: VillageState,
		defender: PlayerState) -> Dictionary:
	var t := move.end_time
	var previous_player := s.use_player(defender)
	var previous_village := s.use_village(target)
	var home: Dictionary[String, int] = {}
	for unit_id: String in s.troops:
		if s.troops[unit_id] > 0:
			home[unit_id] = s.troops[unit_id]
	var hidden := Raids.hidden_per_resource(db, s)
	var stash := {}
	for res_id in db.resource_ids:
		stash[res_id] = maxi(0, floori(s.resources[res_id] - hidden))
	var defense_buildings := {}
	for b in db.buildings_with_effect("defense"):
		defense_buildings[b.id] = s.building_level(b.id)
	var hero_defends := Hero.defends_raid(s)
	s.use_village(previous_village)
	s.use_player(previous_player)

	s.flags["scouted"] = true
	var report := _report(Expeditions.REPORT_SCOUT, t, target, defender)
	report["win"] = true
	report["sent"] = move.troops.duplicate()
	report["defenders"] = home
	report["stash"] = stash
	report["hidden"] = hidden
	report["buildings"] = defense_buildings
	report["hero_defends"] = hero_defends
	Expeditions.add_report(db, s, report)
	Expeditions.send_back(s, move, move.troops, {}, move.hero)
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


## Oyuncunun raporlarda görünen adı (adsızsa başkentinin adı).
static func display_name(p: PlayerState) -> String:
	if not p.name.is_empty():
		return p.name
	for v in p.villages:
		if v.capital:
			return v.name
	return "Oyuncu %d" % p.id
