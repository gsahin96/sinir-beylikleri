class_name ResearchRow
extends PanelContainer
## Silahhane panelindeki tek birlik satırı: ad, donanım seviyesi ve güç bonusu, sonraki seviyenin
## maliyeti ve süresi, "Güçlendir" düğmesi. Kilitliyse gereksinimi, en yüksek seviyedeyse bunu yazar;
## bu birlik araştırılıyorsa hedef seviyeyi gösterir. Düğme kapalıysa nedeni altında yazar.

var unit_id: String = ""

var _name := Label.new()
var _level := Label.new()
var _chips := CostChips.new()
var _time := Label.new()
var _cost_row := HBoxContainer.new()
var _button := Button.new()
var _note := Label.new()


func setup(p_unit_id: String, unit_name: String) -> void:
	unit_id = p_unit_id
	theme_type_variation = &"CardPanel"
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.text = unit_name
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level.theme_type_variation = &"MutedLabel"
	header.add_child(_name)
	header.add_child(_level)
	column.add_child(header)

	_cost_row.add_theme_constant_override("separation", 8)
	_cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time.theme_type_variation = &"MutedLabel"
	_time.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cost_row.add_child(_chips)
	_cost_row.add_child(_time)
	column.add_child(_cost_row)

	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(func() -> void: GameState.request_research(unit_id))
	column.add_child(_button)

	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_note)


## Seviye, kilit, süre ve düğme (seviye, bina, hız veya araştırma değişince).
func refresh(db: GameDb, s: GameStateData) -> void:
	var level := Research.level(s, unit_id)
	var max_level := Research.max_level(db)
	_level.text = "Donanım %d / %d%s" % [level, max_level,
			"  ·  +%%%d" % roundi((Research.stat_factor(db, s, unit_id) - 1.0) * 100.0) if level > 0 else ""]
	var researching := s.research != null and s.research.unit_id == unit_id
	var locked := not Training.is_unlocked(db, s, unit_id)
	var finished := level >= max_level
	# Başka bir birlik araştırılıyorsa satır kısalır (yalnızca not).
	var busy := s.research != null and not researching
	# Vali atandıysa meşgulken de sonraki seviyeler sıraya eklenebilir (Görkem'in isteği, 2026-12-11).
	var can_queue := _can_queue(db, s)
	var open := not locked and not finished and ((not researching and not busy) or can_queue)
	_name.theme_type_variation = &"MutedLabel" if locked else &""
	_cost_row.visible = open
	_button.visible = open
	if open:
		_time.text = UiText.duration(Research.time(db, s, unit_id))
		_button.text = "Seviye %d%s güçlendir" % [level + 1, UiText.dative_suffix(level + 1)]
	if researching and not can_queue:
		_set_note("Araştırılıyor → seviye %d" % s.research.to_level, &"AccentLabel")
	elif locked:
		_set_note("Gerekli: %s" % UiText.unit_lock_text(db, s, unit_id), &"DangerLabel")
	elif finished:
		_set_note("En yüksek donanım seviyesinde", &"SuccessLabel")
	elif busy and not can_queue:
		_set_note("%s başka bir araştırma sürüyor" % UiText.with_locative(Research.building(db).name), &"MutedLabel")
	refresh_live(db, s)


## Kaynaklar değişince: maliyet çipleri, düğme durumu ve neden.
func refresh_live(db: GameDb, s: GameStateData) -> void:
	if not _button.visible:
		return
	_chips.show_cost(db, Research.cost(db, s, unit_id), s.resources)
	var result := Research.check(db, s, unit_id)
	var level: int = int(s.unit_levels.get(unit_id, 0))
	var queued_level := Governor.projected_level(s, Governor.SLOT_RESEARCH, "", -1, -1, unit_id)
	var queueable := result in [Research.FAIL_BUSY, Research.FAIL_BUILDING_LEVEL, Research.FAIL_CAPACITY,
			Research.FAIL_RESOURCES] and _can_queue(db, s)
	_button.disabled = result != Research.RESULT_OK and not queueable
	if result == Research.RESULT_OK:
		_button.text = "Seviye %d%s güçlendir" % [level + 1, UiText.dative_suffix(level + 1)]
	elif queueable:
		_button.text = "Sıraya ekle → seviye %d" % (queued_level + 1)
	var researching := s.research != null and s.research.unit_id == unit_id
	var in_plan := queued_level - level - (1 if researching else 0)
	var note := "" if result == Research.RESULT_OK else UiText.research_failure(db, s, unit_id, result)
	if researching:
		note = "Araştırılıyor → seviye %d" % s.research.to_level
	if in_plan > 0:
		note = ("%s · " % note if not note.is_empty() else "") + "valinin sırasında %d seviye" % in_plan
	if note.is_empty():
		_note.visible = false
	else:
		_set_note(note, &"AccentLabel" if researching or queueable else &"DangerLabel")


## Vali atanmış ve sıra bitince hâlâ en yüksek seviyenin altında mı.
func _can_queue(db: GameDb, s: GameStateData) -> bool:
	return Governor.is_appointed(s) and Training.is_unlocked(db, s, unit_id) \
			and Governor.projected_level(s, Governor.SLOT_RESEARCH, "", -1, -1, unit_id) < Research.max_level(db)


func _set_note(text: String, variation: StringName) -> void:
	_note.text = text
	_note.theme_type_variation = variation
	_note.visible = true
