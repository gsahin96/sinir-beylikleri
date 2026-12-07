extends SceneTree
## Rehber sırasını görev zorluğuna göre dizer (geliştirme aracı).
##   godot --headless --path . -s res://tools/quest_order.gd              tahminleri şimdiki sırayla yazar
##   godot --headless --path . -s res://tools/quest_order.gd -- --sorted  önerilen sırayı yazar
##   godot --headless --path . -s res://tools/quest_order.gd -- --write   data/quests.json'ı önerilen sıraya dizer
## Sıra: tahmini oyun günü (tools/quest_difficulty.gd) küçükten büyüğe; eşitlikte eski sıra. Ardından iki kısıt
## korunur: bir bina/birlik görevi, gereksinim binaları ve arazileri daha önceki görevlerle karşılanmadan gelmez
## (test_guide_order_respects_requirements) ve bir zincirin adımları eşik sırasıyla gelir.

const Difficulty := preload("res://tools/quest_difficulty.gd")


func _initialize() -> void:
	var db := GameDb.load_from_dir("res://data")
	if not db.is_valid():
		printerr("\n".join(db.errors))
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	var est := Difficulty.new(db)
	var days := {}
	for q in db.quests:
		days[q.id] = est.day(q)
	var order: Array[QuestDef] = sorted_order(db, days)
	if "--write" in args:
		_write(order)
	var shown: Array[QuestDef] = order if ("--sorted" in args or "--write" in args) else db.quests
	for i in shown.size():
		var q := shown[i]
		print("%3d  %-5s %6.2f gün  %-10s %s" % [i + 1, q.id, days[q.id], q.category, q.title])
	quit()


## Önerilen sıra (bkz. dosya başı).
static func sorted_order(db: GameDb, days: Dictionary) -> Array[QuestDef]:
	var pending: Array[QuestDef] = db.quests.duplicate()
	var index := {}
	for i in db.quests.size():
		index[db.quests[i].id] = i
	pending.sort_custom(func(a: QuestDef, b: QuestDef) -> bool:
		if not is_equal_approx(days[a.id], days[b.id]):
			return days[a.id] < days[b.id]
		return index[a.id] < index[b.id])
	var result: Array[QuestDef] = []
	var levels: Dictionary[String, int] = {}
	for id in db.building_ids:
		levels[id] = int(db.balance.start_building_levels.get(id, 0))
	var fields := {}
	while not pending.is_empty():
		var pick := 0
		for i in pending.size():
			if _ready(db, pending[i], pending, levels, fields):
				pick = i
				break
		var q: QuestDef = pending[pick]
		pending.remove_at(pick)
		result.append(q)
		var c := q.condition
		match str(c.get("type", "")):
			"building_level":
				levels[str(c["building"])] = maxi(levels[str(c["building"])], int(c["level"]))
			"field_level":
				fields[c["field_type"]] = maxi(int(fields.get(c["field_type"], 0)), int(c["level"]))
			"fields_all":
				for type_id in db.fields.types:
					fields[type_id] = maxi(int(fields.get(type_id, 0)), int(c["level"]))
	return result


## Görev şimdi gelebilir mi: gereksinimleri öncekilerle karşılandı ve zincirinde eşiği daha düşük adım beklemiyor.
static func _ready(db: GameDb, q: QuestDef, pending: Array[QuestDef], levels: Dictionary[String, int],
		fields: Dictionary) -> bool:
	var key := Quests.chain_key(db, q)
	if not key.is_empty():
		for other in pending:
			if other != q and Quests.chain_key(db, other) == key \
					and Quests.chain_threshold(db, other) < Quests.chain_threshold(db, q):
				return false
	var c := q.condition
	var requires: Dictionary[String, int] = {}
	var requires_fields: Dictionary[String, int] = {}
	match str(c.get("type", "")):
		"building_level":
			var b := db.buildings[str(c["building"])]
			requires = b.requires
			requires_fields = b.requires_fields
		"unit_total":
			requires = db.units[str(c["unit"])].requires
	for req: String in requires:
		if levels.get(req, 0) < requires[req]:
			return false
	for type_id: String in requires_fields:
		if int(fields.get(type_id, 0)) < requires_fields[type_id]:
			return false
	return true


## quests.json'daki görev kayıtlarını (her biri kendi satırlarında) yeni sıraya dizer; metin aynen korunur.
func _write(order: Array[QuestDef]) -> void:
	var path := "res://data/quests.json"
	var text := FileAccess.get_file_as_string(path)
	var start := text.find('"quests": [')
	var list_start := text.find("\n", start) + 1
	var list_end := text.rfind("\n  ]")
	var blocks := {}
	var body := text.substr(list_start, list_end - list_start)
	var current := ""
	for line in body.split("\n"):
		if line.strip_edges().begins_with('{ "id": "'):
			var id_start := line.find('"id": "') + 7
			current = line.substr(id_start, line.find('"', id_start) - id_start)
			blocks[current] = line
		elif not current.is_empty():
			blocks[current] = str(blocks[current]) + "\n" + line
	var lines := PackedStringArray()
	for q in order:
		var block := str(blocks[q.id]).rstrip(" \n")
		if block.ends_with(","):
			block = block.substr(0, block.length() - 1)
		lines.append(block)
	var result := text.substr(0, list_start) + ",\n".join(lines) + text.substr(list_end)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(result)
	f.close()
	print("quests.json yeni sıraya dizildi (%d görev)." % order.size())
