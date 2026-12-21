class_name GameStateData
extends RefCounted
## Oyunun tüm durumu. Saf veridir: kurallar Economy, Construction, Training ve Simulation'da,
## kayda çevirme SaveCodec'te durur. Tüm zamanlar Unix zaman damgasıdır (saniye).
## Birden çok köy: köye ait durum `villages`'taki VillageState'lerdedir. Kurallar "bağlam köyü" (`village`)
## üzerinde çalışır: village_name, resources, field_levels, building_levels, queue, troops, training_queue,
## governor, plan, starvation erişimleri bağlam köyüne yönlenir. Bağlamı yalnızca Simulation (her köyün
## olaylarını işlerken) ve komut katmanı (GameState, etkin köy) değiştirir; birden çok köyü ilgilendiren
## kurallar `villages` üzerinde açıkça döner.
## Çok oyunculu (docs/TASARIM_COK_OYUNCULU.md): oyuncuya ait durum `players`'taki PlayerState'lerdedir; köyler,
## kahraman, seferler, raporlar, baskınlar, görevler, unvan… erişimleri "bağlam oyuncusuna" (`player`) yönlenir
## (`villages` ve `village` dahil: bağlam köyü bağlam oyuncusunun köyüdür). Bağlam oyuncusunu yalnızca Simulation,
## komut katmanı ve bir olayı belirli oyuncuda çözen çekirdek yardımcılar değiştirip geri koyar (`use_player`).
## Dünyaya ait olanlar (harita, yerler, bölgeler, tur, rakip orduları, kimlik sayacı) burada doğrudan durur.

const SLOT_FIELD := "field"
const SLOT_VILLAGE := "village"
const SLOTS: Array[String] = [SLOT_FIELD, SLOT_VILLAGE]
## Dünya kipi: tek oyunculu (15×15, başkent ortada) veya çok oyunculu (world.json › multiplayer: büyük harita,
## başkentler doğma halkasında). Dünya kurulurken seçilir, kayıtta durur.
const MODE_SINGLE := "single"
const MODE_MULTIPLAYER := "multiplayer"

var mode: String = MODE_SINGLE
## Haritanın kenar uzunluğu (kare; world.json › map_sizes). World.radius bundan hesaplanır.
var map_size: int = 15
## Takım modu (data/teams.json; yalnızca çok oyunculu, kurulurken seçilir, değişmez; bkz. Alliances).
var team_mode: String = TeamsDef.FFA
## YZ oyuncuların zorluğu (bots.json › difficulties; kurucu lobide seçer; "" = varsayılan). Bkz. Bots.production_factor.
var bot_difficulty: String = ""
## Tek oyunculu kaydın saat kayması (saniye; GameClock.offset): kayıtlı oyunlar arasında geçince oynanmayan oyun
## dondurulur, dönünce aradaki süre bundan düşülür (SaveSystem). Sunucu ve yeni oyun 0.
var clock_offset: float = 0.0
## Oyun durdurulduysa durduğu an (oyun saati); 0 = akıyor (bkz. Pause).
var paused_at: float = 0.0
## Çevrimiçi dünyanın kurucusu (oyunu durdurabilen oyuncu; 0 = bilinmiyor, Pause.host_id ilk insan oyuncuyu alır).
var host_player: int = 0
## Oyuncu bu oyunu kendisi kurdu ("Yeni oyun"): henüz hiç oynanmamış olsa da arkadaki kendiliğinden kurulmuş boş oyun
## sayılmaz, kapanınca Kayıtlı Oyunlar'a kalkar (Görkem, 2026-12-13; GameState.is_fresh_state). Eski kayıtlarda yok.
var player_started := false
## İstemcinin sunucu görüntüsünden kurduğu kopya mı (kayda yazılmaz). Yerel tahminde başka oyuncuların gizli
## verisi yoktur; oyuncular arası savaş burada çözülmez (Pvp.arrive).
var remote := false
## İstemcide: sunucu görüntüsündeki, bağlam oyuncusunun köylerine yürüyen başka oyuncu saldırıları (Pvp.incoming;
## kayda yazılmaz, yalnızca görüntüde "incoming").
var incoming_view: Array[Dictionary] = []
## İstemcide: sunucu görüntüsündeki takım arkadaşlarının raporları (TeamReports; kayda yazılmaz).
var team_reports_view: Array[Dictionary] = []
## Harita üretimi için tohum (arazi her açılışta bundan yeniden hesaplanır).
var map_seed: int = 0
## Oyun hızı çarpanı.
var speed: int = 1
## Simülasyonun en son ilerletildiği an.
var last: float = 0.0


# --- Oyuncular ve bağlam oyuncu (çok oyunculu tasarım §4) ---
## Dünyadaki oyuncular (tek oyunculuda bir) ve kuralların üzerinde çalıştığı oyuncu (bağlam).
var players: Array[PlayerState] = []
var player: PlayerState = null

# --- Bağlam oyuncusuna yönlenen alanlar (ayrıntı PlayerState'te) ---
var villages: Array[VillageState]:
	get:
		return player.villages
	set(value):
		player.villages = value
var village: VillageState:
	get:
		return player.village
	set(value):
		player.village = value
var active_village: int:
	get:
		return player.active_village
	set(value):
		player.active_village = value
var civilization: String:
	get:
		return player.civilization
	set(value):
		player.civilization = value
var unit_levels: Dictionary[String, int]:
	get:
		return player.unit_levels
	set(value):
		player.unit_levels = value
var research: ResearchJob:
	get:
		return player.research
	set(value):
		player.research = value
var tree_levels: Dictionary[String, int]:
	get:
		return player.tree_levels
	set(value):
		player.tree_levels = value
var rulers: Array[String]:
	get:
		return player.rulers
	set(value):
		player.rulers = value
var ruler_job: RulerJob:
	get:
		return player.ruler_job
	set(value):
		player.ruler_job = value
var tree_job: TreeJob:
	get:
		return player.tree_job
	set(value):
		player.tree_job = value
var hero_name: String:
	get:
		return player.hero_name
	set(value):
		player.hero_name = value
var hero_xp: float:
	get:
		return player.hero_xp
	set(value):
		player.hero_xp = value
var hero_points: Dictionary[String, int]:
	get:
		return player.hero_points
	set(value):
		player.hero_points = value
var hero_health: float:
	get:
		return player.hero_health
	set(value):
		player.hero_health = value
var hero_dead: bool:
	get:
		return player.hero_dead
	set(value):
		player.hero_dead = value
var hero_deaths: int:
	get:
		return player.hero_deaths
	set(value):
		player.hero_deaths = value
var hero_revive_start: float:
	get:
		return player.hero_revive_start
	set(value):
		player.hero_revive_start = value
var hero_revive_end: float:
	get:
		return player.hero_revive_end
	set(value):
		player.hero_revive_end = value
var hero_revive_cost: Dictionary[String, int]:
	get:
		return player.hero_revive_cost
	set(value):
		player.hero_revive_cost = value
var hero_defends: bool:
	get:
		return player.hero_defends
	set(value):
		player.hero_defends = value
var market_pressure: Dictionary[String, Dictionary]:
	get:
		return player.market_pressure
	set(value):
		player.market_pressure = value
var adventure_queue: Array[int]:
	get:
		return player.adventure_queue
	set(value):
		player.adventure_queue = value
var hero_items: Array[String]:
	get:
		return player.hero_items
	set(value):
		player.hero_items = value
var hero_equipped: Dictionary[String, String]:
	get:
		return player.hero_equipped
	set(value):
		player.hero_equipped = value
var hero_item_rng: int:
	get:
		return player.hero_item_rng
	set(value):
		player.hero_item_rng = value
var gold: float:
	get:
		return player.gold
	set(value):
		player.gold = value
var hero_scrolls: Array[int]:
	get:
		return player.hero_scrolls
	set(value):
		player.hero_scrolls = value
var hero_foods: Dictionary[String, int]:
	get:
		return player.hero_foods
	set(value):
		player.hero_foods = value
var hero_revives: int:
	get:
		return player.hero_revives
	set(value):
		player.hero_revives = value
var hero_resets: int:
	get:
		return player.hero_resets
	set(value):
		player.hero_resets = value
var hero_village: int:
	get:
		return player.hero_village
	set(value):
		player.hero_village = value
var adventures: Array[Adventure]:
	get:
		return player.adventures
	set(value):
		player.adventures = value
var adventure_next: float:
	get:
		return player.adventure_next
	set(value):
		player.adventure_next = value
var adventure_rng: int:
	get:
		return player.adventure_rng
	set(value):
		player.adventure_rng = value
var moves: Array[Expedition]:
	get:
		return player.moves
	set(value):
		player.moves = value
var reports: Array[Dictionary]:
	get:
		return player.reports
	set(value):
		player.reports = value
var flags: Dictionary[String, bool]:
	get:
		return player.flags
	set(value):
		player.flags = value
var counters: Dictionary[String, int]:
	get:
		return player.counters
	set(value):
		player.counters = value
var raid_enabled: bool:
	get:
		return player.raid_enabled
	set(value):
		player.raid_enabled = value
var raid_next: float:
	get:
		return player.raid_next
	set(value):
		player.raid_next = value
var raid_count: int:
	get:
		return player.raid_count
	set(value):
		player.raid_count = value
var raid_rng: int:
	get:
		return player.raid_rng
	set(value):
		player.raid_rng = value
var raid_target: int:
	get:
		return player.raid_target
	set(value):
		player.raid_target = value
var raid_march: Expedition:
	get:
		return player.raid_march
	set(value):
		player.raid_march = value
var quests_claimed: Dictionary[String, bool]:
	get:
		return player.quests_claimed
	set(value):
		player.quests_claimed = value
var title_rank: int:
	get:
		return player.title_rank
	set(value):
		player.title_rank = value
var attack_points: float:
	get:
		return player.attack_points
	set(value):
		player.attack_points = value
var defense_points: float:
	get:
		return player.defense_points
	set(value):
		player.defense_points = value
var guide_hidden: bool:
	get:
		return player.guide_hidden
	set(value):
		player.guide_hidden = value
var help_seen: bool:
	get:
		return player.help_seen
	set(value):
		player.help_seen = value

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
## Haritadaki obalar ve vahalar: "x,y" → yer.
var sites: Dictionary[String, MapSite] = {}
## Sefer ve rapor kimlikleri için sayaç.
var next_id: int = 1
## Rakip saldırıları: açık mı, köye yürüyen rakip orduları (Expedition.TYPE_RIVAL_ATTACK), aralıklar için
## rastgele üreteç durumu.
var rival_attacks_enabled: bool = true
var rival_attacks: Array[Expedition] = []
var rival_rng: int = 0
## Oyuncu köylerini keşfe giden rakip gözcüleri (Expedition.TYPE_RIVAL_SCOUT; oyuncuya görünmez).
var rival_scouts: Array[Expedition] = []
## Ortak saldırılar (çok oyunculu takımlar; bkz. JointAttacks): toplanan kamplar ve yürüyen ordular.
var joint_attacks: Array[JointAttack] = []
## Süren turlu savaşlar (bkz. Battles; çevrimiçi, insan oyuncular arası).
var battles: Array[Battle] = []
## Çarşı (bkz. Bazaar): ilanlar, gezgin tüccarların sıradaki gelişi (0 = kapalı) ve üreteç durumu.
var bazaar_listings: Array[Dictionary] = []
var bazaar_next: float = 0.0
var bazaar_rng: int = 0
## Bölgeler ve tur (bkz. Victory): bölgeler, turun geçen oyun günü, bitti mi, bitişteki sıralama.
var regions: Array[Region] = []
## Nehirler (kayıtta; Rivers): [{"tiles": Array[Vector2i], "bridges": Array[Vector2i]}]. Dizinler ve yol önbelleği
## kayda yazılmaz (Rivers.set_rivers kurar).
var rivers: Array[Dictionary] = []
var river_tiles: Dictionary = {}
var bridge_tiles: Dictionary = {}
var route_cache: Dictionary = {}
## Karelerin arazi türü önbelleği (World.tile_terrain; kayda yazılmaz). Arazi tohumdan hesaplanır ve değer gürültüsü
## pahalıdır (51×51 haritayı taramak ~40 ms sürüyordu); tohum değişirse önbellek silinir.
var terrain_cache: Dictionary = {}   # Vector2i → String
var terrain_cache_seed: int = 0
## Savaşı ya da yolu hesaplanan ordunun hükümdarları ve sahibi (kayda yazılmaz; Rulers.begin_army/end_army).
## Hükümdarın savaş etkileri (RulersDef.ARMY_TYPES) yalnızca bağlam oyuncusu bu ordunun sahibiyken buradan gelir;
## savunan tarafın hesabına (use_player ile) geçilince sızmaz.
var army_rulers: Array[String] = []
var army_player: PlayerState = null
var round_elapsed_days: float = 0.0
var round_over: bool = false
var round_result: Array[Dictionary] = []
## Bitişteki takım sıralaması (ittifaklar tek satır; kazanan bundan; bkz. Victory.team_standings).
var round_teams: Array[Dictionary] = []
## Takımlar (yalnızca çok oyunculu; sıra = takım sırası, doğma yerleri buna göre; bkz. Alliances).
var alliances: Array[Alliance] = []


## Bağlam oyuncusunu `p` yapar; öncekini döndürür (geri koymak için). Bağlam köyü oyuncunun kendi bağlam köyüdür.
func use_player(p: PlayerState) -> PlayerState:
	var previous := player
	player = p
	return previous


func player_by_id(player_id: int) -> PlayerState:
	for p in players:
		if p.id == player_id:
			return p
	return null


## Tüm oyuncuların köyleri.
func all_villages() -> Array[VillageState]:
	var result: Array[VillageState] = []
	for p in players:
		result.append_array(p.villages)
	return result


## Köyün sahibi (yoksa null).
func owner_of(v: VillageState) -> PlayerState:
	for p in players:
		if p.villages.has(v):
			return p
	return null


## Kimliğe göre köy, tüm oyuncularda (yoksa null).
func any_village_by_id(village_id: int) -> VillageState:
	for p in players:
		for v in p.villages:
			if v.id == village_id:
				return v
	return null


## Karedeki köy, hangi oyuncunun olursa olsun (yoksa null).
func any_village_at(x: int, y: int) -> VillageState:
	for p in players:
		for v in p.villages:
			if v.x == x and v.y == y:
				return v
	return null


## Yeni köy için dünyada tekil kimlik (en büyük + 1).
func next_village_id() -> int:
	var next := 1
	for v in all_villages():
		next = maxi(next, v.id + 1)
	return next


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


## Karedeki bağlam oyuncusunun köyü (yoksa null). Başka oyuncuların köyleri için any_village_at.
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


## Verideki başlangıç ayarlarıyla yeni bir oyun kurar: tek oyuncu, başkent (0,0); bağlam o oyuncu.
## Yeni dünya ve ilk oyuncusu. Tek oyunculuda başkent (0,0)'da; çok oyunculuda ilk doğma yerinde. `p_speed` > 0
## ise dünyanın hızı: oyuncunun koruması, zamanlayıcıları ve beyliklerin büyümesi bu hızla kurulur. `p_size` > 0
## ise harita boyutu (kipte seçilebilen bir boyut olmalı; değilse kipin varsayılanı).
## Takımlı modda (`p_team_mode`, yalnızca çok oyunculu) takımlar boş açılır, ilk oyuncu `p_team`. takıma girer ve
## o takımın doğma yerinde başlar.
static func create_new(db: GameDb, now: float, p_map_seed: int, p_mode: String = MODE_SINGLE,
		p_speed: int = 0, p_size: int = 0, p_civ: String = "", p_team_mode: String = "",
		p_team: int = 0) -> GameStateData:
	var s := GameStateData.new()
	s.mode = p_mode
	s.map_size = p_size if p_size in db.world.sizes_for(p_mode) else db.world.default_size(p_mode)
	s.map_seed = p_map_seed
	s.speed = p_speed if p_speed > 0 else db.balance.default_speed
	s.last = now
	if s.is_multiplayer() and db.teams.has_mode(p_team_mode):
		s.team_mode = p_team_mode
	Alliances.create_teams(db, s)
	var team := p_team if Alliances.at_index(s, p_team) != null else 0
	var home := World.spawn_tile(db, s, team) if s.is_multiplayer() else Vector2i.ZERO
	s.player = add_player(db, s, home.x, home.y, now, p_civ)
	if Alliances.has_teams(db, s):
		Alliances.join(db, s, s.player.id, team)
	s.sites = World.generate_sites(db, p_map_seed, now, p_mode, World.size_rules(db, s), s.team_mode)
	s.rival_attacks_enabled = db.rivals.attacks_enabled_by_default
	s.rival_rng = (p_map_seed * 6007 + 29) & SeededRandom.MASK
	Rivals.ensure(db, s, now)
	Victory.ensure_regions(db, s)
	Rivers.generate(db, s)
	Gold.place_veins(db, s, now)
	s.bazaar_next = now   # ilk tüccarlar hemen gelir
	s.bazaar_rng = (p_map_seed * 4241 + 77) & SeededRandom.MASK
	return s


## Yeni oyuncu ekler (kimlik en büyük + 1): (x, y)'de başkenti, kahramanı, baskın ve macera zamanlayıcıları yeni
## oyundaki gibi. Bağlam oyuncusu değişmez.
static func add_player(db: GameDb, s: GameStateData, x: int, y: int, now: float, civ: String = "") -> PlayerState:
	var p := PlayerState.new()
	p.civilization = db.civilizations.valid_or_default(civ)
	for other in s.players:
		p.id = maxi(p.id, other.id + 1)
	var first := VillageState.create(db, s.next_village_id(), x, y, true)
	first.name = Civilizations.start_village_name(db, civ, s.map_seed, p.id)
	p.villages = [first]
	p.village = first
	p.active_village = first.id
	p.hero_village = first.id
	p.raid_target = first.id
	for unit_id in db.unit_ids:
		p.unit_levels[unit_id] = 0
	p.hero_name = Civilizations.hero_name(db, p.civilization)
	p.hero_health = db.hero.max_health
	p.hero_defends = db.hero.defends_raids_by_default
	p.adventure_next = now + Adventures.first_delay_sec(db, s)
	p.adventure_rng = adventure_seed(s.map_seed + p.id - 1)
	p.hero_item_rng = ((s.map_seed + p.id - 1) * 104729 + 31) & SeededRandom.MASK
	p.gold = db.gold.start
	p.raid_enabled = db.raids.enabled_by_default
	p.raid_next = now + Raids.first_delay(db, s)
	p.raid_rng = ((s.map_seed + p.id - 1) * 7919 + 17) & SeededRandom.MASK
	if s.is_multiplayer():
		p.protected_until = now + Pvp.protection_seconds(db, s)
	s.players.append(p)
	return p


## Macera üretecinin tohumdan başlangıç durumu.
static func adventure_seed(p_map_seed: int) -> int:
	return (p_map_seed * 104729 + 31) & SeededRandom.MASK


func is_multiplayer() -> bool:
	return mode == MODE_MULTIPLAYER


func site_at(x: int, y: int) -> MapSite:
	return sites.get(MapSite.key_of(x, y), null)


func take_id() -> int:
	next_id += 1
	return next_id - 1


func to_dict() -> Dictionary:
	var player_list := []
	for p in players:
		player_list.append(p.to_dict())
	var sites_dict := {}
	for k: String in sites:
		sites_dict[k] = sites[k].to_dict()
	var armies := []
	for army in rival_attacks:
		armies.append(army.to_dict())
	var scouts := []
	for scout in rival_scouts:
		scouts.append(scout.to_dict())
	var region_list := []
	for region in regions:
		region_list.append(region.to_dict())
	var alliance_list := []
	for alliance in alliances:
		alliance_list.append(alliance.to_dict())
	var joint_list := []
	for joint in joint_attacks:
		joint_list.append(joint.to_dict())
	var battle_list := []
	for battle in battles:
		battle_list.append(battle.to_dict())
	return {
		"mode": mode,
		"map_size": map_size,
		"team_mode": team_mode,
		"bot_difficulty": bot_difficulty,
		"clock_offset": clock_offset,
		"paused_at": paused_at,
		"host_player": host_player,
		"player_started": player_started,
		"map_seed": map_seed,
		"speed": speed,
		"last": last,
		"players": player_list,
		"sites": sites_dict,
		"next_id": next_id,
		"rival_attacks": {"enabled": rival_attacks_enabled, "armies": armies, "scouts": scouts, "rng": rival_rng},
		"regions": region_list,
		"rivers": Rivers.to_list(self),
		"round": {"elapsed_days": round_elapsed_days, "over": round_over, "result": round_result.duplicate(true),
				"teams": round_teams.duplicate(true)},
		"alliances": alliance_list,
		"joint_attacks": joint_list,
		"bazaar": {"listings": bazaar_listings.duplicate(true), "next": bazaar_next, "rng": bazaar_rng},
		"battles": battle_list,
	}
