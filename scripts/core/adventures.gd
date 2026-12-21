class_name Adventures
extends RefCounted
## Maceralar. Saf fonksiyonlar. Kurallar data/hero.json › adventures (AdventuresDef).
##   Her interval_hours / hız saniyede bir, boş bir kareye (köy, oba/vaha ve başka macera dışı; izinli
##   arazi) bir macera çıkar; en fazla max_active. lifetime_hours / hız sonra kaybolur.
##   Yalnızca kahraman gidebilir (Expedition.TYPE_ADVENTURE). Varışta macera hâlâ duruyorsa:
##     can kaybı = health_base + rastgele(0..health_random) + health_per_distance × uzaklık
##     kahraman sağ kalırsa: deneyim = xp_base + xp_per_distance × uzaklık,
##     ödül = rastgele bir kaynaktan taban(reward_base + reward_per_distance × uzaklık), dönüşte depoya.
##   Kahraman ölürse ödül ve deneyim yok. Macera her durumda haritadan kalkar.
## Rastgelelik kayıtta saklanan tohumlu üreteçle (s.adventure_rng): çevrimdışı ilerlemede de aynı sonuç.


## Oyuncunun ilk macerası çıktı mı (s.flags; ilk macera köye yakın çıkar).
const FIRST_FLAG := "first_adventure"
## Sağ dönülen macera sayısı (s.counters; görevler).
const COUNTER := "adventures"


static func interval_sec(db: GameDb, s: GameStateData) -> float:
	return db.hero.adventures.interval_hours * 3600.0 / s.speed


## Yeni oyuncunun ilk macerasına kalan süre (oyun saati ÷ hız; 0 = ilk ilerlemede çıkar).
static func first_delay_sec(db: GameDb, s: GameStateData) -> float:
	return db.hero.adventures.first_after_hours * 3600.0 / s.speed


static func lifetime_sec(db: GameDb, s: GameStateData) -> float:
	return db.hero.adventures.lifetime_hours * 3600.0 / s.speed


static func at(s: GameStateData, x: int, y: int) -> Adventure:
	for a in s.adventures:
		if a.x == x and a.y == y:
			return a
	return null


## Karede herhangi bir oyuncunun macerası var mı (kare doluluğu; bağlam oyuncusu gerekmez).
static func any_at(s: GameStateData, x: int, y: int) -> bool:
	for p in s.players:
		for a in p.adventures:
			if a.x == x and a.y == y:
				return true
	return false


static func by_id(s: GameStateData, id: int) -> Adventure:
	for a in s.adventures:
		if a.id == id:
			return a
	return null


## Macera çıkabilecek kareler (verideki sırayla taranır, sonuç her tohumda aynıdır).
static func free_tiles(db: GameDb, s: GameStateData) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var r := World.radius(db, s)
	# Dolu kareler bir kez toplanır (her karede tüm oyuncuların macera ve köy listesini taramak 51×51'de
	# macera başına ~50 ms sürüyordu; sonuç ve sırası aynı).
	var taken: Dictionary[Vector2i, bool] = {}
	for p in s.players:
		for a in p.adventures:
			taken[Vector2i(a.x, a.y)] = true
		for v in p.villages:
			taken[Vector2i(v.x, v.y)] = true
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if x == 0 and y == 0:
				continue
			if taken.has(Vector2i(x, y)) or s.site_at(x, y) != null:
				continue
			if World.tile_terrain(db, s, x, y) not in db.hero.adventures.terrains:
				continue
			result.append(Vector2i(x, y))
	return result


## Sıradaki olay anı: en erken kaybolma, bir sonraki çıkış veya macera sırasından gönderme; yoksa INF.
static func next_event_time(db: GameDb, s: GameStateData) -> float:
	var best := s.adventure_next if s.adventure_next > 0.0 else INF
	for a in s.adventures:
		if not _waits(s, a.id):   # kahramanın gittiği ve sıradaki macera kaybolmaz (tick)
			best = minf(best, a.expires_at)
	return minf(best, queue_dispatch_time(db, s))


# --- Macera sırası (Görkem'in isteği, 2026-12-07) ---
# Kahraman seferdeyken (veya ölüyken) oyuncu maceraları sıraya koyar; kahraman köyüne dönüp sıradaki maceradan
# sağ çıkacak kadar iyileşince (en kötü can kaybı + 1) kendiliğinden yola çıkar. Sıradaki macera kaybolmaz, kahramanı
# bekler (Görkem, 2026-12-21); sıradan çıkarılınca süresi dolmuşsa kaybolur.

const FAIL_QUEUE_INVALID := "queue_invalid"
const FAIL_QUEUE_FULL := "queue_full"


## Sıradaki maceralar (sırayla; kaybolanlar atlanır).
static func queued(s: GameStateData) -> Array[Adventure]:
	var result: Array[Adventure] = []
	for id in s.adventure_queue:
		var a := by_id(s, id)
		if a != null:
			result.append(a)
	return result


static func is_queued(s: GameStateData, adventure_id: int) -> bool:
	return adventure_id in s.adventure_queue


## Maceranın sıradaki yeri (1'den; sırada değilse 0).
static func queue_position(s: GameStateData, adventure_id: int) -> int:
	return s.adventure_queue.find(adventure_id) + 1


static func enqueue(db: GameDb, s: GameStateData, adventure_id: int) -> String:
	if by_id(s, adventure_id) == null or is_queued(s, adventure_id) or _targeted(s, adventure_id):
		return FAIL_QUEUE_INVALID
	if s.adventure_queue.size() >= db.hero.adventures.max_active:
		return FAIL_QUEUE_FULL
	s.adventure_queue.append(adventure_id)
	return ""


static func dequeue(s: GameStateData, adventure_id: int) -> bool:
	if not is_queued(s, adventure_id):
		return false
	s.adventure_queue.erase(adventure_id)
	return true


## Kahramanın şu an gittiği macera mı.
static func _targeted(s: GameStateData, adventure_id: int) -> bool:
	for move in s.moves:
		if move.type == Expedition.TYPE_ADVENTURE and move.target_id == adventure_id:
			return true
	return false


## Kahramanı bekleyen macera (gidiliyor ya da sırada): süresi dolsa da kaybolmaz.
static func _waits(s: GameStateData, adventure_id: int) -> bool:
	return is_queued(s, adventure_id) or _targeted(s, adventure_id)


## Maceradan sağ çıkmak için gereken can: en kötü can kaybı (zırhla) + 1, en fazla tam can.
static func safe_health(db: GameDb, s: GameStateData, a: Adventure) -> float:
	var rules := db.hero.adventures
	var home := s.hero_home_village()
	var distance := Vector2(a.x - home.x, a.y - home.y).length()
	var worst := (rules.health_base + rules.health_random + rules.health_per_distance * distance) \
			* maxf(0.0, 1.0 - HeroItems.bonus(db, s, "adventure_damage"))
	return minf(worst + 1.0, db.hero.max_health)


## Sıradan gönderme anı: kahraman köyünde, yaşıyor ve sıradaki maceraya yetecek canı varsa şimdi (s.last), canı
## azsa iyileşeceği an; aksi halde INF.
static func queue_dispatch_time(db: GameDb, s: GameStateData) -> float:
	if s.adventure_queue.is_empty() or s.hero_dead or Hero.is_away(s):
		return INF
	var next := queued(s)
	if next.is_empty():
		return s.last   # yalnızca kaybolmuş kayıtlar: tick temizler
	var missing := safe_health(db, s, next[0]) - s.hero_health
	if missing <= 0.0:
		return s.last
	var rate := Hero.regen_per_second(db, s)
	return s.last + missing / rate if rate > 0.0 else INF


## `t` anındaki macera olaylarını uygular. Olayları döndürür:
##   {"kind": "expired", "adventure": Adventure}
##   {"kind": "spawned", "adventure": Adventure}
static func tick(db: GameDb, s: GameStateData, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for a in s.adventures.duplicate():
		# Kahraman yoldayken süresi dolan macera onu bekler (Görkem, 2026-12-16: "kahraman maceraya giderken macera
		# bitiyor": varınca macerayı bulamayıp geri dönüyordu); sıradaki de (2026-12-21: "kahraman dönmeden kayboluyor").
		if a.expires_at <= t and not _waits(s, a.id):
			s.adventures.erase(a)
			s.adventure_queue.erase(a.id)
			results.append({"kind": "expired", "adventure": a})
	# Kaybolmuş kayıtlar sıradan düşer; kahraman hazırsa sıradaki maceraya gönderilir.
	for id in s.adventure_queue.duplicate():
		if by_id(s, id) == null:
			s.adventure_queue.erase(id)
	if queue_dispatch_time(db, s) <= t:
		var sent := _dispatch(db, s, t)
		if not sent.is_empty():
			results.append(sent)
	if s.adventure_next > 0.0 and s.adventure_next <= t:
		s.adventure_next = t + interval_sec(db, s)
		if s.adventures.size() < db.hero.adventures.max_active:
			var tiles := free_tiles(db, s)
			if not s.flags.get(FIRST_FLAG, false):
				# İlk macera köye yakın: kahraman erkenden deneyim kazanabilsin.
				var near: Array[Vector2i] = []
				for tile in tiles:
					if World.village_distance(s, tile.x, tile.y) <= db.hero.adventures.first_max_distance:
						near.append(tile)
				if not near.is_empty():
					tiles = near
			if not tiles.is_empty():
				s.flags[FIRST_FLAG] = true
				var rng := SeededRandom.new(s.adventure_rng)
				var tile := tiles[rng.next_int(tiles.size())]
				s.adventure_rng = rng.state()
				var a := Adventure.new()
				a.id = s.take_id()
				a.x = tile.x
				a.y = tile.y
				a.expires_at = t + lifetime_sec(db, s)
				s.adventures.append(a)
				results.append({"kind": "spawned", "adventure": a})
	return results


## Sıranın başındaki maceraya kahramanı gönderir (kahramanın köyünden). Gönderilemeyen macera sıradan düşer.
## Dönen: {"kind": "dispatched", "adventure": Adventure} veya {} (gönderilemedi).
static func _dispatch(db: GameDb, s: GameStateData, t: float) -> Dictionary:
	var previous := s.use_village(s.hero_home_village())
	var result := {}
	while not s.adventure_queue.is_empty():
		var a := by_id(s, s.adventure_queue[0])
		s.adventure_queue.remove_at(0)
		if a == null:
			continue
		var empty: Dictionary[String, int] = {}
		if Expeditions.send(db, s, Expedition.TYPE_ADVENTURE, a.x, a.y, empty, t, true) == Expeditions.RESULT_OK:
			result = {"kind": "dispatched", "adventure": a}
			break
	s.use_village(previous)
	return result


## Varışta maceranın sonucu. Kahraman ölürse ödülsüz. Rapor sözlüğü döndürür
## (Expeditions.REPORT_ADVENTURE; hero özeti ve loot içinde).
static func resolve(db: GameDb, s: GameStateData, a: Adventure, t: float) -> Dictionary:
	var rules := db.hero.adventures
	var distance := World.village_distance(s, a.x, a.y)   # bağlam: kahramanın çıktığı köy
	var rng := SeededRandom.new(s.adventure_rng)
	var damage := rules.health_base + rng.next_int(rules.health_random + 1) + rules.health_per_distance * distance
	var reward_res: String = db.resource_ids[rng.next_int(db.resource_ids.size())]
	s.adventure_rng = rng.state()
	s.adventures.erase(a)

	damage *= maxf(0.0, 1.0 - HeroItems.bonus(db, s, "adventure_damage"))   # zırh
	var before := s.hero_health
	var died := Hero.lose_health(s, damage)
	var xp := 0.0
	var levels := 0
	var loot: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		loot[res_id] = 0
	if not died:
		s.counters[COUNTER] = int(s.counters.get(COUNTER, 0)) + 1
		xp = rules.xp_base + rules.xp_per_distance * distance
		levels = Hero.gain_xp(db, s, xp)
		loot[reward_res] = floori(rules.reward_base + rules.reward_per_distance * distance)
	var found := HeroItems.roll(db, s, distance) if not died else {}
	var scroll := HeroItems.roll_scroll(db, s, distance) if not died else {}
	var purse := Gold.roll_purse(db, s, distance) if not died else 0
	if purse > 0:
		loot[Gold.ID] = purse   # kese: ganimetle dönüşte hazineye (Economy.gain)
	var revive := HeroItems.roll_revive(db, s) if not died else {}
	var reset := HeroItems.roll_reset(db, s) if not died else {}

	s.flags["adventure_done"] = true
	var report := Expeditions.make_report(Expeditions.REPORT_ADVENTURE, t, null)
	report["x"] = a.x
	report["y"] = a.y
	report["win"] = not died
	report["loot"] = loot
	report["hero"] = {"present": true, "xp": xp, "health_lost": before - s.hero_health, "died": died,
			"levels": levels, "level": Hero.level(db, s)}
	if not found.is_empty():
		report["item"] = found   # {"item": kimlik, "kept": çantaya girdi mi}
	if not scroll.is_empty():
		report["scroll"] = scroll   # {"tier", "kept"}
	if not revive.is_empty():
		report["revive"] = revive   # {"kept"}: canlandırma parşömeni
	if not reset.is_empty():
		report["reset"] = reset   # {"kept"}: sıfırlama parşömeni
	return report
