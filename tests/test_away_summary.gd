extends TestCase
## "Sen yokken neler oldu?" özeti (AwaySummary; Görkem'in isteği, 2026-12-11).


func test_summary_lists_what_happened() -> void:
	var db := real_db()
	var s := with_oxen(new_state(1000.0))
	s.building_levels["kisla"] = 1
	for res_id in s.resources:
		s.resources[res_id] = 5000.0
	var before := AwaySummary.snapshot(db, s)
	check_eq(Construction.start_building_upgrade(db, s, "depo", s.last), Construction.RESULT_OK)
	check_eq(Training.start(db, s, "mizrakci", 3, s.last), Training.RESULT_OK)
	check_eq(Construction.start_field_upgrade(db, s, 1, s.last), Construction.RESULT_OK)
	var events := Simulation.advance(db, s, s.last + 100000.0)
	var summary := AwaySummary.build(db, s, before, events, 100000.0)
	check(not AwaySummary.is_empty(summary))
	var depo: Array = summary["buildings"].filter(func(e: Dictionary) -> bool: return e["building"] == "depo")
	check_eq(depo.size(), 1)
	check_eq(int(depo[0]["from"]), 0)
	check_eq(int(depo[0]["to"]), 1)
	check_eq(int(summary["trained"]["mizrakci"]), 3)
	check_eq(summary["fields"].size(), 1, "bir tarla yükseldi")
	var sections := UiText.away_summary_sections(db, summary)
	check_eq(sections[0]["title"], "İNŞAAT")
	check(sections.any(func(sec: Dictionary) -> bool: return sec["title"] == "ORDU VE SEFERLER"))


func test_nothing_happened_is_empty() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	var before := AwaySummary.snapshot(db, s)
	var events := Simulation.advance(db, s, s.last + 600.0)
	check(AwaySummary.is_empty(AwaySummary.build(db, s, before, events, 600.0)))
