extends TestCase
## Çok oyunculu adım 4a: büyük harita, doğma halkası, en yakın doğma yerine göre seviyeler, merkeze yakın bölge değeri.


func _mp_world(seed_value: int = 42, size: int = 0) -> GameStateData:
	return GameStateData.create_new(real_db(), 1000.0, seed_value, GameStateData.MODE_MULTIPLAYER, 0, size)


## Varsayılan çok oyunculu boyutun kuralları (25×25).
func _mp(db: GameDb) -> MapSizeDef:
	return db.world.size_def(db.world.default_multiplayer_size)


func test_single_world_unchanged() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(s.mode, GameStateData.MODE_SINGLE)
	check_eq(World.radius(db, s), 7)
	check_eq(s.capital().x, 0)
	check_eq(s.capital().y, 0)
	check_eq(World.site_centers(db, 42, s.mode, World.size_rules(db, s)), [Vector2i.ZERO] as Array[Vector2i])


func test_spawn_slots_on_ring() -> void:
	var db := real_db()
	for seed_value in [1, 42, 777]:
		var slots := World.spawn_slots(db, seed_value, _mp(db))
		check_eq(slots.size(), _mp(db).spawn_order.size())
		var seen := {}
		for slot in slots:
			check(slot != World.NO_TILE, "doğma yeri bulundu")
			check(not seen.has(slot), "doğma yerleri farklı")
			seen[slot] = true
			check(absi(slot.x) <= _mp(db).radius() and absi(slot.y) <= _mp(db).radius())
			check(World.terrain(db, seed_value, slot.x, slot.y) not in db.world.blocked_terrain)
			check(absf(Vector2(slot).length() - _mp(db).spawn_ring_radius) <= 3.0,
					"halkaya yakın: %s" % slot)


func test_mp_world_layout() -> void:
	var db := real_db()
	var s := _mp_world()
	check(s.is_multiplayer())
	check_eq(World.radius(db, s), _mp(db).radius())
	var slots := World.spawn_slots(db, s.map_seed, _mp(db))
	check_eq(Vector2i(s.capital().x, s.capital().y), slots[_mp(db).spawn_order[0]], "ilk oyuncu ilk yerde")
	var camps := 0
	var oases := 0
	var rivals := 0
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		check(World.in_bounds(db, s, site.x, site.y))
		var d := World.nearest_distance(slots, site.x, site.y)
		if site.is_camp():
			camps += 1
		elif site.is_oasis() and not Gold.is_vein(site):
			oases += 1
		if site.is_rival():
			rivals += 1
			check(d >= db.rivals.min_distance, "beylik doğma yerine çok yakın: %s" % k)
		else:
			check(d >= db.world.site_min_distance, "yer doğma yerine çok yakın: %s" % k)
	check_eq(camps, _mp(db).camps)
	check_eq(oases, _mp(db).oases)
	check_eq(rivals, _mp(db).rivals)
	check_eq(s.regions.size(), _mp(db).rivals)


func test_mp_site_level_from_nearest_spawn() -> void:
	# Doğma yerinin dibindeki oba zayıf, haritanın ortası veya köşesi gibi uzak yerler güçlü olabilir.
	var db := real_db()
	var s := _mp_world()
	var slots := World.spawn_slots(db, s.map_seed, _mp(db))
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if not site.is_camp():
			continue
		var d := World.nearest_distance(slots, site.x, site.y)
		var rules := db.world.camps
		var low := clampi(roundi(d / rules.level_distance_divisor), rules.level_min, rules.level_max)
		var high := clampi(roundi(d / rules.level_distance_divisor + rules.level_random), rules.level_min, rules.level_max)
		check(site.level >= low and site.level <= high, "%s seviyesi %d, uzaklık %.1f" % [k, site.level, d])


func test_mp_region_value_from_center() -> void:
	var db := real_db()
	var s := _mp_world()
	for region in s.regions:
		check_eq(region.vp_per_day, db.victory.mp_region_vp(World.distance(region.x, region.y), World.radius(db, s)))
	check_eq(db.victory.mp_region_vp(0.0, 12), 3.0)
	check_eq(db.victory.mp_region_vp(4.0, 12), 3.0)
	check_eq(db.victory.mp_region_vp(6.0, 12), 2.0)
	check_eq(db.victory.mp_region_vp(12.0, 12), 1.0)


func test_players_fill_spawn_order_then_full() -> void:
	var db := real_db()
	var s := _mp_world()
	var slots := World.spawn_slots(db, s.map_seed, _mp(db))
	for i in range(1, _mp(db).spawn_order.size()):
		var tile := World.spawn_tile(db, s)
		check_eq(tile, slots[_mp(db).spawn_order[i]], "oyuncu %d" % (i + 1))
		GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	check_eq(World.spawn_tile(db, s), World.NO_TILE, "yer kalmadı")


func test_spawn_slot_tile_taken_uses_nearest_free() -> void:
	# Doğma yerinin karesinde başka birinin (Göçmen) köyü varsa yanındaki boş kareye.
	var db := real_db()
	var s := _mp_world()
	var slots := World.spawn_slots(db, s.map_seed, _mp(db))
	var next_slot := slots[_mp(db).spawn_order[1]]
	var settled := VillageState.create(db, s.next_village_id(), next_slot.x, next_slot.y, false)
	s.players[0].villages.append(settled)
	var tile := World.spawn_tile(db, s)
	check(tile != next_slot)
	check(Villages.is_free_tile(db, s, tile.x, tile.y))
	check(World.distance_between(tile.x, tile.y, next_slot.x, next_slot.y) < 2.0, "yanında")


func test_mp_save_round_trip() -> void:
	var db := real_db()
	var s := _mp_world()
	var tile := World.spawn_tile(db, s)
	GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check_eq(warnings.size(), 0, "uyarı yok: %s" % ", ".join(warnings))
	check(back.is_multiplayer())
	check_eq(back.players.size(), 2)
	check_eq(back.sites.size(), s.sites.size(), "uzaktaki yerler sınır dışı sayılmadı")
	check_eq(Vector2i(back.players[1].villages[0].x, back.players[1].villages[0].y), tile)


func test_migration_v20_is_single() -> void:
	var db := real_db()
	var d := SaveCodec.encode(new_state())
	d.erase("mode")
	d["version"] = 20
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(back.mode, GameStateData.MODE_SINGLE)
	check(SaveCodec.CURRENT_VERSION >= 21)


func test_village_population_without_context() -> void:
	var db := real_db()
	var s := _mp_world()
	s.village.field_levels[0] = 3
	s.village.building_levels["depo"] = 2
	check_eq(Economy.village_population(db, s.village), Economy.population(db, s))


func test_player_colors() -> void:
	var db := real_db()
	var s := _mp_world()
	for i in 3:
		var tile := World.spawn_tile(db, s)
		GameStateData.add_player(db, s, tile.x, tile.y, 1000.0)
	var params := db.visuals.params_for("map_tile", 0)
	check_eq(PlayerColors.of(db, s, s.player.id), Color(str(params["home_color"])), "kendi köyün mavi")
	var seen := {}
	for p in s.players.slice(1):
		var c := PlayerColors.of(db, s, p.id)
		check(c != Color(str(params["home_color"])), "başka oyuncu mavi değil")
		check(not seen.has(c), "renkler farklı")
		seen[c] = true
	s.players[1].name = ""
	check_eq(PlayerColors.display_name(s.players[1]), s.players[1].villages[0].name, "adsız oyuncu: başkentinin adı")


## Harita boyutları (oyun kurulum ekranı): sayılar boyuttan, kayıtta boyut, eski kayıtlar eski boyutta.
func _count(s: GameStateData) -> Dictionary:
	var result := {"camps": 0, "oases": 0, "rivals": 0, "veins": 0}
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if Gold.is_vein(site):
			result["veins"] += 1
		elif site.is_camp():
			result["camps"] += 1
		elif site.is_rival():
			result["rivals"] += 1
		else:
			result["oases"] += 1
	return result


func test_large_mp_world_uses_its_size_rules() -> void:
	var db := real_db()
	var rules := db.world.size_def(51)
	var s := _mp_world(42, 51)
	check_eq(s.map_size, 51)
	check_eq(World.radius(db, s), 25)
	var counts := _count(s)
	check_eq(counts["camps"], rules.camps)
	check_eq(counts["oases"], rules.oases)
	check_eq(counts["rivals"], rules.rivals)
	check_eq(counts["veins"], db.gold.vein_count(51), "altın damarları")
	check_eq(s.regions.size(), rules.rivals)
	check_eq(World.spawn_slots(db, s.map_seed, rules).size(), 12)
	for k: String in s.sites:
		check(World.in_bounds(db, s, s.sites[k].x, s.sites[k].y))
	# ZP bantları yarıçapa oranla: 51×51'de 8 kare → 3, 16 kare → 2.
	check_eq(db.victory.mp_region_vp(8.0, 25), 3.0)
	check_eq(db.victory.mp_region_vp(16.0, 25), 2.0)
	check_eq(db.victory.mp_region_vp(17.0, 25), 1.0)


func test_single_world_can_be_large() -> void:
	var db := real_db()
	for size in [25, 51]:
		var s := GameStateData.create_new(db, 1000.0, 7, GameStateData.MODE_SINGLE, 0, size)
		check_eq(s.map_size, size)
		check_eq(Vector2i(s.capital().x, s.capital().y), Vector2i.ZERO)
		var counts := _count(s)
		check_eq(counts["camps"], db.world.size_def(size).camps, "%d oba" % size)
		check_eq(counts["rivals"], db.world.size_def(size).rivals, "%d beylik" % size)


func test_unavailable_size_falls_back_to_default() -> void:
	var db := real_db()
	check_eq(GameStateData.create_new(db, 1000.0, 7, GameStateData.MODE_MULTIPLAYER, 0, 15).map_size, 25,
			"15×15 çevrimiçide yok")
	check_eq(GameStateData.create_new(db, 1000.0, 7, GameStateData.MODE_SINGLE, 0, 33).map_size, 15)
	check_eq(GameStateData.create_new(db, 1000.0, 7).map_size, 15)


func test_map_size_round_trip_and_migration() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 7, GameStateData.MODE_SINGLE, 0, 51)
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check_eq(warnings.size(), 0, ", ".join(warnings))
	check_eq(back.map_size, 51)
	check_eq(back.sites.size(), s.sites.size(), "uzaktaki yerler sınır dışı sayılmadı")
	var d := SaveCodec.encode(_mp_world())
	d.erase("map_size")
	d["version"] = 34
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(back.map_size, 25, "eski çok oyunculu dünya 25×25")
	d = SaveCodec.encode(new_state())
	d.erase("map_size")
	d["version"] = 34
	check_eq(SaveCodec.decode(db, d, 1000.0, warnings).map_size, 15, "eski tek oyunculu dünya 15×15")


func test_small_maps_keep_the_first_rival_names() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42)
	for k: String in s.sites:
		if s.sites[k].is_rival():
			check(db.rivals.names.find(s.sites[k].name) < 6, s.sites[k].name)
