extends TestCase
## Çok oyunculu adım 2: komut katmanı (Commands.execute): doğrulama, yetki, oyuncu ve köy bağlamı, sonuçlar.


func _two_players() -> GameStateData:
	var db := real_db()
	var s := new_state(1000.0)
	for d in range(4, db.world.size_def(db.world.default_single_size).radius() + 1):
		for x in range(-d, d + 1):
			if Villages.is_free_tile(db, s, x, d):
				var p := GameStateData.add_player(db, s, x, d, 1000.0)
				p.raid_enabled = false
				p.adventure_next = 0.0
				return s
	return s


func test_unknown_command_and_bad_args() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Commands.execute(db, s, 1, "uç", {}, 1000.0)["code"], Commands.FAIL_UNKNOWN_COMMAND)
	check_eq(Commands.execute(db, s, 1, "upgrade_field", {}, 1000.0)["code"], Commands.FAIL_BAD_ARGS, "eksik argüman")
	check_eq(Commands.execute(db, s, 1, "upgrade_field", {"index": "0"}, 1000.0)["code"], Commands.FAIL_BAD_ARGS,
			"yanlış tür")
	check_eq(Commands.execute(db, s, 1, "upgrade_field", {"index": 0.5}, 1000.0)["code"], Commands.FAIL_BAD_ARGS,
			"tam olmayan sayı")
	check_eq(Commands.execute(db, s, 9, "upgrade_field", {"index": 0}, 1000.0)["code"], Commands.FAIL_UNKNOWN_PLAYER)


## Maliyet × adet 64 bitte taşınca eksi maliyet ödenip kaynak artıyordu (denetim 2026-12-18).
func test_huge_numbers_are_rejected() -> void:
	var db := real_db()
	var s := new_state()
	s.village.building_levels["kisla"] = 1
	var before := s.resources.duplicate()
	var args: Dictionary = JSON.parse_string('{"unit_id": "mizrakci", "count": 368943325723492352}')
	check_eq(Commands.execute(db, s, 1, "train", args, 1000.0)["code"], Commands.FAIL_BAD_ARGS)
	check_eq(Commands.execute(db, s, 1, "train", {"unit_id": "mizrakci", "count": 368943325723492352}, 1000.0)["code"],
			Commands.FAIL_BAD_ARGS, "int olarak da")
	check_eq(s.resources, before, "kaynaklar değişmedi")
	check(s.training_queue.is_empty())


func test_json_numbers_are_accepted() -> void:
	var db := real_db()
	var s := new_state()
	var result := Commands.execute(db, s, 1, "upgrade_field", {"index": 0.0}, 1000.0)
	check(result["ok"], "JSON'dan gelen 0.0 tam sayı sayılır")
	check(not result["queued"])
	check(s.job_in(GameStateData.SLOT_FIELD) != null)


func test_admin_commands_need_permission() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Commands.execute(db, s, 1, "set_speed", {"speed": 10}, 1000.0)["code"], Commands.FAIL_NOT_ALLOWED)
	check_eq(s.speed, 1)
	check(Commands.execute(db, s, 1, "set_speed", {"speed": 10}, 1000.0, true)["ok"])
	check_eq(s.speed, 10)


func test_command_runs_in_players_context_and_restores() -> void:
	var db := real_db()
	var s := _two_players()
	var p2 := s.players[1]
	var result := Commands.execute(db, s, p2.id, "upgrade_building", {"building_id": "depo"}, 1000.0)
	check(result["ok"])
	check(p2.villages[0].queue.has(GameStateData.SLOT_VILLAGE), "oyuncu 2'nin köyünde")
	check(not s.players[0].villages[0].queue.has(GameStateData.SLOT_VILLAGE))
	check(s.player == s.players[0], "bağlam geri konur")


func test_village_argument_targets_own_village_only() -> void:
	var db := real_db()
	var s := _two_players()
	var second := Villages.add_village(db, s, 3, 3)
	var result := Commands.execute(db, s, 1, "upgrade_field", {"index": 2, "village": second.id}, 1000.0)
	check(result["ok"])
	check(second.queue.has(GameStateData.SLOT_FIELD))
	check(s.village == s.capital(), "bağlam köyü geri konur")
	var foreign := s.players[1].villages[0].id
	check_eq(Commands.execute(db, s, 1, "upgrade_field", {"index": 2, "village": foreign}, 1000.0)["code"],
			Commands.FAIL_NOT_OWN_VILLAGE, "başka oyuncunun köyü")


func test_switch_village_changes_players_active_village() -> void:
	var db := real_db()
	var s := new_state()
	var second := Villages.add_village(db, s, 3, 3)
	check(Commands.execute(db, s, 1, "switch_village", {"village_id": second.id}, 1000.0)["ok"])
	check_eq(s.active_village, second.id)
	check(s.village == second, "geçiş kalıcı")
	check_eq(Commands.execute(db, s, 1, "switch_village", {"village_id": second.id}, 1000.0)["code"],
			Commands.FAIL_NO_CHANGE)


func test_construction_falls_back_to_governor_queue() -> void:
	var db := real_db()
	var s := new_state()
	for res_id in db.resource_ids:
		s.resources[res_id] = 0.0
	var failed := Commands.execute(db, s, 1, "upgrade_building", {"building_id": "depo"}, 1000.0)
	check(not failed["ok"])
	check_eq(failed["code"], Construction.FAIL_RESOURCES)
	check_eq(failed["slot"], GameStateData.SLOT_VILLAGE)
	check(Commands.execute(db, s, 1, "appoint_governor", {}, 1000.0)["ok"])
	var queued := Commands.execute(db, s, 1, "upgrade_building", {"building_id": "depo"}, 1000.0)
	check(queued["ok"] and queued["queued"], "vali sırasına eklendi")
	check_eq(queued["target_level"], 1)


func test_send_accepts_json_troops() -> void:
	var db := real_db()
	var s := new_state()
	s.troops["gozcu"] = 2
	var camp: MapSite = null
	for k: String in s.sites:
		if s.sites[k].is_camp():
			camp = s.sites[k]
			break
	var result := Commands.execute(db, s, 1, "send",
			{"type": Expedition.TYPE_ATTACK, "x": float(camp.x), "y": float(camp.y), "troops": {"gozcu": 2.0},
			"with_hero": false}, 1000.0)
	check(result["ok"], str(result))
	check_eq(result["move_type"], Expedition.TYPE_SCOUT, "yalnız gözcü: keşif")
	check_eq(s.troops["gozcu"], 0)


func test_release_vassal_only_by_owner() -> void:
	var db := real_db()
	var s := _two_players()
	var site := MapSite.new()
	site.kind = MapSite.KIND_RIVAL
	site.name = "Deneme Beyliği"
	site.x = 5
	site.y = -5
	site.level = 2
	site.vassal = true
	site.owner_village = s.players[0].villages[0].id
	s.sites[site.key()] = site
	check_eq(Commands.execute(db, s, s.players[1].id, "release_vassal", {"x": 5, "y": -5}, 1000.0)["code"],
			Commands.FAIL_NOT_ALLOWED, "başka oyuncu serbest bırakamaz")
	check(Commands.execute(db, s, 1, "release_vassal", {"x": 5, "y": -5}, 1000.0)["ok"])
	check(not site.vassal)


func test_every_spec_has_a_handler() -> void:
	# Her komut adının _run'da bir dalı olmalı: argümanları eksik verilen bir komut FAIL_BAD_ARGS, argümansız
	# komutlar bilinmeyen komut koduna düşmemeli.
	var db := real_db()
	for command: String in Commands.SPECS:
		var s := new_state()
		var result := Commands.execute(db, s, 1, command, {}, 1000.0, true)
		check(result["code"] != Commands.FAIL_UNKNOWN_COMMAND, "%s işlenmeli" % command)
