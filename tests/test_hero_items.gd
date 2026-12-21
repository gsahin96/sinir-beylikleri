extends TestCase
## Kahraman eşyaları: veri, takma/çıkarma/bozdurma, etkiler (savaş, hız, macera can kaybı, iyileşme), maceradan
## bulma, kayıt v31 ve komutlar.


func _state() -> GameStateData:
	return with_hero(new_state(1000.0))


func test_data() -> void:
	var db := real_db()
	var items := db.hero.items
	check_eq(items.slot_ids, ["weapon", "shield", "armor", "helmet", "mount", "bag", "boots"] as Array[String])
	check_eq(items.tiers.size(), 4, "Genel / Sıradan / Nadir / Seçkin")
	check_eq(items.item_ids.size(), 28)
	check_eq(items.merge_count, 3)
	check_eq(HeroItems.item(db, "kece_zirh")["name"], "Demir zırh")
	check_eq(items.bag_size, 12)
	for slot in items.slot_ids:
		for tier in items.tiers.size():
			check(not items.items_for(slot, tier).is_empty(), "%s / %d" % [slot, tier])


func test_equip_swap_and_unequip() -> void:
	var db := real_db()
	var s := _state()
	s.hero_items = ["pala", "yatagan", "kalkan"] as Array[String]
	check_eq(HeroItems.equip(db, s, 0), HeroItems.RESULT_OK)
	check_eq(HeroItems.equipped(s, "weapon"), "pala")
	check_eq(s.hero_items, ["yatagan", "kalkan"] as Array[String])
	check_eq(HeroItems.equip(db, s, 0), HeroItems.RESULT_OK, "yatağan palanın yerine")
	check_eq(HeroItems.equipped(s, "weapon"), "yatagan")
	check_eq(s.hero_items, ["pala", "kalkan"] as Array[String], "eski eşya çantada aynı yere")
	check_eq(HeroItems.unequip(db, s, "weapon"), HeroItems.RESULT_OK)
	check_eq(HeroItems.equipped(s, "weapon"), "")
	check_eq(s.hero_items.size(), 3)
	check_eq(HeroItems.unequip(db, s, "weapon"), HeroItems.FAIL_EMPTY_SLOT)
	check_eq(HeroItems.unequip(db, s, "yok"), HeroItems.FAIL_INVALID)
	check_eq(HeroItems.equip(db, s, 9), HeroItems.FAIL_INVALID)


func test_bag_full_and_away() -> void:
	var db := real_db()
	var s := _state()
	s.hero_equipped["weapon"] = "pala"
	for i in db.hero.items.bag_size:
		s.hero_items.append("kalkan")
	check_eq(HeroItems.unequip(db, s, "weapon"), HeroItems.FAIL_BAG_FULL)
	s.hero_items.clear()
	var move := Expedition.new()
	move.hero = true
	s.moves.append(move)
	s.hero_items.append("yatagan")
	check_eq(HeroItems.equip(db, s, 0), HeroItems.FAIL_AWAY, "seferde eşya değişmez")
	check_eq(HeroItems.unequip(db, s, "weapon"), HeroItems.FAIL_AWAY)


func test_sell() -> void:
	var db := real_db()
	var s := _state()
	s.hero_items = ["yatagan"] as Array[String]
	var wood := s.resources["wood"]
	var gold := s.gold
	check_eq(HeroItems.sell(db, s, 0), HeroItems.RESULT_OK)
	check(s.hero_items.is_empty())
	check_approx(s.gold, gold + HeroItems.sell_value(db, "yatagan"), 0.0001, "bozdurma altın verir")
	check(HeroItems.sell_value(db, "yatagan") > 0)
	check(HeroItems.sell_value(db, "yatagan+3") > HeroItems.sell_value(db, "yatagan+1"), "artı bozdurmayı artırır")
	check(HeroItems.sell_value(db, "yatagan+1") > HeroItems.sell_value(db, "yatagan"))
	check_approx(s.resources["wood"], wood, 0.0001, "kaynak vermez")


func test_effects() -> void:
	var db := real_db()
	var s := _state()
	var attack := Hero.attack(db, s)
	var defense := Hero.defense(db, s)
	s.hero_equipped = {"weapon": "ejder_kilici", "shield": "kalkan", "armor": "zincir_zirh", "helmet": "bork",
			"mount": "akinci_ati"} as Dictionary[String, String]
	check_approx(Hero.attack(db, s), attack * 1.35, 0.0001, "ejder kılıcı +%35")
	check_approx(Hero.defense(db, s), defense * (1.0 + 0.1 + 0.25 + 0.05), 0.0001, "kalkan + zincir zırh + börk")
	s.hero_points["strength"] = 10   # yüzde puanlarla büyür
	check_approx(Hero.attack(db, s), Hero.base_attack(db, s) * 1.35)
	check_approx(Hero.speed(db, s), db.hero.speed + 6.0)
	s.hero_health = 10.0
	Hero.regenerate(db, s, 3600.0)
	check_approx(s.hero_health, 10.0 + db.hero.regen_per_hour * 1.2, 0.0001, "börk: iyileşme +%20")


func test_mount_speeds_up_adventures() -> void:
	var db := real_db()
	var s := _state()
	var empty: Dictionary[String, int] = {}
	var slow := March.army_seconds(db, s, empty, 4, 0, true)
	s.hero_equipped["mount"] = "kuheylan"
	check_approx(March.army_seconds(db, s, empty, 4, 0, true), slow * db.hero.speed / (db.hero.speed + 10.0), 0.01)


func test_roll_distribution() -> void:
	var db := real_db()
	var s := _state()
	var found := 0
	var tiers := [0, 0, 0, 0]
	for i in 3000:
		s.hero_items.clear()
		var r := HeroItems.roll(db, s, 2.0)
		if not r.is_empty():
			found += 1
			tiers[int(HeroItems.item(db, r["item"])["tier"])] += 1
	check(absf(found / 3000.0 - 0.3) < 0.04, "bulma oranı ~%%30 (%d)" % found)
	check(absf(tiers[0] / float(found) - 0.55) < 0.07, "yakın macerada çoğu Genel: %s" % str(tiers))
	var far := [0, 0, 0, 0]
	for i in 3000:
		s.hero_items.clear()
		var r := HeroItems.roll(db, s, 8.0)
		if not r.is_empty():
			far[int(HeroItems.item(db, r["item"])["tier"])] += 1
	check(far[3] > tiers[3] * 3, "uzak macerada daha çok Seçkin: %s / %s" % [str(far), str(tiers)])


func test_roll_with_full_bag_loses_item() -> void:
	var db := real_db()
	var s := _state()
	for i in db.hero.items.bag_size:
		s.hero_items.append(db.hero.items.item_ids[i])   # 12 farklı eşya: birleşme yok
	for i in 200:
		var r := HeroItems.roll(db, s, 3.0)
		if not r.is_empty():
			check(not r["kept"], "çanta dolu: eşya kaybolur")
			check_eq(s.hero_items.size(), db.hero.items.bag_size)
			return
	check(false, "50 denemede eşya bulunmadı")


func test_adventure_finds_item_and_armor_reduces_damage() -> void:
	var db := real_db()
	var s := _state()
	var reports := 0
	var with_item := 0
	for i in 40:
		var a := Adventure.new()
		a.id = s.take_id()
		a.x = 2
		a.y = 0
		a.expires_at = 1.0e12
		s.adventures.append(a)
		s.hero_health = db.hero.max_health
		var report := Adventures.resolve(db, s, a, 1000.0)
		reports += 1
		if report.has("item"):
			with_item += 1
			check(db.hero.items.items.has(report["item"]["item"]))
	check(with_item > 3 and with_item < 25, "40 macerada %d eşya" % with_item)
	# Zırh can kaybını azaltır (aynı üreteç durumundan iki kez dene).
	var rng := s.adventure_rng
	var a2 := Adventure.new()
	a2.id = s.take_id()
	a2.x = 2
	a2.y = 0
	s.adventures.append(a2)
	s.hero_health = db.hero.max_health
	var plain: float = Adventures.resolve(db, s, a2, 1000.0)["hero"]["health_lost"]
	s.adventure_rng = rng
	s.adventures.append(a2)
	s.hero_equipped["armor"] = "pullu_zirh"
	s.hero_health = db.hero.max_health
	var armored: float = Adventures.resolve(db, s, a2, 1000.0)["hero"]["health_lost"]
	check_approx(armored, plain * 0.7, 0.001, "pullu zırh: can kaybı −%30")


func test_commands_and_save() -> void:
	var db := real_db()
	var s := _state()
	s.hero_items = ["pala", "kalkan", "yuk_ati"] as Array[String]
	check(Commands.execute(db, s, s.player.id, "equip_item", {"index": 0}, 1000.0, false)["ok"])
	var sold := Commands.execute(db, s, s.player.id, "sell_item", {"index": 0}, 1000.0, false)
	check(sold["ok"])
	check_eq(sold["item"], "kalkan")
	var bad := Commands.execute(db, s, s.player.id, "unequip_item", {"slot": "shield"}, 1000.0, false)
	check_eq(bad["code"], HeroItems.FAIL_EMPTY_SLOT)
	var text := JSON.stringify(SaveCodec.encode(s), "", false, true)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1500.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(loaded.hero_items, ["yuk_ati"] as Array[String])
	check_eq(loaded.hero_equipped, {"weapon": "pala"} as Dictionary[String, String])
	check_eq(loaded.hero_item_rng, s.hero_item_rng)
	check(SaveCodec.CURRENT_VERSION >= 31)


func test_decode_fixes_bad_items() -> void:
	var db := real_db()
	var s := _state()
	var d := SaveCodec.encode(s)
	d["players"][0]["hero"]["items"] = ["pala", "uydurma"]
	d["players"][0]["hero"]["equipped"] = {"weapon": "kalkan", "mount": "yuk_ati", "shield": "yok"}
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, d, 1500.0, warnings)
	check_eq(loaded.hero_items, ["pala", "kalkan"] as Array[String], "yanlış yuvadaki eşya çantaya döner")
	check_eq(loaded.hero_equipped, {"mount": "yuk_ati"} as Dictionary[String, String])
	check(not warnings.is_empty())
	# v30 kaydı: çanta boş.
	var old := SaveCodec.encode(new_state())
	old["version"] = 30
	(old["players"][0]["hero"] as Dictionary).erase("items")
	(old["players"][0]["hero"] as Dictionary).erase("equipped")
	warnings.clear()
	var migrated := SaveCodec.decode(db, old, 2000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check(migrated.hero_items.is_empty())


# --- Birleştirme ---

## Görkem (2026-12-15): birleştirme el ile; yanma olasılığı Genel→Sıradan %10, Sıradan→Nadir %20, Nadir→Seçkin %35.
func test_combine_three_items_by_hand() -> void:
	var db := real_db()
	var s := _state()
	s.hero_items = ["kama", "kama", "kama", "kalkan"] as Array[String]
	check_eq(HeroItems.combine_target(db, "kama"), "pala")
	check_approx(HeroItems.combine_burn(db, "kama"), 0.1)
	check_approx(HeroItems.combine_burn(db, "pala"), 0.2)
	check_approx(HeroItems.combine_burn(db, "yatagan"), 0.35)
	check_eq(HeroItems.combine_target(db, "ejder_kilici"), "", "en üst derece birleşmez")
	check_eq(HeroItems.combine_target(db, "kama+1"), "pala", "artılı da birleşir")
	# Yanmayacak bir üreteç durumu seç.
	var seed := 1
	while SeededRandom.new(seed).next_float() >= 0.9:
		seed += 1
	s.hero_item_rng = seed
	var r := HeroItems.combine(db, s, "kama")
	check_eq(r["code"], HeroItems.RESULT_OK)
	check(r["success"])
	check_eq(s.hero_items, ["kalkan", "pala"] as Array[String], "3 Kama → 1 Pala")
	check_eq(HeroItems.combine(db, s, "kama")["code"], HeroItems.FAIL_NOT_ENOUGH)


func test_combine_burns_all_three_and_is_not_automatic() -> void:
	var db := real_db()
	var s := _state()
	var burned := 0
	for i in 400:
		s.hero_items = ["yatagan", "yatagan", "yatagan"] as Array[String]
		var r := HeroItems.combine(db, s, "yatagan")
		if not r["success"]:
			burned += 1
			check(s.hero_items.is_empty(), "yanınca üçü de gider")
		else:
			check_eq(s.hero_items, ["ejder_kilici"] as Array[String])
	check(burned > 110 and burned < 170, "%%35 yanma: 400'de %d" % burned)
	# Otomatik birleşme yok: bulunan eşya ve kayıt birleştirmez.
	s.hero_items = ["kama", "kama"] as Array[String]
	var d := SaveCodec.encode(s)
	d["players"][0]["hero"]["items"] = ["kama", "kama", "kama"]
	var warnings := PackedStringArray()
	check_eq(SaveCodec.decode(db, d, 1000.0, warnings).hero_items, ["kama", "kama", "kama"] as Array[String])
	var c := Commands.execute(db, s, s.player.id, "combine_items", {"item_id": "kama"}, 1000.0, false)
	check_eq(c["code"], HeroItems.FAIL_NOT_ENOUGH)


## Silah daha sık bulunur (Görkem'in isteği, 2026-12-11; hero.json › items.slots[].weight).
func test_weapon_slot_is_weighted() -> void:
	var db := real_db()
	var weapons := 0
	for i in 900:
		if HeroItems._pick_slot(db.hero.items, (i + 0.5) / 900.0) == "weapon":
			weapons += 1
	check_eq(weapons, 300, "ağırlık 3 / toplam 9 (2026-12-16'dan beri çanta ve ayakkabı da)")


# --- + basma (2026-12-15) ---

func test_plus_ids_and_effects() -> void:
	var db := real_db()
	check_eq(db.hero.items.max_plus(), 9)
	check_eq(HeroItems.base_id("pala+3"), "pala")
	check_eq(HeroItems.plus_of("pala+3"), 3)
	check_eq(HeroItems.plus_of("pala"), 0)
	check_eq(HeroItems.with_plus("pala+3", 4), "pala+4")
	check_eq(HeroItems.with_plus("pala+3", 0), "pala")
	check_eq(HeroItems.item(db, "pala+9")["name"], HeroItems.item(db, "pala")["name"])
	check(HeroItems.item(db, "pala+10").is_empty(), "en yüksek artının üstü geçersiz")
	check(HeroItems.item(db, "pala+x").is_empty())
	check(HeroItems.item(db, "pala+03").is_empty(), "bozuk biçim")
	check(HeroItems.item(db, "pala+0").is_empty(), "+0 düz kimlikle yazılır")
	check_approx(HeroItems.effects(db, "ejder_kilici+9")["attack_pct"], 0.35 * 1.9, 0.0001, "+9 = × 1,9")
	var s := _state()
	var plain := Hero.attack(db, s)
	s.hero_equipped["weapon"] = "ejder_kilici"
	var base := Hero.attack(db, s)
	s.hero_equipped["weapon"] = "ejder_kilici+5"
	check_approx(Hero.attack(db, s), plain * (1.0 + 0.35 * 1.5), 0.001, "takılı artılı eşya")
	check(Hero.attack(db, s) > base)


func test_upgrade_safe_levels_and_scroll_use() -> void:
	var db := real_db()
	var s := _state()
	s.hero_items = ["pala"] as Array[String]
	check_eq(HeroItems.upgrade(db, s, 0, "")["code"], HeroItems.FAIL_NO_SCROLL, "parşömensiz basılmaz")
	s.hero_scrolls = [3] as Array[int]
	for i in 3:
		var r := HeroItems.upgrade(db, s, 0, "")
		check_eq(r["code"], HeroItems.RESULT_OK)
		check(r["success"], "+1..+3 güvenli")
	check_eq(s.hero_items, ["pala+3"] as Array[String])
	check_eq(HeroItems.total_scrolls(s), 0)
	check_approx(HeroItems.upgrade_chance(db, "pala+3"), 0.7, 0.0001)
	check_approx(HeroItems.upgrade_chance(db, "pala+8"), 0.12, 0.0001)
	s.hero_items = ["pala+9"] as Array[String]
	s.hero_scrolls = [1] as Array[int]
	check_eq(HeroItems.upgrade(db, s, 0, "")["code"], HeroItems.FAIL_MAX_PLUS)
	check_eq(HeroItems.total_scrolls(s), 1, "başarısız komut parşömen harcamaz")
	check_eq(HeroItems.upgrade(db, s, 5, "")["code"], HeroItems.FAIL_INVALID)


func test_upgrade_burns_and_succeeds_by_chance() -> void:
	var db := real_db()
	var s := _state()
	var burned := 0
	var raised := 0
	for i in 400:
		s.hero_items = ["kalkan+5"] as Array[String]
		s.hero_scrolls = [1] as Array[int]
		var r := HeroItems.upgrade(db, s, 0, "")
		check_eq(HeroItems.total_scrolls(s), 0, "parşömen her denemede gider")
		if r["success"]:
			raised += 1
			check_eq(s.hero_items, ["kalkan+6"] as Array[String])
		else:
			burned += 1
			check(s.hero_items.is_empty(), "yanan eşya yok olur")
			check_eq(r["result"], "")
	check(raised > 120 and raised < 200, "+5→+6 %%40: 400'de %d" % raised)


func test_upgrade_equipped_item() -> void:
	var db := real_db()
	var s := _state()
	s.hero_equipped["armor"] = "zincir_zirh"
	s.hero_scrolls = [1] as Array[int]
	check(HeroItems.upgrade(db, s, -1, "armor")["success"])
	check_eq(HeroItems.equipped(s, "armor"), "zincir_zirh+1")
	check_approx(HeroItems.bonus(db, s, "adventure_damage"), 0.2 * 1.1, 0.0001)
	s.hero_equipped["armor"] = "zincir_zirh+8"
	s.hero_scrolls = [50] as Array[int]
	var burned := false
	for i in 50:
		if HeroItems.equipped(s, "armor").is_empty():
			burned = true
			break
		s.hero_equipped["armor"] = "zincir_zirh+8"
		HeroItems.upgrade(db, s, -1, "armor")
	check(burned, "takılı eşya da yanar (yuva boşalır)")
	check_eq(HeroItems.upgrade(db, s, -1, "yok")["code"], HeroItems.FAIL_INVALID)


## Görkem (2026-12-15): artısı ne olursa olsun aynı eşyalar birleşir, en yüksek artı kalır; harcananlar en yüksek
## artılı kopya ve en düşük artılı ikisi.
func test_plus_items_merge_and_keep_highest_plus() -> void:
	var db := real_db()
	var s := _state()
	s.hero_items = ["kama+2", "kama", "kama+5", "kama+1", "kalkan"] as Array[String]
	check_eq(HeroItems.bag_count(s, "kama"), 4, "artılılar da sayılır")
	check_eq(HeroItems.combine_picks(db, s, "kama"), ["kama+5", "kama", "kama+1"] as Array[String])
	check_eq(HeroItems.combine_result(db, s, "kama+1"), "pala+5")
	var seed := 1
	while SeededRandom.new(seed).next_float() >= 0.9:
		seed += 1
	s.hero_item_rng = seed
	var r := HeroItems.combine(db, s, "kama")
	check(r["success"])
	check_eq(r["result"], "pala+5")
	check_eq(s.hero_items, ["kama+2", "kalkan", "pala+5"] as Array[String])


func test_adventure_finds_scrolls() -> void:
	var db := real_db()
	var s := _state()
	var found := 0
	for i in 200:
		var a := Adventure.new()
		a.id = s.take_id()
		a.x = 2
		a.y = 0
		a.expires_at = 1.0e12
		s.adventures.append(a)
		s.hero_health = db.hero.max_health
		var report := Adventures.resolve(db, s, a, 1000.0)
		if report.has("scroll") and report["scroll"]["kept"]:
			found += 1
	check_eq(HeroItems.total_scrolls(s), found)
	check(found > 30 and found < 75, "200 macerada %d parşömen (%%25)" % found)


func test_upgrade_command_and_save() -> void:
	var db := real_db()
	var s := _state()
	s.hero_items = ["pala"] as Array[String]
	s.hero_equipped["shield"] = "kalkan+2"
	s.hero_scrolls = [2] as Array[int]
	var r := Commands.execute(db, s, s.player.id, "upgrade_item", {"index": 0, "slot": "", "scroll_tier": 0}, 1000.0, false)
	check(r["ok"])
	check_eq(r["result"], "pala+1")
	var r2 := Commands.execute(db, s, s.player.id, "upgrade_item", {"index": -1, "slot": "shield", "scroll_tier": 0}, 1000.0, false)
	check(r2["ok"])
	var bad := Commands.execute(db, s, s.player.id, "upgrade_item", {"index": 0, "slot": "", "scroll_tier": 0}, 1000.0, false)
	check_eq(bad["code"], HeroItems.FAIL_NO_SCROLL)
	var text := JSON.stringify(SaveCodec.encode(s), "", false, true)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), 1500.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(loaded.hero_items, ["pala+1"] as Array[String])
	check_eq(loaded.hero_equipped["shield"], "kalkan+3")
	check_eq(HeroItems.total_scrolls(loaded), 0)
	var d := SaveCodec.encode(s)
	d["players"][0]["hero"]["items"] = ["pala+12", "pala+4"]
	d["players"][0]["hero"]["scrolls"] = -3
	warnings = PackedStringArray()
	loaded = SaveCodec.decode(db, d, 1500.0, warnings)
	check_eq(loaded.hero_items, ["pala+4"] as Array[String], "geçersiz artı atılır")
	check_eq(HeroItems.total_scrolls(loaded), 0)


# --- Dereceli parşömenler (2026-12-15) ---

func test_scroll_tiers_change_odds() -> void:
	var db := real_db()
	check_eq(db.hero.items.scroll_tiers(), 4)
	check_approx(HeroItems.upgrade_chance(db, "pala+3", 0), 0.7, 0.0001)
	check_approx(HeroItems.upgrade_chance(db, "pala+3", 1), 0.76, 0.0001)
	check_approx(HeroItems.upgrade_chance(db, "pala+3", 2), 0.84, 0.0001)
	check_approx(HeroItems.upgrade_chance(db, "pala+8", 3), 0.34, 0.0001, "Seçkin +9")
	var s := _state()
	s.hero_items = ["pala+8"] as Array[String]
	HeroItems.add_scrolls(s, 2, 1)
	check_eq(HeroItems.upgrade(db, s, 0, "", 0)["code"], HeroItems.FAIL_NO_SCROLL, "Genel parşömen yok")
	var r := HeroItems.upgrade(db, s, 0, "", 2)
	check_eq(r["code"], HeroItems.RESULT_OK)
	check_approx(r["chance"], 0.22, 0.0001, "Nadir +8→+9")
	check_eq(HeroItems.scroll_count(s, 2), 0)


func test_scroll_stacks_take_bag_room() -> void:
	var db := real_db()
	var s := _state()
	for i in db.hero.items.bag_size - 2:
		s.hero_items.append("kama")
	HeroItems.add_scrolls(s, 0, 5)
	HeroItems.add_scrolls(s, 3, 1)
	check_eq(HeroItems.bag_used(s), db.hero.items.bag_size, "iki yığın iki yer")
	check(HeroItems.bag_full(db, s))
	check(HeroItems.scroll_fits(db, s, 0), "var olan yığına sığar")
	check(not HeroItems.scroll_fits(db, s, 1), "yeni derece sığmaz")
	check_eq(HeroItems.scroll_tiers_owned(s), [0, 3] as Array[int])


func test_scroll_tier_follows_distance() -> void:
	var db := real_db()
	var s := _state()
	var near := [0, 0, 0, 0]
	var far := [0, 0, 0, 0]
	for i in 3000:
		s.hero_scrolls = [] as Array[int]
		var r := HeroItems.roll_scroll(db, s, 2.0)
		if not r.is_empty():
			near[int(r["tier"])] += 1
		s.hero_scrolls = [] as Array[int]
		r = HeroItems.roll_scroll(db, s, 8.0)
		if not r.is_empty():
			far[int(r["tier"])] += 1
	check(near[0] > near[1] and near[1] > near[2] and near[2] >= near[3], "yakında çoğu Genel: %s" % str(near))
	check(far[3] > near[3] * 3, "uzakta Seçkin daha sık: %s / %s" % [str(far), str(near)])


func test_old_scroll_counter_becomes_common() -> void:
	var db := real_db()
	var s := _state()
	var d := SaveCodec.encode(s)
	d["players"][0]["hero"]["scrolls"] = 4
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(HeroItems.scroll_count(back, 0), 4, "v50 öncesi sayaç Genel")
	d["players"][0]["hero"]["scrolls"] = [1, 0, 2, 0]
	back = SaveCodec.decode(db, d, 1000.0, warnings)
	check_eq(HeroItems.scroll_count(back, 2), 2)
	check_eq(HeroItems.total_scrolls(back), 3)


## Görkem (2026-12-15): kahramanın yağma kapasitesi 50 + seviye × 50 (2026-12-21; önceden 15) + binek.
func test_hero_carry_grows_with_level_and_mount() -> void:
	var db := real_db()
	var s := _state()
	check_eq(Hero.carry(db, s), 50 + 50 * Hero.level(db, s))
	s.hero_equipped["mount"] = "katir"
	check_eq(Hero.carry(db, s), 50 + 50 * Hero.level(db, s) + 60)
	s.hero_equipped["mount"] = "kuheylan+2"
	check_eq(Hero.carry(db, s), 50 + 50 * Hero.level(db, s) + roundi(300 * 1.2), "artı binek daha çok taşır")
	check_eq(Combat.carry_capacity(db, {"kilic": 2} as Dictionary[String, int], 1.0, 100), 200, "kahraman + birlik")
	# Tek başına giden kahraman obadan ganimet getirir.
	s.hero_equipped.erase("mount")
	var camp := MapSite.new()
	camp.kind = MapSite.KIND_CAMP
	camp.level = 1
	camp.x = 2
	camp.y = 0
	camp.stash = {"wood": 500.0, "clay": 500.0, "iron": 500.0, "crop": 500.0}
	camp.last = 1000.0
	camp.next_level_at = 1.0e12
	s.sites = {camp.key(): camp}
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 2, 0, {} as Dictionary[String, int], 1000.0, true),
			Expeditions.RESULT_OK)
	Simulation.advance(db, s, s.moves[0].end_time + 0.01)
	var report: Dictionary = s.reports[0]
	check(report["win"])
	check(Combat.total(report["loot"]) > 0 and Combat.total(report["loot"]) <= Hero.carry(db, s),
			"kahramanın ganimeti: %s" % report["loot"])
