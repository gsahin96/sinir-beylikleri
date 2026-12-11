extends TestCase
## Haritadaki nehirler (Görkem'in kararları, 2026-12-11; CLAUDE.md §4.40; Rivers).


## Elle kurulan nehir: x = 2 boyunca dikey, (2, 5)'te köprü.
func _straight_river(s: GameStateData) -> void:
	var tiles: Array[Vector2i] = []
	for y in range(-7, 8):
		tiles.append(Vector2i(2, y))
	var bridges: Array[Vector2i] = [Vector2i(2, 5)]
	var list: Array[Dictionary] = [{"tiles": tiles, "bridges": bridges}]
	Rivers.set_rivers(s, list)


func test_generation() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42)
	check_eq(s.rivers.size(), int(db.world.river_counts[15]))
	var river: Dictionary = s.rivers[0]
	var tiles: Array = river["tiles"]
	check(tiles.size() >= 10, "nehir haritayı geçer: %d kare" % tiles.size())
	var bridges: Array = river["bridges"]
	check(bridges.size() >= db.world.river_bridges_min and bridges.size() <= db.world.river_bridges_max)
	for b: Vector2i in bridges:
		check(tiles.has(b), "köprü nehrin karesi")
	for pos: Vector2i in tiles:
		check(s.site_at(pos.x, pos.y) == null, "yerin üstünden geçmez")
		check(s.any_village_at(pos.x, pos.y) == null, "köyün üstünden geçmez")
		check(not Villages.is_free_tile(db, s, pos.x, pos.y), "nehre köy kurulmaz")
		check_eq(World.tile_terrain(db, s, pos.x, pos.y), "river")
	for k in range(1, tiles.size()):
		var step: Vector2i = tiles[k] - tiles[k - 1]
		check_eq(absi(step.x) + absi(step.y), 1, "nehir kesintisiz (göller de nehir): %s → %s" % [tiles[k - 1], tiles[k]])
	# Aynı tohum aynı nehir.
	var again := GameStateData.create_new(db, 1000.0, 42)
	check_eq(Rivers.to_list(again), Rivers.to_list(s))
	var big := GameStateData.create_new(db, 1000.0, 7, GameStateData.MODE_MULTIPLAYER, 2, 51)
	check_eq(big.rivers.size(), int(db.world.river_counts[51]))
	for slot in World.spawn_slots(db, big.map_seed, World.size_rules(db, big)):
		check(not Rivers.is_river(big, slot.x, slot.y), "doğma yerinden geçmez")


func test_crossing_and_bridge_detour() -> void:
	var db := real_db()
	var s := new_state()
	_straight_river(s)
	var penalty := db.world.river_crossing_penalty
	check_eq(Rivers.crossings(s, Vector2(0, 0), Vector2(4, 0)), 1)
	check_approx(Rivers.travel_distance(db, s, Vector2i(0, 0), Vector2i(4, 0)), 4.0 + penalty, 0.0001, "düz + ceza")
	check_eq(Rivers.crossings(s, Vector2(0, 5), Vector2(4, 5)), 0, "köprüden geçen ceza almaz")
	check_approx(Rivers.travel_distance(db, s, Vector2i(0, 5), Vector2i(4, 5)), 4.0)
	# (0,4) → (4,4): köprüden dolanmak (2·√5 ≈ 4,47) cezalı düz yoldan (5,5) kısa.
	check_approx(Rivers.travel_distance(db, s, Vector2i(0, 4), Vector2i(4, 4)), 2.0 * sqrt(5.0), 0.0001)
	check_eq(Rivers.route(db, s, Vector2i(0, 4), Vector2i(4, 4)), [Vector2(0, 4), Vector2(2, 5), Vector2(4, 4)] as Array[Vector2])
	check_eq(Rivers.route(db, s, Vector2i(0, 0), Vector2i(1, 0)), [Vector2(0, 0), Vector2(1, 0)] as Array[Vector2],
			"nehri kesmeyen yol düz")
	check_approx(Rivers.travel_distance(db, s, Vector2i(0, 0), Vector2i(1, -3)), sqrt(10.0), 0.0001)


func test_travel_times_use_river_distance() -> void:
	var db := real_db()
	var s := new_state()
	var troops: Dictionary[String, int] = {"mizrakci": 5}
	var plain := Expeditions.travel_time(db, s, troops, 4, 0)
	_straight_river(s)
	var with_river := Expeditions.travel_time(db, s, troops, 4, 0)
	check_approx(with_river, plain * (4.0 + db.world.river_crossing_penalty) / 4.0, 0.01, "sefer yolu nehri geçer")
	var camp := MapSite.new()
	camp.x = 4
	camp.y = 0
	check_approx(Raids.march_seconds(db, s, camp, s.village),
			maxf((4.0 + db.world.river_crossing_penalty) / db.raids.march_speed * 3600.0 / s.speed, db.raids.min_warning_seconds),
			0.01, "eşkıya yürüyüşü de")


func test_save_round_trip_and_migration() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42)
	var d := SaveCodec.encode(s)
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(Rivers.to_list(back), Rivers.to_list(s))
	check_eq(back.river_tiles.size(), s.river_tiles.size(), "dizin kurulur")
	# v39 kaydında nehir yok: okurken üretilir, köylerin ve yerlerin üstünden geçmez.
	d.erase("rivers")
	d["version"] = 39
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	check(not back.rivers.is_empty(), "eski kayda nehir eklenir")
	for pos: Vector2i in back.river_tiles:
		check(back.site_at(pos.x, pos.y) == null and back.any_village_at(pos.x, pos.y) == null)


## Akan su yönü (haritada yalnızca görsel): sırayla kenardan kenara; arada göl varsa göle bakar.
func test_flow_directions() -> void:
	var db := real_db()
	var s := new_state()
	_straight_river(s)
	var first := Rivers.flow(db, s, 2, -7)
	check_eq(first["up"], Vector2i(0, -1), "ilk kare harita kenarından gelir")
	check_eq(first["down"], Vector2i(0, 1))
	var middle := Rivers.flow(db, s, 2, 0)
	check_eq(middle["order"], 7)
	check_eq(middle["up"], Vector2i(0, -1))
	check_eq(middle["down"], Vector2i(0, 1))
	check_eq(Rivers.flow(db, s, 2, 7)["down"], Vector2i(0, 1), "son kare harita kenarına akar")
	check_eq(Rivers.flow(db, s, 3, 0)["up"], Vector2i.ZERO, "nehir dışı")
	# Göl üzerinden geçen nehir: önceki/sonraki kare bitişik değilse aradaki göle bakar.
	var water: String = db.world.noise["water_terrain"]
	var lake := Vector2i(99, 99)
	for y in range(-5, 6):
		for x in range(-6, 7):
			if World.terrain(db, s.map_seed, x, y) == water and World.terrain(db, s.map_seed, x, y - 1) != water \
					and World.terrain(db, s.map_seed, x, y + 1) != water:
				lake = Vector2i(x, y)
	check(lake.x != 99, "haritada tek karelik göl var")
	var tiles: Array[Vector2i] = [lake + Vector2i(0, -1), lake + Vector2i(0, 1)]
	var list: Array[Dictionary] = [{"tiles": tiles, "bridges": [] as Array[Vector2i]}]
	Rivers.set_rivers(s, list)
	check_eq(Rivers.flow(db, s, tiles[0].x, tiles[0].y)["down"], Vector2i(0, 1), "göle akar")
	check_eq(Rivers.flow(db, s, tiles[1].x, tiles[1].y)["up"], Vector2i(0, -1), "gölden çıkar")


## Eski kayıt: göl karesi nehre sayılmamış (zincirde boşluk) ve dolanırken çıkmaz kol kalmış, kolda köprü var.
## Okurken göl nehre eklenir, kol atılır, köprü nehre taşınır.
func test_old_river_is_tidied_on_load() -> void:
	var db := real_db()
	var s := new_state()
	var water: String = db.world.noise["water_terrain"]
	var lake := Vector2i(99, 99)
	for y in range(-5, 6):
		for x in range(-5, 6):
			var ok := World.terrain(db, s.map_seed, x, y) == water and World.terrain(db, s.map_seed, x, y - 1) != water
			ok = ok and World.terrain(db, s.map_seed, x, y + 1) != water and World.terrain(db, s.map_seed, x - 1, y - 1) != water
			if ok and World.terrain(db, s.map_seed, x, y - 2) != water:
				lake = Vector2i(x, y)
	check(lake.x != 99, "haritada uygun göl var")
	var top := lake + Vector2i(0, -1)
	var bottom := lake + Vector2i(0, 1)
	# Sıra: top'un üstü, top'un solu (çıkmaz kol), top, (göl atlanmış) bottom.
	var raw := [[top.x, top.y - 1], [top.x - 1, top.y], [top.x, top.y], [bottom.x, bottom.y]]
	var list: Variant = Rivers.from_list(db, s, [{"tiles": raw, "bridges": [[top.x - 1, top.y]]}])
	var tiles: Array = list[0]["tiles"]
	check_eq(tiles, [top + Vector2i(0, -1), top, lake, bottom] as Array[Vector2i])
	var bridges: Array = list[0]["bridges"]
	check_eq(bridges.size(), 1)
	check(tiles.has(bridges[0]), "köprü nehrin karesine taşındı")
