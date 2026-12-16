class_name Victory
extends RefCounted
## Bölgeler, Zafer Puanı (ZP) ve tur (oyun planı adım 2; kurallar data/victory.json). Saf fonksiyonlar.
##   Bölge merkezleri rakip beyliklerin kareleridir (beylik ortaya çıkınca bölgesi kurulur: ensure_regions);
##   her kare en yakın merkezin bölgesidir (region_at; eşitlikte bölge sırası). Merkezi tutan (beylik — tabi
##   olsa da — veya onu fetheden oyuncunun köyü) günde vp_per_day ZP biriktirir; ZP bölgede (merkezde) durur,
##   böylece fetihte kendiliğinden el değiştirir. Oyuncunun ZP'si = köylerinin tuttuğu merkezlerin toplamı.
##   Tur round_days oyun günü sürer (s.round_elapsed_days; hız değişse de oyun günüyle sayılır). Bitişi
##   Simulation olayıdır (EVENT_ROUND_END): ZP donar, sonuç (sıralama) s.round_result'ta saklanır.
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


## Merkezi tutan: bir oyuncunun köyü (VillageState; hangi oyuncu olursa olsun), beylik (MapSite) veya kimse (null).
static func holder(s: GameStateData, region: Region) -> Object:
	var village := s.any_village_at(region.x, region.y)
	if village != null:
		return village
	var site := s.site_at(region.x, region.y)
	return site if site != null and site.is_rival() else null


## Merkezi bağlam oyuncusunun bir köyü mü tutuyor.
static func is_player_held(s: GameStateData, region: Region) -> bool:
	var h := holder(s, region)
	return h is VillageState and s.owner_of(h as VillageState) == s.player


## Oyuncunun ZP'si (tüm köyleri).
static func player_vp(s: GameStateData) -> float:
	var total := 0.0
	for region in s.regions:
		if is_player_held(s, region):
			total += region.vp
	return total


## Köyün tuttuğu merkezlerin ZP'si.
static func village_vp(s: GameStateData, village: VillageState) -> float:
	var total := 0.0
	for region in s.regions:
		if region.x == village.x and region.y == village.y:
			total += region.vp
	return total


## Oyuncunun günlük ZP kazancı (oyun günü).
static func player_vp_per_day(s: GameStateData) -> float:
	var total := 0.0
	for region in s.regions:
		if is_player_held(s, region):
			total += region.vp_per_day
	return total


## Turun kalan oyun günü (bittiyse 0).
static func days_left(db: GameDb, s: GameStateData) -> float:
	return 0.0 if s.round_over else maxf(0.0, db.victory.round_days - s.round_elapsed_days)


## Tur bitişinin anı (gerçek saniye); bittiyse INF.
static func end_time(db: GameDb, s: GameStateData) -> float:
	if s.round_over:
		return INF
	return s.last + days_left(db, s) * SECONDS_PER_DAY / maxf(s.speed, 0.001)


## `dt` gerçek saniye ilerler: tur süresi ve merkezlerin ZP'si (tur bitimini aşmadan).
static func accumulate(db: GameDb, s: GameStateData, dt: float) -> void:
	if s.round_over or dt <= 0.0:
		return
	var days := minf(dt * s.speed / SECONDS_PER_DAY, days_left(db, s))
	s.round_elapsed_days += days
	for region in s.regions:
		if holder(s, region) != null:
			region.vp += region.vp_per_day * days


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
## haritadaki rakip beylikler (tabi olanlar dahil). Her eleman:
## {"kind": HOLDER_PLAYER | HOLDER_RIVAL, "player_id": int (beylikte 0), "name": String, "color": String,
##  "vp": float, "vp_per_day": float, "regions": int, "population": int, "attack": float, "defense": float}
static func standings(db: GameDb, s: GameStateData, sort_key: String = "vp") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var player_rows := {}
	var context := s.player
	for p in s.players:
		s.use_player(p)
		var row := {"kind": HOLDER_PLAYER, "player_id": p.id, "name": p.name if not p.name.is_empty() else s.capital().name,
				"color": "", "civ": p.civilization, "vp": 0.0, "vp_per_day": 0.0, "regions": 0, "population": Titles.total_population(db, s),
				"attack": p.attack_points, "defense": p.defense_points}
		player_rows[p.id] = row
		result.append(row)
	s.use_player(context)
	var rows := {}
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if RivalGrowth.is_root(site):
			var row := {"kind": HOLDER_RIVAL, "player_id": 0, "name": site.name, "color": site.color, "civ": site.civ,
					"vp": 0.0, "vp_per_day": 0.0,
					"regions": 0, "population": 0,
					"attack": 0.0, "defense": 0.0}
			rows[site.key()] = row
			result.append(row)
	# Beyliğin köyleri ve aldığı beylikler ana beyliğin satırına (RivalGrowth).
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival():
			var row: Dictionary = rows.get(RivalGrowth.root_of(s, site).key(), {})
			if not row.is_empty():
				row["population"] += Rivals.template_population(db, site.level)
				row["attack"] += site.attack_points
				row["defense"] += site.defense_points
	for region in s.regions:
		var h := holder(s, region)
		var owner := s.owner_of(h as VillageState) if h is VillageState else null
		var row: Dictionary = {}
		if owner != null:
			row = player_rows.get(owner.id, {})
		elif h is MapSite:
			row = rows.get(RivalGrowth.root_of(s, h as MapSite).key(), {})
		if row.is_empty():
			continue
		row["vp"] += region.vp
		row["vp_per_day"] += region.vp_per_day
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
		for key: String in ["vp", "vp_per_day", "regions", "population", "attack", "defense"]:
			team[key] += row.get(key, 0)
		(team["members"] as Array).append(int(row["player_id"]))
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
