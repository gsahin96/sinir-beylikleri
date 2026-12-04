class_name Victory
extends RefCounted
## Bölgeler, Zafer Puanı (ZP) ve tur (oyun planı adım 2; kurallar data/victory.json). Saf fonksiyonlar.
##   Bölge merkezleri rakip beyliklerin kareleridir (beylik ortaya çıkınca bölgesi kurulur: ensure_regions);
##   her kare en yakın merkezin bölgesidir (region_at; eşitlikte bölge sırası). Merkezi tutan (beylik — tabi
##   olsa da — veya onu fetheden oyuncunun köyü) günde vp_per_day ZP biriktirir; ZP bölgede (merkezde) durur,
##   böylece fetihte kendiliğinden el değiştirir. Oyuncunun ZP'si = köylerinin tuttuğu merkezlerin toplamı.
##   Tur round_days oyun günü sürer (s.round_elapsed_days; hız değişse de oyun günüyle sayılır). Bitişi
##   Simulation olayıdır (EVENT_ROUND_END): ZP donar, sonuç (sıralama) s.round_result'ta saklanır.

const HOLDER_PLAYER := "player"
const HOLDER_RIVAL := "rival"
const SECONDS_PER_DAY := 86400.0


## Bölgesi olmayan rakip beyliklere bölge kurar (günlük ZP = vp_per_day_per_level × başlangıç seviyesi;
## eski kayıtlarda o anki seviye, başlangıç aralığına sınırlanır).
static func ensure_regions(db: GameDb, s: GameStateData) -> void:
	var used := {}
	var next_id := 1
	for region in s.regions:
		used[region.key()] = true
		next_id = maxi(next_id, region.id + 1)
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if not site.is_rival() or used.has(site.key()):
			continue
		var region := Region.new()
		region.id = next_id
		next_id += 1
		region.x = site.x
		region.y = site.y
		region.name = site.name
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


## Merkezi tutan: oyuncunun köyü (VillageState), beylik (MapSite) veya kimse (null).
static func holder(s: GameStateData, region: Region) -> Object:
	var village := s.village_at(region.x, region.y)
	if village != null:
		return village
	var site := s.site_at(region.x, region.y)
	return site if site != null and site.is_rival() else null


static func is_player_held(s: GameStateData, region: Region) -> bool:
	return holder(s, region) is VillageState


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


## Güncel sıralama (ZP'ye göre azalan). Her eleman:
## {"kind": HOLDER_PLAYER | HOLDER_RIVAL, "name": String, "color": String, "vp": float, "vp_per_day": float,
##  "regions": int}
static func standings(s: GameStateData) -> Array[Dictionary]:
	var player := {"kind": HOLDER_PLAYER, "name": s.capital().name, "color": "", "vp": 0.0, "vp_per_day": 0.0,
			"regions": 0}
	var result: Array[Dictionary] = [player]
	for region in s.regions:
		var h := holder(s, region)
		if h is VillageState:
			player["vp"] += region.vp
			player["vp_per_day"] += region.vp_per_day
			player["regions"] += 1
		elif h is MapSite:
			var site: MapSite = h
			result.append({"kind": HOLDER_RIVAL, "name": site.name, "color": site.color, "vp": region.vp,
					"vp_per_day": region.vp_per_day, "regions": 1})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if floorf(a["vp"]) != floorf(b["vp"]):
			return a["vp"] > b["vp"]
		return a["kind"] == HOLDER_PLAYER and b["kind"] != HOLDER_PLAYER)
	return result


## Turu bitirir: ZP donar, sıralama saklanır. Dönen: sıralama.
static func finish(s: GameStateData) -> Array[Dictionary]:
	s.round_over = true
	s.round_result = standings(s)
	return s.round_result


## Oyuncu turu kazandı mı (bitmiş turda; eşitlikte oyuncu önde sayılır).
static func player_won(s: GameStateData) -> bool:
	return s.round_over and not s.round_result.is_empty() and s.round_result[0]["kind"] == HOLDER_PLAYER
