class_name GameStateData
extends RefCounted
## Oyunun tüm durumu (tek köy). Saf veridir: kurallar Economy, Construction, Training ve Simulation'da,
## kayda çevirme SaveCodec'te durur. Tüm zamanlar Unix zaman damgasıdır (saniye).

const SLOT_FIELD := "field"
const SLOT_VILLAGE := "village"
const SLOTS: Array[String] = [SLOT_FIELD, SLOT_VILLAGE]

## Harita üretimi için tohum (arazi her açılışta bundan yeniden hesaplanır).
var map_seed: int = 0
## Oyun hızı çarpanı.
var speed: int = 1
## Simülasyonun en son ilerletildiği an.
var last: float = 0.0
var village_name: String = ""
## Kaynak kimliği → miktar (üretim kesirli biriktiği için float).
var resources: Dictionary[String, float] = {}
## Alan sırası → seviye (data/fields.json › layout ile aynı uzunlukta).
var field_levels: Array[int] = []
## Bina kimliği → seviye (tüm binalar, inşa edilmemişler 0).
var building_levels: Dictionary[String, int] = {}
## Kuyruk yuvası (SLOT_FIELD / SLOT_VILLAGE) → iş. Boş yuva sözlükte bulunmaz.
var queue: Dictionary[String, ConstructionJob] = {}
## Köydeki birlikler: oyuncu birimi → adet (tüm oyuncu birimleri, olmayanlar 0).
var troops: Dictionary[String, int] = {}
## Eğitim siparişleri (her eğitim binasının sırası dizideki sırasıdır; bkz. Training).
var training_queue: Array[TrainingBatch] = []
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
## Haritadaki maceralar, bir sonrakinin çıkış anı (0: kapalı, yalnızca testlerde) ve rastgele üreteç durumu.
var adventures: Array[Adventure] = []
var adventure_next: float = 0.0
var adventure_rng: int = 0
## Vali atandı mı; valinin sırası (her yuvanın sırası dizideki sırasıdır; bkz. Governor).
var governor: bool = false
var plan: Array[PlanItem] = []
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
## Rakip saldırıları: açık mı, köye yürüyen rakip orduları (Expedition.TYPE_RIVAL_ATTACK), aralıklar için
## rastgele üreteç durumu.
var rival_attacks_enabled: bool = true
var rival_attacks: Array[Expedition] = []
var rival_rng: int = 0
## Açlık sayacı: karşılanamayan tahıl açığı (bkz. balance.starvation_deficit_per_desertion).
var starvation: float = 0.0
## Ödülü alınmış görevler: görev kimliği → true.
var quests_claimed: Dictionary[String, bool] = {}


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
	s.village_name = db.balance.start_village_name
	for res_id in db.resource_ids:
		s.resources[res_id] = float(db.balance.start_resources[res_id])
	for i in db.fields.layout.size():
		s.field_levels.append(db.balance.start_field_level)
	for building_id in db.building_ids:
		s.building_levels[building_id] = db.balance.start_building_levels.get(building_id, 0)
	for unit_id in db.unit_ids:
		s.troops[unit_id] = 0
		s.unit_levels[unit_id] = 0
	s.sites = World.generate_sites(db, p_map_seed, now)
	s.rival_attacks_enabled = db.rivals.attacks_enabled_by_default
	s.rival_rng = (p_map_seed * 6007 + 29) & SeededRandom.MASK
	Rivals.ensure(db, s, now)
	s.hero_name = db.hero.name
	s.hero_health = db.hero.max_health
	s.hero_defends = db.hero.defends_raids_by_default
	s.adventure_next = now + Adventures.interval_sec(db, s)
	s.adventure_rng = adventure_seed(p_map_seed)
	s.raid_enabled = db.raids.enabled_by_default
	s.raid_next = now + db.raids.first_after_minutes * 60.0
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
	var queue_dict := {}
	for slot: String in queue:
		queue_dict[slot] = queue[slot].to_dict()
	var training := []
	for batch in training_queue:
		training.append(batch.to_dict())
	var sites_dict := {}
	for k: String in sites:
		sites_dict[k] = sites[k].to_dict()
	var moves_list := []
	for move in moves:
		moves_list.append(move.to_dict())
	var plan_list := []
	for item in plan:
		plan_list.append(item.to_dict())
	var adventure_list := []
	for a in adventures:
		adventure_list.append(a.to_dict())
	var armies := []
	for army in rival_attacks:
		armies.append(army.to_dict())
	return {
		"map_seed": map_seed,
		"speed": speed,
		"last": last,
		"village_name": village_name,
		"resources": resources.duplicate(),
		"field_levels": field_levels.duplicate(),
		"building_levels": building_levels.duplicate(),
		"queue": queue_dict,
		"troops": troops.duplicate(),
		"training_queue": training,
		"unit_levels": unit_levels.duplicate(),
		"research": research.to_dict() if research != null else null,
		"governor": {"appointed": governor, "plan": plan_list},
		"hero": {
			"name": hero_name, "xp": hero_xp, "points": hero_points.duplicate(), "health": hero_health,
			"dead": hero_dead, "revive_start": hero_revive_start, "revive_end": hero_revive_end,
			"revive_cost": hero_revive_cost.duplicate(), "defends": hero_defends,
		},
		"adventures": {"list": adventure_list, "next": adventure_next, "rng": adventure_rng},
		"sites": sites_dict,
		"moves": moves_list,
		"reports": reports.duplicate(true),
		"flags": flags.duplicate(),
		"next_id": next_id,
		"raid": {"enabled": raid_enabled, "next": raid_next, "count": raid_count, "rng": raid_rng},
		"rival_attacks": {"enabled": rival_attacks_enabled, "armies": armies, "rng": rival_rng},
		"starvation": starvation,
		"quests_claimed": quests_claimed.duplicate(),
	}
