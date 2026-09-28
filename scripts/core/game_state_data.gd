class_name GameStateData
extends RefCounted
## Oyunun tüm durumu (tek köy). Saf veridir: kurallar Economy, Construction, Training ve Simulation'da,
## kayda çevirme SaveCodec'te durur. Tüm zamanlar Unix zaman damgasıdır (saniye).

const SLOT_FIELD := "field"
const SLOT_VILLAGE := "village"
const SLOTS: Array[String] = [SLOT_FIELD, SLOT_VILLAGE]

## Harita üretimi için tohum (Faz 4'te kullanılacak).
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
## Eğitim kuyruğu (sıralı; ilk eleman şu an eğitilen sipariş).
var training_queue: Array[TrainingBatch] = []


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
	return s


func to_dict() -> Dictionary:
	var queue_dict := {}
	for slot: String in queue:
		queue_dict[slot] = queue[slot].to_dict()
	var training := []
	for batch in training_queue:
		training.append(batch.to_dict())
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
	}
