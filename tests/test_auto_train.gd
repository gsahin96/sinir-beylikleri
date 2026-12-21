extends TestCase
## Köy emri: sürekli birlik üretimi (AutoTrain).


func _state() -> GameStateData:
	var s := new_state(1000.0)
	s.building_levels["konak"] = 5
	s.building_levels["kisla"] = 3
	s.building_levels["depo"] = 8
	s.building_levels["ambar"] = 8
	for i in s.field_levels.size():
		s.field_levels[i] = 6
	for res_id in s.resources:
		s.resources[res_id] = 3000.0
	return s


func test_order_validation() -> void:
	var db := real_db()
	var s := _state()
	check_eq(AutoTrain.set_order(db, s, "gocer"), AutoTrain.FAIL_INVALID, "Göçmen emirle üretilmez")
	check_eq(AutoTrain.set_order(db, s, "subasi"), AutoTrain.FAIL_INVALID)
	check_eq(AutoTrain.set_order(db, s, "eskiya"), AutoTrain.FAIL_INVALID, "NPC birimi")
	check_eq(AutoTrain.set_order(db, s, "mizrakci"), AutoTrain.RESULT_OK)
	check_eq(Commands.execute(db, s, 1, "set_auto_train", {"unit_id": "mizrakci"}, s.last)["code"],
			Commands.FAIL_NO_CHANGE)
	check(Commands.execute(db, s, 1, "set_auto_train", {"unit_id": ""}, s.last)["ok"], "kapatma")
	check_eq(s.village.auto_train, "")


func test_orders_as_many_as_resources_and_crop_allow() -> void:
	var db := real_db()
	var s := _state()
	AutoTrain.set_order(db, s, "mizrakci")
	var n := AutoTrain.count(db, s)
	var by_resources := floori((3000.0 + Governor.AFFORD_EPSILON) / 95.0)   # kereste 95 en pahalı
	check_eq(n, mini(by_resources, AutoTrain.crop_limit(db, s, "mizrakci")))
	var result := AutoTrain.act(db, s, s.last)
	check_eq(int(result["count"]), n)
	check_eq(AutoTrain.count(db, s), 0, "sıra doluyken yeni sipariş yok")
	check_eq(AutoTrain.next_action_time(db, s), INF)


func test_crop_limit_stops_training() -> void:
	var db := real_db()
	var s := _state()
	AutoTrain.set_order(db, s, "mizrakci")
	s.troops["mizrakci"] = 5000   # net tahıl eksi
	check(Economy.net_per_hour(db, s)["crop"] < 0.0)
	check_eq(AutoTrain.crop_limit(db, s, "mizrakci"), 0)
	check_eq(AutoTrain.count(db, s), 0)
	check_eq(AutoTrain.next_action_time(db, s), INF, "tahıl yokken beklenmez")


func test_governor_reserve_is_kept() -> void:
	var db := real_db()
	var s := _state()
	Governor.appoint(db, s)
	s.queue[GameStateData.SLOT_VILLAGE] = ConstructionJob.new()   # köy kuyruğu dolu: iş sırada bekler
	check_eq(Governor.add(db, s, PlanItem.for_building("pazar")), Governor.RESULT_OK)
	var kept := AutoTrain.reserve(db, s)
	check_eq(kept, Construction.building_cost(db, s, "pazar"), "valinin sıradaki işi için ayrılır")
	AutoTrain.set_order(db, s, "mizrakci")
	var n := AutoTrain.count(db, s)
	var expected := floori((3000.0 - kept["wood"] + Governor.AFFORD_EPSILON) / 95.0)
	check_eq(n, mini(expected, AutoTrain.crop_limit(db, s, "mizrakci")), "ayrılan kaynağa dokunulmaz")


func test_simulation_keeps_training() -> void:
	var db := real_db()
	var s := _state()
	AutoTrain.set_order(db, s, "mizrakci")
	for res_id in s.resources:
		s.resources[res_id] = 200.0
	Simulation.advance(db, s, s.last + 48.0 * 3600.0 / s.speed)
	check(s.troops.get("mizrakci", 0) + Training.queued_count(s, "mizrakci") >= 10,
			"iki oyun gününde sürekli üretim: %d" % s.troops.get("mizrakci", 0))
	check(Economy.net_per_hour(db, s)["crop"] >= -0.001 or s.troops.get("mizrakci", 0) == 0, "net tahıl eksiye inmedi")


func test_save_and_migration() -> void:
	var db := real_db()
	var s := _state()
	AutoTrain.set_order(db, s, "kilic")
	var restored := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last,
			PackedStringArray())
	check_eq(restored.village.auto_train, "kilic")
	var d := SaveCodec.encode(s)
	d["version"] = 27
	d["players"][0]["villages"][0]["auto_train"] = "gocer"
	check_eq(SaveCodec.decode(db, d, s.last, PackedStringArray()).village.auto_train, "", "geçersiz emir atılır")
	check(SaveCodec.CURRENT_VERSION >= 28)


# --- Valinin odağı ---

func _focus(mode: String) -> GameStateData:
	var db := real_db()
	var s := new_state(1000.0)
	Governor.appoint(db, s)
	s.village.auto_develop = true
	s.village.auto_focus = mode
	return s


func test_focus_orders() -> void:
	var db := real_db()
	var s := _focus("defense")
	check(AutoTrain.orders(db, s).is_empty(), "Kışla yok")
	s.building_levels["kisla"] = 1
	check_eq(AutoTrain.orders(db, s), ["mizrakci"] as Array[String])
	s.village.auto_focus = "attack"
	check_eq(AutoTrain.orders(db, s), ["mizrakci"] as Array[String], "Kılıç kilitliyken Mızrakçı")
	s.building_levels["kisla"] = 5
	s.building_levels["ahir"] = 1
	check_eq(AutoTrain.orders(db, s), ["kilic", "akinci"] as Array[String], "Kışla ve Ahır paralel")
	s.village.auto_focus = "economy"
	check(AutoTrain.orders(db, s).is_empty(), "Ekonomi asker eğitmez")
	s.village.auto_train = "gozcu"
	check_eq(AutoTrain.orders(db, s), ["gozcu"] as Array[String], "oyuncunun köy emri önce")
	s.village.auto_develop = false
	s.village.auto_train = ""
	s.village.auto_focus = "attack"
	check(AutoTrain.orders(db, s).is_empty(), "otomatik geliştirme kapalı")


func test_focus_army_limit() -> void:
	var db := real_db()
	var s := _focus("defense")
	s.building_levels["kisla"] = 1
	for i in s.field_levels.size():
		s.field_levels[i] = 5
	var limit := AutoTrain.army_limit(db, s, "mizrakci")
	check(limit > 0)
	s.troops["mizrakci"] = limit
	check_eq(AutoTrain.army_limit(db, s, "mizrakci"), 0, "ordu tahıl payını doldurdu")
	check_eq(AutoTrain.count(db, s, "mizrakci"), 0)


## Görkem (2026-12-21): "YZ'ler çok yavaş gelişiyor" (çevrimiçi ×200): saldırı/savunma odaklı vali her oyun saatinde
## gelirinden pahalı bir birlik ısmarlıyor (en az 1), araziye kaynak kalmıyordu; parti bütçesi de oyun hızı kadar
## şişiyordu. Artık sipariş aralığı bir birliğin gelir payıyla biriktiği süreye uzar, bütçe oyun saati başına.
func test_focus_training_budget_follows_income_at_any_speed() -> void:
	var db := real_db()
	var s := _focus("defense")
	s.building_levels["kisla"] = 1
	for i in s.field_levels.size():
		s.field_levels[i] = 2
	var hours := AutoTrain.unit_hours(db, s, "mizrakci")
	check(hours > 1.0, "zayıf köyde bir Mızrakçı bir oyun saatinden uzun sürede birikir: %s" % hours)
	s.village.auto_train_last["mizrakci"] = s.last
	check_approx(AutoTrain.next_batch_time(db, s, "mizrakci"), s.last + hours * 3600.0, 0.01)
	var at_one := AutoTrain.share_limit(db, s, "mizrakci")
	s.speed = 200
	check_approx(AutoTrain.unit_hours(db, s, "mizrakci"), hours, 0.0001, "oyun hızından bağımsız")
	check_eq(AutoTrain.share_limit(db, s, "mizrakci"), at_one, "parti büyüklüğü oyun hızından bağımsız")


func test_focus_village_grows_fields_at_high_speed() -> void:
	var db := real_db()
	var s := with_oxen(_focus("defense"))
	s.speed = 200
	s.building_levels["kisla"] = 1
	for i in s.field_levels.size():
		s.field_levels[i] = 2
	for res_id in db.resource_ids:
		s.resources[res_id] = 300.0
	Simulation.advance(db, s, s.last + 3.0 * 86400.0 / s.speed)
	var fields := 0
	for level in s.field_levels:
		fields += level
	check(fields >= 36 + 10, "3 oyun gününde araziler büyüdü: %d (önceden 36'da kalıyordu)" % fields)
	check(Quests.unit_total(db, s, "mizrakci") > 0, "yine de Mızrakçı eğitti")


func test_focus_trains_in_simulation() -> void:
	var db := real_db()
	var s := _focus("defense")
	s.building_levels["kisla"] = 1
	for i in s.field_levels.size():
		s.field_levels[i] = 3
	for res_id in db.resource_ids:
		s.resources[res_id] = 700.0
	Simulation.advance(db, s, s.last + 6.0 * 3600.0)
	check(Quests.unit_total(db, s, "mizrakci") > 0, "Savunma odağı Mızrakçı eğitti")


## Eşik (Görkem'in isteği, 2026-12-11): kapasitenin %X'i köyde kalır, yalnızca üstü askere harcanır.
func test_threshold_keeps_share_of_capacity() -> void:
	var db := real_db()
	var s := _state()
	for res_id in s.resources:
		s.resources[res_id] = 6000.0
	AutoTrain.set_order(db, s, "mizrakci")
	var free_count := AutoTrain.count(db, s, "mizrakci")
	check(free_count > 0)
	check_eq(AutoTrain.set_threshold(db, s, 0.3), AutoTrain.FAIL_INVALID, "yalnızca verideki seçenekler")
	check_eq(AutoTrain.set_threshold(db, s, 0.5), AutoTrain.RESULT_OK)
	var cap := Economy.capacity(db, s, "wood")
	var kept := ceili(cap * 0.5)
	var expected := mini(free_count, floori((6000.0 - kept + Governor.AFFORD_EPSILON) / db.units["mizrakci"].cost["wood"]))
	check(AutoTrain.count(db, s, "mizrakci") <= expected, "kereste payının üstü kadar")
	check(AutoTrain.count(db, s, "mizrakci") < free_count, "eşik üretimi azaltır")
	# Kaynaklar eşiğin altındayken sipariş yok.
	for res_id in s.resources:
		s.resources[res_id] = float(ceili(cap * 0.5)) - 10.0
	check_eq(AutoTrain.count(db, s, "mizrakci"), 0)
	var d := SaveCodec.encode(s)
	var back := SaveCodec.decode(db, d, s.last, PackedStringArray())
	check_approx(back.village.auto_train_threshold, 0.5)
	check_eq(Commands.execute(db, s, 1, "set_auto_train_threshold", {"percent": 75}, s.last)["ok"], true)
	check_approx(s.village.auto_train_threshold, 0.75)


## Görkem'in hatası (2026-12-11): otomatik geliştirmede valinin seçtiği pahalı iş (kaynak bekliyor) eşiğin üstündeki
## kaynağı da ayırıyordu; %25 eşiğinde hiç asker çıkmıyordu. Eşik varken yalnızca oyuncunun sıraya eklediği işler ayrılır.
func test_threshold_ignores_auto_develop_jobs() -> void:
	var db := real_db()
	var s := _state()
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	for res_id in s.resources:
		s.resources[res_id] = 7000.0
	Governor.appoint(db, s)
	s.village.auto_develop = true
	s.queue[GameStateData.SLOT_VILLAGE] = ConstructionJob.new()
	s.queue[GameStateData.SLOT_FIELD] = ConstructionJob.new()
	check(Governor.head(db, s, GameStateData.SLOT_FIELD) != null, "valinin otomatik işi var")
	AutoTrain.set_order(db, s, "mizrakci")
	check_eq(AutoTrain.set_threshold(db, s, 0.25), AutoTrain.RESULT_OK)
	var kept := AutoTrain.reserve(db, s)
	check_eq(kept["wood"], ceili(Economy.capacity(db, s, "wood") * 0.25), "yalnızca eşik ayrılır")
	check(AutoTrain.count(db, s, "mizrakci") > 0, "eşiğin üstü askere gider")
	# Oyuncunun kendi sıraya eklediği iş yine ayrılır.
	check_eq(Governor.add(db, s, PlanItem.for_building("pazar")), Governor.RESULT_OK)
	check_eq(AutoTrain.reserve(db, s)["wood"], kept["wood"] + Construction.building_cost(db, s, "pazar")["wood"])

