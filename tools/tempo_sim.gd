extends SceneTree
## Tempo ölçüm aracı (oyun planı adım 5). Oyunun gerçek çekirdek kurallarıyla (Simulation, Construction,
## Training, Expeditions, Quests) açgözlü bir yapay oyuncu oynatır ve kilometre taşlarının OYUN GÜNÜnü yazar.
## Oyuna dahil değildir; kayıt dosyasına dokunmaz.
##   godot --headless --path . -s res://tools/tempo_sim.gd -- [gün=40] [hız=1] [tohum=42] [medeniyet]
##
## Yapay oyuncu (vali benzeri, bilinçli olarak sade):
##   - Her köyde arazi yuvası: en düşük seviyeli alan (tahıl açığa yaklaşırsa önce tarla); para yetince başlatır.
##   - Köy yuvası: gereksinimi tamam, depoya sığan binalardan ağırlıklı en ucuzu (Konak ×0,5, depolama ×0,6;
##     bir kaynak depoyu %90 doldurduysa veya istenen arazi depoya sığmıyorsa depolama öncelikli).
##   - Görev ödüllerini alır. Göçmen açılınca (Konak 10 + köy hakkı) eğitir, en yakın boş kareye köy kurar.
##   - Ordu kurmaz, yağma yapmaz, vaha ilhak etmez, maceraya gitmez; baskınlar ve rakip saldırıları kapalı.
##   Gerçek bir oyuncu yağma ve vahalarla daha hızlı ilerler: sonuçlar kötümser bir alt sınırdır.

const STEP_HOURS := 0.25
const CROP_MARGIN_PER_HOUR := 3.0

var db: GameDb
var s: GameStateData
var t0 := 1000.0
var t := 1000.0
var milestones: Dictionary = {}
var log_lines: PackedStringArray = []
var next_log_day := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var days := float(args[0]) if args.size() > 0 else 40.0
	var speed := int(args[1]) if args.size() > 1 else 1
	var map_seed := int(args[2]) if args.size() > 2 else 42
	var civ := args[3] if args.size() > 3 else ""   # medeniyet (ör. roma; boşsa varsayılan)
	db = GameDb.load_from_dir("res://data")
	if not db.is_valid():
		print("Veri hatalı: ", db.errors)
		quit(1)
		return
	s = GameStateData.create_new(db, t0, map_seed, GameStateData.MODE_SINGLE, 0, 0, civ)
	s.speed = speed
	s.raid_enabled = false
	Rivals.set_attacks_enabled(db, s, false, t0)
	s.adventure_next = 0.0
	var step := STEP_HOURS * 3600.0 / speed
	var end := t0 + days * 86400.0 / speed
	while t < end:
		t += step
		Simulation.advance(db, s, t)
		_act()
		_record()
	_report(days, speed, map_seed)
	quit()


func _day() -> float:
	return (t - t0) * s.speed / 86400.0


func _mark(name: String) -> void:
	if not milestones.has(name):
		milestones[name] = _day()


# --- Yapay oyuncu ---

func _act() -> void:
	for quest in db.quests:
		if Quests.check_claim(db, s, quest.id) == Quests.RESULT_OK:
			Quests.claim(db, s, quest.id)
	var context := s.village
	for v in s.villages:
		s.use_village(v)
		var field_blocked_by_capacity := _field_slot()
		_building_slot(field_blocked_by_capacity)
		_settler()
	s.use_village(context)


## Arazi yuvası. Dönen: istenen arazi depoya sığmadığı için mi beklendi.
func _field_slot() -> bool:
	if s.queue.has(GameStateData.SLOT_FIELD):
		return false
	var crop_tight := Economy.net_per_hour(db, s)["crop"] / s.speed < CROP_MARGIN_PER_HOUR
	var best := -1
	var best_key := Vector2(INF, INF)
	for i in s.field_levels.size():
		if s.field_levels[i] >= db.fields.max_level:
			continue
		var is_crop := Construction.field_type(db, i).resource == db.balance.upkeep_resource
		var cost := Construction.field_cost(db, s, i)
		var key := Vector2(s.field_levels[i] - (2 if crop_tight and is_crop else 0), _sum(cost))
		if key < best_key:
			best_key = key
			best = i
	if best < 0:
		return false
	var result := Construction.check_field_upgrade(db, s, best)
	if result == Construction.RESULT_OK:
		Construction.start_field_upgrade(db, s, best, t)
	return result == Construction.FAIL_CAPACITY


func _building_slot(storage_first: bool) -> void:
	if s.queue.has(GameStateData.SLOT_VILLAGE):
		return
	var full := false
	for res_id in db.resource_ids:
		if s.resources[res_id] >= 0.9 * Economy.capacity(db, s, res_id):
			full = true
	var best := ""
	var best_score := INF
	for building_id in db.building_ids:
		var result := Construction.check_building_upgrade(db, s, building_id)
		if result != Construction.RESULT_OK and result != Construction.FAIL_RESOURCES:
			continue
		var b := db.buildings[building_id]
		var score := _sum(Construction.building_cost(db, s, building_id))
		if b.has_effect("construction_time_factor"):
			score *= 0.5
		if b.has_effect("storage"):
			score *= 0.2 if (full or storage_first) else 0.6
		if score < best_score:
			best_score = score
			best = building_id
	if not best.is_empty() and Construction.check_building_upgrade(db, s, best) == Construction.RESULT_OK:
		Construction.start_building_upgrade(db, s, best, t)


func _settler() -> void:
	var settlers := Villages.settler_units(db).filter(func(u: String) -> bool: return u in Civilizations.units(db, s))
	if settlers.is_empty():
		return
	var unit_id: String = settlers[0]   # oyuncunun medeniyetinin göçmeni
	if s.troops.get(unit_id, 0) > 0:
		var tile := _free_tile_near(s.village.x, s.village.y)
		if tile.x < 999 and Expeditions.send(db, s, Expedition.TYPE_SETTLE, tile.x, tile.y,
				{unit_id: 1} as Dictionary[String, int], t) == Expeditions.RESULT_OK:
			_mark("Göçmen yola çıktı (%d. köy)" % (s.villages.size() + 1))
		return
	if Villages.used(db, s) >= Villages.slots(db, s) or not Training.is_unlocked(db, s, unit_id):
		return
	if Training.queued_count(s, unit_id) > 0:
		return
	for v in s.villages:
		if v.troops.get(unit_id, 0) > 0:
			return
	if Training.check_train(db, s, unit_id, 1) == Training.RESULT_OK:
		Training.start(db, s, unit_id, 1, t)
		_mark("Göçmen eğitimi başladı (%d. köy için)" % (s.villages.size() + 1))


func _free_tile_near(x: int, y: int) -> Vector2i:
	var best := Vector2i(999, 999)
	var best_d := INF
	var r := World.radius(db, s)
	for ty in range(-r, r + 1):
		for tx in range(-r, r + 1):
			var d := Vector2(tx - x, ty - y).length()
			if d >= 2.0 and d < best_d and Villages.is_free_tile(db, s, tx, ty):
				best_d = d
				best = Vector2i(tx, ty)
	return best


static func _sum(cost: Dictionary[String, int]) -> float:
	var total := 0.0
	for k: String in cost:
		total += cost[k]
	return total


# --- Ölçüm ---

func _record() -> void:
	var capital := s.capital()
	var population := Titles.total_population(db, s)
	for threshold: int in [100, 200, 350, 600]:
		if population >= threshold:
			_mark("toplam nüfus %d" % threshold)
	for rank in range(1, db.titles.titles.size()):
		if s.title_rank >= rank:
			_mark("unvan %s" % db.titles.titles[rank]["name"])
	var konak := 0
	for b in db.buildings_with_effect("construction_time_factor"):
		konak = maxi(konak, capital.building_levels.get(b.id, 0))
	if konak >= 10:
		_mark("başkent Konak 10")
	var min_field: int = capital.field_levels.min()
	if min_field >= 5:
		_mark("başkent tüm araziler 5")
	if min_field >= 10:
		_mark("başkent tüm araziler 10")
	var all_max := min_field >= db.fields.max_level
	for building_id in db.building_ids:
		if capital.building_levels.get(building_id, 0) < db.buildings[building_id].max_level:
			all_max = false
	if all_max:
		_mark("başkent her şey en üstte")
	for n in range(2, 7):
		if s.villages.size() >= n:
			_mark("%d. köy kuruldu" % n)
	if _day() >= next_log_day:
		var avg_field := 0.0
		for level in capital.field_levels:
			avg_field += level
		avg_field /= capital.field_levels.size()
		log_lines.append("  gün %4.1f | köy %d | nüfus %3d | %-10s | başkent Konak %2d, arazi ort. %4.1f (en düşük %d) | rakip sv. %s" % [
				_day(), s.villages.size(), population, db.titles.titles[s.title_rank]["name"], konak, avg_field,
				min_field, _rival_levels()])
		next_log_day += 5.0


func _rival_levels() -> String:
	var levels: PackedStringArray = []
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival():
			World.update_site(db, s, site, t)
			levels.append(str(site.level))
	return ",".join(levels)


func _report(days: float, speed: int, map_seed: int) -> void:
	print("Tempo ölçümü: %d oyun günü, hız ×%d, tohum %d (günler OYUN günüdür; ×10'da gerçek gün = oyun günü ÷ 10)" % [
			roundi(days), speed, map_seed])
	var names := milestones.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return milestones[a] < milestones[b])
	for name: String in names:
		print("  %-40s %5.1f" % [name, milestones[name]])
	print("Gidişat:")
	for line in log_lines:
		print(line)
