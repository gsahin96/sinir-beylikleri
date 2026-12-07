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
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if x == 0 and y == 0:
				continue
			if s.site_at(x, y) != null or any_at(s, x, y) or s.any_village_at(x, y) != null:
				continue
			if World.terrain(db, s.map_seed, x, y) not in db.hero.adventures.terrains:
				continue
			result.append(Vector2i(x, y))
	return result


## Sıradaki olay anı: en erken kaybolma veya bir sonraki çıkış; yoksa INF.
static func next_event_time(s: GameStateData) -> float:
	var best := s.adventure_next if s.adventure_next > 0.0 else INF
	for a in s.adventures:
		best = minf(best, a.expires_at)
	return best


## `t` anındaki macera olaylarını uygular. Olayları döndürür:
##   {"kind": "expired", "adventure": Adventure}
##   {"kind": "spawned", "adventure": Adventure}
static func tick(db: GameDb, s: GameStateData, t: float) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for a in s.adventures.duplicate():
		if a.expires_at <= t:
			s.adventures.erase(a)
			results.append({"kind": "expired", "adventure": a})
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
	return report
