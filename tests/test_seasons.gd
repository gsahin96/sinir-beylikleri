extends TestCase
## Mevsimler (Görkem, 2026-12-15; data/seasons.json): sıra, üretim, yolculuk, gün saatleri.


func _at_day(s: GameStateData, day: float) -> GameStateData:
	s.round_elapsed_days = day
	return s


func test_season_order_follows_game_days() -> void:
	var db := real_db()
	var s := new_state()
	check_eq(Seasons.current(db, _at_day(s, 0.0))["id"], "ilkbahar", "tur ilkbaharda başlar")
	check_eq(Seasons.current(db, _at_day(s, 7.6))["id"], "yaz")
	check_eq(Seasons.current(db, _at_day(s, 15.1))["id"], "sonbahar")
	check_eq(Seasons.current(db, _at_day(s, 22.6))["id"], "kis")
	check_eq(Seasons.current(db, _at_day(s, 30.2))["id"], "ilkbahar", "yıl dolanır")
	check_approx(Seasons.days_left(db, _at_day(s, 1.5)), 6.0, 0.0001, "ilkbaharın kalanı")


func test_production_changes_with_season() -> void:
	var db := real_db()
	var s := new_state()
	var crop_index := db.fields.layout.find("crop")
	var wood_index := db.fields.layout.find("wood")
	var spring_crop := Economy.field_production_per_hour(db, _at_day(s, 0.0), crop_index)
	check_approx(Economy.field_production_per_hour(db, _at_day(s, 10.0), crop_index), spring_crop * 1.15, 0.001,
			"yaz tahıl +%15")
	check_approx(Economy.field_production_per_hour(db, _at_day(s, 25.0), crop_index), spring_crop * 0.75, 0.001,
			"kış tahıl −%25")
	var spring_wood := Economy.field_production_per_hour(db, _at_day(s, 0.0), wood_index)
	check_approx(Economy.field_production_per_hour(db, _at_day(s, 17.0), wood_index), spring_wood * 1.1, 0.001,
			"sonbahar kereste +%10")
	var parts: Array = Economy.production_breakdown(db, _at_day(s, 25.0))["crop"]
	check(parts.any(func(p: Dictionary) -> bool: return p["source"] == Economy.SOURCE_SEASON and float(p["amount"]) < 0.0),
			"üretim dökümünde kış satırı eksi")


func test_winter_slows_travel() -> void:
	var db := real_db()
	var s := new_state()
	var troops: Dictionary[String, int] = {"mizrakci": 5}
	var spring := Expeditions.travel_time(db, _at_day(s, 0.0), troops, 3, 0)
	check_approx(Expeditions.travel_time(db, _at_day(s, 25.0), troops, 3, 0), spring * 1.25, 0.01, "kış ×1,25")
	check_approx(Expeditions.travel_time(db, _at_day(s, 10.0), troops, 3, 0), spring, 0.01, "yaz etkisiz")


func test_day_times_swing_between_solstices() -> void:
	var db := real_db()
	var s := new_state()
	check_approx(Seasons.day_time(db, _at_day(s, 7.5), "aksam"), 20.65, 0.001, "yaz gündönümünde akşam geç")
	check_approx(Seasons.day_time(db, _at_day(s, 22.5), "aksam"), 17.65, 0.001, "kış gündönümünde erken")
	var spring := Seasons.day_time(db, _at_day(s, 0.0), "aksam")
	check(spring > 17.65 and spring < 20.65, "ilkbaharda arada")


func test_calls_follow_civilization_and_season() -> void:
	var db := real_db()
	check_eq(db.audio.calls["osmanli"]["times"], ["imsak", "ogle", "ikindi", "aksam", "yatsi"], "beş vakit")
	check_eq(db.audio.calls["roma"]["times"], [9.0, 14.0], "pazar ve hamam çanı")
	var s := new_state()
	var summer := Seasons.day_time(db, _at_day(s, 7.5), "imsak")
	var winter := Seasons.day_time(db, _at_day(s, 22.5), "imsak")
	check(summer < winter - 2.0, "yazın imsak çok daha erken")
