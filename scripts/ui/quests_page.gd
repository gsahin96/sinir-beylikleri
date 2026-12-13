extends PanelContainer
## Görevler sekmesi (yalnızca arayüz): üstte kategori sekmeleri (Tümü + quests.json › categories; her birinde
## tamamlanan / toplam ve alınabilir ödül sayısı), altında seçili kategorinin sıralı görev listesi; her görevde
## durum (alındı / ödül hazır / devam ediyor), açıklama, ödül ve hazırsa "Ödülü al". Esc veya × önceki sekmeye döner.

const PAGE_ID := "quests"

var _list := VBoxContainer.new()
var _progress := Label.new()
var _guide_toggle := Button.new()
var _tabs := HFlowContainer.new()
## Seçili kategori ("" = tümü).
var _category := ""


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(func(view_id: String) -> void:
		visible = view_id == PAGE_ID
		_refresh())
	for sig: Signal in [EventBus.state_loaded, EventBus.quests_changed, EventBus.guide_changed, EventBus.troops_changed,
			EventBus.moves_changed, EventBus.sites_changed, EventBus.reports_changed]:
		sig.connect(_refresh)
	EventBus.building_level_changed.connect(func(_id: String, _level: int) -> void: _refresh())
	EventBus.field_level_changed.connect(func(_index: int, _level: int) -> void: _refresh())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		EventBus.view_requested.emit("")


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "Görevler"
	title.theme_type_variation = &"TitleLabel"
	_progress.theme_type_variation = &"MutedLabel"
	titles.add_child(title)
	titles.add_child(_progress)
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(func() -> void: EventBus.view_requested.emit(""))
	_guide_toggle.theme_type_variation = &"GhostButton"
	_guide_toggle.focus_mode = Control.FOCUS_NONE
	_guide_toggle.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_guide_toggle.pressed.connect(func() -> void:
		GameState.request_set_guide_hidden(not GameState.data.guide_hidden))
	header.add_child(titles)
	header.add_child(_guide_toggle)
	header.add_child(close)
	column.add_child(header)
	_tabs.add_theme_constant_override("h_separation", 6)
	_tabs.add_theme_constant_override("v_separation", 6)
	_tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_tabs)
	column.add_child(HSeparator.new())
	# Görevler 1080 piksele sığmayabilir: liste kaydırılır.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 700)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	column.add_child(scroll)


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var claimed := 0
	var stats := {"": [0, 0, 0]}   # kategori → [alınan, toplam, alınabilir]
	for cat_id in db.quest_category_ids:
		stats[cat_id] = [0, 0, 0]
	for i in db.quests.size():
		var quest := db.quests[i]
		var is_claimed := Quests.is_claimed(s, quest.id)
		var complete := Quests.is_complete(db, s, quest)
		for key: String in ["", quest.category]:
			var st: Array = stats[key]
			st[0] += 1 if is_claimed else 0
			st[1] += 1
			st[2] += 1 if complete and not is_claimed and Quests.is_available(db, s, quest) else 0
		if is_claimed:
			claimed += 1
		var shown := is_claimed or Quests.is_available(db, s, quest)   # zincirin sonraki adımları gizli
		if shown and (_category.is_empty() or quest.category == _category):
			_list.add_child(_row(i + 1, quest, is_claimed, complete))
	_progress.text = "%d / %d tamamlandı" % [claimed, db.quests.size()]
	_refresh_tabs(db, stats)
	_guide_toggle.text = "Rehberi göster" if s.guide_hidden else "Rehberi gizle"


func _row(number: int, quest: QuestDef, is_claimed: bool, complete: bool) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	var mark := Label.new()
	mark.text = "✓" if is_claimed else str(number)
	mark.theme_type_variation = &"SuccessLabel" if is_claimed else &"AccentLabel"
	mark.custom_minimum_size = Vector2(28, 0)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(mark)

	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = GameState.civ_text(quest.title)
	title.theme_type_variation = &"MutedLabel" if is_claimed else &""
	var info := Label.new()
	info.text = "%s  Ödül: her kaynaktan %s." % [GameState.civ_text(quest.description), UiText.number(quest.reward_each)]
	info.theme_type_variation = &"MutedLabel"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(title)
	texts.add_child(info)
	row.add_child(texts)

	if is_claimed:
		var done := Label.new()
		done.text = "Alındı"
		done.theme_type_variation = &"MutedLabel"
		row.add_child(done)
	elif complete:
		var button := Button.new()
		button.text = "Ödülü al"
		button.theme_type_variation = &"AccentButton"
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void: GameState.request_claim_quest(quest.id))
		row.add_child(button)
	else:
		var pending := Label.new()
		pending.text = "Devam ediyor"
		pending.theme_type_variation = &"WarningLabel"
		row.add_child(pending)
	return card



func _refresh_tabs(db: GameDb, stats: Dictionary) -> void:
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	var ids: Array[String] = [""]
	ids.append_array(db.quest_category_ids)
	for cat_id in ids:
		var st: Array = stats[cat_id]
		var button := Button.new()
		button.theme_type_variation = &"TabButton"
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.button_pressed = cat_id == _category
		var cat_name: String = "Tümü" if cat_id.is_empty() else db.quest_category_names[cat_id]
		button.text = "%s  %d/%d%s" % [cat_name, st[0], st[1], "  ● %d" % st[2] if st[2] > 0 else ""]
		if st[2] > 0:
			button.tooltip_text = "%d görevin ödülü alınabilir" % st[2]
		button.pressed.connect(func() -> void:
			_category = cat_id
			_refresh())
		_tabs.add_child(button)

