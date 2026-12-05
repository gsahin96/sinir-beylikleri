class_name GameStateData
extends RefCounted
## Oyunun tüm durumu. Saf veridir: kurallar Economy, Construction, Training ve Simulation'da,
## kayda çevirme SaveCodec'te durur. Tüm zamanlar Unix zaman damgasıdır (saniye).
## Birden çok köy: köye ait durum `villages`'taki VillageState'lerdedir. Kurallar "bağlam köyü" (`village`)
## üzerinde çalışır: village_name, resources, field_levels, building_levels, queue, troops, training_queue,
## governor, plan, starvation erişimleri bağlam köyüne yönlenir. Bağlamı yalnızca Simulation (her köyün
## olaylarını işlerken) ve komut katmanı (GameState, etkin köy) değiştirir; birden çok köyü ilgilendiren
## kurallar `villages` üzerinde açıkça döner.

const SLOT_FIELD := "field"
const SLOT_VILLAGE := "village"
const SLOTS: Array[String] = [SLOT_FIELD, SLOT_VILLAGE]

## Harita üretimi için tohum (arazi her açılışta bundan yeniden hesaplanır).
var map_seed: int = 0
## Oyun hızı çarpanı.
var speed: int = 1
## Simülasyonun en son ilerletildiği an.
var last: float = 0.0
## Oyuncunun köyleri (en az bir; biri başkent) ve kuralların üzerinde çalıştığı köy (bağlam).
var villages: Array[VillageState] = []
var village: VillageState = null
## Oyuncunun baktığı köyün kimliği (arayüz; kayıtta tutulur, açılışta bağlam bu köy olur; 0 = başkent).
var active_village: int = 0

# --- Bağlam köyüne yönlenen alanlar (ayrıntı VillageState'te) ---
var village_name: String:
	get:
		return village.name
	set(value):
		village.name = value
var resources: Dictionary[String, float]:
	get:
		return village.resources
	set(value):
		village.resources = value
var field_levels: Array[int]:
	get:
		return village.field_levels
	set(value):
		village.field_levels = value
var building_levels: Dictionary[String, int]:
	get:
		return village.building_levels
	set(value):
		village.building_levels = value
var queue: Dictionary[String, ConstructionJob]:
	get:
		return village.queue
	set(value):
		village.queue = value
var troops: Dictionary[String, int]:
	get:
		return village.troops
	set(value):
		village.troops = value
var training_queue: Array[TrainingBatch]:
	get:
		return village.training_queue
	set(value):
		village.training_queue = value
var governor: bool:
	get:
		return village.governor
	set(value):
		village.governor = value
var plan: Array[PlanItem]:
	get:
		return village.plan
	set(value):
		village.plan = value
var starvation: float:
	get:
		return village.starvation
	set(value):
		village.starvation = value
## Birlik donanım seviyeleri: oyuncu birimi → seviye (tüm oyuncu birimleri, 0 başlar).
var unit_levels: Dictionary[String, int] = {}
## Süren donanım araştırması (yoksa null).
var research: ResearchJob = null
## Kahraman (bkz. Hero): ad, toplam deneyim, dağıtılan puanlar (puan türü → adet), can, ölü mü,
## diriltme (bitiş 0 ise diriltme yok) ve diriltme için ödenen bedel. Seferdeyken Expedition.hero true.
var hero_name: String = ""
var hero_xp: float = 0.0
var hero_points: Dictionary[String, int] = {}
var hero_health: float = 0.0
var hero_dead: bool = false
var hero_revive_start: float = 0.0
var hero_revive_end: float = 0.0
var hero_revive_cost: Dictionary[String, int] = {}
## Kahraman baskınlarda köyü savunsun mu (kapalıyken saklanır).
var hero_defends: bool = false
## Kahramanın bulunduğu köyün kimliği (0 = başkent). Seferdeyken de "evi" bu köydür.
var hero_village: int = 0
## Haritadaki maceralar, bir sonrakinin çıkış anı (0: kapalı, yalnızca testlerde) ve rastgele üreteç durumu.
var adventures: Array[Adventure] = []
var adventure_next: float = 0.0
var adventure_rng: int = 0
## Haritadaki obalar ve vahalar: "x,y" → yer.
var sites: Dictionary[String, MapSite] = {}
## Yoldaki seferler (gidiş ve dönüş).
var moves: Array[Expedition] = []
## Raporlar, yeniler başta. Her biri sözlük (bkz. Expeditions.make_report).
var reports: Array[Dictionary] = []
## Görevler için kalıcı işaretler ("scouted": keşif raporu alındı, "camp_won": oba yağmalandı).
var flags: Dictionary[String, bool] = {}
## Sefer ve rapor kimlikleri için sayaç.
var next_id: int = 1
## Eşkıya baskınları: açık mı, sıradaki baskının anı (gerçek zaman), şimdiye kadarki sayı,
## aralıklar için rastgele üreteç durumu.
var raid_enabled: bool = true
var raid_next: float = 0.0
var raid_count: int = 0
var raid_rng: int = 0
## Sıradaki baskının hedef köyü (kimlik; 0 = başkent). Baskın zamanlanırken nüfusla ağırlıklı seçilir.
var raid_target: int = 0
## Rakip saldırıları: açık mı, köye yürüyen rakip orduları (Expedition.TYPE_RIVAL_ATTACK), aralıklar için
## rastgele üreteç durumu.
var rival_attacks_enabled: bool = true
var rival_attacks: Array[Expedition] = []
var rival_rng: int = 0
## Ödülü alınmış görevler: görev kimliği → true.
var quests_claimed: Dictionary[String, bool] = {}
## Bölgeler ve tur (bkz. Victory): bölgeler, turun geçen oyun günü, bitti mi, bitişteki sıralama.
var regions: Array[Region] = []
var round_elapsed_days: float = 0.0
var round_over: bool = false
var round_result: Array[Dictionary] = []
## Unvanın sırası (titles.json; yalnızca yükselir, bkz. Titles).
var title_rank: int = 0
## Oyuncunun savaş puanları (sıralama; bkz. Victory.battle_points).
var attack_points: float = 0.0
var defense_points: float = 0.0
## Rehber kartı gizlendi mi (arayüz tercihi; kayıtta).
var guide_hidden: bool = false
## "Nasıl oynanır" sayfası görüldü mü (ilk yeni oyunda bir kez kendiliğinden açılır).
var help_seen: bool = false


## Bağlam köyünü `v` yapar; öncekini döndürür (geri koymak için).
func use_village(v: VillageState) -> VillageState:
	var previous := village
	village = v
	return previous


## Başkent (her zaman vardır).
func capital() -> VillageState:
	for v in villages:
		if v.capital:
			return v
	return villages[0]


func village_by_id(village_id: int) -> VillageState:
	for v in villages:
		if v.id == village_id:
			return v
	return null


## Kimliğe göre köy; 0 veya bilinmeyen kimlik başkent (eski kayıtlar, silinmiş köy).
func village_or_capital(village_id: int) -> VillageState:
	var v := village_by_id(village_id)
	return v if v != null else capital()


## Karedeki oyuncu köyü (yoksa null).
func village_at(x: int, y: int) -> VillageState:
	for v in villages:
		if v.x == x and v.y == y:
			return v
	return null


## Kahramanın köyü.
func hero_home_village() -> VillageState:
	return village_or_capital(hero_village)


func building_level(building_id: String) -> int:
	return building_levels.get(building_id, 0)


func job_in(slot: String) -> ConstructionJob:
	return queue.get(slot, null)


## Verideki başlangıç ayarlarıyla yeni bir oyun kurar.
static func create_new(db: GameDb, now: float, p_map_seed: int) -> GameStateData:
	var s := GameStateData.new()
	s.map_seed = p_map_seed
	s.speed = db.balance.default_speed
	s.last = now
	var first := VillageState.create(db, 1, 0, 0, true)
	s.villages = [first]
	s.village = first
	s.hero_village = first.id
	s.raid_target = first.id
	for unit_id in db.unit_ids:
		s.unit_levels[unit_id] = 0
	s.sites = World.generate_sites(db, p_map_seed, now)
	s.rival_attacks_enabled = db.rivals.attacks_enabled_by_default
	s.rival_rng = (p_map_seed * 6007 + 29) & SeededRandom.MASK
	Rivals.ensure(db, s, now)
	Victory.ensure_regions(db, s)
	s.hero_name = db.hero.name
	s.hero_health = db.hero.max_health
	s.hero_defends = db.hero.defends_raids_by_default
	s.adventure_next = now + Adventures.interval_sec(db, s)
	s.adventure_rng = adventure_seed(p_map_seed)
	s.raid_enabled = db.raids.enabled_by_default
	s.raid_next = now + Raids.first_delay(db, s)
	s.raid_rng = (p_map_seed * 7919 + 17) & SeededRandom.MASK
	return s


## Macera üretecinin tohumdan başlangıç durumu.
static func adventure_seed(p_map_seed: int) -> int:
	return (p_map_seed * 104729 + 31) & SeededRandom.MASK


func site_at(x: int, y: int) -> MapSite:
	return sites.get(MapSite.key_of(x, y), null)


func take_id() -> int:
	next_id += 1
	return next_id - 1


func to_dict() -> Dictionary:
	var village_list := []
	for v in villages:
		village_list.append(v.to_dict())
	var sites_dict := {}
	for k: String in sites:
		sites_dict[k] = sites[k].to_dict()
	var moves_list := []
	for move in moves:
		moves_list.append(move.to_dict())
	var adventure_list := []
	for a in adventures:
		adventure_list.append(a.to_dict())
	var armies := []
	for army in rival_attacks:
		armies.append(army.to_dict())
	var region_list := []
	for region in regions:
		region_list.append(region.to_dict())
	return {
		"map_seed": map_seed,
		"speed": speed,
		"last": last,
		"villages": village_list,
		"active_village": active_village,
		"unit_levels": unit_levels.duplicate(),
		"research": research.to_dict() if research != null else null,
		"hero": {
			"name": hero_name, "xp": hero_xp, "points": hero_points.duplicate(), "health": hero_health,
			"dead": hero_dead, "revive_start": hero_revive_start, "revive_end": hero_revive_end,
			"revive_cost": hero_revive_cost.duplicate(), "defends": hero_defends, "village": hero_village,
		},
		"adventures": {"list": adventure_list, "next": adventure_next, "rng": adventure_rng},
		"sites": sites_dict,
		"moves": moves_list,
		"reports": reports.duplicate(true),
		"flags": flags.duplicate(),
		"next_id": next_id,
		"raid": {"enabled": raid_enabled, "next": raid_next, "count": raid_count, "rng": raid_rng, "target": raid_target},
		"rival_attacks": {"enabled": rival_attacks_enabled, "armies": armies, "rng": rival_rng},
		"quests_claimed": quests_claimed.duplicate(),
		"regions": region_list,
		"round": {"elapsed_days": round_elapsed_days, "over": round_over, "result": round_result.duplicate(true)},
		"title_rank": title_rank,
		"battle_points": {"attack": attack_points, "defense": defense_points},
		"guide": {"hidden": guide_hidden, "help_seen": help_seen},
	}
