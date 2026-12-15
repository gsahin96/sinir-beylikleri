extends TestCase
## Çarşı (Görkem'in isteği, 2026-12-15; data/bazaar.json, core/Bazaar): ilan, geri çekme, satın alma, vergi,
## gezgin tüccarlar, kayıt v49 ve komutlar.


func _state() -> GameStateData:
	var s := new_state()
	s.building_levels["pazar"] = 1
	return s


func test_data_and_values() -> void:
	var db := real_db()
	check_eq(db.bazaar.name, "Çarşı")
	check_approx(db.bazaar.tax, 0.05)
	check_eq(db.bazaar.requires, {"pazar": 1} as Dictionary[String, int])
	check_approx(Bazaar.value(db, "pala"), 20.0)
	check_approx(Bazaar.value(db, "pala+2"), 20.0 * 1.35 * 1.35, 0.001)
	check_approx(Bazaar.value(db, Bazaar.scroll_good(0)), 12.0)
	check_approx(Bazaar.value(db, Bazaar.scroll_good(3)), 150.0)
	check_eq(Bazaar.scroll_tier_of("scroll"), 0, "eski parşömen malı Genel")
	check_eq(Bazaar.scroll_tier_of("pala"), -1)
	check_eq(Bazaar.merchant_price(db, "pala"), 26, "tüccar değerin %130'u")
	check_eq(Bazaar.merchant_limit(db, "pala"), 24, "tüccar değerin en çok %120'sine alır")
	check_eq(Bazaar.income(db, 100), 95, "%5 vergi")


func test_closed_without_market() -> void:
	var db := real_db()
	var s := new_state()
	s.hero_items = ["pala"] as Array[String]
	check_eq(Bazaar.list_good(db, s, 0, 30, 1000.0)["code"], Bazaar.FAIL_CLOSED)
	s.building_levels["pazar"] = 1
	check(Bazaar.is_open(db, s))


func test_list_cancel_and_limits() -> void:
	var db := real_db()
	var s := _state()
	s.hero_items = ["pala+3", "kama"] as Array[String]
	s.hero_scrolls = [1] as Array[int]
	check_eq(Bazaar.list_good(db, s, 0, 0, 1000.0)["code"], Bazaar.FAIL_PRICE)
	var r := Bazaar.list_good(db, s, 0, 500, 1000.0)
	check_eq(r["code"], Bazaar.RESULT_OK)
	check_eq(s.hero_items, ["kama"] as Array[String], "ilana konan çantadan çıkar")
	check_eq(r["listing"]["good"], "pala+3")
	check_eq(r["listing"]["buy_at"], 0.0, "pahalı ilanı tüccar almaz")
	var scroll := Bazaar.list_good(db, s, -1, 15, 1000.0)
	check_eq(scroll["code"], Bazaar.RESULT_OK)
	check_eq(HeroItems.total_scrolls(s), 0)
	check_eq(Bazaar.list_good(db, s, -1, 15, 1000.0)["code"], Bazaar.FAIL_INVALID, "parşömen kalmadı")
	check_eq(Bazaar.cancel(db, s, int(r["listing"]["id"])), Bazaar.RESULT_OK)
	check_eq(s.hero_items, ["kama", "pala+3"] as Array[String], "geri çekilen çantaya döner")
	check_eq(Bazaar.cancel(db, s, int(scroll["listing"]["id"])), Bazaar.RESULT_OK)
	check_eq(HeroItems.total_scrolls(s), 1)
	check(s.bazaar_listings.is_empty())
	# En çok ilan.
	s.hero_scrolls = [20] as Array[int]
	for i in db.bazaar.max_listings:
		check_eq(Bazaar.list_good(db, s, -1, 99, 1000.0)["code"], Bazaar.RESULT_OK)
	check_eq(Bazaar.list_good(db, s, -1, 99, 1000.0)["code"], Bazaar.FAIL_LIMIT)


func test_players_trade_with_tax() -> void:
	var db := real_db()
	var s := _state()
	var seller := s.player
	var buyer := GameStateData.add_player(db, s, 5, 5, 1000.0)
	s.use_player(buyer)
	s.building_levels["pazar"] = 1
	s.use_player(seller)
	s.hero_items = ["yatagan+1"] as Array[String]
	var listing: Dictionary = Bazaar.list_good(db, s, 0, 100, 1000.0)["listing"]
	check_eq(Bazaar.buy(db, s, int(listing["id"]), 1000.0)["code"], Bazaar.FAIL_OWN)
	s.use_player(buyer)
	check_eq(Bazaar.buy(db, s, int(listing["id"]), 1000.0)["code"], Bazaar.FAIL_GOLD)
	s.gold = 150.0
	var bought := Bazaar.buy(db, s, int(listing["id"]), 1000.0)
	check_eq(bought["code"], Bazaar.RESULT_OK)
	check_approx(s.gold, 50.0)
	check(s.hero_items.has("yatagan+1"), "alan oyuncunun çantasına")
	check_approx(seller.gold, 95.0, 0.001, "satıcıya vergi düşülmüş bedel")
	check_eq(seller.bazaar_log.size(), 1)
	check_eq(seller.bazaar_log[0]["income"], 95)
	check(s.bazaar_listings.is_empty())


func test_buy_needs_bag_room() -> void:
	var db := real_db()
	var s := _state()
	s.gold = 1000.0
	s.bazaar_listings.append({"id": 900, "seller": Bazaar.MERCHANT, "good": "pala", "price": 26, "listed": 1000.0,
			"expires": 0.0, "buy_at": 0.0})
	for i in db.hero.items.bag_size:
		s.hero_items.append("kalkan")
	check_eq(Bazaar.buy(db, s, 900, 1000.0)["code"], Bazaar.FAIL_BAG_FULL)
	s.hero_items.clear()
	check_eq(Bazaar.buy(db, s, 900, 1000.0)["code"], Bazaar.RESULT_OK)
	check_approx(s.gold, 974.0, 0.001, "tüccara ödenen altın oyundan çıkar")


func test_merchants_arrive_leave_and_buy_cheap_listings() -> void:
	var db := real_db()
	var s := _state()
	s.bazaar_next = 1000.0
	var events := Simulation.advance(db, s, 1001.0)
	var merchants := Bazaar.listings_of(s, Bazaar.MERCHANT)
	check(merchants.size() >= db.bazaar.merchant_count_min and merchants.size() <= db.bazaar.merchant_count_max,
			"tüccarlar geldi: %d" % merchants.size())
	check(events.any(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_BAZAAR), "olay")
	for listing in merchants:
		check_eq(int(listing["price"]), Bazaar.merchant_price(db, str(listing["good"])))
		check(float(listing["expires"]) > 1000.0)
	# Ucuz ilanı tüccar bir süre sonra alır.
	s.hero_items = ["kalkan"] as Array[String]
	var cheap: Dictionary = Bazaar.list_good(db, s, 0, Bazaar.merchant_limit(db, "kalkan"), 1001.0)["listing"]
	var buy_at := float(cheap["buy_at"])
	check(buy_at >= 1001.0 + db.bazaar.buy_wait_min_hours * 3600.0 - 0.01)
	check(buy_at <= 1001.0 + db.bazaar.buy_wait_max_hours * 3600.0 + 0.01)
	events = Simulation.advance(db, s, buy_at + 1.0)
	var sold := events.filter(func(e: Dictionary) -> bool:
		return e["type"] == Simulation.EVENT_BAZAAR and e["result"]["kind"] == "sold")
	check_eq(sold.size(), 1)
	check_eq(sold[0]["player"], s.player.id)
	check_approx(s.gold, float(Bazaar.income(db, int(cheap["price"]))), 0.001)
	# İki gün sonra ilk tüccarlar gider (yenileri gelmiş olur), çarşıda en çok max_listings tüccar ilanı.
	Simulation.advance(db, s, 1001.0 + 10.0 * 86400.0)
	check(Bazaar.listings_of(s, Bazaar.MERCHANT).size() <= db.bazaar.merchant_max_listings)
	for listing in Bazaar.listings_of(s, Bazaar.MERCHANT):
		check(float(listing["expires"]) > 1001.0 + 10.0 * 86400.0)


func test_save_round_trip_and_commands() -> void:
	var db := real_db()
	var s := _state()
	s.hero_items = ["pala+2"] as Array[String]
	var listed := Commands.execute(db, s, s.player.id, "bazaar_list", {"index": 0, "price": 70, "scroll_tier": 0}, 1000.0, false)
	check(listed["ok"])
	s.bazaar_next = 5000.0
	s.player.bazaar_log.append({"time": 1.0, "good": "kama", "price": 10, "income": 9, "buyer": ""})
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check(warnings.is_empty(), str(warnings))
	check_eq(back.bazaar_listings.size(), 1)
	check_eq(back.bazaar_listings[0]["good"], "pala+2")
	check_eq(int(back.bazaar_listings[0]["price"]), 70)
	check_approx(back.bazaar_next, 5000.0)
	check_eq(back.player.bazaar_log.size(), 1)
	check(back.next_id > int(back.bazaar_listings[0]["id"]))
	var cancel := Commands.execute(db, back, back.player.id, "bazaar_cancel",
			{"listing_id": int(back.bazaar_listings[0]["id"])}, 1000.0, false)
	check(cancel["ok"])
	check_eq(Commands.execute(db, back, back.player.id, "bazaar_buy", {"listing_id": 12345}, 1000.0, false)["code"],
			Bazaar.FAIL_INVALID)
	# v48 kaydı: çarşı yok → tüccarlar hemen gelir.
	var d := SaveCodec.encode(s)
	d["version"] = 48
	d.erase("bazaar")
	back = SaveCodec.decode(db, d, 2000.0, warnings)
	check(back.bazaar_listings.is_empty())
	check_approx(back.bazaar_next, 2000.0)


func test_scroll_tiers_trade() -> void:
	var db := real_db()
	var s := _state()
	HeroItems.add_scrolls(s, 2, 2)
	var r := Bazaar.list_good(db, s, -1, 70, 1000.0, 2)
	check_eq(r["code"], Bazaar.RESULT_OK)
	check_eq(r["listing"]["good"], "scroll:2")
	check_eq(HeroItems.scroll_count(s, 2), 1)
	check_eq(Bazaar.list_good(db, s, -1, 70, 1000.0, 1)["code"], Bazaar.FAIL_INVALID, "Sıradan parşömen yok")
	check_eq(Bazaar.cancel(db, s, int(r["listing"]["id"])), Bazaar.RESULT_OK)
	check_eq(HeroItems.scroll_count(s, 2), 2)
	# Eski "scroll" ilanı okununca Genel parşömen.
	s.bazaar_listings.append({"id": 950, "seller": Bazaar.MERCHANT, "good": "scroll", "price": 16, "listed": 1000.0,
			"expires": 0.0, "buy_at": 0.0})
	var d := SaveCodec.encode(s)
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(d)), 1000.0, warnings)
	check_eq(back.bazaar_listings[0]["good"], "scroll:0")
