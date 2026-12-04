extends PanelContainer
## Zafer Puanı sayfası (üst çubuktaki ZP düğmesiyle açılır; tur bitince kendiliğinden): turun kalan süresi
## veya sonucu, sıralama (sen + rakip beylikler: ZP, günlük ZP, bölge), kısa kural özeti. Yalnızca okur.

const PAGE_ID := "standings"

var _status := Label.new()
var _result := Label.new()
var _grid := GridContainer.new()


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(func(view_id: String) -> void:
		visible = view_id == PAGE_ID
		_refresh())
	EventBus.state_loaded.connect(_refresh)
	EventBus.round_ended.connect(_refresh)
	EventBus.simulation_advanced.connect(func(_now: float) -> void:
		if visible:
			_refresh())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		EventBus.view_requested.emit("")


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "Zafer Puanı"
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.pressed.connect(func() -> void: EventBus.view_requested.emit(""))
	header.add_child(title)
	header.add_child(close)
	column.add_child(header)
	_status.theme_type_variation = &"MutedLabel"
	column.add_child(_status)
	column.add_child(HSeparator.new())
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.visible = false
	column.add_child(_result)
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 28)
	_grid.add_theme_constant_override("v_separation", 8)
	column.add_child(_grid)
	column.add_child(HSeparator.new())
	var rules := Label.new()
	rules.text = "Haritadaki her rakip beylik bir bölgenin merkezidir. Merkezi tutan her gün ZP biriktirir; ZP merkezde " \
			+ "durur. Bir beyliği Subaşı ile fethedersen birikmiş ZP'siyle birlikte senin olur. Tabi beylik ZP'sini " \
			+ "kendine biriktirmeye devam eder. Başkentin ve kurduğun köyler ZP vermez. Tur bitince en çok ZP'si olan kazanır."
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.theme_type_variation = &"MutedLabel"
	column.add_child(rules)


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var rows: Array[Dictionary] = s.round_result if s.round_over else Victory.standings(s)
	if s.round_over:
		_status.text = "Tur bitti (%s oyun günü)." % UiText.number(roundi(db.victory.round_days))
		_result.visible = true
		var won := Victory.player_won(s)
		_result.text = "Kazandın! En çok Zafer Puanı senin." if won \
				else "Turu %s kazandı." % str(rows[0]["name"]) if not rows.is_empty() else "Tur bitti."
		_result.theme_type_variation = &"SuccessLabel" if won else &"WarningLabel"
	else:
		_result.visible = false
		_status.text = "Tur: %s kaldı (%s / %s oyun günü)" % [UiText.duration(
				Victory.days_left(db, s) * Victory.SECONDS_PER_DAY / maxf(s.speed, 0.001)),
				UiText.number(floori(s.round_elapsed_days)), UiText.number(roundi(db.victory.round_days))]
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for heading: String in ["", "Beylik", "ZP", "Günde", "Bölge"]:
		_cell(heading, &"EyebrowLabel")
	for i in rows.size():
		var row: Dictionary = rows[i]
		var mine: bool = row["kind"] == Victory.HOLDER_PLAYER
		var variation := &"AccentLabel" if mine else &""
		_cell("%d." % (i + 1), variation)
		_cell("Sen · %s" % row["name"] if mine else str(row["name"]), variation)
		_cell(UiText.number(floori(float(row["vp"]))), variation)
		_cell("+%s" % UiText.decimal(float(row["vp_per_day"])), variation)
		_cell(str(int(row["regions"])), variation)


func _cell(text: String, variation: StringName) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	_grid.add_child(label)
