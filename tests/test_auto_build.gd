extends TestCase
## Otomatik geliştirme (vali sırası boşken köyü kendisi kurar; AutoBuild).


func _auto_state() -> GameStateData:
	var db := real_db()
	var s := new_state(1000.0)
	check(Governor.appoint(db, s))
	s.village.auto_develop = true
	return s


func test_inactive_without_governor_or_flag() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	check(AutoBuild.pick(db, s, GameStateData.SLOT_FIELD) == null, "vali yok")
	s.village.auto_develop = true
	check(AutoBuild.pick(db, s, GameStateData.SLOT_FIELD) == null, "vali atanmadıysa kapalı")
	Governor.appoint(db, s)
	s.village.auto_develop = false
	check(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE) == null, "işaret kapalı")


func test_field_pick_lowest_and_crop_when_tight() -> void:
	var db := real_db()
	var s := with_oxen(_auto_state())
	for i in s.field_levels.size():
		s.field_levels[i] = 2
	s.field_levels[4] = 1   # demir madeni (sıra: wood, crop, clay, crop, iron, ...)
	var item := AutoBuild.pick(db, s, GameStateData.SLOT_FIELD)
	check_eq(item.field_index, 4, "en düşük seviyeli alan")
	# Tahıl darlığında tarlalar crop_field_priority seviye önde sayılır.
	s.troops["mizrakci"] = 200
	check(Economy.net_per_hour(db, s)["crop"] / s.speed < float(AutoBuild.rules(db)["crop_margin_per_hour"]))
	var crop_item := AutoBuild.pick(db, s, GameStateData.SLOT_FIELD)
	check_eq(Construction.field_type(db, crop_item.field_index).resource, "crop")


func test_storage_first_when_full() -> void:
	var db := real_db()
	var s := _auto_state()
	for res_id in db.resource_ids:
		s.resources[res_id] = float(Economy.capacity(db, s, res_id))
	var item := AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE)
	check(db.buildings[item.building_id].has_effect("storage"), "depo dolu: depolama binası (%s)" % item.building_id)


func test_village_builds_itself() -> void:
	var db := real_db()
	var s := _auto_state()
	var start_population := Economy.population(db, s)
	Simulation.advance(db, s, s.last + 10.0 * 86400.0 / s.speed)
	check(s.plan.is_empty(), "otomatik işler sıraya yazılmaz")
	var fields_up := 0
	for level in s.field_levels:
		if level > 0:
			fields_up += 1
	check_eq(fields_up, s.field_levels.size(), "tüm araziler işlendi")
	for b in db.buildings_with_effect("storage"):
		check(s.building_level(b.id) > 0, "%s kuruldu" % b.id)
	check(Economy.population(db, s) > start_population + 40, "köy büyüdü: %d" % Economy.population(db, s))


func test_player_plan_comes_first() -> void:
	var db := real_db()
	var s := _auto_state()
	s.building_levels["konak"] = 3
	check_eq(Governor.add(db, s, PlanItem.for_building("kisla")), Governor.RESULT_OK)
	check_eq(Governor.head(db, s, GameStateData.SLOT_VILLAGE).building_id, "kisla", "oyuncunun sırası önce")
	var events := Governor.act(db, s, s.last)
	var started := events.filter(func(e: Dictionary) -> bool: return e["kind"] == "started")
	check(started.size() >= 1)
	check_eq(s.job_in(GameStateData.SLOT_VILLAGE).building_id, "kisla")
	check(not started.filter(func(e: Dictionary) -> bool:
		return e["job"].slot == GameStateData.SLOT_VILLAGE)[0].get("auto", true), "oyuncunun işi otomatik sayılmaz")
	check(s.plan.is_empty())


func test_dismiss_command_and_save() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	check_eq(Commands.execute(db, s, 1, "set_auto_develop", {"enabled": true}, s.last)["code"],
			Governor.FAIL_NOT_APPOINTED)
	Governor.appoint(db, s)
	check(Commands.execute(db, s, 1, "set_auto_develop", {"enabled": true}, s.last)["ok"])
	var restored := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last,
			PackedStringArray())
	check(restored.village.auto_develop, "kayda yazılır")
	var d := SaveCodec.encode(s)
	d["version"] = 25
	d["players"][0]["villages"][0]["governor"].erase("auto")
	check(not SaveCodec.decode(db, d, s.last, PackedStringArray()).village.auto_develop, "v25'te kapalı")
	Governor.dismiss(s)
	check(not s.village.auto_develop, "vali gidince kapanır")
	check(SaveCodec.CURRENT_VERSION >= 26)


## Rehberde yalnızca `quest_id` açık kalsın (diğerlerinin ödülü alınmış sayılır).
func _only_quest(db: GameDb, s: GameStateData, quest_id: String) -> void:
	s.village.auto_focus = AutoBuild.FOCUS_GUIDE
	for quest in db.quests:
		if quest.id != quest_id:
			s.quests_claimed[quest.id] = true


func test_follows_guide_order() -> void:
	var db := real_db()
	var s := _auto_state()
	s.village.auto_focus = AutoBuild.FOCUS_GUIDE
	var guide := AutoBuild.guide_job(db, s)
	# İlk inşaat görevleri: Sığınak (köy) ve İlk kereste (arazi).
	var first_building := ""
	var first_field := ""
	for quest in db.quests:
		var c := quest.condition
		if first_building.is_empty() and c["type"] == "building_level":
			first_building = str(c["building"])
		if first_field.is_empty() and c["type"] == "field_level":
			first_field = str(c["field_type"])
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, first_building)
	check_eq(db.fields.layout[AutoBuild.pick(db, s, GameStateData.SLOT_FIELD).field_index], first_field)
	check_eq(guide["village"], first_building)


func test_guide_builds_requirements_first() -> void:
	var db := real_db()
	var s := _auto_state()
	_only_quest(db, s, "q5")   # Kışla kur: Merkez Konak 3 ister
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "konak")
	s.building_levels["konak"] = 3
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "kisla")
	# Değirmen: Konak 5 ve bir Tarla 5 ister; köy yuvası Konak'ı, arazi yuvası en yüksek tarlayı yükseltir.
	s.quests_claimed.clear()
	_only_quest(db, s, "q32")
	s.field_levels[3] = 2
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "konak")
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_FIELD).field_index, 3, "en yüksek tarla")


func test_guide_units_need_their_building() -> void:
	var db := real_db()
	var s := _auto_state()
	_only_quest(db, s, "q29")   # 10 Kılıç Ustası: Kışla 3
	s.building_levels["konak"] = 3
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "kisla")


func test_guide_builds_storage_when_cost_does_not_fit() -> void:
	var db := real_db()
	var s := _auto_state()
	_only_quest(db, s, "q117")   # Ormanlık 10
	s.field_levels[0] = 9         # 9 → 10 bedeli 800'lük depoya sığmaz
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "depo")


func test_pick_while_slot_is_busy() -> void:
	var db := real_db()
	var s := _auto_state()
	s.village.auto_focus = AutoBuild.FOCUS_GUIDE
	check_eq(Construction.start_building_upgrade(db, s, "depo", 1000.0), Construction.RESULT_OK)
	check(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE) != null, "yuva doluyken de sıradaki işi bilir")


# --- Odak ---

## Odaklı durum: depo baskısı olmasın diye kaynaklar az.
func _focus_state(mode: String) -> GameStateData:
	var db := real_db()
	var s := _auto_state()
	s.village.auto_focus = mode
	for res_id in db.resource_ids:
		s.resources[res_id] = 100.0
	return s


func test_default_focus_is_economy() -> void:
	var db := real_db()
	var s := _auto_state()
	check_eq(AutoBuild.focus(db, s), "economy")
	check(Commands.execute(db, s, s.player.id, "set_auto_focus", {"mode": "attack"}, 1000.0, false)["ok"])
	check_eq(AutoBuild.focus(db, s), "attack")
	check_eq(Commands.execute(db, s, s.player.id, "set_auto_focus", {"mode": "yok"}, 1000.0, false)["code"],
			Commands.FAIL_BAD_ARGS)
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, PackedStringArray())
	check_eq(AutoBuild.focus(db, loaded), "attack", "kayıtta saklanır")


func test_economy_focus() -> void:
	var db := real_db()
	var s := _focus_state("economy")
	s.field_levels[5] = 0
	for i in s.field_levels.size():
		if i != 5:
			s.field_levels[i] = 2
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_FIELD).field_index, 5, "en düşük arazi")
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "konak", "Değirmen için önce Konak 5")
	s.building_levels["konak"] = 5
	s.field_levels[1] = 5   # bir tarla 5: Değirmen açılır
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "degirmen")


func test_defense_focus() -> void:
	var db := real_db()
	var s := _focus_state("defense")
	s.building_levels["konak"] = 3
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "sur")
	s.building_levels["sur"] = 3   # Konak seviyesine kadar
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "siginak")
	s.building_levels["siginak"] = 3
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "kisla")


func test_attack_focus() -> void:
	var db := real_db()
	var s := _focus_state("attack")
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "konak", "Kışla için Konak 3")
	s.building_levels["konak"] = 3
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "kisla")


func test_focus_builds_storage_when_full() -> void:
	var db := real_db()
	var s := _focus_state("attack")
	s.resources["crop"] = float(Economy.capacity(db, s, "crop"))
	check_eq(AutoBuild.pick(db, s, GameStateData.SLOT_VILLAGE).building_id, "ambar")


## Görkem (2026-12-15): çevrimiçi oyunda insan oyuncunun ilk köyünde (başkent) otomatik geliştirme yok.
func test_online_capital_has_no_auto_develop() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER)
	Governor.appoint(db, s)
	check(not AutoBuild.allowed(s), "çevrimiçi başkent")
	var r := Commands.execute(db, s, s.player.id, "set_auto_develop", {"enabled": true}, 1000.0, false)
	check_eq(r["code"], Commands.FAIL_NOT_ALLOWED)
	s.village.auto_develop = true   # eski kayıttan kalmış olsa bile çalışmaz
	check(not AutoBuild.is_active(s))
	s.player.ai = true
	check(AutoBuild.allowed(s), "yapay zekâ oyuncu başkentinde açık")
	s.player.ai = false
	s.village.capital = false
	check(AutoBuild.allowed(s), "yeni köyde açılabilir")
	var single := new_state()
	check(AutoBuild.allowed(single), "tek oyunculuda başkentte de var")
