class_name RivalMind
extends RefCounted
## Rakip beyliklerin aklı (Görkem'in isteği ve seçimleri, 2026-12-14: "boşu boşuna saldırıyorlar; gözcüleri olsun,
## gerçek oyuncuları gözlesinler"). Saf fonksiyonlar; sayılar rivals.json › attacks. Rivals._try_launch bunları kullanır.
##   Hedef: beyliği son grudge_hours oyun saatinde keşfeden ya da ona saldıran oyuncunun (intikam) en yakın köyü; yoksa
##     en yakın oyuncu köyü (başlangıç korumasındakiler hariç).
##   Keşif: hedef hakkında intel_max_age_hours oyun saatinden yeni bilgi yoksa gözcülerinin scout_share kadarı
##     (en az 1) yola çıkar (Expedition.TYPE_RIVAL_SCOUT, s.rival_scouts; oyuncuya görünmez). Varınca köyün (kasabanın
##     ve desteklerin) gözcüleriyle karşılaşır (Scouting); başarılıysa köyün savunması yere yazılır (MapSite.scouted).
##     Oyuncuya her iki durumda "X keşfi: köyün" raporu gider. Sağ kalan gözcüler beyliğe döner.
##   Ordu: bilgi varsa savunmayı power_ratio katı güçle yenecek en küçük ordu (birliklerin army_share kadarından onda
##     birer adımla); yetmezse ve köyün Suru varsa koçbaşılar katılır (yıkacakları seviyeler hesaba katılır); yine
##     yetmezse saldırmaz, bekler.

const KIND_SCOUTED := "scouted"


## Rakip kin tutar: oyuncu beyliği keşfetti ya da ona saldırdı (bağlam oyuncusu).
static func note_grudge(db: GameDb, s: GameStateData, site: MapSite, t: float) -> void:
	if site == null or not site.is_rival() or s.player == null:
		return
	site.grudges[str(s.player.id)] = t + db.rivals.attack_grudge_hours * 3600.0 / maxf(s.speed, 0.001)


## Kin tutulan (süresi geçmemiş) oyuncu kimlikleri.
static func grudge_players(site: MapSite, t: float) -> Array[int]:
	var result: Array[int] = []
	for key: Variant in site.grudges:
		if float(site.grudges[key]) > t:
			result.append(int(key))
	return result


## Saldırının hedefi: kin tutulan oyuncunun en yakın köyü, yoksa en yakın köy (korumadakiler hariç). Yoksa null.
static func target_for(db: GameDb, s: GameStateData, site: MapSite, t: float) -> VillageState:
	# Bölge merkezi (RivalGrowth; Görkem 2026-12-16): oyuncunun tuttuğu menzildeki merkez önce gelir.
	var center := RivalGrowth.center_target(db, s, site, t)
	if center != null:
		return center
	var grudges := grudge_players(site, t)
	var best: VillageState = null
	var best_d := INF
	for p in s.players:
		if p.id not in grudges or Pvp.is_protected(p, t):
			continue
		for v in p.villages:
			var d := World.distance_between(site.x, site.y, v.x, v.y)
			if d < best_d:
				best = v
				best_d = d
	return best if best != null else Rivals.target_village(s, site, t)


## Beylik ailesi: ana beylik ve ona bağlı köyler ve alınan merkezler (RivalGrowth.root_of). Keşif bilgisi ve keşif
## ailece paylaşılır (Görkem, 2026-12-16: "bütün beyler bana çok fazla gözcü yolluyor": her köy ayrı keşif yapıyordu).
static func family(s: GameStateData, site: MapSite) -> Array[MapSite]:
	var root := RivalGrowth.root_of(s, site)
	var result: Array[MapSite] = []
	for k: String in s.sites:
		var other: MapSite = s.sites[k]
		if other.is_rival() and RivalGrowth.root_of(s, other) == root:
			result.append(other)
	if site not in result:
		result.append(site)
	return result


## Hedef hakkında taze bilgi (yoksa boş): ailenin en yeni bilgisi.
static func fresh_intel(db: GameDb, s: GameStateData, site: MapSite, target: VillageState, t: float) -> Dictionary:
	var intel: Dictionary = {}
	for member in family(s, site):
		var known: Dictionary = member.scouted.get(str(target.id), {})
		if not known.is_empty() and (intel.is_empty() or float(known["time"]) > float(intel["time"])):
			intel = known
	if intel.is_empty():
		return {}
	var age := (t - float(intel["time"])) * maxf(s.speed, 0.001) / 3600.0
	return intel if age <= db.rivals.attack_intel_max_age_hours else {}


## Bu rakibin gözcüleri yolda mı.
static func scouting(s: GameStateData, site: MapSite) -> bool:
	for scout in s.rival_scouts:
		if scout.x == site.x and scout.y == site.y:
			return true
	return false


## Ailenin bu hedefe giden gözcüsü yolda mı.
static func family_scouting(s: GameStateData, site: MapSite, target: VillageState) -> bool:
	var members := family(s, site)
	for scout in s.rival_scouts:
		if scout.target_id != target.id:
			continue
		for member in members:
			if scout.x == member.x and scout.y == member.y:
				return true
	return false


## Gözcüleri keşfe yollar (yolda zaten gözcüsü varsa, ailesinden biri bu hedefi zaten keşfediyorsa ya da hiç gözcüsü
## yoksa null).
static func send_scouts(db: GameDb, s: GameStateData, site: MapSite, target: VillageState, t: float) -> Expedition:
	if scouting(s, site) or family_scouting(s, site, target):
		return null
	var party: Dictionary[String, int] = {}
	for unit_id: String in Scouting.scouts_of(db, site.troops):
		var n := maxi(1, floori(site.troops[unit_id] * db.rivals.attack_scout_share))
		party[unit_id] = mini(n, site.troops[unit_id])
	if Combat.total(party) <= 0:
		return null
	site.troops = Combat.minus(site.troops, party)
	var scout := Expedition.new()
	scout.id = s.take_id()
	scout.type = Expedition.TYPE_RIVAL_SCOUT
	scout.x = site.x
	scout.y = site.y
	scout.target_id = target.id
	scout.troops = party
	scout.start_time = t
	var speed := Expeditions.slowest_speed(db, party)
	var d := World.travel_distance(db, s, site.x, site.y, target.x, target.y)
	scout.end_time = t + (d / speed * 3600.0 / maxf(s.speed, 0.001) * Seasons.travel_factor(db, s)
			if speed != INF and speed > 0.0 else 0.0)
	s.rival_scouts.append(scout)
	return scout


## Gözcüler vardı (s.rival_scouts'tan çıkar): köyün gözcüleriyle karşılaşma, başarılıysa bilgi yere yazılır;
## savunana rapor. Dönen olay: {"kind": "scouted", "site", "player", "report", "success": bool}.
static func scout_arrive(db: GameDb, s: GameStateData, scout: Expedition, t: float) -> Dictionary:
	s.rival_scouts.erase(scout)
	var site := Rivals.site_of(s, scout)
	var target := s.any_village_by_id(scout.target_id)
	var owner := s.owner_of(target) if target != null else null
	if site == null or target == null or owner == null:
		if site != null:
			site.troops = Combat.plus(site.troops, scout.troops)
		return {}
	Rivals.update(db, s, site, t)
	var previous_player := s.use_player(owner)
	var previous_village := s.use_village(target)
	var watchers: Dictionary[String, int] = {}
	for member in Towns.members(s, target):
		watchers = Combat.plus(watchers, Scouting.scouts_of(db, member.troops))
		for group in member.support:
			watchers = Combat.plus(watchers, Scouting.scouts_of(db, group.troops))
	var duel := Scouting.duel(db, scout.troops, watchers)
	var success: bool = duel["success"]
	if success:
		var intel := read_village(db, s, target)
		intel["time"] = t
		site.scouted[str(target.id)] = intel
	var report := Expeditions.make_report(Expeditions.REPORT_DEFENSE, t, site)
	report["scout"] = true
	report["win"] = not success
	report["sent"] = scout.troops.duplicate()
	report["lost"] = duel["attacker_losses"]
	report["defenders"] = watchers
	report["defender_losses"] = {}
	report["attack"] = roundi(duel["attack"])
	report["defense"] = roundi(duel["defense"])
	report["village"] = target.id
	report["village_name"] = target.name
	Expeditions.add_report(db, s, report)
	s.use_village(previous_village)
	s.use_player(previous_player)
	# Sağ kalanlar beyliğe döner (tam gücü aşmadan).
	var survivors := Combat.minus(scout.troops, duel["attacker_losses"])
	for unit_id: String in survivors:
		var room: int = maxi(0, Rivals.full_troops(db, site).get(unit_id, 0) - site.troops.get(unit_id, 0)
				- Rivals.marching_troops(s, site).get(unit_id, 0))
		site.troops[unit_id] = site.troops.get(unit_id, 0) + mini(survivors[unit_id], room)
	if not success:
		site.next_attack_at = maxf(site.next_attack_at, t + Rivals.attack_interval_seconds(db, s))
	return {"kind": KIND_SCOUTED, "site": site, "player": owner.id, "report": report, "success": success}


## Köyün savunmasının fotoğrafı (bağlam: köyün sahibi ve köy): savunanların (kasaba ve destekler dahil) donanımlı piyade
## ve atlı savunma toplamı, köyün sabit savunması ve çarpanı, Sur seviyesi ve seviye başına etkisi.
static func read_village(db: GameDb, s: GameStateData, target: VillageState) -> Dictionary:
	var inf := 0.0
	var cav := 0.0
	var context := s.player
	for member in Towns.members(s, target):
		var parts: Array = [[s.player, member.troops]]
		for group in member.support:
			parts.append([s.player_by_id(group.owner), group.troops])
		for part: Array in parts:
			var troops: Dictionary[String, int] = part[1]
			if part[0] != null:
				s.use_player(part[0])
			var factors := Research.factors(db, s, troops, false)
			s.use_player(context)
			for unit_id: String in troops:
				var unit: UnitDef = db.units.get(unit_id)
				if unit == null or troops[unit_id] <= 0:
					continue
				var f := float(factors.get(unit_id, 1.0))
				inf += unit.defense_infantry * troops[unit_id] * f
				cav += unit.defense_cavalry * troops[unit_id] * f
	var defense := Raids.village_defense(db, s)
	var wall := 0
	var wall_flat := 0.0
	var wall_bonus := 0.0
	var levels := Towns.defense_levels(db, s, target)
	for b in db.buildings_with_effect("defense"):
		var level: int = levels.get(b.id, 0)
		if level > wall:
			wall = level
			wall_flat = float(b.effects["defense"]["flat_per_level"])
			wall_bonus = float(b.effects["defense"]["bonus_per_level"])
	return {"inf": inf, "cav": cav, "flat": float(defense["flat"]), "bonus": float(defense["bonus"]), "wall": wall,
			"wall_flat": wall_flat, "wall_bonus": wall_bonus}


## Beyliğin bütün saldırı ordusu: gözcüler ve mancınık dışında yerdeki bütün birlikler (sabrı tükenince).
static func whole_army(db: GameDb, site: MapSite) -> Dictionary[String, int]:
	var army: Dictionary[String, int] = {}
	for unit_id: String in site.troops:
		var unit: UnitDef = db.units.get(unit_id)
		if unit == null or unit.scout or site.troops[unit_id] <= 0:
			continue
		if not unit.siege.is_empty() and unit.siege != UnitDef.SIEGE_WALL:
			continue
		army[unit_id] = site.troops[unit_id]
	return army


## Bilgideki köyü yenecek en küçük ordu (boşsa yetmiyor). Rakibin birimlerinin çarpanı 1.
static func plan_army(db: GameDb, site: MapSite, intel: Dictionary) -> Dictionary[String, int]:
	var pool: Dictionary[String, int] = {}
	var rams: Dictionary[String, int] = {}
	for unit_id: String in site.troops:
		var unit: UnitDef = db.units.get(unit_id)
		if unit == null or unit.scout or site.troops[unit_id] <= 0:
			continue
		if unit.siege == UnitDef.SIEGE_WALL:
			rams[unit_id] = site.troops[unit_id]
			continue
		if not unit.siege.is_empty():
			continue
		var n := floori(site.troops[unit_id] * db.rivals.attack_army_share)
		if n > 0:
			pool[unit_id] = n
	var army := _smallest(db, pool, {}, intel, 0)
	if army.is_empty() and not rams.is_empty() and int(intel.get("wall", 0)) > 0:
		var destroyed := Siege.levels_destroyed(db, Combat.total(rams), int(intel["wall"]))
		army = _smallest(db, pool, rams, intel, destroyed)
	return army


## Havuzun onda birer adımla en küçük yeterli kısmı (+ `extra` birimlerin tamamı); `destroyed`: koçbaşının yıkacağı
## Sur seviyesi.
static func _smallest(db: GameDb, pool: Dictionary[String, int], extra: Dictionary[String, int], intel: Dictionary,
		destroyed: int) -> Dictionary[String, int]:
	const STEPS := 10
	for step in range(1, STEPS + 1):
		var troops: Dictionary[String, int] = extra.duplicate()
		for unit_id: String in pool:
			var n := mini(pool[unit_id], ceili(pool[unit_id] * step / float(STEPS)))
			if n > 0:
				troops[unit_id] = troops.get(unit_id, 0) + n
		var attack := 0.0
		var cavalry := 0.0
		for unit_id: String in troops:
			var a: float = db.units[unit_id].attack * troops[unit_id]
			attack += a
			if db.units[unit_id].cavalry:
				cavalry += a
		if attack <= 0.0 or Combat.total(troops) == Combat.total(extra):
			continue
		if attack >= db.rivals.attack_power_ratio * expected_defense(intel, cavalry / attack, destroyed):
			return troops
	return {}


## Bilgideki köyün savunması (`cavalry_share`: saldıranın atlı payı; `destroyed`: yıkılacak Sur seviyesi).
static func expected_defense(intel: Dictionary, cavalry_share: float, destroyed: int) -> float:
	var units := float(intel.get("inf", 0.0)) * (1.0 - cavalry_share) + float(intel.get("cav", 0.0)) * cavalry_share
	var lost := mini(destroyed, int(intel.get("wall", 0)))
	var flat := float(intel.get("flat", 0.0)) - float(intel.get("wall_flat", 0.0)) * lost
	var bonus := float(intel.get("bonus", 1.0)) - float(intel.get("wall_bonus", 0.0)) * lost
	return (units + flat) * maxf(bonus, 0.0)
