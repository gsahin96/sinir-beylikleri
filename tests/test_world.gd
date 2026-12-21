extends TestCase
## Dünya: rastgele sayı üreteci, arazi ve yer üretimi (prototiple birebir), savaş, ganimet,
## ganimet büyümesi, yeniden dolma, vaha ilhakı ve üretim bonusu.

const FIXTURE := "res://tests/fixtures/prototype_world.json"


func _fixture() -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	check(data is Dictionary, "test verisi okunamadı: %s" % FIXTURE)
	return data if data is Dictionary else {}


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


# --- Rastgelelik (değerler prototipin JavaScript fonksiyonlarından, Node ile) ---

func test_mulberry_matches_javascript() -> void:
	var rng := SeededRandom.new(123456789)
	for expected: float in [0.2577907438389957, 0.9707721115555614, 0.7853280142880976, 0.20616457983851433]:
		check_approx(rng.next_float(), expected, 1e-12)
	var big := SeededRandom.new(4000000000)
	check_approx(big.next_float(), 0.6919068221468478, 1e-12)
	check_approx(big.next_float(), 0.5511944761965424, 1e-12)


func test_hash_and_noise_match_javascript() -> void:
	check_approx(SeededRandom.hash2(3, -2, 99), 0.29250437510199845, 1e-12)
	check_approx(SeededRandom.hash2(-7, 7, 123456789), 0.5846829805523157, 1e-12)
	check_approx(SeededRandom.hash2(0, 0, 4000000000), 0.7816904198843986, 1e-12)
	check_approx(SeededRandom.value_noise(3 / 3.1 + 50, -2 / 3.1 + 50, 99), 0.40955738350985965, 1e-12)
	check_approx(SeededRandom.value_noise(-5 / 2.4 + 9, 4 / 2.4 + 9, 123456792), 0.2535825111562692, 1e-12)


# --- Arazi ve yer üretimi: prototiple aynı çıktı ---

func test_terrain_matches_prototype() -> void:
	var db := real_db()
	var fixture := _fixture()
	for seed_text: String in fixture:
		var expected: Dictionary = fixture[seed_text]["terrain"]
		var wrong := 0
		for k: String in expected:
			var xy := k.split(",")
			if World.terrain(db, int(seed_text), int(xy[0]), int(xy[1])) != expected[k]:
				wrong += 1
		check_eq(wrong, 0, "tohum %s: farklı arazi sayısı" % seed_text)


func test_sites_match_prototype() -> void:
	var db := real_db()
	var fixture := _fixture()
	for seed_text: String in fixture:
		var expected: Dictionary = fixture[seed_text]["sites"]
		var sites := World.generate_sites(db, int(seed_text), 1000.0, GameStateData.MODE_SINGLE, db.world.size_def(15))
		check_eq(sites.size(), expected.size(), "tohum %s: yer sayısı" % seed_text)
		for k: String in expected:
			var e: Dictionary = expected[k]
			var site: MapSite = sites.get(k, null)
			if site == null:
				failures.append("tohum %s: %s konumunda yer yok" % [seed_text, k])
				continue
			check_eq(site.kind, e["kind"], "%s %s tür" % [seed_text, k])
			check_eq(site.level, int(e["lvl"]), "%s %s seviye" % [seed_text, k])
			check_eq(site.base_troops, _troops(e["base"]), "%s %s birlikler" % [seed_text, k])
			if site.is_oasis():
				check_eq(site.resource, e["res"], "%s %s vaha kaynağı" % [seed_text, k])


func test_generated_sites_respect_rules() -> void:
	var db := real_db()
	var sites := World.generate_sites(db, 42, 1000.0, GameStateData.MODE_SINGLE, db.world.size_def(15))
	var camps := 0
	for k: String in sites:
		var site := sites[k]
		check(World.distance(site.x, site.y) >= 2.0, "%s köye çok yakın" % k)
		check(World.terrain(db, 42, site.x, site.y) != "water", "%s göl üzerinde" % k)
		check_eq(site.troops, site.base_troops, "%s tam güçte başlar" % k)
		if site.is_camp():
			camps += 1
			check_eq(site.stash["iron"], 260.0 * site.level)
		else:
			for res_id in db.resource_ids:
				check_eq(site.stash[res_id], 400.0 * site.level if res_id == site.resource else 0.0)
	check_eq(camps, 10)
	check_eq(World.terrain(db, 42, 0, 0), "grass", "köy her zaman çayır")


func test_new_game_has_sites() -> void:
	var s := new_state()
	check_eq(s.sites.size(), 16 + real_db().gold.vein_count(15), "10 oba, 6 vaha ve altın damarları")


# --- Savaş ---

func test_attacker_wins() -> void:
	var db := real_db()
	# 10 Kılıç Ustası: A = 450; 16 eşkıya: D = 16 × 20 = 320
	var r := Combat.fight(db, {"kilic": 10} as Dictionary[String, int], {"eskiya": 16} as Dictionary[String, int])
	check(r["attacker_won"])
	check_approx(r["attack"], 450.0)
	check_approx(r["defense"], 320.0)
	check_eq(r["attacker_losses"]["kilic"], roundi(10 * pow(320.0 / 450.0, 1.5)), "(D/A)^1.5 kayıp")
	check_eq(r["defender_losses"]["eskiya"], 16, "savunanın tamamı ölür")


func test_cavalry_uses_cavalry_defense() -> void:
	var db := real_db()
	# 5 Akıncı: A = 450, atlı payı 1 → eşkıyanın atlı savunması 15: D = 240
	var r := Combat.fight(db, {"akinci": 5} as Dictionary[String, int], {"eskiya": 16} as Dictionary[String, int])
	check_approx(r["defense"], 240.0)
	check_eq(r["attacker_losses"]["akinci"], roundi(5 * pow(240.0 / 450.0, 1.5)))


func test_mixed_cavalry_share() -> void:
	var db := real_db()
	# 1 Akıncı (90, atlı) + 2 Kılıç (90): atlı payı 0.5 → mızrakçı savunması 35×0.5 + 50×0.5 = 42.5
	var r := Combat.fight(db, {"akinci": 1, "kilic": 2} as Dictionary[String, int],
			{"mizrakci": 10} as Dictionary[String, int])
	check_approx(r["defense"], 425.0)
	check(not r["attacker_won"])


func test_defender_wins_with_bonus() -> void:
	var db := real_db()
	# 2 Mızrakçı: A = 20; sabit 10 + 16 eşkıya × 20 = 330, × 1.1 = 363
	var r := Combat.fight(db, {"mizrakci": 2} as Dictionary[String, int], {"eskiya": 16} as Dictionary[String, int],
			1.1, 10.0)
	check(not r["attacker_won"])
	check_approx(r["defense"], 363.0)
	check_eq(r["attacker_losses"]["mizrakci"], 2, "saldıranın tamamı ölür")
	check_eq(r["defender_losses"]["eskiya"], roundi(16 * pow(20.0 / 363.0, 1.5)))


func test_loot_is_proportional_and_capped() -> void:
	var db := real_db()
	var stash: Dictionary[String, float] = {"wood": 300.0, "clay": 100.0, "iron": 0.0, "crop": 0.0}
	var loot := Combat.take_loot(db, stash, 100)
	check_eq(loot, {"wood": 75, "clay": 25, "iron": 0, "crop": 0} as Dictionary[String, int])
	check_eq(stash["wood"], 225.0, "ganimet yerden düşer")
	var all := Combat.take_loot(db, stash, 99999)
	check_eq(all["wood"], 225, "kapasite yetiyorsa hepsi alınır")
	check_eq(Combat.carry_capacity(db, {"kilic": 4, "gozcu": 3} as Dictionary[String, int]), 200)


# --- Büyüme, yeniden dolma, ilhak ---

func _camp(level: int) -> MapSite:
	var site := MapSite.new()
	site.kind = MapSite.KIND_CAMP
	site.level = level
	site.x = 3
	site.y = 0
	site.base_troops = {"eskiya": 10}
	site.troops = {"eskiya": 10}
	site.stash = {"wood": 0.0, "clay": 0.0, "iron": 0.0, "crop": 0.0}
	site.last = 1000.0
	return site


func test_camp_loot_grows_to_cap() -> void:
	var db := real_db()
	var s := new_state()
	var site := _camp(2)
	World.update_site(db, s, site, 1000.0 + 3600.0)
	check_approx(site.stash["wood"], 2 * 18.0, 0.0001, "saatte seviye × 18 × hız")
	World.update_site(db, s, site, 1000.0 + 3600.0 * 1000)
	# Oba bu arada büyüdü (her 3 oyun gününde bir seviye, en çok 7; Görkem 2026-12-14): sınır yeni seviyeyle.
	check_eq(site.level, db.world.camps.growth_max_level)
	check_eq(site.stash["crop"], 700.0 * site.level, "üst sınır 700 × seviye")


func test_oasis_grows_only_its_resource() -> void:
	var db := real_db()
	var s := new_state()
	var site := _camp(3)
	site.kind = MapSite.KIND_OASIS
	site.resource = "iron"
	World.update_site(db, s, site, 1000.0 + 3600.0)
	check_approx(site.stash["iron"], 3 * 30.0)
	check_eq(site.stash["wood"], 0.0)


func test_respawn_after_six_hours() -> void:
	var db := real_db()
	var s := new_state()
	s.speed = 10
	var site := _camp(1)
	site.troops.clear()
	World.schedule_respawn(db, s, site, 1000.0)
	check_approx(site.respawn_at, 1000.0 + 6 * 3600.0 / 10)
	World.update_site(db, s, site, site.respawn_at - 1.0)
	check_eq(site.troop_count(), 0)
	World.update_site(db, s, site, site.respawn_at + 1.0)
	check_eq(site.troops, {"eskiya": 10} as Dictionary[String, int], "tam güçle geri gelir")
	check_eq(site.respawn_at, 0.0)


func test_annex_rules_and_bonus() -> void:
	var db := real_db()
	var s := new_state()
	var oasis := _camp(1)
	oasis.kind = MapSite.KIND_OASIS
	oasis.resource = "clay"
	s.sites = {oasis.key(): oasis}
	check_eq(World.annex(db, s, oasis.key(), 1000.0), World.FAIL_DEFENDED, "savunanlar varken ilhak olmaz")
	oasis.troops.clear()
	check_eq(World.annex_slots(db, s), 0, "Konak 1: hak yok")
	check_eq(World.annex(db, s, oasis.key(), 1000.0), World.FAIL_NO_SLOT)
	s.building_levels["konak"] = 3
	check_eq(World.annex_slots(db, s), 1, "Konak 3: bir hak")
	check_eq(World.annex(db, s, oasis.key(), 1000.0), World.RESULT_OK)
	check(oasis.annexed)
	check_eq(World.annex(db, s, oasis.key(), 1000.0), World.FAIL_ALREADY_ANNEXED)
	check_approx(World.production_bonus(db, s)["clay"], 0.25)
	check_eq(World.annex(db, s, "9,9", 1000.0), World.FAIL_NOT_OASIS)


## Görkem (2026-12-21): ilhak edilen vahayı ya da damarı serbest bırakma (harita karesi ve Beylik sekmesi). Hak boşalır,
## vaha temizlenmiş gibi yeniden dolma süresi sonra tam güçle döner.
func test_release_annexed_oasis() -> void:
	var db := real_db()
	var s := new_state()
	s.building_levels["konak"] = 3
	var oasis := _camp(1)
	oasis.kind = MapSite.KIND_OASIS
	oasis.resource = "clay"
	var full := oasis.troops.duplicate()
	oasis.troops.clear()
	s.sites = {oasis.key(): oasis}
	check_eq(World.release(db, s, oasis.key(), 1000.0), World.FAIL_NOT_ANNEXED, "ilhaklı değil")
	check_eq(World.annex(db, s, oasis.key(), 1000.0), World.RESULT_OK)
	check_eq(World.annexed_count(s), 1)
	var other := GameStateData.add_player(db, s, 6, 6, 1000.0)
	s.use_player(other)
	check_eq(Commands.execute(db, s, other.id, "release_oasis", {"x": oasis.x, "y": oasis.y}, 1000.0, false)["code"],
			World.FAIL_NOT_ANNEXED, "başkasının vahası bırakılamaz")
	s.use_player(s.players[0])
	var result := Commands.execute(db, s, s.player.id, "release_oasis", {"x": oasis.x, "y": oasis.y}, 1000.0, false)
	check(result["ok"], str(result))
	check(not oasis.annexed)
	check_eq(World.annexed_count(s), 0, "hak boşaldı")
	check_approx(World.production_bonus(db, s)["clay"], 0.0)
	check_eq(oasis.troop_count(), 0, "o arada boş")
	check_approx(oasis.respawn_at, 1000.0 + db.world.respawn_hours * 3600.0 / s.speed, 0.01)
	World.update_site(db, s, oasis, oasis.respawn_at + 1.0)
	check_eq(oasis.troops, World.full_troops(oasis), "hayvanlar tam güçle döndü")
	check(oasis.troop_count() >= Combat.total(full), "en az eski gücüyle")


func test_world_data_is_validated() -> void:
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	files["world"]["camps"]["troops"][0]["unit"] = "ejderha"
	files["world"]["terrain_noise"]["water_terrain"] = "bataklik"
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["world.json", "camps.troops[0].unit", "NPC birimi değil"])
	check_error_contains(db.errors, ["terrain_noise.water_terrain", "'bataklik'"])
