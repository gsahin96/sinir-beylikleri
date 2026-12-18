class_name PlayerState
extends RefCounted
## Bir oyuncunun durumu (çok oyunculu tasarım, docs/TASARIM_COK_OYUNCULU.md §4): köyleri ve bağlam köyü, donanım ve
## araştırma, kahraman ve maceralar, kendi seferleri, raporlar, görevler, işaretler, eşkıya baskını zamanlayıcısı,
## unvan, savaş puanları, rehber tercihleri. Dünyaya ait olanlar (harita, yerler, bölgeler, tur, rakip orduları)
## GameStateData'dadır. Kurallar oyuncuya GameStateData'nın bağlam oyuncusu (`s.player`) üzerinden erişir.

## Dünyada tekil kimlik (1'den başlar) ve görünen ad (tek oyunculuda boş: arayüz başkentin adını gösterir).
var id: int = 1
var name: String = ""
## Medeniyet (civilizations.json; birlikler ve bonuslar). Bkz. Civilizations.
var civilization: String = ""
## Oyuncunun köyleri (en az bir; biri başkent) ve kuralların üzerinde çalıştığı köy (bağlam).
var villages: Array[VillageState] = []
var village: VillageState = null
## Oyuncunun baktığı köyün kimliği (arayüz; açılışta bağlam bu köy olur; 0 = başkent).
var active_village: int = 0
## Birlik donanım seviyeleri: oyuncu birimi → seviye; süren araştırma (yoksa null).
var unit_levels: Dictionary[String, int] = {}
var research: ResearchJob = null
## Medrese araştırma ağacı: düğüm → seviye (yalnızca araştırılmışlar); süren ağaç araştırması (yoksa null).
var tree_levels: Dictionary[String, int] = {}
var tree_job: TreeJob = null
## Sahip olunan hükümdarlar (data/rulers.json kimlikleri, yetiştirilme sırasıyla; hepsinin etkisi toplanır) ve Sarayda
## süren eğitim (bkz. Rulers). Görkem'in kararı (2026-12-11): önceden tek hükümdar vardı, yenisi eskisinin yerini alırdı.
var rulers: Array[String] = []
var ruler_job: RulerJob = null
## Kahraman (bkz. Hero).
var hero_name: String = ""
var hero_xp: float = 0.0
var hero_points: Dictionary[String, int] = {}
var hero_health: float = 0.0
var hero_dead: bool = false
## Kahramanın kaç kez öldüğü (diriltme her ölümde pahalanır; Hero.revive_factor).
var hero_deaths: int = 0
var hero_revive_start: float = 0.0
var hero_revive_end: float = 0.0
var hero_revive_cost: Dictionary[String, int] = {}
var hero_defends: bool = false
var hero_village: int = 0
## Kahramanın eşyaları (bkz. HeroItems): çanta (eşya kimlikleri), takılı eşyalar (yuva → eşya kimliği), eşya üreteci.
var hero_items: Array[String] = []
var hero_equipped: Dictionary[String, String] = {}
var hero_item_rng: int = 0
## Hazine: altın (Gold; köy deposunda değil, sınırsız).
var gold: float = 0.0
## Çarşı satış defteri (Bazaar; en yenisi başta): {time, good, price, income, buyer ("" = tüccar)}.
var bazaar_log: Array[Dictionary] = []
## + basma parşömenleri (HeroItems.upgrade).
## Derece başına (HeroItemsDef.tiers sırası; eksik derece 0).
var hero_scrolls: Array[int] = []
## Çantadaki yemekler (Aşhane; Workshop): yemek kimliği → adet (her tür bir yer tutar).
var hero_foods: Dictionary[String, int] = {}
## Canlandırma parşömenleri (Görkem, 2026-12-16; HeroItems.revive_*): çantada tek yığın.
var hero_revives: int = 0
## Puan sıfırlama parşömenleri (Görkem, 2026-12-18; HeroItems.reset_*): çantada tek yığın.
var hero_resets: int = 0
## Oyuncunun maceraları, bir sonrakinin çıkış anı (0: kapalı) ve üreteç durumu.
var adventures: Array[Adventure] = []
var adventure_next: float = 0.0
var adventure_rng: int = 0
## Kahraman dönünce sırayla gidilecek maceralar (kimlikler; bkz. Adventures).
var adventure_queue: Array[int] = []
## Oyuncunun yoldaki seferleri (gidiş ve dönüş).
var moves: Array[Expedition] = []
## Raporlar (yeniler başta) ve görevler için kalıcı işaretler.
var reports: Array[Dictionary] = []
var flags: Dictionary[String, bool] = {}
## Görevler için sayaçlar (ör. adventures = sağ dönülen macera sayısı).
var counters: Dictionary[String, int] = {}
## Eşkıya baskınları (oyuncu başına).
var raid_enabled: bool = true
var raid_next: float = 0.0
var raid_count: int = 0
var raid_rng: int = 0
var raid_target: int = 0
## Yoldaki eşkıya baskın ordusu (Raids; yoksa null).
var raid_march: Expedition = null
## Ödülü alınmış görevler.
var quests_claimed: Dictionary[String, bool] = {}
## Unvan sırası ve savaş puanları.
var title_rank: int = 0
var attack_points: float = 0.0
var defense_points: float = 0.0
## Rehber kartı gizli mi; "Nasıl oynanır" görüldü mü.
var guide_hidden: bool = false
var help_seen: bool = false
## Başlangıç korumasının bittiği an (çok oyunculu; 0 = korumasız). Bkz. Pvp.
var protected_until: float = 0.0
## Pazar enflasyonu: kaynak → {"value": alım baskısı, "time": an} (bkz. Market).
var market_pressure: Dictionary[String, Dictionary] = {}
## Bir sonraki kervan denetimi (bkz. Caravans).
var caravan_check_at: float = 0.0
## Yapay zekâ oyuncu mu (bkz. Bots) ve bir sonraki karar anı.
var ai: bool = false
var bot_check_at: float = 0.0


func to_dict() -> Dictionary:
	var village_list := []
	for v in villages:
		village_list.append(v.to_dict())
	var moves_list := []
	for move in moves:
		moves_list.append(move.to_dict())
	var adventure_list := []
	for a in adventures:
		adventure_list.append(a.to_dict())
	return {
		"id": id,
		"name": name,
		"civilization": civilization,
		"villages": village_list,
		"active_village": active_village,
		"unit_levels": unit_levels.duplicate(),
		"research": research.to_dict() if research != null else null,
		"tree": {"levels": tree_levels.duplicate(), "job": tree_job.to_dict() if tree_job != null else null},
		"ruler": {"owned": rulers.duplicate(), "job": ruler_job.to_dict() if ruler_job != null else null},
		"hero": {
			"name": hero_name, "xp": hero_xp, "points": hero_points.duplicate(), "health": hero_health,
			"dead": hero_dead, "deaths": hero_deaths, "revive_start": hero_revive_start, "revive_end": hero_revive_end,
			"revive_cost": hero_revive_cost.duplicate(), "defends": hero_defends, "village": hero_village,
			"items": hero_items.duplicate(), "equipped": hero_equipped.duplicate(), "item_rng": hero_item_rng,
			"scrolls": hero_scrolls.duplicate(), "foods": hero_foods.duplicate(), "revives": hero_revives, "resets": hero_resets,
		},
		"adventures": {"list": adventure_list, "next": adventure_next, "rng": adventure_rng, "queue": adventure_queue.duplicate()},
		"moves": moves_list,
		"reports": reports.duplicate(true),
		"flags": flags.duplicate(),
		"counters": counters.duplicate(),
		"raid": {"enabled": raid_enabled, "next": raid_next, "count": raid_count, "rng": raid_rng, "target": raid_target,
				"march": raid_march.to_dict() if raid_march != null else null},
		"quests_claimed": quests_claimed.duplicate(),
		"title_rank": title_rank,
		"battle_points": {"attack": attack_points, "defense": defense_points},
		"guide": {"hidden": guide_hidden, "help_seen": help_seen},
		"protected_until": protected_until,
		"gold": gold,
		"bazaar_log": bazaar_log.duplicate(true),
		"caravan_check_at": caravan_check_at,
		"ai": ai,
		"bot_check_at": bot_check_at,
		"market_pressure": market_pressure.duplicate(true),
	}
