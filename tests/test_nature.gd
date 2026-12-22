extends TestCase
## Görsel yenileme (docs/mimari/gorseller.md §4.72): ağaç seti, mevsim renkleri, MultiMesh orman, zemin maskesi.


func test_season_start_days() -> void:
	var tool: GDScript = load("res://tools/koy_onizle.gd")
	var db := real_db()
	check_eq(tool.season_start_days(db, "ilkbahar"), 0.0)
	var s := new_state()
	for season: Dictionary in db.seasons.seasons:
		s.round_elapsed_days = float(tool.season_start_days(db, str(season["id"]))) + 0.01
		check_eq(Seasons.current(db, s)["id"], season["id"])
