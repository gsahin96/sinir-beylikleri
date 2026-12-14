class_name CaravanSendBox
extends VBoxContainer
## Pazar panelindeki "HAMMADDE GÖNDER" bölümü (Görkem'in isteği, 2026-12-11; Caravans.send): hedef köy (kendi diğer
## köylerin), her kaynak için miktar (simgeli), kervan kapasitesi (yoldaki kervanlarla paylaşılır), yol süresi,
## "Gönder" ve neden. Durumu yalnızca okur, GameState.request_send_caravan ister. Tek köyde gizli.

const ICON_SIZE := 20

var _target := OptionButton.new()
var _target_ids: Array[int] = []
var _amounts: Dictionary[String, SpinBox] = {}
var _info := Label.new()
var _reason := Label.new()
var _button := Button.new()
var _built := false


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(HSeparator.new())
	var title := Label.new()
	title.text = "HAMMADDE GÖNDER"
	title.theme_type_variation = &"EyebrowLabel"
	add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = "Köy"
	label.theme_type_variation = &"MutedLabel"
	row.add_child(label)
	_target.focus_mode = Control.FOCUS_NONE
	_target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target.item_selected.connect(func(_i: int) -> void: _update())
	row.add_child(_target)
	add_child(row)
	_info.theme_type_variation = &"MutedLabel"
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reason.theme_type_variation = &"DangerLabel"
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button.text = "Gönder"
	_button.focus_mode = Control.FOCUS_NONE
	_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_button.pressed.connect(_send)


func _build(db: GameDb) -> void:
	_built = true
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	for res_id in db.resource_ids:
		grid.add_child(Icons.rect(db, res_id, ICON_SIZE, db.resources[res_id].color))
		var spin := SpinBox.new()
		spin.min_value = 0
		spin.max_value = 999999
		NumberInput.setup(spin, 50)
		spin.custom_minimum_size = Vector2(110, 0)
		spin.tooltip_text = db.resources[res_id].name
		spin.value_changed.connect(func(_v: float) -> void: _update())
		grid.add_child(spin)
		_amounts[res_id] = spin
	add_child(grid)
	add_child(_info)
	add_child(_reason)
	add_child(_button)


func refresh(db: GameDb, s: GameStateData) -> void:
	if not _built:
		_build(db)
	var ids: Array[int] = []
	for v in s.villages:
		if v != s.village:
			ids.append(v.id)
	if ids != _target_ids:
		var previous := _target_ids[_target.selected] if _target.selected >= 0 and _target.selected < _target_ids.size() else -1
		_target_ids = ids
		_target.clear()
		for id in ids:
			var v := s.village_by_id(id)
			_target.add_item("%s %s" % [v.name, UiText.coord(v.x, v.y)])
		var keep := _target_ids.find(previous)
		if not _target_ids.is_empty():
			_target.select(keep if keep >= 0 else 0)
	visible = not _target_ids.is_empty()
	_update()


func release_input_focus() -> void:
	for spin: SpinBox in _amounts.values():
		spin.get_line_edit().release_focus()


## İstenen miktarlar. `apply`: yazılmış metni önce değere geçir (yalnızca gönderirken; bkz. NumberInput.read).
func _wanted(apply: bool = false) -> Dictionary:
	var result := {}
	for res_id: String in _amounts:
		var n := NumberInput.read(_amounts[res_id]) if apply else NumberInput.value(_amounts[res_id])
		if n > 0:
			result[res_id] = n
	return result


func _update() -> void:
	if not GameState.is_running() or _target_ids.is_empty() or _target.selected < 0:
		return
	var db := GameState.db
	var s := GameState.data
	var target := s.village_by_id(_target_ids[_target.selected])
	if target == null:
		return
	var cap := Caravans.capacity(db, s, s.village)
	var total := 0
	for n: int in _wanted().values():
		total += n
	_info.text = "Kervan kapasitesi: %s / %s boş (yoldaki kervanlar varınca boşalır) · yük %s · yol %s" % [
			UiText.number(Caravans.free_capacity(db, s, s.village)), UiText.number(cap), UiText.number(total),
			UiText.duration(Caravans.travel_time(db, s, s.village, target))]
	var code := Caravans.check_send(db, s, target.id, _wanted())
	_button.disabled = code != Caravans.RESULT_OK
	_reason.visible = code != Caravans.RESULT_OK and code != Caravans.FAIL_EMPTY
	_reason.text = UiText.caravan_failure(code) if _reason.visible else ""


func _send() -> void:
	release_input_focus()
	if _target_ids.is_empty() or _target.selected < 0:
		return
	if GameState.request_send_caravan(_target_ids[_target.selected], _wanted(true)):
		for spin: SpinBox in _amounts.values():
			spin.set_value_no_signal(0)
		_update()
