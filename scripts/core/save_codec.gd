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
##   3: Faz 4 (harita yerleri, seferler, raporlar, işaretler, kimlik sayacı)
##   4: Faz 5 (baskın zamanlayıcısı, açlık sayacı, alınan görev ödülleri)
##   5: Silahhane (birlik donanım seviyeleri, süren araştırma)
##   6: Vali (atandı mı, inşaat sırası)
##   7: Kahraman (ad, deneyim, puanlar, can, ölüm/diriltme; seferlerde kahraman bayrağı)
##   8: Maceralar (harita maceraları, sonraki çıkış, üreteç; macera seferinin hedef kimliği)
##   9: Rakip beylikler (yerlerde "rival" türü: ad, renk, sonraki seviye anı, toparlanma)
##   10: Rakip saldırıları (rakipte sıradaki saldırı anı; açık mı, yoldaki rakip orduları, üreteç)
##   11: Tabi etme (rakipte tabi mi, sıradaki isyan kontrolü, uyarı verildi mi)
##   12: Birden çok köy (köye ait alanlar "villages" listesinde; her köyün kimliği, adı, konumu, başkent mi)
##   13: Konumlu seferler (seferin çıkış köyü, kahramanın köyü, baskın hedefi, vaha/tabi beyliğin bağlı köyü)
##   14: Yeni köy (etkin köy; göç seferleri)
const CURRENT_VERSION := 19

## v12'de köye taşınan üst düzey alanlar (eski ad → köydeki ad).
const VILLAGE_KEYS := {
	"village_name": "name", "resources": "resources", "field_levels": "field_levels",
	"building_levels": "building_levels", "queue": "queue", "troops": "troops",
	"training_queue": "training_queue", "governor": "governor", "starvation": "starvation",
}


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

	var speed := int(d.get("speed", 0)) if _is_number(d.get("speed")) else 0
	if speed in db.balance.speed_options:
		s.speed = speed
	else:
		warnings.append("Geçersiz oyun hızı (%s), varsayılana (×%d) dönüldü." % [d.get("speed"), s.speed])

	if _is_number(d.get("last")) and float(d["last"]) > 0.0:
		s.last = float(d["last"])
	else:
		warnings.append("Son kayıt zamanı eksikti; çevrimdışı ilerleme hesaplanmayacak.")

	_decode_villages(db, s, d, warnings)
	s.active_village = s.village_or_capital(int(d["active_village"]) if _is_number(d.get("active_village")) else 0).id
	s.use_village(s.capital())
	_decode_research(db, s, d, warnings)
	_decode_hero(db, s, d, warnings)
	_decode_world(db, s, d, now, warnings)
	# v9 öncesi kayıtlarda rakip yok: tohumdan eklenir (obalara, vahalara, maceralara dokunmadan).
	if version < 9:
		Rivals.ensure(db, s, now)
	# v16 öncesi kayıtlarda rakip sayısı veriden az olabilir (3 → 6): eksikler eklenir.
	if version < 16:
		Rivals.top_up(db, s, now)
	_decode_victory(db, s, d, warnings)
	# Unvan: kayıttaki (veri değiştiyse sınırlanır) ile şu an hak edilenin büyüğü.
	s.title_rank = clampi(int(d["title_rank"]), 0, db.titles.titles.size() - 1) \
			if _is_number(d.get("title_rank")) else 0
	Titles.update(db, s)
	var points: Dictionary = d.get("battle_points") if d.get("battle_points") is Dictionary else {}
	s.attack_points = maxf(0.0, float(points["attack"])) if _is_number(points.get("attack")) else 0.0
	s.defense_points = maxf(0.0, float(points["defense"])) if _is_number(points.get("defense")) else 0.0
	var guide: Dictionary = d.get("guide") if d.get("guide") is Dictionary else {}
	s.guide_hidden = guide.get("hidden") is bool and guide["hidden"]
	# Rehberden önceki kayıtlarda oyuncu oyunu biliyor: yardım kendiliğinden açılmaz.
	s.help_seen = guide["help_seen"] if guide.get("help_seen") is bool else true
	_fix_hero_moves(s, warnings)
	return s


## Bölgeler ve tur. Merkezinde ne beylik ne oyuncu köyü olan bölge atılır; bölgesi olmayan beyliklere bölge kurulur.
static func _decode_victory(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	s.regions.clear()
	var used := {}
	var list: Array = d.get("regions") if d.get("regions") is Array else []
	for entry: Variant in list:
		var region: Region = Region.from_dict(entry) if entry is Dictionary else null
		if region == null or used.has(region.key()) or used.has(region.id) or Victory.holder(s, region) == null:
			warnings.append("Kayıttaki bir bölge geçersizdi, kaldırıldı.")
			continue
		used[region.key()] = true
		used[region.id] = true
		s.regions.append(region)
	Victory.ensure_regions(db, s)
	var round_src: Dictionary = d.get("round") if d.get("round") is Dictionary else {}
	s.round_elapsed_days = clampf(float(round_src["elapsed_days"]), 0.0, db.victory.round_days) \
			if _is_number(round_src.get("elapsed_days")) else 0.0
	s.round_over = round_src.get("over") is bool and round_src["over"]
	s.round_result.clear()
	var result: Array = round_src.get("result") if round_src.get("result") is Array else []
	for entry: Variant in result:
		if entry is Dictionary and _is_number(entry.get("vp")) and entry.get("kind") is String:
			s.round_result.append(entry)
	if s.round_over and s.round_result.is_empty():
		s.round_result = Victory.standings(db, s)


## Köyler. Her köy yeni köy varsayılanlarıyla kurulur, kayıttakiyle doldurulur (bağlam o köy). Hiç geçerli köy
## yoksa başlangıç köyü kurulur; tam olarak bir başkent olur (yoksa ilk köy).
static func _decode_villages(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	var list: Array = d.get("villages") if d.get("villages") is Array else []
	var villages: Array[VillageState] = []
	var used_ids := {}
	var used_tiles := {}
	for entry: Variant in list:
		if not entry is Dictionary:
			warnings.append("Kayıttaki bir köy okunamadı, kaldırıldı.")
			continue
		var vd: Dictionary = entry
		var v_id := int(vd["id"]) if _is_number(vd.get("id")) else 0
		var x := int(vd["x"]) if _is_number(vd.get("x")) else 0
		var y := int(vd["y"]) if _is_number(vd.get("y")) else 0
		if v_id <= 0 or used_ids.has(v_id) or used_tiles.has(MapSite.key_of(x, y)) or not World.in_bounds(db, x, y):
			warnings.append("Kayıttaki bir köyün kimliği veya konumu geçersizdi, köy kaldırıldı.")
			continue
		used_ids[v_id] = true
		used_tiles[MapSite.key_of(x, y)] = true
		var v := VillageState.create(db, v_id, x, y, vd.get("capital") is bool and vd["capital"])
		s.use_village(v)
		_decode_village(db, s, vd, warnings)
		villages.append(v)
	if villages.is_empty():
		warnings.append("Kayıtta köy yoktu, başlangıç köyü kuruldu.")
		villages.append(VillageState.create(db, 1, 0, 0, true))
	var capitals := villages.filter(func(v: VillageState) -> bool: return v.capital)
	if capitals.size() != 1:
		if not capitals.is_empty():
			warnings.append("Kayıtta birden çok başkent vardı, ilki başkent sayıldı.")
		for v in villages:
			v.capital = false
		(capitals[0] if not capitals.is_empty() else villages[0]).capital = true
	s.villages = villages


## Tek köyün alanları (bağlam köyü `s.village`; `d` köyün kaydı).
static func _decode_village(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	if d.get("name") is String and not str(d["name"]).strip_edges().is_empty():
		s.village_name = d["name"]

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

	_decode_governor(db, s, d, warnings)
	if _is_number(d.get("starvation")):
		s.starvation = maxf(0.0, float(d["starvation"]))


## Birlik donanım seviyeleri ve süren araştırma. Geçersiz araştırmanın bedeli iade edilir.
static func _decode_research(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	var levels: Dictionary = d.get("unit_levels") if d.get("unit_levels") is Dictionary else {}
	for unit_id in db.unit_ids:
		if _is_number(levels.get(unit_id)):
			s.unit_levels[unit_id] = clampi(int(levels[unit_id]), 0, Research.max_level(db))
	if not (d.get("research") is Dictionary):
		return
	var job := ResearchJob.from_dict(d["research"])
	if job == null or not db.unit_ids.has(job.unit_id) or job.to_level != Research.level(s, job.unit_id) + 1 \
			or job.to_level > Research.max_level(db):
		warnings.append("Süren araştırma geçersizdi, kaldırıldı.")
		if job != null:
			Economy.gain(db, s, _known_amounts(db, job.cost))
		return
	s.research = job


## Vali ve sırası. Geçersiz işler (bilinmeyen bina, yanlış yuva) atılır; kaynak ayrılmadığı için iade yoktur.
static func _decode_governor(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	var src: Dictionary = d.get("governor") if d.get("governor") is Dictionary else {}
	s.governor = src.get("appointed") is bool and src["appointed"] and Governor.building(db) != null
	if not s.governor:
		return
	var items: Array = src.get("plan") if src.get("plan") is Array else []
	for entry: Variant in items:
		var item: PlanItem = PlanItem.from_dict(entry) if entry is Dictionary else null
		var valid := item != null and ((item.slot == GameStateData.SLOT_FIELD and item.building_id.is_empty()
				and Construction.is_valid_field(s, item.field_index))
				or (item.slot == GameStateData.SLOT_VILLAGE and item.field_index < 0 and db.buildings.has(item.building_id)))
		if not valid:
			warnings.append("Valinin sırasındaki bir iş geçersizdi, kaldırıldı.")
			continue
		s.plan.append(item)


## Kahraman. Eksik alanlar yeni oyunun varsayılanlarıyla kalır (create_new). Seferlerdeki kahraman
## bayrağı _decode_world'de okunur; burada tutarlılık sağlanır (ölüyse veya birden çok seferdeyse).
static func _decode_hero(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	var src: Dictionary = d.get("hero") if d.get("hero") is Dictionary else {}
	if src.get("name") is String and not str(src["name"]).strip_edges().is_empty():
		s.hero_name = src["name"]
	if _is_number(src.get("xp")):
		s.hero_xp = maxf(0.0, float(src["xp"]))
	var points: Dictionary = src.get("points") if src.get("points") is Dictionary else {}
	for key in HeroDef.POINT_KEYS:
		if _is_number(points.get(key)) and int(points[key]) > 0:
			s.hero_points[key] = int(points[key])
	if Hero.spent_points(s) > Hero.total_points(db, s):
		warnings.append("Kahramanın dağıtılmış puanları seviyesini aşıyordu, puanlar sıfırlandı.")
		s.hero_points.clear()
	if _is_number(src.get("health")):
		s.hero_health = clampf(float(src["health"]), 0.0, db.hero.max_health)
	if src.get("defends") is bool:
		s.hero_defends = src["defends"]
	s.hero_village = s.village_or_capital(int(src["village"]) if _is_number(src.get("village")) else 0).id
	s.hero_dead = src.get("dead") is bool and src["dead"]
	if s.hero_dead:
		s.hero_health = 0.0
		if _is_number(src.get("revive_end")) and float(src["revive_end"]) > 0.0:
			s.hero_revive_end = float(src["revive_end"])
			s.hero_revive_start = float(src.get("revive_start", 0.0)) if _is_number(src.get("revive_start")) else 0.0
			var cost_src: Dictionary = src.get("revive_cost") if src.get("revive_cost") is Dictionary else {}
			for res_id: Variant in cost_src:
				if str(res_id) in db.resource_ids and _is_number(cost_src[res_id]):
					s.hero_revive_cost[str(res_id)] = int(cost_src[res_id])
	elif s.hero_health <= Hero.DEATH_EPSILON:
		s.hero_health = db.hero.max_health


## Maceralar. Kayıtta yoksa (eski kayıt) ilk macera şimdiden bir aralık sonra çıkar.
static func _decode_adventures(db: GameDb, s: GameStateData, d: Dictionary, now: float,
		warnings: PackedStringArray) -> void:
	var src: Dictionary = d.get("adventures") if d.get("adventures") is Dictionary else {}
	var items: Array = src.get("list") if src.get("list") is Array else []
	for entry: Variant in items:
		var a: Adventure = Adventure.from_dict(entry) if entry is Dictionary else null
		if a == null or not World.in_bounds(db, a.x, a.y) or Adventures.at(s, a.x, a.y) != null:
			warnings.append("Kayıttaki bir macera geçersizdi, kaldırıldı.")
			continue
		s.adventures.append(a)
	s.adventure_next = float(src["next"]) if _is_number(src.get("next")) and float(src["next"]) > 0.0 \
			else now + Adventures.interval_sec(db, s)
	s.adventure_rng = int(src["rng"]) & SeededRandom.MASK if _is_number(src.get("rng")) \
			else GameStateData.adventure_seed(s.map_seed)


## Seferlerdeki kahraman bayrağını tutarlı kılar: kahraman ölüyse hiçbirinde, değilse en fazla birinde.
static func _fix_hero_moves(s: GameStateData, warnings: PackedStringArray) -> void:
	var seen := false
	for move in s.moves:
		if not move.hero:
			continue
		if s.hero_dead or seen:
			move.hero = false
			warnings.append("Kahraman bir seferde tutarsız görünüyordu, seferden çıkarıldı.")
		seen = true
	s.moves = s.moves.filter(func(m: Expedition) -> bool:
		return m.hero or (m.type != Expedition.TYPE_ADVENTURE and Combat.total(m.troops) > 0))


## Harita yerleri, seferler, raporlar, işaretler ve kimlik sayacı.
## Kayıtta yer yoksa (eski kayıt) tohumdan üretilir.
static func _decode_world(db: GameDb, s: GameStateData, d: Dictionary, now: float, warnings: PackedStringArray) -> void:
	var sites: Dictionary = d.get("sites") if d.get("sites") is Dictionary else {}
	s.sites.clear()
	for k: Variant in sites:
		var site: MapSite = MapSite.from_dict(sites[k]) if sites[k] is Dictionary else null
		if site == null or site.kind not in [MapSite.KIND_CAMP, MapSite.KIND_OASIS, MapSite.KIND_RIVAL] \
				or not World.in_bounds(db, site.x, site.y) or (site.is_rival() and site.name.is_empty()):
			warnings.append("Kayıttaki '%s' harita yeri geçersizdi, kaldırıldı." % k)
			continue
		site.base_troops = _known_units(db, site.base_troops)
		site.troops = _known_units(db, site.troops)
		site.owner_village = s.village_or_capital(site.owner_village).id if site.annexed or site.vassal else 0
		if site.is_rival():
			_fix_rival(db, s, site, now)
		s.sites[site.key()] = site
	if s.sites.is_empty():
		s.sites = World.generate_sites(db, s.map_seed, now)

	var moves: Array = d.get("moves") if d.get("moves") is Array else []
	for entry: Variant in moves:
		var move: Expedition = Expedition.from_dict(entry) if entry is Dictionary else null
		if move == null or move.type not in [Expedition.TYPE_ATTACK, Expedition.TYPE_SCOUT, Expedition.TYPE_RETURN,
				Expedition.TYPE_ADVENTURE, Expedition.TYPE_REINFORCE, Expedition.TYPE_SETTLE] or (move.type == Expedition.TYPE_ADVENTURE and not move.hero):
			warnings.append("Kayıttaki bir sefer geçersizdi, kaldırıldı.")
			continue
		move.troops = _known_units(db, move.troops)
		move.loot = _known_amounts(db, move.loot)
		move.from_village = s.village_or_capital(move.from_village).id
		if Combat.total(move.troops) > 0 or move.hero:
			s.moves.append(move)

	var reports: Array = d.get("reports") if d.get("reports") is Array else []
	for report: Variant in reports:
		if report is Dictionary and s.reports.size() < db.world.max_reports:
			s.reports.append(report)

	var flags: Dictionary = d.get("flags") if d.get("flags") is Dictionary else {}
	for k: Variant in flags:
		s.flags[str(k)] = bool(flags[k])

	_decode_adventures(db, s, d, now, warnings)

	var highest := 0
	for move in s.moves:
		highest = maxi(highest, move.id)
	for a in s.adventures:
		highest = maxi(highest, a.id)
	for report in s.reports:
		highest = maxi(highest, int(report.get("id", 0)))
	var next_id := int(d.get("next_id", 1)) if _is_number(d.get("next_id")) else 1
	s.next_id = maxi(next_id, highest + 1)

	# Baskın zamanlayıcısı: kayıtta yoksa (eski kayıt) yeni oyundaki gibi kurulur (create_new).
	var raid: Dictionary = d.get("raid") if d.get("raid") is Dictionary else {}
	if raid.get("enabled") is bool:
		s.raid_enabled = raid["enabled"]
	if _is_number(raid.get("next")):
		s.raid_next = float(raid["next"])
	else:
		s.raid_next = now + Raids.first_delay(db, s)   # kayıttaki hızla
	if _is_number(raid.get("count")):
		s.raid_count = maxi(0, int(raid["count"]))
	if _is_number(raid.get("rng")):
		s.raid_rng = int(raid["rng"]) & SeededRandom.MASK
	s.raid_target = s.village_or_capital(int(raid["target"]) if _is_number(raid.get("target")) else 0).id

	# Rakip saldırıları: kayıtta yoksa (v10 öncesi) yeni oyundaki gibi (create_new).
	var rival_src: Dictionary = d.get("rival_attacks") if d.get("rival_attacks") is Dictionary else {}
	if rival_src.get("enabled") is bool:
		s.rival_attacks_enabled = rival_src["enabled"]
	if _is_number(rival_src.get("rng")):
		s.rival_rng = int(rival_src["rng"]) & SeededRandom.MASK
	var armies: Array = rival_src.get("armies") if rival_src.get("armies") is Array else []
	for entry: Variant in armies:
		var army: Expedition = Expedition.from_dict(entry) if entry is Dictionary else null
		if army == null or army.type != Expedition.TYPE_RIVAL_ATTACK or Rivals.site_of(s, army) == null:
			warnings.append("Kayıttaki bir rakip ordusu geçersizdi, kaldırıldı.")
			continue
		army.troops = _known_units(db, army.troops)
		army.target_id = s.village_or_capital(army.target_id).id
		if Combat.total(army.troops) > 0:
			s.rival_attacks.append(army)
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and site.next_attack_at <= 0.0:
			site.next_attack_at = now + Rivals.first_attack_seconds(db, s)
	var claimed: Dictionary = d.get("quests_claimed") if d.get("quests_claimed") is Dictionary else {}
	for k: Variant in claimed:
		if bool(claimed[k]):
			s.quests_claimed[str(k)] = true


## Yalnızca tanımlı birlik türlerini ve pozitif adetleri bırakır.
static func _known_units(db: GameDb, troops: Dictionary[String, int]) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for unit_id: String in troops:
		if db.units.has(unit_id) and troops[unit_id] > 0:
			result[unit_id] = troops[unit_id]
	return result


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
		2:
			# v2 → v3: harita (yerler tohumdan üretilir), seferler, raporlar, işaretler.
			for key: String in ["sites", "flags"]:
				if not d.has(key):
					d[key] = {}
			for key: String in ["moves", "reports"]:
				if not d.has(key):
					d[key] = []
		3:
			# v3 → v4: baskın zamanlayıcısı, açlık sayacı ve görevler. Baskın zamanlayıcısı
			# kayıtta olmadığından okuma sırasında yeni oyundaki gibi (şimdiden ilk baskın süresi) kurulur.
			if not d.has("starvation"):
				d["starvation"] = 0.0
			if not d.has("quests_claimed"):
				d["quests_claimed"] = {}
		4:
			# v4 → v5: birlik donanımı (Silahhane). Eski kayıtlarda tüm birlikler seviye 0, araştırma yok.
			if not d.has("unit_levels"):
				d["unit_levels"] = {}
			if not d.has("research"):
				d["research"] = null
		5:
			# v5 → v6: vali. Eski kayıtlarda vali atanmamış, sıra boş.
			if not d.has("governor"):
				d["governor"] = {"appointed": false, "plan": []}
		6:
			# v6 → v7: kahraman. Eski kayıtlarda yeni oyundaki gibi (seviye 1, tam can) köyde başlar.
			if not d.has("hero"):
				d["hero"] = {}
		7:
			# v7 → v8: maceralar. Eski kayıtlarda macera yok; ilk macera okumada şimdiden bir aralık sonra kurulur.
			if not d.has("adventures"):
				d["adventures"] = {}
		8:
			pass  # v8 → v9: rakip beylikler; okumada tohumdan eklenir (decode, Rivals.ensure).
		9:
			pass  # v9 → v10: rakip saldırıları; okumada açık (varsayılan), ilk deneme şimdiden first_after sonra.
		10:
			pass  # v10 → v11: tabi etme; eski kayıtlarda tabi beylik yok (alanlar varsayılanla okunur).
		18:
			pass  # v18 → v19: rehber kartı; eski kayıtlarda görünür.
		17:
			pass  # v17 → v18: sıralama; savaş puanları eski kayıtlarda 0 başlar.
		16:
			pass  # v16 → v17: unvanlar; okumada o anki nüfus ve bölgelerden hesaplanır (kazanılan düşmez).
		15:
			pass  # v15 → v16: bölgeler + ZP; okumada eksik rakipler tamamlanır, bölgeler kurulur, tur şimdi başlar.
		14:
			pass  # v14 → v15: fetih; rakiplerde sadakat (eksikse okumada tam).
		13:
			pass  # v13 → v14: yeni köy; etkin köy yoksa başkent.
		12:
			pass  # v12 → v13: konumlu seferler; eksik köy bağlantıları (0) okumada/kurallarda başkent sayılır.
		11:
			# v11 → v12: birden çok köy. Köye ait üst düzey alanlar tek köye (başkent, 0,0) taşınır.
			if not d.has("villages"):
				var v := {"id": 1, "x": 0, "y": 0, "capital": true}
				for old_key: String in VILLAGE_KEYS:
					if d.has(old_key):
						v[VILLAGE_KEYS[old_key]] = d[old_key]
						d.erase(old_key)
				d["villages"] = [v]
	return d


## Rakibin seviyesi ve birlikleri veriye uydurulur (veri değişmiş olabilir): tam güç seviyeden yeniden
## hesaplanır, fazla birlik kırpılır, seviye atlama zamanı eksikse kurulur.
static func _fix_rival(db: GameDb, s: GameStateData, site: MapSite, now: float) -> void:
	site.level = clampi(site.level, 1, db.rivals.max_level)
	site.base_troops = Rivals.base_troops(db, site.level)
	for unit_id: String in site.troops.keys():
		site.troops[unit_id] = mini(site.troops[unit_id], site.base_troops.get(unit_id, 0))
		if site.troops[unit_id] <= 0:
			site.troops.erase(unit_id)
	if site.loyalty < 0.0 or site.loyalty > db.rivals.loyalty_max:
		site.loyalty = db.rivals.loyalty_max
	if site.vassal and site.rebellion_check_at <= 0.0:
		site.rebellion_check_at = now + Rivals.rebellion_check_seconds(db, s)
	if site.level >= db.rivals.max_level:
		site.next_level_at = 0.0
	elif site.next_level_at <= 0.0:
		site.next_level_at = now + Rivals.level_up_seconds(db, site.level, s.speed)


static func _is_batch_valid(db: GameDb, batch: TrainingBatch) -> bool:
	return db.units.has(batch.unit_id) and db.units[batch.unit_id].trainable \
			and batch.count > 0 and batch.remaining > 0 and batch.remaining <= batch.count \
			and batch.each_sec > 0.0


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
