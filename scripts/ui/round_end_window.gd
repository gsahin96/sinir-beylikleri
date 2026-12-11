extends ColorRect
## Tur sonu penceresi (EventBus.round_ended ile açılır; Görkem'in isteği, 2026-12-11: valinin "Sen yokken" penceresi
## gibi): solda kazanan medeniyetin amblemi, sağda "Kazandın!" / "X kazandı", kazanan medeniyet ve bölümler (Sonuç: kazanan,
## yerin, ilk beş; Turun özeti: süre, harita, rakipler, baskınların bittiği; Senin turun: unvan, köy, nüfus, puanlar,
## kahraman; UiText.round_summary_sections). Düğmeler: "Sıralamaya bak", "Oynamaya devam et" (ZP donmuş kalır),
## "Yeni tur başlat" (kurulum ekranı). Karartma rengi sahnede. Durumu yalnızca okur.

const CARD_WIDTH := 820
const EMBLEM_SIZE := 150
const LIST_HEIGHT := 400

var _emblem_box := Control.new()
var _title := Label.new()
var _subtitle := Label.new()
var _list := VBoxContainer.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	hide()
	EventBus.round_ended.connect(_open)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("clear_selection"):
		hide()
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	center.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	card.add_child(row)
	_emblem_box.custom_minimum_size = Vector2(EMBLEM_SIZE, EMBLEM_SIZE)
	_emblem_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_emblem_box)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	row.add_child(column)
	var eyebrow := Label.new()
	eyebrow.text = "TUR BİTTİ"
	eyebrow.theme_type_variation = &"EyebrowLabel"
	column.add_child(eyebrow)
	_title.theme_type_variation = &"TitleLabel"
	column.add_child(_title)
	_subtitle.theme_type_variation = &"ValueLabel"
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_subtitle)
	column.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	var standings := Button.new()
	standings.text = "Sıralamaya bak"
	standings.focus_mode = Control.FOCUS_NONE
	standings.custom_minimum_size = Vector2(0, 44)
	standings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	standings.pressed.connect(func() -> void:
		hide()
		EventBus.view_requested.emit("standings"))
	buttons.add_child(standings)
	var keep := Button.new()
	keep.text = "Oynamaya devam et"
	keep.theme_type_variation = &"GhostButton"
	keep.focus_mode = Control.FOCUS_NONE
	keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keep.tooltip_text = "Köylerin gelişmeye devam eder; Zafer Puanı ve tur sonucu donmuş kalır."
	keep.pressed.connect(hide)
	buttons.add_child(keep)
	var new_round := Button.new()
	new_round.text = "Yeni tur başlat"
	new_round.theme_type_variation = &"GhostButton"
	new_round.focus_mode = Control.FOCUS_NONE
	new_round.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_round.pressed.connect(func() -> void:
		hide()
		EventBus.new_game_setup_requested.emit())
	buttons.add_child(new_round)


func _open() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var rows := s.round_result
	if rows.is_empty():
		return
	var won := Victory.player_won(s)
	var winner := Victory.winner_row(s)
	if winner.is_empty():
		winner = rows[0]
	var team_won: bool = won and winner.get("kind", "") == Victory.HOLDER_ALLIANCE
	_title.text = ("Kazandınız! (%s)" % winner["name"] if team_won else "Kazandın!") if won \
			else "%s kazandı" % str(winner.get("name", ""))
	_subtitle.text = "Kazanan medeniyet: %s" % UiText.standings_row_civ(db, s, winner)
	for child in _emblem_box.get_children():
		child.queue_free()
	_emblem_box.add_child(Icons.rect(db, "civ_" + UiText.winner_civ(db, s, winner), EMBLEM_SIZE))
	for child in _list.get_children():
		child.queue_free()
	for section: Dictionary in UiText.round_summary_sections(db, s):
		var heading := Label.new()
		heading.text = str(section["title"])
		heading.theme_type_variation = &"EyebrowLabel"
		_list.add_child(heading)
		for line: String in section["lines"]:
			var label := Label.new()
			label.text = "•  " + line
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_list.add_child(label)
	show()
