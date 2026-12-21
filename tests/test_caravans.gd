extends TestCase
## Köyler arası otomatik hammadde: kervanlar (Caravans).


## Başkent (Pazar 5, Depo/Ambar 8, dolu depo, gönderen) + (4,0)'da yeni köy (vali + otomatik geliştirme, boş).
func _state() -> GameStateData:
	var db := real_db()
	var s := new_state(1000.0)
	s.title_rank = 4
	var capital := s.capital()
	capital.building_levels["pazar"] = 5
	capital.building_levels["depo"] = 8
	capital.building_levels["ambar"] = 8
	s.use_village(capital)
	for res_id in db.resource_ids:
		capital.resources[res_id] = float(Economy.capacity(db, s, res_id))
	capital.auto_supply = true
	var receiver := Villages.found(db, s, 4, 0)
	s.use_village(receiver)
	Governor.appoint(db, s)
	receiver.auto_develop = true
	for res_id in db.resource_ids:
		receiver.resources[res_id] = 0.0
	s.use_village(capital)
	return s


## Kervan yükü oyun hızının kareköküyle artar (Görkem, 2026-12-21; ordu taşımasıyla birlikte).
func test_caravan_capacity_grows_with_game_speed() -> void:
	var db := real_db()
	var s := _state()
	var capital := s.capital()
	var at_one := Caravans.capacity(db, s, capital)
	s.speed = 9
	check_eq(Caravans.capacity(db, s, capital), at_one * 3)


func test_needs_and_spare() -> void:
	var db := real_db()
	var s := _state()
	var receiver := s.village_at(4, 0)
	var wanted := Caravans.needs(db, s, receiver)
	check(not wanted.is_empty(), "valisi kaynak bekliyor")
	var capital := s.capital()
	var spare := Caravans.spare(db, s, capital)
	s.use_village(capital)
	var cap := Economy.capacity(db, s, "wood")
	check_eq(spare["wood"], floori(cap - 0.5 * cap), "deponun yarısı kalır")
	check(Caravans.needs(db, s, capital).is_empty(), "başkentin valisi yok")


func test_tick_sends_one_caravan_and_it_delivers() -> void:
	var db := real_db()
	var s := _state()
	var capital := s.capital()
	var receiver := s.village_at(4, 0)
	var before := capital.resources["wood"]
	var results := Caravans.tick(db, s, s.last)
	check_eq(results.size(), 1)
	var move: Expedition = results[0]["move"]
	check_eq(move.type, Expedition.TYPE_CARAVAN)
	check_eq(move.target_id, receiver.id)
	check_eq(move.from_village, capital.id)
	check(Combat.total(move.loot) <= Caravans.capacity(db, s, capital), "Pazar seviyesiyle sınırlı")
	check_approx(capital.resources["wood"], before - move.loot.get("wood", 0))
	check_approx(move.end_time - move.start_time, 4.0 / 12.0 * 3600.0 / s.speed, 0.01, "uzaklık ÷ kervan hızı")
	check(s.player.caravan_check_at > s.last, "sonraki denetim kuruldu")
	check(Caravans.tick(db, s, s.last).is_empty(), "yolda kervan varken tekrar istemez")
	var wood_before := receiver.resources["wood"]
	Expeditions.arrive(db, s, move)
	check_approx(receiver.resources["wood"], wood_before + move.loot.get("wood", 0), 0.001, "yük depoya girdi")
	check(Caravans.en_route(s, receiver) == null)


func test_simulation_builds_new_village_with_caravans() -> void:
	var db := real_db()
	var s := _state()
	var receiver := s.village_at(4, 0)
	Simulation.advance(db, s, s.last + 3.0 * 3600.0 / s.speed)   # 3 oyun saati
	var levels := 0
	for level in receiver.field_levels:
		levels += level
	for building_id in db.building_ids:
		levels += receiver.building_levels[building_id]
	check(levels > 6, "yeni köy kervanla hızlı büyüdü: %d seviye" % levels)
	var single := _state()
	single.capital().auto_supply = false
	var lonely := single.village_at(4, 0)
	Simulation.advance(db, single, single.last + 3.0 * 3600.0 / single.speed)
	var lonely_levels := 0
	for level in lonely.field_levels:
		lonely_levels += level
	for building_id in db.building_ids:
		lonely_levels += lonely.building_levels[building_id]
	check(levels > lonely_levels, "kervansız daha yavaş (%d > %d)" % [levels, lonely_levels])


func test_command_save_and_migration() -> void:
	var db := real_db()
	var s := _state()
	var receiver := s.village_at(4, 0)
	s.use_village(receiver)
	check_eq(Commands.execute(db, s, 1, "set_auto_supply", {"enabled": true}, s.last)["code"],
			Commands.FAIL_NOT_ALLOWED, "Pazar yokken açılamaz")
	s.use_village(s.capital())
	Caravans.tick(db, s, s.last)
	var restored := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last,
			PackedStringArray())
	check(restored.capital().auto_supply)
	check_approx(restored.player.caravan_check_at, s.player.caravan_check_at)
	var caravans := restored.moves.filter(func(m: Expedition) -> bool: return m.type == Expedition.TYPE_CARAVAN)
	check_eq(caravans.size(), 1, "yolda kervan kayıtta kalır")
	check(not caravans[0].loot.is_empty())
	var d := SaveCodec.encode(s)
	d["version"] = 26
	d["players"][0]["villages"][0].erase("auto_supply")
	check(not SaveCodec.decode(db, d, s.last, PackedStringArray()).capital().auto_supply, "v26'da kapalı")
	check(SaveCodec.CURRENT_VERSION >= 27)


func test_lost_receiver_returns_cargo() -> void:
	var db := real_db()
	var s := _state()
	var capital := s.capital()
	var receiver := s.village_at(4, 0)
	var move: Expedition = Caravans.tick(db, s, s.last)[0]["move"]
	s.villages.erase(receiver)
	s.use_village(capital)
	var before := capital.resources["wood"]
	Expeditions.arrive(db, s, move)
	check_approx(capital.resources["wood"], before + move.loot.get("wood", 0), 0.001, "yük gönderene döner")


func test_reserve_options() -> void:
	var db := real_db()
	var s := _state()
	var capital := s.capital()
	check_eq(Caravans.reserve_options(db), [0.5, 0.25, 0.1] as Array[float])
	check_approx(Caravans.reserve_of(db, capital), 0.5, 0.0001, "varsayılan")
	check(Commands.execute(db, s, 1, "set_supply_reserve", {"percent": 10}, s.last)["ok"])
	check_approx(Caravans.reserve_of(db, capital), 0.1, 0.0001)
	check_eq(Commands.execute(db, s, 1, "set_supply_reserve", {"percent": 33}, s.last)["code"], Commands.FAIL_BAD_ARGS)
	s.use_village(capital)
	var cap := Economy.capacity(db, s, "wood")
	check_eq(Caravans.spare(db, s, capital)["wood"], floori(cap - 0.1 * cap), "%10 kalır")
	var restored := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last,
			PackedStringArray())
	check_approx(Caravans.reserve_of(db, restored.capital()), 0.1, 0.0001, "kayda yazılır")
	check(SaveCodec.CURRENT_VERSION >= 29)


## Elle gönderim (Görkem'in isteği, 2026-12-11): kapasite yoldaki kervanlarla paylaşılır, varınca boşalır.
func test_manual_send_shares_capacity() -> void:
	var db := real_db()
	var s := _state()
	var capital := s.capital()
	var receiver: VillageState = s.villages[1]
	var cap := Caravans.capacity(db, s, capital)
	check_eq(cap, 2500, "Pazar 5 × 500")
	check_eq(Caravans.check_send(db, s, capital.id, {"wood": 100}), Caravans.FAIL_TARGET, "kendine gönderilmez")
	check_eq(Caravans.check_send(db, s, receiver.id, {}), Caravans.FAIL_EMPTY)
	check_eq(Caravans.check_send(db, s, receiver.id, {"wood": 2000, "clay": 600}), Caravans.FAIL_CAPACITY)
	var before := capital.resources["wood"]
	check_eq(Caravans.send(db, s, receiver.id, {"wood": 2000}, s.last), Caravans.RESULT_OK)
	check_approx(capital.resources["wood"], before - 2000.0, 0.001, "yük hemen düşer")
	check_eq(Caravans.free_capacity(db, s, capital), 500, "yoldaki yük kapasiteyi kullanır")
	check_eq(Caravans.check_send(db, s, receiver.id, {"clay": 600}), Caravans.FAIL_CAPACITY)
	var move: Expedition = s.moves.filter(func(m: Expedition) -> bool: return m.type == Expedition.TYPE_CARAVAN)[0]
	s.use_village(receiver)
	receiver.auto_develop = false   # valinin kervan istemesin
	s.use_village(capital)
	capital.auto_supply = false
	Simulation.advance(db, s, move.end_time + 1.0)
	s.use_village(receiver)
	var receiver_cap := Economy.capacity(db, s, "wood")
	s.use_village(capital)
	check_approx(receiver.resources["wood"], minf(2000.0, receiver_cap), 1.0, "yük alıcıya (sığdığı kadar)")
	check_eq(Caravans.free_capacity(db, s, capital), cap, "varınca kapasite boşalır")
	var result := Commands.execute(db, s, 1, "send_caravan", {"target": receiver.id, "amounts": {"crop": 300.0}}, s.last)
	check(result["ok"], "komut (JSON'dan gelen ondalık tam sayı)")
