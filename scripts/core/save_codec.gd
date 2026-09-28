class_name SaveCodec
extends RefCounted
## GameStateData ↔ kayıt sözlüğü dönüşümü ve sürüm göçü (migration).
##
## Kayıt biçimi değiştiğinde:
##   1. CURRENT_VERSION'ı bir artır.
##   2. _migrate_step'e eski sürümden yenisine çeviren bir dal ekle.
## Eski kayıtlar silinmez, açılışta adım adım güncel sürüme taşınır.
##
## Okuma hoşgörülüdür: eksik veya bozuk alanlar yeni oyunun varsayılanlarıyla doldurulur,
## verideki değişiklikler (yeni bina, farklı alan sayısı) kaydı bozmaz. Her düzeltme
## `warnings` listesine yazılır.

## Sürüm geçmişi:
##   1: Faz 1 (kaynaklar, alanlar, binalar, inşaat kuyruğu)
##   2: Faz 3 (köydeki birlikler, eğitim kuyruğu)
const CURRENT_VERSION := 2


static func encode(s: GameStateData) -> Dictionary:
	var d := s.to_dict()
	d["version"] = CURRENT_VERSION
	return d


## Kayıt sözlüğünden durum kurar. Kullanılamıyorsa (ör. daha yeni bir sürüm) null döner.
static func decode(db: GameDb, src: Dictionary, now: float, warnings: PackedStringArray) -> GameStateData:
	var version := int(src.get("version", 0)) if _is_number(src.get("version")) else 0
	if version > CURRENT_VERSION:
		warnings.append("Kayıt daha yeni bir oyun sürümüne ait (v%d, bu sürüm v%d); açılamadı." % [version, CURRENT_VERSION])
		return null
	var d := migrate(src.duplicate(true), version)

	var s := GameStateData.create_new(db, now, 0)

	if _is_number(d.get("map_seed")):
		s.map_seed = int(d["map_seed"])
	else:
		s.map_seed = randi()
		warnings.append("map_seed eksikti, yeni tohum üretildi.")
	# Yerler (obalar, vahalar) tohumdan üretilir. (Faz 4 / Adım 2: kayıtta saklanacak.)
	s.sites = World.generate_sites(db, s.map_seed, now)

	var speed := int(d.get("speed", 0)) if _is_number(d.get("speed")) else 0
	if speed in db.balance.speed_options:
		s.speed = speed
	else:
		warnings.append("Geçersiz oyun hızı (%s), varsayılana (×%d) dönüldü." % [d.get("speed"), s.speed])

	if _is_number(d.get("last")) and float(d["last"]) > 0.0:
		s.last = float(d["last"])
	else:
		warnings.append("Son kayıt zamanı eksikti; çevrimdışı ilerleme hesaplanmayacak.")

	if d.get("village_name") is String and not str(d["village_name"]).strip_edges().is_empty():
		s.village_name = d["village_name"]

	var resources: Dictionary = d.get("resources") if d.get("resources") is Dictionary else {}
	for res_id in db.resource_ids:
		if _is_number(resources.get(res_id)):
			s.resources[res_id] = maxf(0.0, float(resources[res_id]))
		else:
			warnings.append("Kaynak '%s' kayıtta yoktu, başlangıç değeri kullanıldı." % res_id)

	var fields: Array = d.get("field_levels") if d.get("field_levels") is Array else []
	if fields.size() != s.field_levels.size():
		warnings.append("Kayıttaki alan sayısı (%d) veriyle (%d) uyuşmuyor; eksikler başlangıç seviyesinde." % [
				fields.size(), s.field_levels.size()])
	for i in mini(fields.size(), s.field_levels.size()):
		if _is_number(fields[i]):
			s.field_levels[i] = clampi(int(fields[i]), 0, db.fields.max_level)

	var buildings: Dictionary = d.get("building_levels") if d.get("building_levels") is Dictionary else {}
	for building_id in db.building_ids:
		if _is_number(buildings.get(building_id)):
			s.building_levels[building_id] = clampi(int(buildings[building_id]), 0, db.buildings[building_id].max_level)
	for building_id: Variant in buildings:
		if str(building_id) not in db.building_ids:
			warnings.append("Kayıttaki '%s' binası artık tanımlı değil, yok sayıldı." % building_id)

	var queue: Dictionary = d.get("queue") if d.get("queue") is Dictionary else {}
	for slot in GameStateData.SLOTS:
		if not queue.has(slot):
			continue
		var job: ConstructionJob = ConstructionJob.from_dict(queue[slot]) if queue[slot] is Dictionary else null
		if job == null or job.slot != slot or not _is_job_valid(db, s, job):
			warnings.append("'%s' kuyruğundaki iş geçersizdi, kaldırıldı." % slot)
			if job != null:
				Economy.gain(db, s, _known_amounts(db, job.cost))
			continue
		s.queue[slot] = job

	var troops: Dictionary = d.get("troops") if d.get("troops") is Dictionary else {}
	for unit_id in db.unit_ids:
		if _is_number(troops.get(unit_id)):
			s.troops[unit_id] = maxi(0, int(troops[unit_id]))
	for unit_id: Variant in troops:
		if str(unit_id) not in db.unit_ids:
			warnings.append("Kayıttaki '%s' birliği artık tanımlı değil, yok sayıldı." % unit_id)

	var training: Array = d.get("training_queue") if d.get("training_queue") is Array else []
	for entry: Variant in training:
		var batch: TrainingBatch = TrainingBatch.from_dict(entry) if entry is Dictionary else null
		if batch == null or not _is_batch_valid(db, batch):
			warnings.append("Eğitim kuyruğundaki bir sipariş geçersizdi, kaldırıldı.")
			if batch != null and batch.remaining > 0:
				var refund: Dictionary[String, int] = {}
				for res_id: String in _known_amounts(db, batch.unit_cost):
					refund[res_id] = batch.unit_cost[res_id] * batch.remaining
				Economy.gain(db, s, refund)
			continue
		s.training_queue.append(batch)
	return s


## Eski sürümdeki bir kaydı adım adım güncel sürüme taşır.
static func migrate(d: Dictionary, from_version: int) -> Dictionary:
	var version := from_version
	while version < CURRENT_VERSION:
		d = _migrate_step(d, version)
		version += 1
	d["version"] = CURRENT_VERSION
	return d


static func _migrate_step(d: Dictionary, from_version: int) -> Dictionary:
	match from_version:
		0:
			pass  # Sürüm alanı olmayan kayıt: biçim v1 ile aynı kabul edilir.
		1:
			# v1 → v2: ordu ve eğitim kuyruğu eklendi, eski kayıtlarda boş başlar.
			if not d.has("troops"):
				d["troops"] = {}
			if not d.has("training_queue"):
				d["training_queue"] = []
	return d


static func _is_batch_valid(db: GameDb, batch: TrainingBatch) -> bool:
	return db.units.has(batch.unit_id) and db.units[batch.unit_id].trainable 			and batch.count > 0 and batch.remaining > 0 and batch.remaining <= batch.count 			and batch.each_sec > 0.0


static func _is_job_valid(db: GameDb, s: GameStateData, job: ConstructionJob) -> bool:
	if job.slot == GameStateData.SLOT_FIELD:
		if not Construction.is_valid_field(s, job.field_index):
			return false
		return job.to_level == s.field_levels[job.field_index] + 1 and job.to_level <= db.fields.max_level
	if not db.buildings.has(job.building_id):
		return false
	return job.to_level == s.building_level(job.building_id) + 1 \
			and job.to_level <= db.buildings[job.building_id].max_level


static func _known_amounts(db: GameDb, amounts: Dictionary[String, int]) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for res_id: String in amounts:
		if res_id in db.resource_ids:
			result[res_id] = amounts[res_id]
	return result


static func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT
