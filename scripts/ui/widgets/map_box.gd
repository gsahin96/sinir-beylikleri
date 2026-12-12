class_name MapBox
extends PanelContainer
## Haritanın üstündeki küçük kutu (yalnızca Harita görünümünde): "Sınırlar" düğmesi (bölge sınırları ve boyaması,
## Ambience.set_regions_shown) ve çevrimiçi dünyada oyuncular listesi (renk = haritadaki renk: sen mavi, takım
## arkadaşın yeşil, rakip kırmızı; adın yanında takım kısaltması). Bir oyuncuya tıklayınca kamera başkentine gider ve
## kare seçilir. Durumu değiştirmez.

var _regions := Button.new()
var _list := VBoxContainer.new()
var _list_heading := Label.new()


func _ready() -> void:
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	var title := Label.new()
	title.text = "HARİTA"
	title.theme_type_variation = &"EyebrowLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_regions.text = "Sınırlar"
	_regions.toggle_mode = true
	_regions.theme_type_variation = &"TabButton"
	_regions.focus_mode = Control.FOCUS_NONE
	_regions.tooltip_text = "Bölge sınırlarını ve bölgelerin sahibinin renginde boyanmasını aç/kapat"
	_regions.set_pressed_no_signal(Ambience.regions_shown())
	_regions.toggled.connect(func(on: bool) -> void: Ambience.set_regions_shown(on))
	header.add_child(_regions)
	_list_heading.text = "OYUNCULAR (tıkla: başkentine git)"
	_list_heading.theme_type_variation = &"EyebrowLabel"
	column.add_child(_list_heading)
	_list.add_theme_constant_override("separation", 2)
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_list)
	EventBus.view_changed.connect(func(view_id: String) -> void:
		visible = view_id == "map"
		if visible:
			_refresh())
	for sig: Signal in [EventBus.state_loaded, EventBus.villages_changed, EventBus.alliances_changed]:
		sig.connect(func() -> void:
			if visible:
				_refresh())


func _refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var s := GameState.data
	var shown := s != null and s.is_multiplayer() and s.players.size() > 1
	_list_heading.visible = shown
	_list.visible = shown
	if not shown:
		return
	var db := GameState.db
	var players := s.players.duplicate()
	# Önce sen, sonra takım arkadaşların, sonra diğerleri.
	players.sort_custom(func(a: PlayerState, b: PlayerState) -> bool:
		return _rank(s, a) < _rank(s, b) or (_rank(s, a) == _rank(s, b) and a.id < b.id))
	for p: PlayerState in players:
		var capital: VillageState = null
		for v in p.villages:
			if v.capital:
				capital = v
		if capital == null and not p.villages.is_empty():
			capital = p.villages[0]
		var color := PlayerColors.of(db, s, p.id)
		var row := Button.new()
		row.flat = true
		row.focus_mode = Control.FOCUS_NONE
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var relation := "sen" if p == s.player else ("takım arkadaşın" if Alliances.are_allied(s, s.player.id, p.id)
				else "rakip")
		row.text = "●  %s%s %s" % [PlayerColors.display_name(p), " (sen)" if p == s.player else "",
				UiText.alliance_tag(s, p.id)]
		row.add_theme_color_override("font_color", color.lightened(0.1))
		row.add_theme_color_override("font_hover_color", color.lightened(0.35))
		row.tooltip_text = "%s · %s · %d köy%s" % [relation, db.civilizations.names.get(p.civilization, ""),
				p.villages.size(), (" · başkent %s" % UiText.coord(capital.x, capital.y)) if capital != null else ""]
		if capital != null:
			var id := "%d,%d" % [capital.x, capital.y]
			row.pressed.connect(func() -> void: EventBus.selection_requested.emit("tile", id))
		_list.add_child(row)


static func _rank(s: GameStateData, p: PlayerState) -> int:
	if p == s.player:
		return 0
	return 1 if Alliances.are_allied(s, s.player.id, p.id) else 2
