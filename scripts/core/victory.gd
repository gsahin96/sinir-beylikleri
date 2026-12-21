class_name Victory
extends RefCounted
## Bölgeler, Zafer Puanı (ZP) ve tur (oyun planı adım 2; kurallar data/victory.json). Saf fonksiyonlar.
##   Bölge merkezleri rakip beyliklerin başlangıç kareleridir (ensure_regions); her kare en yakın merkezin bölgesidir
##   (region_at). Bölgeyi bölgedeki nüfusu en yüksek taraf tutar (Görkem, 2026-12-16; refresh): oyuncu, takım
##   (ittifak üyelerinin toplamı) ya da beylik ailesi (merkez, kurduğu köyler, aldığı beylikler; köy şablonunun nüfusu).
##   Eşitlikte tutan bırakmaz. Tutan tarafın günlük ZP'si (vp_per_day) o bölgedeki köylerine ve yerlerine nüfusları
##   oranında yazılır; ZP köyde (VillageState.vp) ya da beylik yerinde (MapSite.vp) birikir, fetihle (Reis) yeni
##   sahibine geçer, mancınık köyün Konak'ını 0'a indirirse silinir (Siege.building_strike). Oyuncunun ZP'si =
##   köylerinin ZP'si. Tur round_days oyun günü sürer (s.round_elapsed_days). Bitişi Simulation olayıdır
##   (EVENT_ROUND_END): ZP donar, sonuç (sıralama) s.round_result'ta saklanır.
##   Sıralama (standings): oyuncu + rakip beylikler; ZP, nüfus (beylikte köy şablonu), saldırı ve savunma puanı
##   (battle_points; puanları Expeditions.arrive ve Raids.defend biriktirir).

const HOLDER_PLAYER := "player"
const HOLDER_RIVAL := "rival"
## Takım sıralamasında bir ittifakın satırı (üyelerin toplamları; bkz. team_standings).
const HOLDER_ALLIANCE := "alliance"
const SECONDS_PER_DAY := 86400.0


## Bölgesi olmayan rakip beyliklere bölge kurar. Günlük ZP: tek oyunculuda vp_per_day_per_level × başlangıç
## seviyesi (eski kayıtlarda o anki seviye, başlangıç aralığına sınırlanır); çok oyunculuda merkezin harita
## ortasına uzaklığından (victory.json › multiplayer_region_vp; ortaya yakın bölge daha değerli).
static func ensure_regions(db: GameDb, s: GameStateData) -> void:
	var used := {}
	var next_id := 1
	for region in s.regions:
		used[region.key()] = true
		next_id = maxi(next_id, region.id + 1)
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if not site.is_rival() or used.has(site.key()) or not site.parent.is_empty():
			continue   # beyliklerin kurduğu ve aldığı yerler bölge kurmaz (RivalGrowth)
		var region := Region.new()
		region.id = next_id
		next_id += 1
		region.x = site.x
		region.y = site.y
		region.name = site.name
		if s.is_multiplayer():
			region.vp_per_day = db.victory.mp_region_vp(World.distance(site.x, site.y), World.radius(db, s))
		else:
			region.vp_per_day = db.victory.vp_per_day_per_level \
					* clampi(site.level, db.rivals.level_min, db.rivals.level_max)
		s.regions.append(region)
		used[region.key()] = true


## Merkezi bu karede olan bölge (yoksa null).
static func region_with_center(s: GameStateData, x: int, y: int) -> Region:
	for region in s.regions:
		if region.x == x and region.y == y:
			return region
	return null


## Karenin bölgesi: en yakın merkez (bölge yoksa null).
static func region_at(s: GameStateData, x: int, y: int) -> Region:
	var best: Region = null
	var best_d := INF
	for region in s.regions:
		var d := Vector2(x - region.x, y - region.y).length_squared()
		if d < best_d:
			best = region
			best_d = d
	return best


# --- Bölgeyi nüfus tutar (Görkem, 2026-12-16) ---

const SIDE_PLAYER := "p"
const SIDE_ALLIANCE := "a"
const SIDE_RIVAL := "r"


## Köyün bölgede yarıştığı taraf: ittifaktaysa ittifak ("a<id>"; takımın nüfusu toplanır), değilse oyuncu ("p<id>").
static func side_of_village(s: GameStateData, village: VillageState) -> String:
	var owner := s.owner_of(village)
	if owner == null:
		return ""
	return side_of_player(s, owner)


## Oyuncunun tarafı (ittifak ya da kendisi).
static func side_of_player(s: GameStateData, player: PlayerState) -> String:
	var alliance := Alliances.of(s, player.id)
	return "%s%d" % [SIDE_ALLIANCE, alliance.id] if alliance != null else "%s%d" % [SIDE_PLAYER, player.id]


## Beylik yerinin tarafı: ana beyliği ("r<kare>"; kurduğu köyler ve aldığı beylikler onunla yarışır).
static func side_of_site(s: GameStateData, site: MapSite) -> String:
	return SIDE_RIVAL + RivalGrowth.root_of(s, site).key()


## Payların üye anahtarları.
static func member_key_village(village: VillageState) -> String:
	return "v%d" % village.id


static func member_key_site(site: MapSite) -> String:
	return "s" + site.key()


## Üye anahtarının nesnesi (köy ya da beylik yeri; yoksa null).
static func member(s: GameStateData, key: String) -> Object:
	if key.begins_with("v"):
		return s.any_village_by_id(int(key.substr(1)))
	if key.begins_with("s"):
		return s.sites.get(key.substr(1), null)
	return null


## Bölgelerdeki yarış: bölge kimliği → taraf → {"population": int, "members": [[köy ya da beylik yeri, nüfus], ...]}.
## Oyuncuların bütün köyleri (başkent dahil) nüfuslarıyla, beyliklerin bütün yerleri (merkez, kurduğu köyler, aldığı
## beylikler) köy şablonunun nüfusuyla (Rivals.template_population) sayılır.
static func tally(db: GameDb, s: GameStateData) -> Dictionary:
	var result := {}
	if s.regions.is_empty():
		return result
	for p in s.players:
		var side := side_of_player(s, p)
		for v in p.villages:
			_count(result, region_at(s, v.x, v.y), side, v, Economy.village_population(db, v))
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival():
			_count(result, region_at(s, site.x, site.y), side_of_site(s, site), site,
					Rivals.template_population(db, site.level))
	return result


static func _count(result: Dictionary, region: Region, side: String, who: Object, population: int) -> void:
	if region == null or side.is_empty() or population <= 0:
		return
	var sides: Dictionary = result.get_or_add(region.id, {})
	var entry: Dictionary = sides.get_or_add(side, {"population": 0, "members": []})
	entry["population"] = int(entry["population"]) + population
	(entry["members"] as Array).append([who, population])


## Bölgelerin tutanlarını yeniler: bölgedeki nüfusu en yüksek taraf tutar (eşitlikte tutan bırakmaz; nüfusu olmayan
## bölgeyi kimse tutmaz). Payları ve en kalabalık üyeyi de yazar. Dönen: tally.
static func refresh(db: GameDb, s: GameStateData) -> Dictionary:
	var counts := tally(db, s)
	for region in s.regions:
		var sides: Dictionary = counts.get(region.id, {})
		var best := ""
		var best_pop := 0
		for side: String in sides:
			var pop := int(sides[side]["population"])
			if pop > best_pop:
				best = side
				best_pop = pop
		if region.holder in sides and int(sides[region.holder]["population"]) == best_pop:
			best = region.holder
		region.holder = best
		region.population = best_pop
		region.lead = ""
		region.shares.clear()
		if best.is_empty():
			continue
		var lead_pop := 0
		for pair: Array in sides[best]["members"]:
			var key := member_key_village(pair[0]) if pair[0] is VillageState else member_key_site(pair[0])
			region.shares[key] = region.shares.get(key, 0.0) + float(pair[1]) / float(best_pop)
			if int(pair[1]) > lead_pop:
				lead_pop = int(pair[1])
				region.lead = key
	return counts


## Bölgeyi tutan tarafın en kalabalık üyesi (köy ya da beylik yeri; kimse tutmuyorsa null). Harita rengi ve ad için.
static func holder(s: GameStateData, region: Region) -> Object:
	return member(s, region.lead) if not region.lead.is_empty() else null


## Tarafın oyuncuya görünen adı (oyuncu adı, "ittifak [etiket]", beylik adı).
static func side_name(s: GameStateData, side: String) -> String:
	if side.begins_with(SIDE_PLAYER):
		var p := s.player_by_id(int(side.substr(1)))
		return (p.name if not p.name.is_empty() else "Oyuncu %d" % p.id) if p != null else "?"
	if side.begins_with(SIDE_ALLIANCE):
		var alliance := Alliances.by_id(s, int(side.substr(1)))
		return "%s [%s]" % [alliance.name, alliance.tag] if alliance != null else "?"
	if side.begins_with(SIDE_RIVAL):
		var site: MapSite = s.sites.get(side.substr(1), null)
		return site.name if site != null else "?"
	return ""


## Oyuncunun bölgedeki köylerinin günlük ZP payı (0..1; bölgeyi tutan tarafta değilse 0).
static func player_share(s: GameStateData, region: Region, player: PlayerState) -> float:
	var total := 0.0
	for v in player.villages:
		total += region.shares.get(member_key_village(v), 0.0)
	return total


## Bölge bağlam oyuncusunun köylerince (kendisi ya da ittifakıyla) tutuluyor mu.
static func is_player_held(s: GameStateData, region: Region) -> bool:
	return player_share(s, region, s.player) > 0.0


## Oyuncunun ZP'si (köylerinde biriken).
static func player_vp(s: GameStateData) -> float:
	var total := 0.0
	for v in s.villages:
		total += v.vp
	return total


## Köyde biriken ZP.
static func village_vp(_s: GameStateData, village: VillageState) -> float:
	return village.vp


## Köyün ya da beylik yerinin günlük ZP kazancı (bölgedeki payı).
static func member_vp_per_day(s: GameStateData, who: Object) -> float:
	if who is VillageState:
		var v := who as VillageState
		var region := region_at(s, v.x, v.y)
		return region.vp_per_day * region.shares.get(member_key_village(v), 0.0) if region != null else 0.0
	if who is MapSite:
		var site := who as MapSite
		var region := region_at(s, site.x, site.y)
		return region.vp_per_day * region.shares.get(member_key_site(site), 0.0) if region != null else 0.0
	return 0.0


## Oyuncunun günlük ZP kazancı (oyun günü).
static func player_vp_per_day(s: GameStateData) -> float:
	var total := 0.0
	for region in s.regions:
		total += region.vp_per_day * player_share(s, region, s.player)
	return total


## Turun kalan oyun günü (bittiyse 0).
static func days_left(db: GameDb, s: GameStateData) -> float:
	return 0.0 if s.round_over else maxf(0.0, db.victory.round_days - s.round_elapsed_days)


## Tur bitişinin anı (gerçek saniye); bittiyse INF.
static func end_time(db: GameDb, s: GameStateData) -> float:
	if s.round_over:
		return INF
	return s.last + days_left(db, s) * SECONDS_PER_DAY / maxf(s.speed, 0.001)


## `dt` gerçek saniye ilerler: tur süresi ve ZP (tur bitimini aşmadan). Tutanlar adımın başındaki nüfusla belirlenir
## (nüfus yalnızca olaylarda değişir); her bölgenin günlük ZP'si tutan tarafın o bölgedeki köylerine ve beylik
## yerlerine nüfusları oranında yazılır.
static func accumulate(db: GameDb, s: GameStateData, dt: float) -> void:
	if s.round_over or dt <= 0.0:
		return
	var days := minf(dt * s.speed / SECONDS_PER_DAY, days_left(db, s))
	s.round_elapsed_days += days
	var counts := refresh(db, s)
	for region in s.regions:
		if region.holder.is_empty() or region.population <= 0:
			continue
		var gain := region.vp_per_day * days
		for pair: Array in counts[region.id][region.holder]["members"]:
			var share := float(pair[1]) / float(region.population)
			if pair[0] is VillageState:
				(pair[0] as VillageState).vp += gain * share
			else:
				(pair[0] as MapSite).vp += gain * share


## Sıralama ölçütleri (standings satırlarındaki anahtarlar).
const RANK_KEYS: Array[String] = ["vp", "population", "attack", "defense"]


## Öldürülen birliklerin savaş puanı: Σ adet × (saldırı + piyade savunması) / battle_points_divisor.
static func battle_points(db: GameDb, killed: Dictionary[String, int]) -> float:
	var total := 0.0
	for unit_id: String in killed:
		if db.units.has(unit_id):
			var u := db.units[unit_id]
			total += killed[unit_id] * (u.attack + u.defense_infantry)
	return total / db.victory.battle_points_divisor


## Güncel sıralama, `sort_key`e (RANK_KEYS) göre azalan; eşitlikte oyuncular önde. Satırlar tüm oyuncular ve
## haritadaki rakip beylikler. Her eleman:
## {"kind": HOLDER_PLAYER | HOLDER_RIVAL, "player_id": int (beylikte 0), "name": String, "color": String,
##  "vp": float, "vp_per_day": float, "regions": int, "villages": int (beylikte ailesinin yerleri), "population": int,
##  "attack": float, "defense": float}
static func standings(db: GameDb, s: GameStateData, sort_key: String = "vp") -> Array[Dictionary]:
	refresh(db, s)   # tutanlar ve paylar güncel nüfusla
	var result: Array[Dictionary] = []
	var player_rows := {}
	var context := s.player
	for p in s.players:
		s.use_player(p)
		var row := {"kind": HOLDER_PLAYER, "player_id": p.id, "name": p.name if not p.name.is_empty() else s.capital().name,
				"color": "", "civ": p.civilization, "vp": 0.0, "vp_per_day": 0.0, "regions": 0, "villages": p.villages.size(),
				"population": Titles.total_population(db, s),
				"attack": p.attack_points, "defense": p.defense_points}
		player_rows[p.id] = row
		result.append(row)
	s.use_player(context)
	var rows := {}
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		# Ana beylik ya da ana beyliği fethedilmiş (yetim) yavru köy: tally de onu kendi tarafı sayar (root_of).
		# Önceden yalnızca ana beylikler satır alıyordu; yetim köyler ZP toplayıp sıralamada görünmüyordu (QA, 2026-12-18).
		if site.is_rival() and RivalGrowth.root_of(s, site) == site:
			var row := {"kind": HOLDER_RIVAL, "player_id": 0, "name": site.name, "color": site.color, "civ": site.civ,
					"vp": 0.0, "vp_per_day": 0.0,
					"regions": 0, "population": 0, "villages": 0,
					"attack": 0.0, "defense": 0.0}
			rows[site.key()] = row
			result.append(row)
	# Beyliğin köyleri ve aldığı beylikler ana beyliğin satırına (RivalGrowth).
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival():
			var row: Dictionary = rows.get(RivalGrowth.root_of(s, site).key(), {})
			if not row.is_empty():
				row["villages"] += 1   # merkez, kurduğu köyler, aldığı beylikler (Görkem 2026-12-21: hep 1 yazıyordu)
				row["population"] += Rivals.template_population(db, site.level)
				row["attack"] += site.attack_points
				row["defense"] += site.defense_points
	# ZP köylerde ve beylik yerlerinde birikir; günlük kazanç ve bölge sayısı tutulan bölgelerdeki paylardan.
	for p in s.players:
		var row: Dictionary = player_rows[p.id]
		for v in p.villages:
			row["vp"] += v.vp
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival():
			var row: Dictionary = rows.get(RivalGrowth.root_of(s, site).key(), {})
			if not row.is_empty():
				row["vp"] += site.vp
	for region in s.regions:
		var counted := {}
		for key: String in region.shares:
			var who := member(s, key)
			var row: Dictionary = {}
			var row_id := ""
			if who is VillageState:
				var owner := s.owner_of(who as VillageState)
				row = player_rows.get(owner.id, {}) if owner != null else {}
				row_id = "p%d" % owner.id if owner != null else ""
			elif who is MapSite:
				row_id = RivalGrowth.root_of(s, who as MapSite).key()
				row = rows.get(row_id, {})
			if row.is_empty():
				continue
			row["vp_per_day"] += region.vp_per_day * region.shares[key]
			if not counted.has(row_id):
				counted[row_id] = true
				row["regions"] += 1
	sort_standings(result, sort_key)
	return result


## Satırları `sort_key`e göre azalan dizer (tam sayı kısmı eşitse oyuncu/ittifak beylikten önde).
static func sort_standings(rows: Array[Dictionary], sort_key: String) -> void:
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if floorf(float(a.get(sort_key, 0.0))) != floorf(float(b.get(sort_key, 0.0))):
			return float(a.get(sort_key, 0.0)) > float(b.get(sort_key, 0.0))
		return a["kind"] != HOLDER_RIVAL and b["kind"] == HOLDER_RIVAL)


## Takım sıralaması (tur sonu kazananı bundan; docs/TASARIM_ITTIFAK.md): her ittifak tek satır (üyelerin ZP,
## günlük ZP, bölge, nüfus, saldırı ve savunma toplamları; "members" üye kimlikleri, "alliance_id"), ittifaksız
## oyuncular ve beylikler kendi satırlarıyla. `rows`: hazır bireysel sıralama (boşsa hesaplanır).
static func team_standings(db: GameDb, s: GameStateData, sort_key: String = "vp",
		rows: Array[Dictionary] = []) -> Array[Dictionary]:
	var individual := rows if not rows.is_empty() else standings(db, s, sort_key)
	var result: Array[Dictionary] = []
	var teams := {}
	for row in individual:
		var alliance := Alliances.of(s, int(row.get("player_id", 0))) if row["kind"] == HOLDER_PLAYER else null
		if alliance == null:
			result.append(row.duplicate())
			continue
		if not teams.has(alliance.id):
			teams[alliance.id] = {"kind": HOLDER_ALLIANCE, "alliance_id": alliance.id, "player_id": 0,
					"name": "%s [%s]" % [alliance.name, alliance.tag], "color": "", "members": [], "vp": 0.0,
					"vp_per_day": 0.0, "regions": 0, "population": 0, "attack": 0.0, "defense": 0.0}
			result.append(teams[alliance.id])
		var team: Dictionary = teams[alliance.id]
		for key: String in ["vp", "vp_per_day", "population", "attack", "defense"]:
			team[key] += row.get(key, 0)
		(team["members"] as Array).append(int(row["player_id"]))
	# Bölge sütunu takımın tuttuğu bölgeler (üyelerinkini toplamak aynı bölgeyi her üye için ayrı sayıyordu).
	for alliance_id: int in teams:
		var held := 0
		for region in s.regions:
			if region.holder == "%s%d" % [SIDE_ALLIANCE, alliance_id]:
				held += 1
		teams[alliance_id]["regions"] = held
	sort_standings(result, sort_key)
	return result


## Takım satırı bağlam oyuncusunun mu (kendi satırı veya üyesi olduğu ittifakın satırı).
static func is_own_team(s: GameStateData, row: Dictionary) -> bool:
	if row["kind"] == HOLDER_ALLIANCE:
		return s.player.id in (row.get("members", []) as Array).map(func(m: Variant) -> int: return int(m))
	return is_own_row(s, row)


## Bağlam oyuncusunun takımının `sort_key` sıralamasındaki yeri (1'den başlar).
static func team_rank(s: GameStateData, rows: Array[Dictionary], sort_key: String) -> int:
	var sorted := rows.duplicate()
	sort_standings(sorted, sort_key)
	for i in sorted.size():
		if is_own_team(s, sorted[i]):
			return i + 1
	return sorted.size()


## Bitmiş turun kazanan satırı (takım sonucu varsa ondan; yoksa bireysel); tur bitmediyse boş.
static func winner_row(s: GameStateData) -> Dictionary:
	var rows := s.round_teams if not s.round_teams.is_empty() else s.round_result
	return rows[0] if s.round_over and not rows.is_empty() else {}


## Oyuncunun (`player_id`; 0 = ilk oyuncu satırı) `sort_key` sıralamasındaki yeri (1'den başlar).
static func player_rank(rows: Array[Dictionary], sort_key: String, player_id: int = 0) -> int:
	var sorted := rows.duplicate()
	sort_standings(sorted, sort_key)
	for i in sorted.size():
		if sorted[i]["kind"] == HOLDER_PLAYER and (player_id == 0 or int(sorted[i].get("player_id", 0)) == player_id):
			return i + 1
	return sorted.size()


## Satır bağlam oyuncusunun mu (eski tur sonuçlarında player_id yok: oyuncu satırı onundur).
static func is_own_row(s: GameStateData, row: Dictionary) -> bool:
	return row["kind"] == HOLDER_PLAYER and int(row.get("player_id", s.player.id)) == s.player.id


## Turu bitirir: ZP donar, sıralama saklanır. Dönen: sıralama (ZP'ye göre).
## Tur bitince eşkıya baskınları (her oyuncu) ve rakip saldırıları kapanır; yoldaki ordular geri döner
## (Görkem'in isteği, 2026-12-11). Ayarlardan yeniden açılamaz (`round_over`).
static func end_hostilities(db: GameDb, s: GameStateData, t: float) -> void:
	var context := s.player
	for p in s.players:
		s.use_player(p)
		Raids.set_enabled(db, s, false, t)
	s.use_player(context)
	Rivals.set_attacks_enabled(db, s, false, t)


## Tur gerçekten bitti mi (sonucu var): oyun biter, dünya durur (Görkem'in kararı, 2026-12-13; önceden "oyun serbest
## devam eder"di). Testlerdeki `round_over` = tur kapalı durumunda sonuç yoktur, dünya işlemeye devam eder.
static func is_finished(s: GameStateData) -> bool:
	return s.round_over and not s.round_result.is_empty()


static func finish(db: GameDb, s: GameStateData) -> Array[Dictionary]:
	s.round_over = true
	s.round_result = standings(db, s)
	s.round_teams = team_standings(db, s, "vp", s.round_result)
	return s.round_result


## Bağlam oyuncusu turu kazandı mı (bitmiş turda).
## İttifak üyeleri birlikte kazanır (takım sonucu).
static func player_won(s: GameStateData) -> bool:
	var winner := winner_row(s)
	return not winner.is_empty() and is_own_team(s, winner)
