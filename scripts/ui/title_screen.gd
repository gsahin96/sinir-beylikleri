extends ColorRect
## Açılış ekranı: oyun açılınca dünyanın önünde (karartılmış) görünür. Kayıt varsa özeti (köy, unvan, turun günü,
## ZP) ve "Devam et"; ilk açılışta "Başla". "Yeni oyun" onay ister (eski kayıt silinmez, kenara alınır),
## "Nasıl oynanır" yardım sayfasını açar. Oyun gerçek zamanlıdır: ekran açıkken de zaman akar.
## Kapanınca, oyuncu yardımı henüz görmediyse yardım bir kez açılır (GameState.request_mark_help_seen).
## Karartma rengi sahnede (hud.tscn › TitleScreen.color).

var _summary := Label.new()
var _continue := Button.new()
var _new_game := Button.new()
var _confirm := HBoxContainer.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	hide()
	EventBus.state_loaded.connect(_on_first_load, CONNECT_ONE_SHOT)


func _on_first_load() -> void:
	show()
	_refresh()


## Açıkken klavye kısayolları dünyaya ve sekmelere geçmesin.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		get_viewport().set_input_as_handled()


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 0)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var title := Label.new()
	title.text = "Sınır Beylikleri"
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Anadolu'nun sınır boylarında bir beylik kur, büyüt ve sancakları fethet."
	subtitle.theme_type_variation = &"MutedLabel"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(subtitle)
	column.add_child(HSeparator.new())
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_summary)
	_continue.focus_mode = Control.FOCUS_NONE
	_continue.custom_minimum_size = Vector2(0, 48)
	_continue.pressed.connect(_close)
	column.add_child(_continue)
	var help := Button.new()
	help.text = "Nasıl oynanır"
	help.theme_type_variation = &"GhostButton"
	help.focus_mode = Control.FOCUS_NONE
	help.pressed.connect(func() -> void:
		hide()
		GameState.request_mark_help_seen()
		EventBus.view_requested.emit("help"))
	column.add_child(help)
	_new_game.text = "Yeni oyun"
	_new_game.theme_type_variation = &"GhostButton"
	_new_game.focus_mode = Control.FOCUS_NONE
	_new_game.pressed.connect(func() -> void:
		_new_game.hide()
		_confirm.show())
	column.add_child(_new_game)
	_confirm.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm.add_theme_constant_override("separation", 10)
	_confirm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var warn := Label.new()
	warn.text = "İlerleme sıfırlanacak (eski kayıt yedeklenir)."
	warn.theme_type_variation = &"DangerLabel"
	var yes := Button.new()
	yes.text = "Evet, yeni oyun"
	yes.focus_mode = Control.FOCUS_NONE
	yes.pressed.connect(func() -> void:
		GameState.request_new_game()
		EventBus.view_requested.emit("fields")
		_close())
	var no := Button.new()
	no.text = "Vazgeç"
	no.theme_type_variation = &"GhostButton"
	no.focus_mode = Control.FOCUS_NONE
	no.pressed.connect(func() -> void:
		_confirm.hide()
		_new_game.show())
	_confirm.add_child(warn)
	_confirm.add_child(yes)
	_confirm.add_child(no)
	_confirm.hide()
	column.add_child(_confirm)


func _refresh() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var fresh := Titles.total_population(db, s) <= 1 and s.round_elapsed_days < 0.01 and s.villages.size() == 1
	_continue.text = "Başla" if fresh else "Devam et"
	_new_game.visible = not fresh
	if fresh:
		_summary.text = "Yeni bir beylik seni bekliyor: %s." % s.capital().name
	else:
		var round_text := "tur bitti" if s.round_over else "turun %d. günü" % (floori(s.round_elapsed_days) + 1)
		_summary.text = "%s  ·  %s  ·  %d köy  ·  %s  ·  ZP %s" % [s.capital().name, Titles.current(db, s)["name"],
				s.villages.size(), round_text, UiText.number(floori(Victory.player_vp(s)))]


func _close() -> void:
	hide()
	if GameState.is_running() and not GameState.data.help_seen:
		GameState.request_mark_help_seen()
		EventBus.view_requested.emit("help")
