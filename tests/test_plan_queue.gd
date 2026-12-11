extends TestCase
## Valinin tek havuz sırası (Görkem'in isteği, 2026-12-11): araştırma ağacı, donanım, güçlendirme ve asker eğitimi
## de bedeli ödenmeden sıraya girer; kaynak yetince en ucuz yapılabilen başlar.


func _state() -> GameStateData:
	var db := real_db()
	var s := new_state(1000.0)
	Governor.appoint(db, s)
	s.building_levels["konak"] = 10
	s.building_levels["kisla"] = 5
	s.building_levels["depo"] = 10
	s.building_levels["ambar"] = 10
	s.building_levels["medrese"] = 1
	s.building_levels["silahhane"] = 3
	s.building_levels["cami"] = 3
	for res_id in s.resources:
		s.resources[res_id] = 0.0
	return s


func _tree_node(db: GameDb) -> String:
	for id in db.research_tree.node_ids:
		if db.research_tree.nodes[id].tier == 1 and db.research_tree.nodes[id].requires.is_empty():
			return id
	return db.research_tree.node_ids[0]


func test_other_kinds_queue_and_start_when_affordable() -> void:
	var db := real_db()
	var s := _state()
	var node := _tree_node(db)
	check_eq(Governor.add(db, s, PlanItem.for_target(Governor.SLOT_TREE, node)), Governor.RESULT_OK)
	check_eq(Governor.add(db, s, PlanItem.for_target(Governor.SLOT_TREE, node)), Governor.RESULT_OK)
	check_eq(Governor.target_level(s, s.plan[1]), 2, "aynı düğümün ikinci seviyesi")
	check_eq(Governor.add(db, s, PlanItem.for_target(Governor.SLOT_RESEARCH, "mizrakci")), Governor.RESULT_OK)
	check_eq(Governor.add(db, s, PlanItem.for_target(Governor.SLOT_BLESSING, "attack")), Governor.RESULT_OK)
	check_eq(Governor.add(db, s, PlanItem.for_target(Governor.SLOT_RESEARCH, "karl")), Governor.FAIL_INVALID,
			"başka medeniyetin birimi")
	# Kaynak yokken hiçbiri başlamaz; vali bekleme anını bilir.
	check(Governor.act(db, s, s.last).is_empty())
	check(Governor.next_action_time(db, s) == INF, "üretim yok: bekleme anı yok")
	for res_id in s.resources:
		s.resources[res_id] = 50000.0
	var results := Governor.act(db, s, s.last)
	check_eq(results.size(), 3, "ağaç, donanım, güçlendirme başladı (her yuvada biri)")
	check(s.tree_job != null and s.tree_job.node_id == node)
	check(s.research != null and s.research.unit_id == "mizrakci")
	check(s.village.blessing_job != null)
	check_eq(s.plan.size(), 1, "ağacın ikinci seviyesi bekliyor")
	check_eq(Governor.head_status(db, s, s.plan[0]), ResearchTree.FAIL_BUSY)


func test_cheapest_across_pools() -> void:
	var db := real_db()
	var s := _state()
	var node := _tree_node(db)
	Governor.add(db, s, PlanItem.for_target(Governor.SLOT_TREE, node))   # pahalı
	Governor.add(db, s, PlanItem.for_target(Governor.SLOT_RESEARCH, "mizrakci"))   # en ucuz
	var cheap := Research.cost(db, s, "mizrakci")
	check(Governor.total_cost(cheap) < Governor.total_cost(ResearchTree.cost(db, s, node)))
	for res_id in s.resources:
		s.resources[res_id] = float(cheap[res_id]) + 1.0   # yalnızca en ucuza yeter
	Governor.act(db, s, s.last)
	check(s.research != null and s.research.unit_id == "mizrakci", "yetebilen en ucuz iş başladı")
	check(s.tree_job == null)


func test_plan_items_are_saved() -> void:
	var db := real_db()
	var s := _state()
	Governor.add(db, s, PlanItem.for_target(Governor.SLOT_TREE, _tree_node(db)))
	Governor.add(db, s, PlanItem.for_target(Governor.SLOT_RESEARCH, "mizrakci"))
	var warnings := PackedStringArray()
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveCodec.encode(s)))
	var back := SaveCodec.decode(db, d, s.last, warnings)
	check_eq(warnings.size(), 0, ", ".join(warnings))
	check_eq(back.plan.size(), 2)
	check_eq(back.plan[0].slot, Governor.SLOT_TREE)
	check_eq(back.plan[1].slot, Governor.SLOT_RESEARCH)


## Askerler artık sıraya girmez (Görkem'in isteği, 2026-12-11): eski kayıttaki eğitim işleri okurken atılır.
func test_old_training_items_are_dropped() -> void:
	var db := real_db()
	var s := _state()
	Governor.add(db, s, PlanItem.for_target(Governor.SLOT_TREE, _tree_node(db)))
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveCodec.encode(s)))
	var gov: Dictionary = d["players"][0]["villages"][0]["governor"]
	gov["plan"].append({"slot": "train", "building_id": "", "field_index": -1, "target": "mizrakci", "count": 5})
	var back := SaveCodec.decode(db, d, s.last, PackedStringArray())
	check_eq(back.plan.size(), 1)
	check_eq(back.plan[0].slot, Governor.SLOT_TREE)
	check_eq(Commands.execute(db, back, back.player.id, "train", {"unit_id": "mizrakci", "count": 999}, back.last,
			true).get("queued", false), false, "kaynak yetmeyince sıraya eklenmez")
	check_eq(back.plan.size(), 1)


func test_reserve_keeps_next_item_for_troops() -> void:
	var db := real_db()
	var s := _state()
	for res_id in s.resources:
		s.resources[res_id] = 3000.0
	s.queue[GameStateData.SLOT_VILLAGE] = ConstructionJob.new()
	Governor.add(db, s, PlanItem.for_building("pazar"))
	Governor.add(db, s, PlanItem.for_target(Governor.SLOT_TREE, _tree_node(db)))
	var kept := AutoTrain.reserve(db, s)
	var cheapest := Construction.building_cost(db, s, "pazar")
	var tree_cost := ResearchTree.cost(db, s, _tree_node(db))
	if Governor.total_cost(tree_cost) < Governor.total_cost(cheapest):
		cheapest = tree_cost
	check_eq(kept, cheapest, "yalnızca sıradaki en ucuz işe yer bırakılır")
