class_name Rivals
extends RefCounted
## Rakip beylikler (hafif model; kurallar data/rivals.json). Saf fonksiyonlar.
## Rakip, haritada `MapSite.KIND_RIVAL` türünde bir yerdir (s.sites içinde); keşif ve yağma obalardaki
## gibidir. Farkları:
##   - Zamanla büyür: seviye S'den S+1'e level_up_hours × level_up_growth^S oyun saati (÷ hız). Seviye
##     atlayınca tam güçteki birlikler yeni seviyeye göre hesaplanır, fark kadar yeni birlik katılır.
##   - Yenilince bir anda dolmaz: kayıplar regen_hours oyun saatinde doğrusal toparlanır.
##   - Suru var: sabit savunma ve savunma çarpanı seviyeyle artar.
## Seviye atlamaları simülasyon olayıdır (Simulation.EVENT_RIVAL); ganimet ve toparlanma yer her
## güncellendiğinde (World.update_site) o ana kadar hesaplanır.
##
## Saldırılar (Adım 2; rivals.json › attacks): seviyesi attack_min_level'a ulaşan rakip kendi zamanlayıcısıyla
## (next_attack_at, oyun saati ÷ hız) birliklerinin army_share'ini köye yollar. Ordu s.rival_attacks'te
## yürür (yürüyüş süresinin tamamı uyarıdır); varınca köy Raids.defend ile savunur. Rakip kazanırsa çaldığı
## kendi ganimetine eklenir; sağ kalanlar beyliğe döner. Yoldaki birlikler toparlanmada "var" sayılır.
## Her oyuncuya aynı anda en fazla attack_max_armies_marching ordu yolda (2026-12-21'e kadar dünya genelinde: çevrimiçi
## dünyada 6 oyuncuya ve 19 beylik yerine tek ordu düşüyor, beylikler neredeyse yalnızca gözcü yolluyordu; tek
## oyunculuda aynı); bir saldırı sonuçlanınca tüm rakiplerin
## sıradaki denemesi en az attack_min_gap_minutes gerçek dakika sonraya kayar. Olay Simulation.EVENT_RIVAL_ATTACK.
##
## Tabi etme (Adım 3; rivals.json › vassals): yağma zaferinde (savunanların tamamı düşer) boş hak varsa
## (vassal_levels_per_slot, Elçilik) rakip tabi olur: seviyesi donar, büyümez, saldırmaz, hedef olamaz; haracı
## (tribute_per_level_hour × seviye × hız, her kaynaktan) üretime eklenir. İsyan: her rebellion_check_hours'da
## oyuncunun ordu gücü < beyliğin ordu gücü × rebellion_power_ratio ise yeniden rakip olur; kontrolden
## rebellion_warning_hours önce o an zayıfsa "huzursuz" uyarısı. Olay Simulation.EVENT_VASSAL.
##
## Fetih (birden çok köy, adım 4; rivals.json › conquest): sadakat loyalty_max'tan başlar, saatte toparlanır.
## Orduda fetih birimi (Reis) olan yağma zaferinde tabi etme olmaz; hayatta kalan her Reis sadakati
## rastgele düşürür (reduce_loyalty). 0'a inince ve köy hakkı varsa beylik köy şablonuyla oyuncunun köyü olur
## (conquer); hak yoksa sadakat 1'de kalır. Reis'li sefer yalnızca hak varken gönderilir (yoldaki fetih
## hedefleri hakkı tutar; aynı hedefe giden dalgalar tek hak).

## Toparlanma kesirleri toplanırken kayan nokta payı (0,2 × 5 = 0,9999… olmasın).
const REGEN_EPSILON := 0.000001


## Tohumdan rakipleri üretir. `occupied`: dolu karelerin anahtarları ("x,y"; obalar, vahalar, maceralar).
## Obaların ve vahaların yerleşiminden bağımsız bir üreteç kullanır (map_seed + seed_offset).
## `existing`: zaten var olan rakipler (eksikleri tamamlarken): sayıya, aralığa, adlara ve renklere katılır.
static func generate(db: GameDb, s: GameStateData, occupied: Dictionary, now: float,
		existing: Array[MapSite] = []) -> Array[MapSite]:
	var r := db.rivals
	var w := db.world
	var map_seed := s.map_seed
	var radius := World.radius(db, s)
	var rules := World.size_rules(db, s)
	var centers := World.site_centers(db, map_seed, s.mode, rules, s.team_mode)
	var rng := SeededRandom.new((map_seed + r.seed_offset) & SeededRandom.MASK)
	var result: Array[MapSite] = []
	# Ad havuzları boyutun rakip sayısı kadar (küçük haritada hep ilk adlar). Medeniyet sırası civ_pattern'den.
	var pools := {}
	for civ in db.civilizations.ids:
		var source: Array = r.names if civ == db.civilizations.default_id else r.civ_names.get(civ, [])
		var pool := source.slice(0, maxi(rules.rivals, 1))
		for other in existing:
			pool.erase(other.name)
		pools[civ] = pool
	var attempts := 0
	while existing.size() + result.size() < rules.rivals and attempts < r.max_attempts:
		var civ := civ_at(db, existing.size() + result.size())
		var names: Array = pools.get(civ, [])
		if names.is_empty():
			break
		attempts += 1
		var x := rng.next_int(2 * radius + 1) - radius
		var y := rng.next_int(2 * radius + 1) - radius
		var d := World.nearest_distance(centers, x, y)
		if d < r.min_distance or World.terrain(db, map_seed, x, y) in w.blocked_terrain \
				or occupied.has(MapSite.key_of(x, y)):
			continue
		var too_close := false
		for other in result + existing:
			if Vector2(x - other.x, y - other.y).length() < r.min_spacing:
				too_close = true
		if too_close:
			continue
		var site := MapSite.new()
		site.kind = MapSite.KIND_RIVAL
		site.x = x
		site.y = y
		site.last = now
		site.name = names.pop_at(rng.next_int(names.size()))
		site.civ = civ
		site.color = r.colors[(existing.size() + result.size()) % r.colors.size()]
		site.level = clampi(roundi(d / r.level_distance_divisor + rng.next_float() * r.level_random),
				r.level_min, r.level_max)
		site.base_troops = base_troops(db, site.level, site.civ)
		site.troops = site.base_troops.duplicate()
		for res_id in db.resource_ids:
			site.stash[res_id] = r.loot_start_per_level * site.level
		site.stash[Gold.ID] = Gold.start_stash(db, site)
		site.next_level_at = now + level_up_seconds(db, site.level, s.speed) if site.level < r.max_level else 0.0
		site.loyalty = r.loyalty_max
		result.append(site)
	return result


## Kayıtta rakip yoksa (yeni oyun veya v9 öncesi kayıt) tohumdan ekler. Dolu kareler: yerler + maceralar.
static func ensure(db: GameDb, s: GameStateData, now: float) -> void:
	for k: String in s.sites:
		if s.sites[k].is_rival():
			return
	var occupied := {}
	for k: String in s.sites:
		occupied[k] = true
	for v in s.all_villages():
		occupied[MapSite.key_of(v.x, v.y)] = true
	for p in s.players:
		for adventure in p.adventures:
			occupied[MapSite.key_of(adventure.x, adventure.y)] = true
	for site in generate(db, s, occupied, now):
		site.next_attack_at = now + first_attack_seconds(db, s)
		s.sites[site.key()] = site


## Rakip sayısı veriden azsa (eski kayıt, sayı artırıldı) eksikleri ekler. Yalnızca kayıt göçünde çağrılır
## (fethedilen beylikler yeniden çıkmasın).
static func top_up(db: GameDb, s: GameStateData, now: float) -> void:
	var existing: Array[MapSite] = []
	var occupied := {}
	for k: String in s.sites:
		occupied[k] = true
		if s.sites[k].is_rival():
			existing.append(s.sites[k])
	if existing.size() >= World.size_rules(db, s).rivals:
		return
	for v in s.all_villages():
		occupied[MapSite.key_of(v.x, v.y)] = true
	for p in s.players:
		for adventure in p.adventures:
			occupied[MapSite.key_of(adventure.x, adventure.y)] = true
	for site in generate(db, s, occupied, now, existing):
		site.next_attack_at = now + first_attack_seconds(db, s)
		s.sites[site.key()] = site


## Seviye `level`'dan bir sonrakine geçiş süresi (gerçek saniye).
static func level_up_seconds(db: GameDb, level: int, speed: float) -> float:
	return db.rivals.level_up_hours * pow(db.rivals.level_up_growth, level) * 3600.0 / maxf(speed, 0.001)


## Seviyedeki tam güçteki birlikler.
## Rakibin seviyedeki tam gücü; rivals.json › troops'taki birimler rol sayılır, medeniyetin birimlerine çevrilir.
static func base_troops(db: GameDb, level: int, civ: String = "") -> Dictionary[String, int]:
	var by_role := World.troops_for(db.rivals.troops, level, null)
	var result: Dictionary[String, int] = {}
	for role: String in by_role:
		var unit_id := db.unit_for_role(civ, role)
		result[unit_id if not unit_id.is_empty() else role] = by_role[role]
	return result


## i. rakibin medeniyeti (rivals.json › civ_pattern; yoksa varsayılan).
static func civ_at(db: GameDb, index: int) -> String:
	var pattern := db.rivals.civ_pattern
	return pattern[index % pattern.size()] if not pattern.is_empty() else db.civilizations.default_id


## Rakibin sur savunması: x = sabit savunma, y = savunma çarpanı.
## `wall_level`: koçbaşıyla yıkılmışsa surun o anki seviyesi (Siege.rival_wall_level; −1 = rakibin seviyesi).
static func defense(db: GameDb, site: MapSite, wall_level: int = -1) -> Vector2:
	var level := site.level if wall_level < 0 else wall_level
	return Vector2(db.rivals.defense_flat_per_level * level, 1.0 + db.rivals.defense_bonus_per_level * level)


## Rakibi `t` anına getirir: seviye atlamaları kendi anlarında olur; aralarda ganimet büyür ve kayıplar
## toparlanır (her parçada o anki seviyeyle).
static func update(db: GameDb, s: GameStateData, site: MapSite, t: float) -> void:
	var r := db.rivals
	update_pace(db, s, site)
	RivalGrowth.ensure_timers(db, s, site, t)
	while site.last < t:
		var level_due := not site.vassal and site.next_level_at > 0.0 and site.level < r.max_level \
				and site.next_level_at <= t
		var seg_end := maxf(site.last, site.next_level_at) if level_due else t
		_grow(db, s, site, (seg_end - site.last) / 3600.0)
		site.last = seg_end
		if level_due:
			_level_up(db, s, site)
		if not level_due:
			break
	site.last = maxf(site.last, t)


# --- Oyuncuya ayak uydurma (Görkem, 2026-12-15) ---

## Birliklerin saldırı gücü (adet × saldırı) ve savunma gücü (adet × iki savunmanın ortalaması); gözcüler sayılmaz.
static func army_strength(db: GameDb, troops: Dictionary, defending: bool = false) -> float:
	var total := 0.0
	for unit_id: Variant in troops:
		var unit: UnitDef = db.units.get(str(unit_id))
		if unit == null or unit.scout:
			continue
		total += int(troops[unit_id]) * ((unit.defense_infantry + unit.defense_cavalry) * 0.5 if defending
				else float(unit.attack))
	return total


## Beyliğe en yakın insan oyuncu köyünün beklenen savunması (köydeki ve kasabadaki askerler, destekler, Sur;
## RivalMind.read_village + expected_defense, `cavalry_share` beyliğin atlı payı); insan oyuncu yoksa 0.
static func nearest_human_defense(db: GameDb, s: GameStateData, site: MapSite, cavalry_share: float) -> float:
	var best: VillageState = null
	var owner: PlayerState = null
	var best_d := INF
	for p in s.players:
		if p.ai:
			continue
		for v in p.villages:
			var d := World.distance_between(site.x, site.y, v.x, v.y)
			if d < best_d:
				best_d = d
				best = v
				owner = p
	if best == null:
		return 0.0
	var previous_player := s.use_player(owner)
	var previous_village := s.use_village(best)
	var intel := RivalMind.read_village(db, s, best)
	s.use_village(previous_village)
	s.use_player(previous_player)
	return RivalMind.expected_defense(intel, cavalry_share, 0)


## Ayak uydurma çarpanını günceller: seviye tablosunun (gözcü ve kuşatma hariç) saldırı gücü, en yakın insan
## oyuncu köyünün beklenen savunmasının (Sur dahil) pace_army_ratio katına ulaşacak kadar büyütülür (en az 1, en çok pace_max_factor). Tabi beylik değişmez.
static func update_pace(db: GameDb, s: GameStateData, site: MapSite) -> void:
	var r := db.rivals
	if site.vassal or r.pace_army_ratio <= 0.0:
		return
	var paced := _paced_units(db, site.base_troops)
	var own := army_strength(db, paced)
	if own <= 0.0:
		return
	var cavalry := 0.0
	for unit_id: String in paced:
		if db.units[unit_id].cavalry:
			cavalry += db.units[unit_id].attack * paced[unit_id]
	var wanted := r.pace_army_ratio * nearest_human_defense(db, s, site, cavalry / own)
	site.pace = clampf(wanted / own, 1.0, maxf(1.0, r.pace_max_factor)) * RivalGrowth.oasis_factor(db, s, site)


## Beyliğin dolacağı askerler: seviye tablosu, ayak uydurulan birimler (gözcü ve kuşatma dışı) × pace.
static func full_troops(db: GameDb, site: MapSite) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = site.base_troops.duplicate()
	if site.pace <= 1.0:
		return result
	for unit_id: String in _paced_units(db, site.base_troops):
		result[unit_id] = ceili(site.base_troops[unit_id] * site.pace)
	return result


static func _paced_units(db: GameDb, troops: Dictionary[String, int]) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for unit_id: String in troops:
		var unit: UnitDef = db.units.get(unit_id)
		if unit != null and not unit.scout and unit.siege.is_empty():
			result[unit_id] = troops[unit_id]
	return result


## Ganimet büyümesi ve toparlanma (`hours` gerçek saat; oyun hızıyla çarpılır).
static func _grow(db: GameDb, s: GameStateData, site: MapSite, hours: float) -> void:
	if hours <= 0.0:
		return
	var r := db.rivals
	var cap := r.loot_cap_per_level * site.level
	var growth := site.level * r.loot_growth_per_level_hour * s.speed * hours
	for res_id in db.resource_ids:
		site.stash[res_id] = minf(cap, site.stash.get(res_id, 0.0) + growth)
	Gold.grow_site(db, s, site, hours)
	site.loyalty = minf(r.loyalty_max, site.loyalty + r.loyalty_regen_per_hour * s.speed * hours)
	var marching := marching_troops(s, site)
	var fulls := full_troops(db, site)
	for unit_id: String in fulls:
		var full: int = fulls[unit_id]
		var away: int = marching.get(unit_id, 0)
		var have: int = site.troops.get(unit_id, 0)
		if have + away >= full:
			site.regen.erase(unit_id)
			continue
		var carry: float = site.regen.get(unit_id, 0.0) + full * s.speed * hours / r.regen_hours
		var whole := floori(carry + REGEN_EPSILON)
		if have + away + whole >= full:
			site.troops[unit_id] = full - away
			site.regen.erase(unit_id)
		else:
			site.troops[unit_id] = have + whole
			site.regen[unit_id] = carry - whole


static func _level_up(db: GameDb, s: GameStateData, site: MapSite) -> void:
	var old_base := site.base_troops
	site.level += 1
	site.base_troops = base_troops(db, site.level, site.civ)
	# Yeni seviyenin getirdiği birlikler hemen katılır; eksikler toparlanmaya devam eder.
	for unit_id: String in site.base_troops:
		var added: int = site.base_troops[unit_id] - old_base.get(unit_id, 0)
		if added > 0:
			site.troops[unit_id] = site.troops.get(unit_id, 0) + added
	site.next_level_at = site.next_level_at + level_up_seconds(db, site.level, s.speed) \
			if site.level < db.rivals.max_level else 0.0


## En erken seviye atlama anı; yoksa INF.
static func next_event_time(db: GameDb, s: GameStateData) -> float:
	var best := INF
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and not site.vassal and site.next_level_at > 0.0 and site.level < db.rivals.max_level:
			best = minf(best, site.next_level_at)
	return minf(best, RivalGrowth.next_time(db, s))


## `t` anında seviye atlaması gelen rakipleri günceller. Dönen: [{"site": MapSite, "level": int}]
static func tick(db: GameDb, s: GameStateData, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and not site.vassal and site.next_level_at > 0.0 and site.next_level_at <= t:
			var before := site.level
			update(db, s, site, t)
			if site.level > before:
				results.append({"site": site, "level": site.level})
	results.append_array(RivalGrowth.tick(db, s, t))
	return results


# --- Saldırılar ---

## Rakibin köye yürüyen birlikleri (toparlanmada eksik sayılmaz).
static func marching_troops(s: GameStateData, site: MapSite) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for army in s.rival_attacks:
		if army.x == site.x and army.y == site.y:
			result = Combat.plus(result, army.troops)
	for scout in s.rival_scouts:   # keşifteki gözcüler (RivalMind)
		if scout.x == site.x and scout.y == site.y:
			result = Combat.plus(result, scout.troops)
	return result


## İlk saldırı denemesine kadar (gerçek saniye): first_after_hours + rastgele(0..interval_random_hours).
static func first_attack_seconds(db: GameDb, s: GameStateData) -> float:
	return (db.rivals.attack_first_after_hours + _roll(s) * db.rivals.attack_interval_random_hours) \
			* 3600.0 / maxf(s.speed, 0.001)


## İki saldırı denemesi arası (gerçek saniye): interval_hours + rastgele(0..interval_random_hours).
static func attack_interval_seconds(db: GameDb, s: GameStateData) -> float:
	return (db.rivals.attack_interval_hours + _roll(s) * db.rivals.attack_interval_random_hours) \
			* 3600.0 / maxf(s.speed, 0.001)


## Tohumlu 0..1 sayı (durumdaki üreteç ilerler).
static func _roll(s: GameStateData) -> float:
	var rng := SeededRandom.new(s.rival_rng)
	var value := rng.next_float()
	s.rival_rng = rng.state()
	return value


## Rakibin yollayacağı ordu: her türden taban(army_share × adet).
static func army_for(db: GameDb, site: MapSite) -> Dictionary[String, int]:
	var army: Dictionary[String, int] = {}
	for unit_id: String in site.troops:
		if db.units.has(unit_id) and db.units[unit_id].scout:
			continue   # gözcüler köyü keşfe karşı korur, saldırıya katılmaz
		var n := floori(site.troops[unit_id] * db.rivals.attack_army_share)
		if n > 0:
			army[unit_id] = n
	return army


## Rakibin `target` köyüne yürüyüşü (gerçek saniye), en az min_warning_seconds.
static func march_seconds(db: GameDb, s: GameStateData, site: MapSite, army: Dictionary[String, int],
		target: VillageState) -> float:
	var travel := March.seconds(db, s, site.x, site.y, target.x, target.y, March.slowest_speed(db, army))   # bonus yok
	return maxf(travel, db.rivals.attack_min_warning_seconds)


## Rakibin saldıracağı köy: oyuncuların en yakın köyü (tüm oyuncular; eşitlikte oyuncu ve köy sırası).
static func target_village(s: GameStateData, site: MapSite, t: float = -INF) -> VillageState:
	var best: VillageState = null
	var best_d := INF
	for v in s.all_villages():
		if Pvp.is_protected(s.owner_of(v), t):
			continue   # başlangıç korumasındaki oyuncuya saldırılmaz
		var d := World.distance_between(site.x, site.y, v.x, v.y)
		if d < best_d:
			best = v
			best_d = d
	return best


## Bağlam oyuncusunun köylerine yürüyen rakip orduları (çok oyunculuda diğer oyunculara yürüyenler hariç).
static func armies_against(s: GameStateData) -> Array[Expedition]:
	var result: Array[Expedition] = []
	for army in s.rival_attacks:
		if s.village_by_id(army.target_id) != null:
			result.append(army)
	return result


## Köye yürüyen ordunun rakibi (yoksa null).
static func site_of(s: GameStateData, army: Expedition) -> MapSite:
	var site := s.site_at(army.x, army.y)
	return site if site != null and site.is_rival() else null


## En erken saldırı olayı (ordu varışı veya saldırı denemesi); yoksa INF.
static func next_attack_event_time(s: GameStateData) -> float:
	var best := INF
	for army in s.rival_attacks:
		best = minf(best, army.end_time)
	for scout in s.rival_scouts:
		best = minf(best, scout.end_time)
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and not site.vassal and site.next_attack_at > 0.0:
			best = minf(best, site.next_attack_at)
	return best


## `t` anındaki saldırı olayları: önce varan ordular, sonra süresi gelen denemeler. `now`: gerçek şimdiki an.
## Dönen: [{"kind": "arrived", "site": MapSite, "army": Expedition, "report": Dictionary}
##         {"kind": "launched", "site": MapSite, "army": Expedition}]
static func attack_tick(db: GameDb, s: GameStateData, t: float, now: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for scout in s.rival_scouts.duplicate():
		if scout.end_time <= t:
			var scouted := RivalMind.scout_arrive(db, s, scout, t)
			if not scouted.is_empty():
				results.append(scouted)
	for army in s.rival_attacks.duplicate():
		if army.end_time <= t:
			results.append(_arrive(db, s, army, t, now))
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and not site.vassal and site.next_attack_at > 0.0 and site.next_attack_at <= t:
			var army := _try_launch(db, s, site, t)
			if army != null:
				# Hedefin sahibi: çevrimiçinde uyarı ve davullar yalnızca ona (önceden herkese gidiyordu; 2026-12-18).
				var target := s.any_village_by_id(army.target_id)
				var owner := s.owner_of(target) if target != null else null
				var launched := {"kind": "launched", "site": site, "army": army}
				if owner != null:
					launched["player"] = owner.id
				results.append(launched)
	return results


## Saldırı denemesi: kapalıysa, seviye yetmiyorsa, ordu boşsa veya yolda yeterince ordu varsa bu tur geçer
## (bir sonraki deneme aralık sonra; yoldaki ordu yüzünden geçtiyse o ordunun varışından sonra).
static func _try_launch(db: GameDb, s: GameStateData, site: MapSite, t: float) -> Expedition:
	update(db, s, site, t)
	# Akıl (RivalMind; Görkem, 2026-12-14): hedef (intikam ya da en yakın), bilgisi yoksa önce keşif, sonra savunmayı
	# yenecek en küçük ordu; yetmiyorsa saldırmaz.
	var target := RivalMind.target_for(db, s, site, t) \
			if s.rival_attacks_enabled and site.level >= db.rivals.attack_min_level else null
	var marching := _marching_to(s, target)
	if marching.size() >= db.rivals.attack_max_armies_marching:
		var first_arrival := INF
		for other in marching:
			first_arrival = minf(first_arrival, other.end_time)
		site.next_attack_at = maxf(first_arrival, t) + db.rivals.attack_min_gap_minutes * 60.0
		return null
	site.next_attack_at = t + attack_interval_seconds(db, s)
	if target == null:
		return null   # saldırılar kapalı, seviye düşük ya da herkes korumada
	var intel := RivalMind.fresh_intel(db, s, site, target, t)
	if intel.is_empty():
		var scout := RivalMind.send_scouts(db, s, site, target, t)
		if scout != null:
			site.next_attack_at = scout.end_time + db.rivals.attack_min_gap_minutes * 60.0   # keşiften sonra karar
		return null
	var army := RivalMind.plan_army(db, site, intel)
	if army.is_empty():
		site.holds += 1
		if db.rivals.attack_patience <= 0 or site.holds < db.rivals.attack_patience:
			return null   # savunma güçlü: büyüyene kadar bekler
		# Sabrı tükendi (Görkem, 2026-12-15): bütün ordusuyla (gözcüler hariç, koçbaşları dahil) saldırır.
		army = RivalMind.whole_army(db, site)
		if army.is_empty():
			return null
	site.holds = 0
	site.troops = Combat.minus(site.troops, army)
	var move := Expedition.new()
	move.id = s.take_id()
	move.type = Expedition.TYPE_RIVAL_ATTACK
	move.x = site.x
	move.y = site.y
	move.target_id = target.id
	move.troops = army
	move.start_time = t
	move.end_time = t + march_seconds(db, s, site, army, target)
	s.rival_attacks.append(move)
	return move


## Hedef köyün sahibine yürüyen beylik orduları (hedef yoksa boş).
static func _marching_to(s: GameStateData, target: VillageState) -> Array[Expedition]:
	var result: Array[Expedition] = []
	if target == null:
		return result
	var owner := s.owner_of(target)
	for army in s.rival_attacks:
		var v := s.any_village_by_id(army.target_id)
		if v != null and s.owner_of(v) == owner:
			result.append(army)
	return result


static func _arrive(db: GameDb, s: GameStateData, army: Expedition, t: float, now: float) -> Dictionary:
	var site := site_of(s, army)
	if site != null:
		update(db, s, site, t)   # ordu hâlâ yolda sayılır (yürüyüş süresince onlar toparlanmaz)
	s.rival_attacks.erase(army)
	# Hedef köy savunur (bağlam o köyün oyuncusu ve o köy; sonra geri konur).
	var target := s.any_village_by_id(army.target_id)
	var owner := s.owner_of(target) if target != null else s.players[0]
	var previous_player := s.use_player(owner)
	var previous := s.use_village(target if target != null else s.capital())
	var result := Raids.defend(db, s, t, army.troops, site)
	# Bölge merkezi (RivalGrowth; Görkem 2026-12-16): zaferde köyün sadakati düşer, sıfırda köy beyliğin olur.
	var taken := false
	if site != null and target != null and result.get("attacker_won", false):
		var conquest := RivalGrowth.strike_center(db, s, site, target, result["survivors"], t)
		if not conquest.is_empty():
			(result["report"] as Dictionary)["conquest"] = conquest
			taken = conquest["result"] == "conquered"
	Support.share_report(db, s, result["report"])
	s.use_village(previous)
	s.use_player(previous_player)
	if site != null and not taken:
		# Sağ kalanlar döner (tam gücü aşmadan); çalınan ganimete eklenir (üst sınıra kadar).
		var survivors: Dictionary[String, int] = result["survivors"]
		for unit_id: String in survivors:
			var room: int = maxi(0, full_troops(db, site).get(unit_id, 0) - site.troops.get(unit_id, 0)
					- marching_troops(s, site).get(unit_id, 0))
			site.troops[unit_id] = site.troops.get(unit_id, 0) + mini(survivors[unit_id], room)
		var cap := db.rivals.loot_cap_per_level * site.level
		var stolen: Dictionary[String, int] = result["stolen"]
		for res_id: String in stolen:
			site.stash[res_id] = minf(cap, site.stash.get(res_id, 0.0) + stolen[res_id])
	# Tüm rakiplerin (bu dahil) sıradaki denemesi en az min_gap sonra: çevrimdışı dönüşte en fazla bir
	# saldırı sonuçlanır, canlı oyunda saldırılar art arda gelmez.
	var earliest := maxf(t, now) + db.rivals.attack_min_gap_minutes * 60.0
	for k: String in s.sites:
		var other: MapSite = s.sites[k]
		if other.is_rival() and other.next_attack_at > 0.0:
			other.next_attack_at = maxf(other.next_attack_at, earliest)
	return {"kind": "arrived", "site": site, "army": army, "report": result["report"], "player": owner.id}


## Saldırıları aç/kapat. Kapatınca yoldaki ordular geri çekilir (birlikler beyliğe döner).
static func set_attacks_enabled(db: GameDb, s: GameStateData, enabled: bool, now: float) -> void:
	if not enabled:
		for army in s.rival_attacks:
			var site := site_of(s, army)
			if site != null:
				update(db, s, site, now)
				site.troops = Combat.plus(site.troops, army.troops)
		s.rival_attacks.clear()
		for scout in s.rival_scouts:
			var scout_site := site_of(s, scout)
			if scout_site != null:
				scout_site.troops = Combat.plus(scout_site.troops, scout.troops)
		s.rival_scouts.clear()
	s.rival_attacks_enabled = enabled


# --- Tabi etme ---

## Tabiiyet hakkı: vassal_levels_per_slot etkili binalar için taban(seviye / değer) toplamı.
static func vassal_slots(db: GameDb, s: GameStateData) -> int:
	var slots := 0
	for b in db.buildings_with_effect("vassal_levels_per_slot"):
		slots += floori(s.building_level(b.id) / float(b.effects["vassal_levels_per_slot"]))
	return slots


## Bağlam köyüne bağlı tabi beylik sayısı (hak o köyün Konak'ından).
static func vassal_count(s: GameStateData) -> int:
	var n := 0
	for k: String in s.sites:
		if s.sites[k].is_rival() and s.sites[k].vassal and World.owner_id(s, s.sites[k]) == s.village.id:
			n += 1
	return n


## Tüm köylerin tabi beylikleri.
static func vassal_total(s: GameStateData) -> int:
	var n := 0
	for k: String in s.sites:
		if s.sites[k].is_rival() and s.sites[k].vassal:
			n += 1
	return n


## Zaferden sonra: boş hak varsa rakibi tabi eder (yoldaki ordusu geri çekilir). Hak yoksa false.
static func subjugate(db: GameDb, s: GameStateData, site: MapSite, t: float) -> bool:
	if site.vassal or vassal_count(s) >= vassal_slots(db, s):
		return false
	RivalGrowth.release_oases(db, s, site)   # tuttuğu vahalar serbest kalır
	for army in s.rival_attacks.duplicate():
		if site_of(s, army) == site:
			site.troops = Combat.plus(site.troops, army.troops)
			s.rival_attacks.erase(army)
	for scout in s.rival_scouts.duplicate():
		if site_of(s, scout) == site:
			site.troops = Combat.plus(site.troops, scout.troops)
			s.rival_scouts.erase(scout)
	site.vassal = true
	site.owner_village = s.village.id
	site.rebellion_check_at = t + rebellion_check_seconds(db, s)
	site.rebellion_warned = false
	return true


## Tabi beyliği serbest bırakır: yeniden rakip olur (büyüme ve saldırılar kaldığı yerden).
static func release(db: GameDb, s: GameStateData, site: MapSite, t: float) -> void:
	if site == null or not site.vassal:
		return
	update(db, s, site, t)
	_resume(db, s, site, t)


static func _resume(db: GameDb, s: GameStateData, site: MapSite, t: float) -> void:
	site.vassal = false
	site.owner_village = 0
	site.rebellion_check_at = 0.0
	site.rebellion_warned = false
	site.next_level_at = t + level_up_seconds(db, site.level, s.speed) if site.level < db.rivals.max_level else 0.0
	site.next_attack_at = t + attack_interval_seconds(db, s)


## Bağlam köyüne her kaynaktan saatlik haraç (oyun hızı dahil): Σ o köye bağlı tabi beylik
## tribute_per_level_hour × seviye × hız.
static func tribute_per_hour(db: GameDb, s: GameStateData) -> float:
	var total := 0.0
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and site.vassal and World.owner_id(s, site) == s.village.id:
			total += db.rivals.tribute_per_level_hour * site.level
	return total * s.speed


## Oyuncu ordusunun saldırı gücü: tüm köylerdeki ve seferdeki birlikler × saldırı × donanım çarpanı.
static func player_power(db: GameDb, s: GameStateData) -> float:
	var troops: Dictionary[String, int] = {}
	for v in s.villages:
		for unit_id: String in v.troops:
			if v.troops[unit_id] > 0:
				troops[unit_id] = troops.get(unit_id, 0) + v.troops[unit_id]
	for move in s.moves:
		troops = Combat.plus(troops, move.troops)
	var factors := Research.factors(db, s, troops, true)
	var power := 0.0
	for unit_id: String in troops:
		power += db.units[unit_id].attack * troops[unit_id] * factors.get(unit_id, 1.0)
	return power


## Beyliğin ordusunun saldırı gücü (o anki birlikler).
static func site_power(db: GameDb, site: MapSite) -> float:
	var power := 0.0
	for unit_id: String in site.troops:
		power += db.units[unit_id].attack * site.troops[unit_id]
	return power


## Oyuncu tabi beyliğe göre zayıf mı (isyan koşulu).
static func is_restless(db: GameDb, s: GameStateData, site: MapSite) -> bool:
	return player_power(db, s) < site_power(db, site) * db.rivals.rebellion_power_ratio


static func rebellion_check_seconds(db: GameDb, s: GameStateData) -> float:
	return db.rivals.rebellion_check_hours * 3600.0 / maxf(s.speed, 0.001)


static func _warning_at(db: GameDb, s: GameStateData, site: MapSite) -> float:
	return site.rebellion_check_at - db.rivals.rebellion_warning_hours * 3600.0 / maxf(s.speed, 0.001)


## En erken tabiiyet olayı (uyarı veya isyan kontrolü); yoksa INF.
static func next_vassal_event_time(db: GameDb, s: GameStateData) -> float:
	var best := INF
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and site.vassal and site.rebellion_check_at > 0.0:
			best = minf(best, site.rebellion_check_at if site.rebellion_warned else _warning_at(db, s, site))
	return best


## `t` anındaki tabiiyet olayları. Dönen: [{"kind": "unrest" | "rebelled", "site": MapSite}]
## (sadık kalan beylik için olay yok; kontrol ileri kayar).
static func vassal_tick(db: GameDb, s: GameStateData, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if not (site.is_rival() and site.vassal and site.rebellion_check_at > 0.0):
			continue
		update(db, s, site, t)
		# İsyan, beyliğin bağlı olduğu oyuncunun ordusuna göre (bağlam o oyuncu; rapor ona).
		var owner := owner_player(s, site)
		var previous := s.use_player(owner)
		if t >= site.rebellion_check_at:
			if is_restless(db, s, site):
				_resume(db, s, site, t)
				var report := Expeditions.make_report(Expeditions.REPORT_REBELLION, t, site)
				Expeditions.add_report(db, s, report)
				results.append({"kind": "rebelled", "site": site, "report": report, "player": owner.id})
			else:
				site.rebellion_check_at = maxf(site.rebellion_check_at, t) + rebellion_check_seconds(db, s)
				site.rebellion_warned = false
		elif not site.rebellion_warned and t >= _warning_at(db, s, site):
			site.rebellion_warned = true
			if is_restless(db, s, site):
				results.append({"kind": "unrest", "site": site, "player": owner.id})
		s.use_player(previous)
	return results


## Tabi beyliğin bağlı olduğu oyuncu (köyü bulunamazsa ilk oyuncu).
static func owner_player(s: GameStateData, site: MapSite) -> PlayerState:
	var v := s.any_village_by_id(site.owner_village)
	var owner := s.owner_of(v) if v != null else null
	return owner if owner != null else s.players[0]


# --- Fetih ---

## `t` anındaki sadakat (durumu değiştirmeden; arayüz için). Tabi beylikte değişmez.
static func loyalty_at(db: GameDb, s: GameStateData, site: MapSite, t: float) -> float:
	var hours := maxf(0.0, t - site.last) / 3600.0
	return minf(db.rivals.loyalty_max, site.loyalty + db.rivals.loyalty_regen_per_hour * s.speed * hours)


## Fetih birimleri (conqueror).
static func conqueror_units(db: GameDb) -> Array[String]:
	var result: Array[String] = []
	for unit_id in db.unit_ids:
		if db.units[unit_id].conqueror:
			result.append(unit_id)
	return result


## Birliklerdeki fetih birimi sayısı.
static func conqueror_count(db: GameDb, troops: Dictionary[String, int]) -> int:
	var n := 0
	for unit_id in conqueror_units(db):
		n += troops.get(unit_id, 0)
	return n


## Bir fetih biriminin sadakat düşüşü (loyalty_drop_min..max, dünya üreteciyle).
static func roll_loyalty_drop(db: GameDb, s: GameStateData) -> int:
	var r := db.rivals
	return r.loyalty_drop_min + mini(floori(_roll(s) * (r.loyalty_drop_max - r.loyalty_drop_min + 1)),
			r.loyalty_drop_max - r.loyalty_drop_min)


## Fethedilen köyde level_loss kadar seviye düşer (bina başlangıç seviyesinin altına inmez).
static func apply_level_loss(db: GameDb, village: VillageState) -> void:
	for building_id: String in db.rivals.level_loss:
		var floor_level: int = db.balance.start_building_levels.get(building_id, 0)
		village.building_levels[building_id] = maxi(floor_level,
				village.building_levels.get(building_id, 0) - db.rivals.level_loss[building_id])


## Yağma zaferinden sonra (savunanlar sıfır): hayatta kalan her fetih birimi sadakati loyalty_drop_min..max
## düşürür. 0'a inerse beylik fethedilir (köy hakkı gerekmez; bağlam köyü = seferin çıktığı köy). Dönen:
## {"before": int, "after": int, "result": "dropped" | "conquered" | "no_conqueror" (eski raporlarda "no_slot"),
##  "village": VillageState (yalnızca conquered)}
static func reduce_loyalty(db: GameDb, s: GameStateData, site: MapSite, survivors: Dictionary[String, int],
		t: float) -> Dictionary:
	update(db, s, site, t)
	var before := site.loyalty
	var result := {"before": ceili(before), "after": ceili(before), "result": "no_conqueror"}
	var n := conqueror_count(db, survivors)
	if n <= 0:
		return result
	var drop := 0
	for i in n:
		drop += roll_loyalty_drop(db, s)
	drop = roundi(drop * (1.0 + Rulers.bonus(db, s, RulersDef.CONQUEST_LOYALTY)))   # Fatih / Traianus
	site.loyalty = maxf(0.0, before - drop)
	result["result"] = "dropped"
	if site.loyalty <= 0.0:   # fetih köy hakkı istemez (Villages)
		result["result"] = "conquered"
		result["village"] = conquer(db, s, site)
	result["after"] = ceili(site.loyalty)
	return result


## Seviye `level` beyliğin köy şablonu (sadakat düşüşünden önce): {"field": arazi seviyesi,
## "buildings": {bina: seviye}} (rivals.json › conquest: village_field_ratio, village_buildings).
static func template_levels(db: GameDb, level: int) -> Dictionary:
	var r := db.rivals
	var buildings := {}
	for building_id: String in r.village_buildings:
		buildings[building_id] = mini(db.buildings[building_id].max_level, ceili(r.village_buildings[building_id] * level))
	return {"field": mini(db.fields.max_level, ceili(r.village_field_ratio * level)), "buildings": buildings}


## Beyliğin sıralamadaki nüfusu: köy şablonunun nüfusu (arazi ve bina seviyelerinin nüfusu, population_at).
static func template_population(db: GameDb, level: int) -> int:
	var tpl := template_levels(db, level)
	var total: int = db.balance.population_at(int(tpl["field"])) * db.fields.layout.size()
	for building_id: String in tpl["buildings"]:
		total += db.balance.population_at(int(tpl["buildings"][building_id]))
	return total


## Beyliği oyuncunun köyüne çevirir: yer haritadan kalkar, yoldaki ordusu dağılır, aynı karede köy kurulur
## (şablon: arazi tavan(village_field_ratio × S), village_buildings tavan(oran × S); sonra level_loss), ad
## beyliğin adı, kaynaklar kalan ganimet (depoya sığdığı kadar), birlik yok.
static func conquer(db: GameDb, s: GameStateData, site: MapSite) -> VillageState:
	RivalGrowth.release_oases(db, s, site)
	for army in s.rival_attacks.duplicate():
		if site_of(s, army) == site:
			s.rival_attacks.erase(army)
	s.sites.erase(site.key())
	var village := Villages.add_village(db, s, site.x, site.y)
	village.conquered = true   # köy hakkını kullanmaz
	village.vp = site.vp   # biriken ZP fethedene geçer (Görkem, 2026-12-16)
	village.name = site.name.get_slice(" · ", 1) if " · " in site.name else site.name   # beyliğin köyüyse kendi adı
	var tpl := template_levels(db, site.level)
	for i in village.field_levels.size():
		village.field_levels[i] = maxi(village.field_levels[i], int(tpl["field"]))
	for building_id: String in tpl["buildings"]:
		village.building_levels[building_id] = maxi(village.building_levels.get(building_id, 0),
				int(tpl["buildings"][building_id]))
	apply_level_loss(db, village)
	var previous := s.use_village(village)
	for res_id in db.resource_ids:
		village.resources[res_id] = minf(float(Economy.capacity(db, s, res_id)), floorf(site.stash.get(res_id, 0.0)))
	Gold.add(s, floorf(site.stash.get(Gold.ID, 0.0)))   # fethedilen beyliğin altını hazineye
	s.use_village(previous)
	return village
