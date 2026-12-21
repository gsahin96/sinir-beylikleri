extends TestCase
## Maceralar: çıkma aralığı, en fazla sayı, kaybolma, boş kare seçimi, tohumla aynı sonuç, macera seferi
## (can kaybı, deneyim, ödül, ölüm), varmadan kaybolan macera ve kayıt v8.

const INTERVAL := 3.0 * 3600.0   # hız ×1 (hero.json › adventures.interval_hours)
const LIFETIME := 24.0 * 3600.0


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## Kahraman köyde, maceralar açık (ilk çıkış 1000 + 8 sa), hız ×1.
func _state() -> GameStateData:
	var s := with_hero(new_state(1000.0))
	s.adventure_next = 1000.0 + INTERVAL
	return s


## Durumda ilk boş kareye elle bir macera koyar.
func _place(s: GameStateData, expires_at: float = 1.0e12) -> Adventure:
	var tile: Vector2i = Adventures.free_tiles(real_db(), s)[0]
	var a := Adventure.new()
	a.id = s.take_id()
	a.x = tile.x
	a.y = tile.y
	a.expires_at = expires_at
	s.adventures.append(a)
	return a


func test_new_game_schedules_first_adventure() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 7)
	check(s.adventures.is_empty())
	check_approx(s.adventure_next, 1000.0 + db.hero.adventures.first_after_hours * 3600.0 / s.speed, 0.001,
			"ilk macera first_after_hours sonra (0 = hemen)")
	Simulation.advance(db, s, s.adventure_next + 0.001)
	check_eq(s.adventures.size(), 1, "oyunun başında bir macera")
	var a := s.adventures[0]
	check(World.village_distance(s, a.x, a.y) <= db.hero.adventures.first_max_distance, "ilk macera köye yakın")
	check_approx(s.adventure_next, s.last + INTERVAL / s.speed, 1.0, "sonrakiler interval_hours arayla")


func test_spawn_on_free_tile_and_expire() -> void:
	var db := real_db()
	var s := _state()
	var events := Simulation.advance(db, s, 1000.0 + INTERVAL + 1.0)
	check_eq(s.adventures.size(), 1)
	var a := s.adventures[0]
	check(not (a.x == 0 and a.y == 0), "köyde değil")
	check(s.site_at(a.x, a.y) == null, "oba/vaha üstünde değil")
	check(World.terrain(db, s.map_seed, a.x, a.y) != "water", "gölde değil")
	check_approx(a.expires_at, 1000.0 + INTERVAL + LIFETIME, 0.001)
	check_approx(s.adventure_next, 1000.0 + 2.0 * INTERVAL, 0.001)
	check(events.any(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_ADVENTURE))
	# max_active aralıkta max_active macera; bir aralık daha: üst sınır aşılmaz.
	var most := db.hero.adventures.max_active
	Simulation.advance(db, s, 1000.0 + most * INTERVAL + 1.0)
	check_eq(s.adventures.size(), most)
	Simulation.advance(db, s, 1000.0 + (most + 1) * INTERVAL + 1.0)
	check_eq(s.adventures.size(), most, "en fazla max_active")
	Simulation.advance(db, s, 1000.0 + INTERVAL + LIFETIME + 1.0)
	check(Adventures.by_id(s, a.id) == null, "ilk macera 24 saat sonra kayboldu")


func test_same_seed_same_adventures() -> void:
	var db := real_db()
	var a := _state()
	var b := _state()
	Simulation.advance(db, a, 1000.0 + 3.0 * INTERVAL + 1.0)
	Simulation.advance(db, b, 1000.0 + 3.0 * INTERVAL + 1.0)
	var keys_a := a.adventures.map(func(x: Adventure) -> String: return x.key())
	var keys_b := b.adventures.map(func(x: Adventure) -> String: return x.key())
	check_eq(keys_a, keys_b, "tohumlu üreteç: aynı kareler")


func test_send_rules() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["kisla"] = 1
	s.troops["mizrakci"] = 2
	var a := _place(s)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ADVENTURE, a.x, a.y, {} as Dictionary[String, int], true),
			Expeditions.RESULT_OK)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ADVENTURE, a.x, a.y, _troops({"mizrakci": 1}), true),
			Expeditions.FAIL_HERO_ONLY, "birlik gidemez")
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ADVENTURE, a.x, a.y, {} as Dictionary[String, int], false),
			Expeditions.FAIL_HERO_ONLY)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ADVENTURE, 0, 0, {} as Dictionary[String, int], true),
			Expeditions.FAIL_INVALID_TARGET, "macera olmayan kare")
	Hero.die(s)
	check_eq(Expeditions.check_send(db, s, Expedition.TYPE_ADVENTURE, a.x, a.y, {} as Dictionary[String, int], true),
			Expeditions.FAIL_HERO_UNAVAILABLE)


func test_adventure_rewards() -> void:
	var db := real_db()
	var s := _state()
	var a := _place(s)
	var d := World.distance(a.x, a.y)
	var wood_before: float = s.resources["wood"]
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ADVENTURE, a.x, a.y, {} as Dictionary[String, int], 1000.0, true),
			Expeditions.RESULT_OK)
	check_eq(s.moves[0].target_id, a.id)
	check_approx(s.moves[0].end_time, 1000.0 + d / 8.0 * 3600.0, 0.001, "kahramanın hızıyla")
	var arrival: float = s.moves[0].end_time
	Simulation.advance(db, s, arrival + 0.001)
	var report := s.reports[0]
	check_eq(report["kind"], Expeditions.REPORT_ADVENTURE)
	check(report["win"], "sağ kaldı")
	check(s.flags.get("adventure_done", false), "görev işareti: macera tamamlandı")
	var hero: Dictionary = report["hero"]
	var lost: float = hero["health_lost"]
	check(lost >= 5.0 + 2.0 * d - 0.001 and lost <= 20.0 + 2.0 * d + 0.001, "can kaybı 5 + (0–15) + 2 × uzaklık: %f" % lost)
	check_approx(hero["xp"], db.hero.adventures.xp_base + db.hero.adventures.xp_per_distance * d, 0.0001)
	check_eq(Combat.total(report["loot"]), floori(100.0 + 40.0 * d), "tek kaynaktan ödül")
	check(Adventures.by_id(s, a.id) == null, "macera haritadan kalktı")
	var back := s.moves[0]
	check(back.is_return() and back.hero, "kahraman döner")
	Simulation.advance(db, s, back.end_time + 0.001)
	check(Hero.is_home(s))
	var gained := 0.0
	for res_id in db.resource_ids:
		gained += s.resources[res_id]
	check(gained > wood_before * 4.0, "ödül depoya girdi")


func test_hero_can_die_on_adventure() -> void:
	var db := real_db()
	var s := _state()
	var a := _place(s)
	s.hero_health = 1.0
	Expeditions.send(db, s, Expedition.TYPE_ADVENTURE, a.x, a.y, {} as Dictionary[String, int], 1000.0, true)
	# Yolda iyileşme: en fazla birkaç can; kayıp en az 5 + 2 × uzaklık.
	Simulation.advance(db, s, s.moves[0].end_time + 0.001)
	var report := s.reports[0]
	check(not report["win"])
	check(report["hero"]["died"])
	check_eq(Combat.total(report["loot"]), 0, "ölürse ödül yok")
	check_approx(report["hero"]["xp"], 0.0, 0.0001)
	check(s.hero_dead)
	check(s.moves.is_empty())


## Görkem (2026-12-16): "kahraman maceraya giderken macera bitiyor": süresi kahraman yoldayken dolan macera artık onu
## bekler (önceden kaybolur, kahraman varınca geri dönerdi).
func test_adventure_waits_for_hero_on_the_way() -> void:
	var db := real_db()
	var s := _state()
	var a := _place(s, 1000.0 + 60.0)  # varıştan önce süresi dolar
	var other := _place(s, 1000.0 + 60.0)   # kimsenin gitmediği macera
	Expeditions.send(db, s, Expedition.TYPE_ADVENTURE, a.x, a.y, {} as Dictionary[String, int], 1000.0, true)
	Simulation.advance(db, s, 1000.0 + 120.0)
	check(Adventures.by_id(s, a.id) != null, "kahramanın gittiği macera durur")
	check(Adventures.by_id(s, other.id) == null, "öbürü kaybolur")
	Simulation.advance(db, s, s.moves[0].end_time + 0.001)
	check_eq(s.reports.size(), 1, "macera raporu")
	check(Adventures.by_id(s, a.id) == null, "macera bitti")
	check(s.moves[0].is_return() and s.moves[0].hero)


func test_save_v8_round_trip_and_v7_migration() -> void:
	var db := real_db()
	var s := _state()
	var a := _place(s)
	Expeditions.send(db, s, Expedition.TYPE_ADVENTURE, a.x, a.y, {} as Dictionary[String, int], 1000.0, true)
	var text := JSON.stringify(SaveCodec.encode(s), "", false, true)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1500.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check(SaveCodec.CURRENT_VERSION >= 8, "v8 veya sonrası")
	check_eq(loaded.adventures.size(), 1)
	check_eq(loaded.adventures[0].key(), a.key())
	check_approx(loaded.adventure_next, s.adventure_next)
	check_eq(loaded.adventure_rng, s.adventure_rng)
	check_eq(loaded.moves[0].type, Expedition.TYPE_ADVENTURE)
	check_eq(loaded.moves[0].target_id, a.id)
	check(loaded.next_id > a.id, "kimlik sayacı maceraları da sayar")

	var old := SaveCodec.encode(new_state())
	old = flatten_villages(old)
	old["version"] = 7
	old.erase("adventures")
	warnings.clear()
	var migrated := SaveCodec.decode(db, old, 2000.0, warnings)
	check(warnings.is_empty(), "göç uyarısız olmalı: %s" % warnings)
	check(migrated.adventures.is_empty())
	check(migrated.adventure_next > 2000.0, "ilk macera şimdiden bir aralık sonra")


func test_adventure_data_is_validated() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	files["hero"]["adventures"]["terrains"] = ["grass", "lava"]
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["hero.json", "adventures.terrains[1]", "'lava' tanımlı değil"])


# --- Macera sırası ---

## Durumda verilen kareye macera koyar.
func _place_at(s: GameStateData, x: int, y: int) -> Adventure:
	var a := Adventure.new()
	a.id = s.take_id()
	a.x = x
	a.y = y
	a.expires_at = 1.0e12
	s.adventures.append(a)
	return a


func test_queue_sends_hero_when_back() -> void:
	var db := real_db()
	var s := _state()
	var tiles := Adventures.free_tiles(db, s)
	var first := _place_at(s, tiles[0].x, tiles[0].y)
	var second := _place_at(s, tiles[1].x, tiles[1].y)
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ADVENTURE, first.x, first.y, {} as Dictionary[String, int], 1000.0,
			true), Expeditions.RESULT_OK)
	check_eq(Adventures.enqueue(db, s, first.id), Adventures.FAIL_QUEUE_INVALID, "gidilen macera sıraya girmez")
	check_eq(Adventures.enqueue(db, s, second.id), "")
	check_eq(Adventures.queue_position(s, second.id), 1)
	check_eq(Adventures.enqueue(db, s, second.id), Adventures.FAIL_QUEUE_INVALID, "iki kez girmez")
	# İlk macera ve dönüş; kahraman yeterince canlıysa hemen ikinciye çıkar.
	var arrival := s.moves[0].end_time
	Simulation.advance(db, s, arrival + 0.001)
	s.hero_health = db.hero.max_health
	var back := s.moves[0]
	var events := Simulation.advance(db, s, back.end_time + 0.001)
	check(events.any(func(e: Dictionary) -> bool:
		return e["type"] == Simulation.EVENT_ADVENTURE and e["result"]["kind"] == "dispatched"), "sıradan gönderildi")
	check(s.adventure_queue.is_empty())
	check_eq(s.moves.size(), 1)
	check_eq(s.moves[0].type, Expedition.TYPE_ADVENTURE)
	check_eq(s.moves[0].target_id, second.id)


func test_queue_waits_for_health() -> void:
	var db := real_db()
	var s := _state()
	var tiles := Adventures.free_tiles(db, s)
	var a := _place_at(s, tiles[0].x, tiles[0].y)
	s.hero_health = 5.0
	check_eq(Adventures.enqueue(db, s, a.id), "")
	var need := Adventures.safe_health(db, s, a)
	var wait := Adventures.queue_dispatch_time(db, s) - s.last
	check_approx(wait, (need - 5.0) / Hero.regen_per_second(db, s), 0.01, "iyileşince gider")
	Simulation.advance(db, s, s.last + wait - 1.0)
	check(s.moves.is_empty(), "henüz gitmedi")
	Simulation.advance(db, s, s.last + 2.0)
	check_eq(s.moves.size(), 1, "yeterince iyileşince yola çıktı")
	check(s.hero_health >= need - 0.01)


## Görkem (2026-12-21): "sıradaki maceralar kahraman dönmeden kayboluyor". Sıradaki macera da gidilen gibi bekler
## (kahraman seferde ya da ölüyken); sıradan çıkarılınca süresi dolmuşsa kaybolur.
func test_queued_adventure_waits_for_hero() -> void:
	var db := real_db()
	var s := _state()
	var tiles := Adventures.free_tiles(db, s)
	var first := _place_at(s, tiles[0].x, tiles[0].y)
	var second := _place_at(s, tiles[1].x, tiles[1].y)
	second.expires_at = s.last + 60.0
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ADVENTURE, first.x, first.y, {} as Dictionary[String, int], 1000.0,
			true), Expeditions.RESULT_OK)
	check_eq(Adventures.enqueue(db, s, second.id), "")
	Simulation.advance(db, s, s.moves[0].end_time + 0.001)
	check(Adventures.by_id(s, second.id) != null, "sıradaki macera kahraman dönmeden kaybolmadı")
	s.hero_health = db.hero.max_health
	Simulation.advance(db, s, s.moves[0].end_time + 0.001)
	check(not s.moves.is_empty() and s.moves[0].target_id == second.id, "kahraman dönünce sıradakine gitti")


func test_queue_waits_for_dead_hero_and_dequeued_expires() -> void:
	var db := real_db()
	var s := _state()
	var tiles := Adventures.free_tiles(db, s)
	var a := _place_at(s, tiles[0].x, tiles[0].y)
	a.expires_at = s.last + 100.0
	Hero.die(s)
	check_eq(Adventures.enqueue(db, s, a.id), "")
	check(Adventures.queue_dispatch_time(db, s) == INF, "ölü kahraman gitmez")
	Simulation.advance(db, s, s.last + 200.0)
	check(Adventures.is_queued(s, a.id) and Adventures.by_id(s, a.id) != null, "sıradaki macera bekler")
	check(Adventures.dequeue(s, a.id))
	Simulation.advance(db, s, s.last + 1.0)
	check(Adventures.by_id(s, a.id) == null, "sıradan çıkınca süresi dolmuş macera kaybolur")
	check(Commands.execute(db, s, s.player.id, "queue_adventure", {"adventure_id": a.id}, s.last, false)["code"] \
			== Adventures.FAIL_QUEUE_INVALID)


func test_queue_saved() -> void:
	var db := real_db()
	var s := _state()
	var tiles := Adventures.free_tiles(db, s)
	var a := _place_at(s, tiles[0].x, tiles[0].y)
	var move := Expedition.new()
	move.hero = true
	move.type = Expedition.TYPE_ADVENTURE
	move.end_time = 1.0e9
	s.moves.append(move)
	check(Commands.execute(db, s, s.player.id, "queue_adventure", {"adventure_id": a.id}, 1000.0, false)["ok"])
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, PackedStringArray())
	check_eq(loaded.adventure_queue, [a.id] as Array[int])
	check(Commands.execute(db, loaded, loaded.player.id, "unqueue_adventure", {"adventure_id": a.id}, 1000.0, false)["ok"])
	check(loaded.adventure_queue.is_empty())
