extends ColorRect
## Tur sonu penceresi (EventBus.round_ended ile açılır): kazanan, oyuncunun yeri ve ZP'si, özet (unvan, köyler,
## nüfus, saldırı/savunma puanı, bölgeler); "Sıralamaya bak", "Oynamaya devam et" (ZP donmuş kalır),
## onaylı "Yeni tur başlat" (yeni oyun; eski kayıt kenara alınır). Karartma rengi sahnede. Durumu yalnızca okur.

var _title := Label.new()
var _place := Label.new()
var _summary := Label.new()
var _new_round := Button.new()
var _confirm := HBoxContainer.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	hide()
	EventBus.round_ended.connect(_open)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		get_viewport().set_input_as_handled()


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var eyebrow := Label.new()
	eyebrow.text = "TUR BİTTİ"
	eyebrow.theme_type_variation = &"EyebrowLabel"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(eyebrow)
	_title.theme_type_variation = &"TitleLabel"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place.theme_type_variation = &"ValueLabel"
	column.add_child(_place)
	column.add_child(HSeparator.new())
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.theme_type_variation = &"MutedLabel"
	column.add_child(_summary)
	var standings := Button.new()
	standings.text = "Sıralamaya bak"
	standings.focus_mode = Control.FOCUS_NONE
	standings.custom_minimum_size = Vector2(0, 44)
	standings.pressed.connect(func() -> void:
		hide()
		EventBus.view_requested.emit("standings"))
	column.add_child(standings)
	var keep := Button.new()
	keep.text = "Oynamaya devam et"
	keep.theme_type_variation = &"GhostButton"
	keep.focus_mode = Control.FOCUS_NONE
	keep.tooltip_text = "Köylerin gelişmeye devam eder; Zafer Puanı ve tur sonucu donmuş kalır."
	keep.pressed.connect(hide)
	column.add_child(keep)
	_new_round.text = "Yeni tur başlat"
	_new_round.theme_type_variation = &"GhostButton"
	_new_round.focus_mode = Control.FOCUS_NONE
	_new_round.pressed.connect(func() -> void:
		_new_round.hide()
		_confirm.show())
	column.add_child(_new_round)
	_confirm.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm.add_theme_constant_override("separation", 10)
	_confirm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var warn := Label.new()
	warn.text = "Yeni bir oyun başlar (eski kayıt yedeklenir)."
	warn.theme_type_variation = &"DangerLabel"
	var yes := Button.new()
	yes.text = "Evet, yeni tur"
	yes.focus_mode = Control.FOCUS_NONE
	yes.pressed.connect(func() -> void:
		hide()
		GameState.request_new_game()
		EventBus.view_requested.emit("fields"))
	var no := Button.new()
	no.text = "Vazgeç"
	no.theme_type_variation = &"GhostButton"
	no.focus_mode = Control.FOCUS_NONE
	no.pressed.connect(func() -> void:
		_confirm.hide()
		_new_round.show())
	_confirm.add_child(warn)
	_confirm.add_child(yes)
	_confirm.add_child(no)
	_confirm.hide()
	column.add_child(_confirm)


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
	var team_won: bool = won and winner.get("kind", "") == Victory.HOLDER_ALLIANCE
	_title.text = ("Kazandınız! (%s)" % winner["name"] if team_won else "Kazandın!") if won \
			else "%s kazandı" % str(winner.get("name", rows[0]["name"]))
	_title.theme_type_variation = &"TitleLabel"
	var player: Dictionary = rows.filter(func(r: Dictionary) -> bool: return Victory.is_own_row(s, r))[0]
	var teams := s.round_teams
	var team_row: Dictionary = {}
	for row in teams:
		if row["kind"] == Victory.HOLDER_ALLIANCE and Victory.is_own_team(s, row):
			team_row = row
			break
	if not team_row.is_empty():
		_place.text = "İttifakın %s, %d takım arasında %d. oldu  ·  ittifak %s ZP, sen %s ZP" % [team_row["name"],
				teams.size(), Victory.team_rank(s, teams, "vp"), UiText.number(floori(float(team_row.get("vp", 0.0)))),
				UiText.number(floori(float(player.get("vp", 0.0))))]
	else:
		_place.text = "%d beylik arasında %d. oldun  ·  %s Zafer Puanı" % [rows.size(),
				Victory.player_rank(rows, "vp", s.player.id), UiText.number(floori(float(player.get("vp", 0.0))))]
	_summary.text = "%s  ·  %d köy  ·  nüfus %s  ·  %d bölge  ·  saldırı puanı %s  ·  savunma puanı %s" % [
			Titles.current(db, s)["name"], s.villages.size(), UiText.number(Titles.total_population(db, s)),
			int(player.get("regions", 0)), UiText.number(floori(float(player.get("attack", 0.0)))),
			UiText.number(floori(float(player.get("defense", 0.0))))]
	_confirm.hide()
	_new_round.show()
	show()
