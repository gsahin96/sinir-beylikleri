class_name JointAttacks
extends RefCounted
## Ortak saldırı kuralları (docs/TASARIM_ORTAK_SALDIRI.md; Görkem, 2026-12-14). Saf fonksiyonlar.
##   Açma: takımı olan oyuncu, takım dışı bir oyuncunun köyünü (koruması bitmiş) hedef ve boş bir kareyi kamp seçer
##     (oyun kampı önerir: suggest_camp). Aynı anda açtığı tek bir ortak saldırısı olur.
##   Katılma: açan ve takım arkadaşları köylerinden kampa "katıl" seferi (Expedition.TYPE_JOIN) yollar; varan
##     grup kampta bekler (kahraman ve başkentten gelen hükümdarlar katılabilir; Göçmen katılamaz; hedef başkentse
##     Reis katılamaz). Kampta ve yolda tahılı çıktığı köy öder.
##   Yürütme: açan "Saldır" der (launch): kamptakiler tek ordu olarak, en yavaş grubun hızıyla hedefe yürür; yoldaki
##     katılımcılar geri döner. Açan "Saldır" demezse kamp teams.json › joint_attack.camp_hours oyun saati sonra
##     dağılır. Açan iptal edebilir, her katılımcı kendi gruplarını geri çağırabilir (yalnızca toplanırken).
##   Savaş (varışta, savunanın bağlamında Raids.defend): birim başına saldırı çarpanı sahiplerin donanım, kahraman
##     ve hükümdar çarpanlarının adet ağırlıklı ortalamasıdır (toplam güç ve atlı payı birebir); kahramanların
##     saldırısı toplanır. Kayıplar her gruba aynı oranla; iyileşme her sahibin kendi Hamam'ıyla. Ganimet sağ
##     kalanların taşıma kapasitesi payına göre; saldırı puanı ve kahraman deneyimi saldırı gücü payına göre.
##     Fetih: köy düşerse, Reisi sağ kalan oyunculardan orduya en çok saldırı gücü katanın olur.
##   Kampa saldırı: rakip kampa yağma ya da keşif yollayabilir; kamptaki gruplar birlikte savunur (Sur, Hamam, köy
##     bonusu yok; ganimet yok; kahramanlar savaşmaz). Kampta asker kalmazsa ortak saldırı dağılır.
##   İstemcinin yerel tahmininde (s.remote) hiçbir şey çözülmez; sonucu sunucunun görüntüsü getirir.

const RESULT_OK := ""
const FAIL_NO_TEAM := "joint_no_team"
const FAIL_TARGET := "joint_target"
const FAIL_CAMP := "joint_camp"
const FAIL_ALREADY_OPEN := "joint_already_open"
const FAIL_NOT_FOUND := "joint_not_found"
const FAIL_NOT_OWNER := "joint_not_owner"
const FAIL_NOT_GATHERING := "joint_not_gathering"
const FAIL_EMPTY := "joint_empty"
const FAIL_UNIT := "joint_unit"
const FAIL_NO_GROUP := "joint_no_group"
## Raporlarda kampın yer türü.
const SITE_KIND_CAMP := "joint_camp"


# --- Bulma ---

static func by_id(s: GameStateData, joint_id: int) -> JointAttack:
	for joint in s.joint_attacks:
		if joint.id == joint_id:
			return joint
	return null


## (x, y)'deki toplanan kamp (yoksa null).
static func camp_at(s: GameStateData, x: int, y: int) -> JointAttack:
	for joint in s.joint_attacks:
		if joint.is_gathering() and joint.x == x and joint.y == y:
			return joint
	return null


## Oyuncunun açtığı (toplanan veya yürüyen) ortak saldırı (yoksa null).
static func opened_by(s: GameStateData, player_id: int) -> JointAttack:
	for joint in s.joint_attacks:
		if joint.owner == player_id:
			return joint
	return null


## Oyuncu bu ortak saldırıya katılabilir mi (açan veya onun takım arkadaşı).
static func is_member(s: GameStateData, joint: JointAttack, player_id: int) -> bool:
	return player_id == joint.owner or Alliances.are_allied(s, joint.owner, player_id)


## Bağlam oyuncusunun takımı var mı (en az bir takım arkadaşı; çevrimiçi).
static func has_team(s: GameStateData) -> bool:
	if not s.is_multiplayer():
		return false
	var team := Alliances.of(s, s.player.id)
	return team != null and team.members.size() >= 2


## Oyuncunun katılabileceği ortak saldırılar (toplananlar, açılış sırasıyla).
static func open_for(s: GameStateData, player_id: int) -> Array[JointAttack]:
	var result: Array[JointAttack] = []
	for joint in s.joint_attacks:
		if joint.is_gathering() and is_member(s, joint, player_id):
			result.append(joint)
	return result


## Oyuncunun ortak saldırılardaki (kampta veya yürüyen) grupları: [[JointAttack, JointGroup], ...].
## `from_village` > 0 ise yalnızca o köyden çıkanlar.
static func groups_of(s: GameStateData, owner_id: int, from_village: int = 0) -> Array[Array]:
	var result: Array[Array] = []
	for joint in s.joint_attacks:
		for group in joint.groups:
			if group.owner == owner_id and (from_village <= 0 or group.from_village == from_village):
				result.append([joint, group])
	return result


## Bağlam oyuncusunun kahramanı bir ortak saldırıda mı.
static func hero_away(s: GameStateData) -> bool:
	if s.player == null:
		return false
	for pair in groups_of(s, s.player.id):
		if (pair[1] as JointGroup).hero:
			return true
	return false


## Bağlam oyuncusunun ortak saldırılardaki hükümdarları.
static func rulers_away(s: GameStateData) -> Array[String]:
	var result: Array[String] = []
	if s.player == null:
		return result
	for pair in groups_of(s, s.player.id):
		result.append_array((pair[1] as JointGroup).rulers)
	return result


# --- Açma ---

## Kamp kurulabilir mi: köy kurulabilecek kadar boş (sınır içinde, yürünebilir arazi, yer/macera/köy yok) ve başka
## bir kamp yok.
static func is_camp_free(db: GameDb, s: GameStateData, x: int, y: int) -> bool:
	return Villages.is_free_tile(db, s, x, y) and camp_at(s, x, y) == null


## Ortak saldırı açma denetimi (bağlam: açan oyuncu).
static func check_open(db: GameDb, s: GameStateData, target_x: int, target_y: int, camp_x: int, camp_y: int) -> String:
	if not has_team(s):
		return FAIL_NO_TEAM
	var target := Pvp.target_village(s, target_x, target_y)
	if target == null or Alliances.are_allied(s, s.player.id, s.owner_of(target).id):
		return FAIL_TARGET
	if Pvp.is_protected(s.owner_of(target), s.last):
		return Pvp.FAIL_PROTECTED
	if opened_by(s, s.player.id) != null:
		return FAIL_ALREADY_OPEN
	if not is_camp_free(db, s, camp_x, camp_y) \
			or World.distance_between(camp_x, camp_y, target.x, target.y) < db.teams.joint_min_distance:
		return FAIL_CAMP
	return RESULT_OK


## Ortak saldırıyı açar (bağlam: açan). Sonuç kodu.
static func open(db: GameDb, s: GameStateData, target_x: int, target_y: int, camp_x: int, camp_y: int,
		now: float) -> String:
	var result := check_open(db, s, target_x, target_y, camp_x, camp_y)
	if result != RESULT_OK:
		return result
	var joint := JointAttack.new()
	joint.id = s.take_id()
	joint.owner = s.player.id
	joint.target_village = Pvp.target_village(s, target_x, target_y).id
	joint.x = camp_x
	joint.y = camp_y
	joint.opened_time = now
	joint.expires_time = now + db.teams.joint_camp_hours * 3600.0 / maxf(s.speed, 0.001)
	s.joint_attacks.append(joint)
	return RESULT_OK


## Önerilen kamp (bağlam: açan): takımın her oyuncusunun hedefe en yakın köyünden kampa, kamptan hedefe giden yolun
## en uzunu en kısa olsun (eşitlikte hedefe yakın olan); hedefe en az joint_min_distance. Bulunamazsa
## Vector2i(target_x, target_y) (kurulamaz).
static func suggest_camp(db: GameDb, s: GameStateData, target_x: int, target_y: int) -> Vector2i:
	var starts: Array[Vector2i] = []
	var team := Alliances.of(s, s.player.id)
	var members: Array[int] = team.members.duplicate() if team != null else [s.player.id]
	if s.player.id not in members:
		members.append(s.player.id)
	for member_id in members:
		var p := s.player_by_id(member_id)
		if p == null or p.villages.is_empty():
			continue
		var best: VillageState = null
		for v in p.villages:
			if best == null or World.distance_between(v.x, v.y, target_x, target_y) \
					< World.distance_between(best.x, best.y, target_x, target_y):
				best = v
		starts.append(Vector2i(best.x, best.y))
	var result := Vector2i(target_x, target_y)
	var best_score := INF
	var best_tail := INF
	var reach := 0
	for start in starts:
		reach = maxi(reach, maxi(absi(start.x - target_x), absi(start.y - target_y)))
	for y in range(target_y - reach, target_y + reach + 1):
		for x in range(target_x - reach, target_x + reach + 1):
			var tail := World.distance_between(x, y, target_x, target_y)
			if tail < db.teams.joint_min_distance or not is_camp_free(db, s, x, y):
				continue
			var longest := 0.0
			for start in starts:
				longest = maxf(longest, World.distance_between(start.x, start.y, x, y) + tail)
			if longest < best_score - 0.0001 or (absf(longest - best_score) <= 0.0001 and tail < best_tail):
				best_score = longest
				best_tail = tail
				result = Vector2i(x, y)
	return result


# --- Katılma ---

## Ortak saldırıya katılabilen birim: eğitilebilir, Göçmen değil.
static func is_joinable(db: GameDb, unit_id: String) -> bool:
	return db.units.has(unit_id) and db.units[unit_id].trainable and not db.units[unit_id].settler


## Katılma seferi denetimi (bağlam: katılanın çıkış köyü). Hükümdarlar Expeditions._check_rulers'ta.
static func check_join(db: GameDb, s: GameStateData, x: int, y: int, troops: Dictionary[String, int],
		with_hero: bool) -> String:
	var joint := camp_at(s, x, y)
	if joint == null:
		return FAIL_NOT_FOUND
	if not is_member(s, joint, s.player.id):
		return FAIL_NO_TEAM
	if with_hero and not Hero.is_home(s):
		return Expeditions.FAIL_HERO_UNAVAILABLE
	if Combat.total(troops) <= 0:
		return Expeditions.FAIL_NO_TROOPS
	var target := s.any_village_by_id(joint.target_village)
	for unit_id: String in troops:
		if not db.units.has(unit_id) or troops[unit_id] < 0:
			return Expeditions.FAIL_NO_TROOPS
		if not is_joinable(db, unit_id):
			return FAIL_UNIT
		if db.units[unit_id].conqueror and troops[unit_id] > 0 and target != null and target.capital:
			return Pvp.FAIL_CAPITAL
		if troops[unit_id] > s.troops.get(unit_id, 0):
			return Expeditions.FAIL_NOT_ENOUGH
	return RESULT_OK


## Katılma seferinin kampa varışı (bağlam: katılanın çıkış köyü; sefer kuyruktan çıkarılmış).
static func arrive_join(db: GameDb, s: GameStateData, move: Expedition) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if s.remote:
		return results   # yerel tahmin: sonucu sunucu getirir
	var joint := by_id(s, move.target_id)
	if joint == null or not joint.is_gathering():
		Expeditions.send_back(s, move, move.troops, {}, move.hero)
		results.append({"kind": "bounced", "move": move})
		return results
	var group := joint.find(s.player.id, move.from_village)
	if group == null:
		group = JointGroup.new()
		group.owner = s.player.id
		group.from_village = move.from_village
		joint.groups.append(group)
	group.troops = Combat.plus(group.troops, move.troops)
	group.hero = group.hero or move.hero
	for ruler_id in move.rulers:
		if ruler_id not in group.rulers:
			group.rulers.append(ruler_id)
	results.append({"kind": "joined", "move": move, "joint": joint.id})
	return results


# --- Yürütme, iptal, geri çağırma ---

## Açan "Saldır" der (bağlam: açan). Kamptaki gruplar hedefe yürür; kampa yürüyen katılma seferleri geri döner.
static func launch(db: GameDb, s: GameStateData, joint_id: int, now: float) -> String:
	var joint := by_id(s, joint_id)
	if joint == null:
		return FAIL_NOT_FOUND
	if joint.owner != s.player.id:
		return FAIL_NOT_OWNER
	if not joint.is_gathering():
		return FAIL_NOT_GATHERING
	if Combat.total(joint.troops()) <= 0:
		return FAIL_EMPTY
	var target := s.any_village_by_id(joint.target_village)
	if target == null:
		return FAIL_TARGET
	_turn_back_joiners(s, joint, now)
	var longest := 0.0
	for group in joint.groups:
		longest = maxf(longest, _travel(db, s, group, joint.x, joint.y, target.x, target.y))
	joint.state = JointAttack.STATE_MARCHING
	joint.march_start = now
	joint.march_end = now + longest
	return RESULT_OK


## Açan iptal eder (bağlam: açan; yalnızca toplanırken): herkes evine döner.
static func cancel(db: GameDb, s: GameStateData, joint_id: int, now: float) -> String:
	var joint := by_id(s, joint_id)
	if joint == null:
		return FAIL_NOT_FOUND
	if joint.owner != s.player.id:
		return FAIL_NOT_OWNER
	if not joint.is_gathering():
		return FAIL_NOT_GATHERING
	_dissolve(db, s, joint, now, joint.x, joint.y)
	return RESULT_OK


## Katılımcı kendi gruplarını kamptan geri çağırır (bağlam: katılımcı; yalnızca toplanırken).
static func recall(db: GameDb, s: GameStateData, joint_id: int, now: float) -> String:
	var joint := by_id(s, joint_id)
	if joint == null:
		return FAIL_NOT_FOUND
	if not joint.is_gathering():
		return FAIL_NOT_GATHERING
	var mine: Array[JointGroup] = []
	for group in joint.groups:
		if group.owner == s.player.id:
			mine.append(group)
	if mine.is_empty():
		return FAIL_NO_GROUP
	for group in mine:
		joint.groups.erase(group)
		_send_home(db, s, group, joint.x, joint.y, now, {})
	return RESULT_OK


# --- Zaman ---

## En erken ortak saldırı olayı (kampın dağılması veya ordunun varışı); yoksa INF. İstemcide (s.remote) hiç yok.
static func next_event_time(s: GameStateData) -> float:
	if s.remote:
		return INF
	var best := INF
	for joint in s.joint_attacks:
		best = minf(best, joint.march_end if joint.is_marching() else joint.expires_time)
	return best


## `t` anında vadesi gelen ortak saldırıları işler. Olaylar (her birinde ilgili "player"):
##   {"kind": "joint_expired", "player": int, "joint": int}            kamp dağıldı (her katılımcıya)
##   {"kind": "joint_report", "player": int, "report": Dictionary}      saldırı raporu (her katılımcıya)
##   {"kind": "defended", "player": int, "report": Dictionary}          savunma raporu (savunana)
##   {"kind": "conquered", "player": int, "village": VillageState}      köy fethedildi (fethedene)
##   {"kind": "village_lost", "player": int, "village": VillageState}   köy kaybedildi (kaybedene)
static func tick(db: GameDb, s: GameStateData, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if s.remote:
		return results
	for joint in s.joint_attacks.duplicate():
		if joint.is_marching() and joint.march_end <= t:
			results.append_array(_resolve(db, s, joint, joint.march_end))
		elif joint.is_gathering() and joint.expires_time <= t:
			var members := _all_members(s, joint)
			_dissolve(db, s, joint, joint.expires_time, joint.x, joint.y)
			for member_id in members:
				results.append({"kind": "joint_expired", "player": member_id, "joint": joint.id})
	return results


# --- Savaş ---

## Ordu hedefe vardı: tek savaş (savunanın bağlamında Raids.defend), sonra her gruba kayıp, ganimet, puan, rapor ve
## dönüş. Hedef yoksa ya da artık takımın elindeyse ordu savaşmadan döner.
static func _resolve(db: GameDb, s: GameStateData, joint: JointAttack, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var target := s.any_village_by_id(joint.target_village)
	var defender := s.owner_of(target) if target != null else null
	if target == null or defender == null or defender.id == joint.owner \
			or Alliances.are_allied(s, joint.owner, defender.id):
		var members := _all_members(s, joint)
		_dissolve(db, s, joint, t, target.x if target != null else joint.x, target.y if target != null else joint.y)
		for member_id in members:
			results.append({"kind": "joint_expired", "player": member_id, "joint": joint.id})
		return results
	s.joint_attacks.erase(joint)

	# Her grubun gücü sahibinin bağlamında (donanım, kahraman, hükümdar, taşıma, iyileşme).
	var parts: Array[Dictionary] = []
	var attacking: Dictionary[String, int] = {}
	var weighted: Dictionary[String, float] = {}
	var hero_attack := 0.0
	var base_capacity := 0
	var hero_carry_total := 0
	var carried := 0.0
	var total_power := 0.0
	var context_player := s.player
	var power_sides: Array[Dictionary] = []
	for group in joint.groups:
		var owner := s.player_by_id(group.owner)
		if owner == null or Combat.total(group.troops) <= 0 and not group.hero:
			continue
		s.use_player(owner)
		var previous_village := s.use_village(s.village_or_capital(group.from_village))
		var army := Rulers.begin_army(s, group.rulers)
		power_sides.append(BattlePower.attack_side(db, s, group.troops, group.hero, true))
		var unit_factors := Research.factors(db, s, group.troops, true)
		var multiplier := 1.0 + (Hero.attack_bonus(db, s) if group.hero else 0.0) \
				+ Rulers.bonus(db, s, RulersDef.WALLED_ATTACK)
		var own_hero_attack := Hero.attack(db, s) if group.hero else 0.0
		var carry := Combat.carry_factor(db, s, group.hero)
		var heal := Combat.heal_ratio(db, s)
		Rulers.end_army(s, army)
		s.use_village(previous_village)
		var power := own_hero_attack
		for unit_id: String in group.troops:
			var f := float(unit_factors.get(unit_id, 1.0)) * multiplier
			weighted[unit_id] = weighted.get(unit_id, 0.0) + group.troops[unit_id] * f
			power += db.units[unit_id].attack * group.troops[unit_id] * f
		attacking = Combat.plus(attacking, group.troops)
		hero_attack += own_hero_attack
		var own_hero_carry := Hero.carry(db, s) if group.hero else 0
		var capacity := Combat.carry_capacity(db, group.troops)
		base_capacity += capacity
		carried += capacity * carry
		hero_carry_total += own_hero_carry
		total_power += power
		parts.append({"group": group, "owner": owner, "carry": carry, "heal": heal, "power": power,
				"hero_carry": own_hero_carry})
	s.use_player(context_player)
	var factors: Dictionary[String, float] = {}
	for unit_id: String in attacking:
		factors[unit_id] = weighted[unit_id] / attacking[unit_id] if attacking[unit_id] > 0 else 1.0
	var names: Array[String] = []
	for part in parts:
		var name := Pvp.display_name(part["owner"])
		if name not in names:
			names.append(name)
	var army_name := " + ".join(names)
	var opener := s.player_by_id(joint.owner)
	# İki insan oyuncu arasında savaş turludur (Battles): her grup saldıran taraf olarak savaşa girer ya da
	# köydeki süren savaşa katılır.
	if Battles.applies(s, opener, defender):
		var entries: Array = []
		for part in parts:
			var group: JointGroup = part["group"]
			var owner: PlayerState = part["owner"]
			var previous := s.use_player(owner)
			var home := s.village_or_capital(group.from_village)
			var move := Expedition.new()
			move.id = s.take_id()
			move.type = Expedition.TYPE_ATTACK
			move.x = target.x
			move.y = target.y
			move.troops = group.troops.duplicate()
			move.hero = group.hero
			move.rulers = group.rulers.duplicate()
			move.from_village = home.id
			move.end_time = t
			move.start_time = t - _travel(db, s, group, home.x, home.y, target.x, target.y)
			s.use_player(previous)
			entries.append([owner, move])
		return Battles.begin_many(db, s, entries, target, t)

	# Savaş: savunanın bağlamında (köydekiler, kasaba, destekler, Sur, kahraman, Hamam, Sığınak).
	var previous_player := s.use_player(defender)
	var previous_target := s.use_village(target)
	var outcome := Raids.defend(db, s, t, attacking, null, {"power": BattlePower.merge(power_sides),
			"factors": factors, "multiplier": 1.0,
			"hero_attack": hero_attack, "carry": carried / base_capacity if base_capacity > 0 else 1.0,
			"hero_carry": hero_carry_total})
	var defense_report: Dictionary = outcome["report"]
	defense_report["x"] = target.x
	defense_report["y"] = target.y
	defense_report["site_kind"] = Pvp.SITE_KIND_PLAYER
	defense_report["site_name"] = army_name
	defense_report["attacker_village_name"] = ""
	defense_report["village"] = target.id
	defense_report["village_name"] = target.name
	s.use_village(previous_target)
	s.use_player(previous_player)

	var fight: Dictionary = outcome["fight"]
	var won: bool = fight["attacker_won"]
	var ratio := float(fight["attacker_ratio"])
	var defender_losses: Dictionary[String, int] = fight["defender_losses"]
	var stolen: Dictionary[String, int] = outcome["stolen"]
	var gained := Victory.battle_points(db, defender_losses)

	# Kayıplar, sağ kalanlar ve taşıma payları.
	var capacity_total := 0
	for part in parts:
		var group: JointGroup = part["group"]
		var losses: Dictionary[String, int] = {}
		for unit_id: String in group.troops:
			losses[unit_id] = roundi(group.troops[unit_id] * ratio) if won else group.troops[unit_id]
		part["losses"] = losses
		part["survivors"] = Combat.minus(group.troops, losses)
		part["capacity"] = Combat.carry_capacity(db, part["survivors"], float(part["carry"]), int(part["hero_carry"])) \
				if won else 0
		capacity_total += int(part["capacity"])
	var shares := _split_loot(db, stolen, parts, capacity_total)

	# Fetih: Reisi sağ kalanlardan orduya en çok güç katan.
	var conquest := {}
	var conqueror_part := {}
	if won:
		var all_survivors: Dictionary[String, int] = {}
		for part in parts:
			all_survivors = Combat.plus(all_survivors, part["survivors"])
		if Rivals.conqueror_count(db, all_survivors) > 0 and not target.capital:
			for part in parts:
				if Rivals.conqueror_count(db, part["survivors"]) > 0 \
						and (conqueror_part.is_empty() or float(part["power"]) > float(conqueror_part["power"])):
					conqueror_part = part
			var winner: PlayerState = conqueror_part["owner"]
			var winner_group: JointGroup = conqueror_part["group"]
			s.use_player(winner)
			var previous_village := s.use_village(s.village_or_capital(winner_group.from_village))
			var army := Rulers.begin_army(s, winner_group.rulers)
			conquest = Pvp._reduce_loyalty(db, s, target, defender, all_survivors, t)
			Rulers.end_army(s, army)
			s.use_village(previous_village)
			s.use_player(context_player)
			var note := {"before": conquest["before"], "after": conquest["after"], "result": conquest["result"],
					"village": target.id, "player_name": Pvp.display_name(winner)}
			defense_report["conquest"] = note
	var conquered: bool = conquest.get("result", "") == "conquered"

	# Raporun ortak tablosu: her grup.
	var table: Array = []
	for i in parts.size():
		var group: JointGroup = parts[i]["group"]
		table.append({"owner": group.owner, "owner_name": Pvp.display_name(parts[i]["owner"]),
				"troops": group.troops.duplicate(), "losses": parts[i]["losses"], "loot": shares[i],
				"hero": group.hero})
	defense_report["joint"] = {"id": joint.id, "owner_name": Pvp.display_name(opener) if opener != null else "",
			"camp": [joint.x, joint.y], "groups": table}
	# Savunma raporunun kopyaları (destek sahipleri, takım arkadaşları) ortak tablo eklendikten sonra.
	previous_player = s.use_player(defender)
	previous_target = s.use_village(target)
	Support.share_report(db, s, defense_report)
	s.use_village(previous_target)
	s.use_player(previous_player)

	# Her katılımcı: iyileşme, kahraman, hükümdar, puan, rapor, dönüş.
	for i in parts.size():
		var part: Dictionary = parts[i]
		var group: JointGroup = part["group"]
		var owner: PlayerState = part["owner"]
		s.use_player(owner)
		var previous_village := s.use_village(s.village_or_capital(group.from_village))
		var losses: Dictionary[String, int] = part["losses"]
		var survivors: Dictionary[String, int] = part["survivors"]
		var share := float(part["power"]) / total_power if total_power > 0.0 else 1.0 / parts.size()
		var healed: Dictionary[String, int] = {}
		if won:
			healed = Combat.healed(losses, float(part["heal"]))
			Quests.count(s, Quests.COUNTER_HEALED, Combat.total(healed))
		var points := gained * share
		s.attack_points += points
		var report := Pvp._report(Expeditions.REPORT_ATTACK, t, target, defender)
		var hero_alive := group.hero
		if group.hero:
			var killed: Dictionary[String, int] = {}
			for unit_id: String in defender_losses:
				killed[unit_id] = roundi(defender_losses[unit_id] * share)
			report["hero"] = Hero.after_battle(db, s, killed, ratio)
			hero_alive = not report["hero"]["died"]
		var carrier := Expedition.new()   # Rulers.after_battle sefer bekler
		carrier.rulers = group.rulers.duplicate()
		Rulers.after_battle(s, carrier, survivors, report)
		group.rulers = carrier.rulers
		report["win"] = won
		report["sent"] = group.troops.duplicate()
		report["lost"] = losses
		report["healed"] = healed
		report["defenders"] = defense_report["defenders"]
		report["defender_losses"] = defender_losses
		report["loot"] = shares[i]
		if float(part["carry"]) != 1.0:
			report["carry_factor"] = float(part["carry"])
		report["attack"] = roundi(fight["attack"])
		report["defense"] = roundi(fight["defense"])
		report["power"] = (defense_report["power"] as Dictionary).duplicate(true)
		report["points"] = {"attack": roundi(points)}
		report["joint"] = defense_report["joint"]
		if defense_report.has("siege"):
			report["siege"] = (defense_report["siege"] as Dictionary).duplicate(true)
		if not conquest.is_empty():
			report["conquest"] = (defense_report["conquest"] as Dictionary).duplicate()
		Expeditions.add_report(db, s, report)
		results.append({"kind": "joint_report", "player": owner.id, "report": report})
		var returning := Combat.plus(survivors, healed)
		if conquered:
			for unit_id in Rivals.conqueror_units(db):
				returning.erase(unit_id)   # Reisler köyün yönetimine geçer
		var back := JointGroup.new()
		back.owner = group.owner
		back.from_village = group.from_village
		back.troops = returning
		back.hero = hero_alive
		back.rulers = group.rulers
		s.use_village(previous_village)
		_send_home(db, s, back, target.x, target.y, t, shares[i])
	s.use_player(context_player)
	results.append({"kind": "defended", "player": defender.id, "report": defense_report})
	if conquered:
		var winner: PlayerState = conqueror_part["owner"]
		results.append({"kind": "conquered", "player": winner.id, "village": target})
		results.append({"kind": "village_lost", "player": defender.id, "village": target})
	return results


## Ganimeti grupların taşıma payına böler (her kaynak aşağı yuvarlanır, artan en çok taşıyana). Dönen: parçalarla
## aynı sırada {kaynak: adet}.
static func _split_loot(db: GameDb, stolen: Dictionary[String, int], parts: Array[Dictionary],
		capacity_total: int) -> Array[Dictionary]:
	var shares: Array[Dictionary] = []
	var biggest := -1
	for i in parts.size():
		var empty: Dictionary[String, int] = {}
		for res_id in db.resource_ids:
			empty[res_id] = 0
		shares.append(empty)
		if biggest < 0 or int(parts[i]["capacity"]) > int(parts[biggest]["capacity"]):
			biggest = i
	if capacity_total <= 0 or biggest < 0:
		return shares
	for res_id: String in stolen:
		var given := 0
		for i in parts.size():
			var n := floori(stolen[res_id] * float(parts[i]["capacity"]) / capacity_total)
			shares[i][res_id] = n
			given += n
		shares[biggest][res_id] = int(shares[biggest][res_id]) + stolen[res_id] - given
	return shares


# --- Kampa saldırı ---

## Rakibin kampa varan seferi (bağlam: saldıranın çıkış köyü; sefer kuyruktan çıkarılmış). Keşif kamptakileri
## görür (kamptaki keşifçiler gözcü gibi karşılar); yağmada kamptakiler birlikte savunur.
static func attack_camp(db: GameDb, s: GameStateData, move: Expedition, joint: JointAttack) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if s.remote:
		return results
	var t := move.end_time
	var defenders := joint.troops()
	var opener := s.player_by_id(joint.owner)
	var camp_name := "Kamp · %s" % (Pvp.display_name(opener) if opener != null else "")
	if move.type == Expedition.TYPE_SCOUT:
		var duel := Scouting.duel(db, move.troops, Scouting.scouts_of(db, defenders))
		var report := Expeditions.make_report(Expeditions.REPORT_SCOUT, t, null)
		_camp_fields(report, joint, camp_name)
		report["win"] = duel["success"]
		report["sent"] = move.troops.duplicate()
		report["lost"] = duel["attacker_losses"]
		if duel["success"]:
			report["defenders"] = defenders
		Expeditions.add_report(db, s, report)
		var scouts_back := Combat.minus(move.troops, duel["attacker_losses"])
		if Combat.total(scouts_back) > 0:
			Expeditions.send_back(s, move, scouts_back, {}, false)
		results.append({"kind": "report", "move": move, "report": report})
		return results

	# Savunanların birim çarpanı: sahiplerin donanımıyla, adet ağırlıklı.
	var weighted: Dictionary[String, float] = {}
	var context_player := s.player
	for group in joint.groups:
		var owner := s.player_by_id(group.owner)
		if owner != null:
			s.use_player(owner)
		var f := Research.factors(db, s, group.troops, false)
		s.use_player(context_player)
		for unit_id: String in group.troops:
			weighted[unit_id] = weighted.get(unit_id, 0.0) + group.troops[unit_id] * float(f.get(unit_id, 1.0))
	var defender_factors: Dictionary[String, float] = {}
	for unit_id: String in defenders:
		defender_factors[unit_id] = weighted[unit_id] / defenders[unit_id] if defenders[unit_id] > 0 else 1.0
	var fight := Combat.fight(db, move.troops, defenders, 1.0, 0.0, Research.factors(db, s, move.troops, true),
			defender_factors, 1.0 + (Hero.attack_bonus(db, s) if move.hero else 0.0),
			Hero.attack(db, s) if move.hero else 0.0)
	var power_parts: Array = []
	for group in joint.groups:
		power_parts.append([s.player_by_id(group.owner), group.troops])
	var power := {"attack": BattlePower.reconcile(BattlePower.attack_side(db, s, move.troops, move.hero, false),
			float(fight["attack"])), "defense": BattlePower.reconcile(BattlePower.defense_side([],
			BattlePower.defense_unit_lines(db, s, power_parts, float(fight["cavalry_share"])), 0.0, []),
			float(fight["defense"]))}
	var survivors := Combat.minus(move.troops, fight["attacker_losses"])
	var gained := Victory.battle_points(db, fight["defender_losses"])
	s.attack_points += gained
	var defender_count := Combat.total(defenders)
	var killed := Victory.battle_points(db, fight["attacker_losses"])
	var table: Array = []
	for group in joint.groups.duplicate():
		var losses := Support.part_losses(group.troops, fight)
		var owner := s.player_by_id(group.owner)
		var share := killed * float(Combat.total(group.troops)) / defender_count if defender_count > 0 else 0.0
		if owner != null:
			owner.defense_points += share
		table.append({"owner": group.owner, "owner_name": Pvp.display_name(owner) if owner != null else "",
				"troops": group.troops.duplicate(), "losses": losses, "points": share, "hero": group.hero})
		group.troops = Combat.minus(group.troops, losses)
	var attacker_name := Pvp.display_name(s.player)
	var report := Expeditions.make_report(Expeditions.REPORT_ATTACK, t, null)
	_camp_fields(report, joint, camp_name)
	var hero_alive := move.hero
	if move.hero:
		report["hero"] = Hero.after_battle(db, s, fight["defender_losses"], fight["attacker_ratio"])
		hero_alive = not report["hero"]["died"]
	Rulers.after_battle(s, move, survivors, report)
	report["win"] = fight["attacker_won"]
	report["sent"] = move.troops.duplicate()
	report["lost"] = fight["attacker_losses"]
	report["defenders"] = defenders
	report["defender_losses"] = fight["defender_losses"]
	report["attack"] = roundi(fight["attack"])
	report["defense"] = roundi(fight["defense"])
	report["power"] = power
	report["points"] = {"attack": gained}
	report["joint"] = {"id": joint.id, "owner_name": Pvp.display_name(opener) if opener != null else "",
			"camp": [joint.x, joint.y], "groups": table}
	Expeditions.add_report(db, s, report)
	if Combat.total(survivors) > 0 or hero_alive:
		Expeditions.send_back(s, move, survivors, {}, hero_alive)
	results.append({"kind": "report", "move": move, "report": report})
	# Kamptakilere savunma raporu (her oyuncuya bir kez, kendi puanıyla).
	var notified: Array[int] = []
	for entry: Dictionary in table:
		var owner_id := int(entry["owner"])
		if owner_id in notified:
			continue
		notified.append(owner_id)
		var owner := s.player_by_id(owner_id)
		if owner == null:
			continue
		var copy := report.duplicate(true)
		copy["kind"] = Expeditions.REPORT_DEFENSE
		copy["win"] = not fight["attacker_won"]
		copy["site_name"] = attacker_name
		copy["camp_defense"] = true
		var own_points := 0.0
		for other: Dictionary in table:
			if int(other["owner"]) == owner_id:
				own_points += float(other["points"])
		copy["points"] = {"defense": roundi(own_points)}
		copy.erase("hero")
		copy.erase("read")
		s.use_player(owner)
		Expeditions.add_report(db, s, copy)
		s.use_player(context_player)
		results.append({"kind": "camp_defended", "player": owner_id, "report": copy})
	# Askersiz kalan gruplar düşer (hükümdarlar ordusuyla düşer, kahraman evine yürür); kampta asker kalmazsa dağılır.
	for group in joint.groups.duplicate():
		if Combat.total(group.troops) > 0:
			continue
		joint.groups.erase(group)
		var owner := s.player_by_id(group.owner)
		if owner != null:
			s.use_player(owner)
			for ruler_id in group.rulers:
				s.rulers.erase(ruler_id)
			group.rulers = [] as Array[String]
			s.use_player(context_player)
		if group.hero:
			_send_home(db, s, group, joint.x, joint.y, t, {})
	if Combat.total(joint.troops()) <= 0:
		var members := _all_members(s, joint)
		_dissolve(db, s, joint, t, joint.x, joint.y)
		for member_id in members:
			results.append({"kind": "joint_expired", "player": member_id, "joint": joint.id})
	return results


static func _camp_fields(report: Dictionary, joint: JointAttack, camp_name: String) -> void:
	report["x"] = joint.x
	report["y"] = joint.y
	report["site_kind"] = SITE_KIND_CAMP
	report["site_name"] = camp_name


# --- Yardımcılar ---

## Kamptaki herkes evine döner, kampa yürüyenler geri döner, ortak saldırı silinir. `from_x/y`: dönüşün başladığı
## kare (kamp ya da hedef).
static func _dissolve(db: GameDb, s: GameStateData, joint: JointAttack, t: float, from_x: int, from_y: int) -> void:
	s.joint_attacks.erase(joint)
	_turn_back_joiners(s, joint, t)
	for group in joint.groups:
		_send_home(db, s, group, from_x, from_y, t, {})
	joint.groups.clear()


## Bu ortak saldırının kampına yürüyen katılma seferleri bulunduğu yerden geri döner.
static func _turn_back_joiners(s: GameStateData, joint: JointAttack, t: float) -> void:
	var context_player := s.player
	for p in s.players:
		for move in p.moves.duplicate():
			if move.type == Expedition.TYPE_JOIN and move.target_id == joint.id:
				s.use_player(p)
				Expeditions.turn_back(s, move, t)
	s.use_player(context_player)


## Katılımcıların (gruplar ve kampa yürüyenler) kimlikleri; açan dahil.
static func _all_members(s: GameStateData, joint: JointAttack) -> Array[int]:
	var result: Array[int] = [joint.owner]
	for member_id in joint.members():
		if member_id not in result:
			result.append(member_id)
	for p in s.players:
		for move in p.moves:
			if move.type == Expedition.TYPE_JOIN and move.target_id == joint.id and p.id not in result:
				result.append(p.id)
	return result


## Grubu (px, py) karesinden sahibinin çıkış köyüne dönüş seferiyle yollar (asker, kahraman ve hükümdar yoksa
## hiçbir şey). Bağlam geri konur.
static func _send_home(db: GameDb, s: GameStateData, group: JointGroup, px: int, py: int, t: float,
		loot: Dictionary) -> void:
	var owner := s.player_by_id(group.owner)
	if owner == null or (Combat.total(group.troops) <= 0 and not group.hero and group.rulers.is_empty()):
		return
	var previous_player := s.use_player(owner)
	var home := s.village_or_capital(group.from_village)
	var previous_village := s.use_village(home)
	var back := Expedition.new()
	back.id = s.take_id()
	back.type = Expedition.TYPE_RETURN
	back.x = px
	back.y = py
	back.troops = group.troops.duplicate()
	for res_id: Variant in loot:
		if int(loot[res_id]) > 0:
			back.loot[str(res_id)] = int(loot[res_id])
	back.hero = group.hero
	back.rulers = group.rulers.duplicate()
	back.from_village = home.id
	back.start_time = t
	back.end_time = t + _travel(db, s, group, home.x, home.y, px, py)
	s.moves.append(back)
	s.use_village(previous_village)
	s.use_player(previous_player)


## Grubun (ax, ay)'dan (bx, by)'ye yürüyüş süresi, sahibinin bağlamında (en yavaş birlik, kahraman, Medrese ›
## Yol bilgisi, gruptaki hükümdarlar, medeniyet). Bağlam geri konur.
static func _travel(db: GameDb, s: GameStateData, group: JointGroup, ax: int, ay: int, bx: int, by: int) -> float:
	var owner := s.player_by_id(group.owner)
	if owner == null:
		return 0.0
	var previous_player := s.use_player(owner)
	var previous_village := s.use_village(s.village_or_capital(group.from_village))
	var speed := Expeditions.slowest_speed(db, group.troops)
	if group.hero:
		speed = minf(speed, Hero.speed(db, s))
	var result := 0.0
	if speed != INF and speed > 0.0:
		var army := Rulers.begin_army(s, group.rulers)
		speed *= 1.0 + Expeditions.march_bonus(db, s) + (Expeditions.hero_march_bonus(db, s) if group.hero else 0.0)
		Rulers.end_army(s, army)
		result = World.travel_distance(db, s, ax, ay, bx, by) / speed * 3600.0 / s.speed * Seasons.travel_factor(db, s)
	s.use_village(previous_village)
	s.use_player(previous_player)
	return result


## Ortak saldırının yürüyüş süresi (kamptan hedefe, en yavaş grup; arayüz için). Hedef yoksa 0.
static func march_time(db: GameDb, s: GameStateData, joint: JointAttack) -> float:
	var target := s.any_village_by_id(joint.target_village)
	if target == null:
		return 0.0
	var longest := 0.0
	for group in joint.groups:
		longest = maxf(longest, _travel(db, s, group, joint.x, joint.y, target.x, target.y))
	return longest


## Bağlam oyuncusunun köylerine yürüyen ortak saldırılar (Pvp.incoming biçiminde; birlikler gizli).
static func incoming(s: GameStateData) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for joint in s.joint_attacks:
		if not joint.is_marching():
			continue
		var target := s.village_by_id(joint.target_village)
		if target == null:
			continue
		var names: Array[String] = []
		for member_id in joint.members():
			var p := s.player_by_id(member_id)
			if p != null:
				names.append(Pvp.display_name(p))
		result.append({"id": joint.id, "attacker": "Ortak saldırı: %s" % ", ".join(names), "player_id": joint.owner,
				"from_x": joint.x, "from_y": joint.y, "x": target.x, "y": target.y, "village_name": target.name,
				"start_time": joint.march_start, "end_time": joint.march_end, "joint": true})
	return result
