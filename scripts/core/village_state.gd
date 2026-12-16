class_name VillageState
extends RefCounted
## Bir köyün durumu (birden çok köy; bkz. docs/TASARIM_COKLU_KOY.md): ad, harita konumu, kaynaklar, alanlar,
## binalar, inşaat kuyruğu, köydeki birlikler, eğitim siparişleri, vali ve sırası, açlık sayacı.
## Kurallar köyü GameStateData'nın "bağlam köyü" (s.village) üzerinden okur; s.resources, s.troops gibi
## erişimler bağlam köyüne yönlenir. Bağlamı yalnızca Simulation ve komut katmanı (GameState) değiştirir.

## Kalıcı kimlik (1'den başlar; köy sırası değişse de aynı kalır).
var id: int = 1
var name: String = ""
## Harita karesi (ilk köy 0,0).
var x: int = 0
var y: int = 0
## Başkent mi (fethedilemez; adım 2'ye kadar seferler, kahraman, ilhaklı vahalar ve haraç başkente bağlı).
var capital: bool = false
## Fetihle mi alındı (beylik veya başka oyuncunun köyü). Fethedilen köyler köy hakkından sayılmaz (Villages.used).
var conquered: bool = false
## Kaynak kimliği → miktar (üretim kesirli biriktiği için float).
var resources: Dictionary[String, float] = {}
## Alan sırası → seviye (data/fields.json › layout ile aynı uzunlukta).
var field_levels: Array[int] = []
## Bina kimliği → seviye (tüm binalar, inşa edilmemişler 0).
var building_levels: Dictionary[String, int] = {}
## Kuyruk yuvası (GameStateData.SLOT_FIELD / SLOT_VILLAGE) → iş. Boş yuva sözlükte bulunmaz.
var queue: Dictionary[String, ConstructionJob] = {}
## Köydeki birlikler: oyuncu birimi → adet (tüm oyuncu birimleri, olmayanlar 0).
var troops: Dictionary[String, int] = {}
## Eğitim siparişleri (her eğitim binasının sırası dizideki sırasıdır; bkz. Training).
var training_queue: Array[TrainingBatch] = []
## Vali atandı mı; valinin sırası (her yuvanın sırası dizideki sırasıdır; bkz. Governor).
var governor: bool = false
var plan: Array[PlanItem] = []
## Otomatik geliştirme: sıra boşken vali işi kendisi seçer (bkz. AutoBuild).
var auto_develop: bool = false
## Valinin odağı (governor_plan.auto.focus.modes kimliği; "" = veri varsayılanı; bkz. AutoBuild.focus).
var auto_focus: String = ""
## Valinin yağma göndermeyi denediği ama gönderemediği an (kayda yazılmaz; bkz. AutoRaid).
var auto_raid_hold: float = -1.0
## Odak eğitiminin son sipariş anı (birim → an; bkz. AutoTrain).
var auto_train_last: Dictionary[String, float] = {}
## Diğer köylere otomatik hammadde yollar (Pazar paneli; bkz. Caravans).
var auto_supply: bool = false
## Gönderenin kendine ayırdığı depo oranı (−1: veri varsayılanı caravan.reserve_ratio; bkz. Caravans.reserve_of).
var supply_reserve: float = -1.0
## Köy emri: bu birimi sürekli üret ("" = emir yok; bkz. AutoTrain).
var auto_train: String = ""
## Köy emrinin eşiği (0..1): her kaynağın depo kapasitesinin bu oranı ayrılır, üstü askere harcanır (Görkem'in isteği,
## 2026-12-11: "hammaddeler %50'yi geçince üretsin"; balance.auto_train_thresholds).
var auto_train_threshold: float = 0.0
## Emrin sipariş veremediği an (kayda yazılmaz): o anda yeniden denenmez (sonsuz döngüye karşı).
var auto_train_hold: float = -1.0
## Açlık sayacı: karşılanamayan tahıl açığı (bkz. balance.starvation_deficit_per_desertion).
var starvation: float = 0.0
## Sürü: hayvan kimliği → adet (doğum kesirli biriktiği için float; livestock.json, bkz. Livestock).
var herd: Dictionary[String, float] = {}
## Hayvan ürünleri: ürün kimliği → miktar (süt, deri, et; livestock.json › products).
var products: Dictionary[String, float] = {}
## Tabakhane ve Aşhane işleri (bkz. Workshop; yoksa null).
var craft_job: WorkshopJob = null
var cook_job: WorkshopJob = null
## Medrese'de canlandırma parşömeni yazımı (Görkem, 2026-12-16).
var scribe_job: WorkshopJob = null
## Sadakat (çok oyunculu fetih; Pvp): `loyalty_time` anındaki değer, sonra saatte loyalty_regen_per_hour × hız
## toparlanır (rivals.json › conquest; hesap Pvp.loyalty_at).
var loyalty: float = 100.0
var loyalty_time: float = 0.0
## Köyde biriken Zafer Puanı (Görkem, 2026-12-16; Victory): köyün bölgesini tutan tarafın günlük ZP'sinden nüfus payı.
## Köy fethedilince yeni sahibine geçer; mancınık Konak'ı 0'a indirirse silinir.
var vp: float = 0.0
## Müttefiklerin bu köyde duran destek birlikleri (bkz. Support).
var support: Array[SupportGroup] = []
## İbadethane güçlendirmelerinin seviyeleri (güçlendirme kimliği → seviye) ve süren araştırma (bkz. Blessings).
var blessing_levels: Dictionary[String, int] = {}
var blessing_job: BlessingJob = null


## Verideki başlangıç ayarlarıyla yeni bir köy.
static func create(db: GameDb, p_id: int, p_x: int, p_y: int, p_capital: bool) -> VillageState:
	var v := VillageState.new()
	v.id = p_id
	v.x = p_x
	v.y = p_y
	v.capital = p_capital
	v.name = db.balance.start_village_name
	for res_id in db.resource_ids:
		v.resources[res_id] = float(db.balance.start_resources[res_id])
	for i in db.fields.layout.size():
		v.field_levels.append(db.balance.start_field_level)
	for building_id in db.building_ids:
		v.building_levels[building_id] = db.balance.start_building_levels.get(building_id, 0)
	for unit_id in db.unit_ids:
		v.troops[unit_id] = 0
	v.loyalty = db.rivals.loyalty_max
	v.herd = Livestock.start_herd(db)
	return v


func to_dict() -> Dictionary:
	var queue_dict := {}
	for slot: String in queue:
		queue_dict[slot] = queue[slot].to_dict()
	var training := []
	for batch in training_queue:
		training.append(batch.to_dict())
	var plan_list := []
	for item in plan:
		plan_list.append(item.to_dict())
	var support_list := []
	for group in support:
		support_list.append(group.to_dict())
	return {
		"id": id, "name": name, "x": x, "y": y, "capital": capital, "conquered": conquered,
		"resources": resources.duplicate(),
		"field_levels": field_levels.duplicate(),
		"building_levels": building_levels.duplicate(),
		"queue": queue_dict,
		"troops": troops.duplicate(),
		"training_queue": training,
		"governor": {"appointed": governor, "plan": plan_list, "auto": auto_develop, "focus": auto_focus},
		"starvation": starvation,
		"herd": herd.duplicate(),
		"products": products.duplicate(),
		"workshop": {"craft": craft_job.to_dict() if craft_job != null else null,
				"cook": cook_job.to_dict() if cook_job != null else null,
				"scribe": scribe_job.to_dict() if scribe_job != null else null},
		"loyalty": {"value": loyalty, "time": loyalty_time},
		"vp": vp,
		"support": support_list,
		"auto_supply": auto_supply,
		"supply_reserve": supply_reserve,
		"auto_train": auto_train,
		"auto_train_threshold": auto_train_threshold,
		"auto_train_last": auto_train_last.duplicate(),
		"blessings": {"levels": blessing_levels.duplicate(),
				"job": blessing_job.to_dict() if blessing_job != null else null},
	}
