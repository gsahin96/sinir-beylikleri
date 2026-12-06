class_name TradeBox
extends VBoxContainer
## Pazar panelindeki "Takas" bölümü: ver (kaynak + miktar), al (kaynak), alınacak miktar ve oran,
## "Takas et". Takas yapan bina yoksa kapalıdır ve nedenini yazar.

var _give := OptionButton.new()
var _get := OptionButton.new()
var _amount := SpinBox.new()
var _preview := Label.new()
var _reason := Label.new()
var _button := Button.new()
var _ids: Array[String] = []
## Tek tıkla takas: her kaynak için "500 X ver" düğmesi (seçili "Al" kaynağına).
var _quick_title := Label.new()
var _quick_row := HBoxContainer.new()
var _quick_buttons: Dictionary[String, Button] = {}


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "TAKAS"
	title.theme_type_variation = &"EyebrowLabel"
	add_child(title)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair: Array in [["Ver", _give], ["Al", _get]]:
		var label := Label.new()
		label.text = pair[0]
		label.theme_type_variation = &"MutedLabel"
		row.add_child(label)
		var option: OptionButton = pair[1]
		option.focus_mode = Control.FOCUS_NONE
		option.item_selected.connect(func(_i: int) -> void: _update())
		row.add_child(option)
	add_child(row)

	var amount_row := HBoxContainer.new()
	amount_row.add_theme_constant_override("separation", 8)
	amount_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var amount_label := Label.new()
	amount_label.text = "Miktar"
	amount_label.theme_type_variation = &"MutedLabel"
	_amount.min_value = 0
	_amount.max_value = 999999
	_amount.step = 50
	_amount.rounded = true
	_amount.custom_minimum_size = Vector2(120, 0)
	_amount.value_changed.connect(func(_v: float) -> void: _update())
	_amount.get_line_edit().text_submitted.connect(func(_t: String) -> void: _trade())
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	amount_row.add_child(amount_label)
	amount_row.add_child(_amount)
	amount_row.add_child(_preview)
	add_child(amount_row)

	_reason.theme_type_variation = &"DangerLabel"
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_reason)
	_button.text = "Takas et"
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(_trade)
	add_child(_button)
	_quick_title.theme_type_variation = &"MutedLabel"
	add_child(_quick_title)
	_quick_row.add_theme_constant_override("separation", 6)
	_quick_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_quick_row)


func refresh(db: GameDb) -> void:
	if _ids.is_empty():
		_ids = db.resource_ids.duplicate()
		for res_id in _ids:
			_give.add_item(db.resources[res_id].name)
			_get.add_item(db.resources[res_id].name)
		_get.select(_ids.size() - 1)
		for res_id in _ids:
			var button := Button.new()
			button.theme_type_variation = &"GhostButton"
			button.focus_mode = Control.FOCUS_NONE
			button.pressed.connect(func() -> void: _quick_trade(res_id))
			_quick_row.add_child(button)
			_quick_buttons[res_id] = button
	_update()


func release_input_focus() -> void:
	_amount.get_line_edit().release_focus()


func _update() -> void:
	if not GameState.is_running() or _ids.is_empty():
		return
	var db := GameState.db
	var s := GameState.data
	var give := _ids[_give.selected]
	var get_res := _ids[_get.selected]
	var amount := int(_amount.value)
	var rate := Market.rate(db, s)
	_preview.text = "Alacağın: %s %s  (oran %%%d)" % [UiText.number(Market.received(db, s, amount)),
			db.resources[get_res].name, roundi(rate * 100)]
	var result := Market.check_trade(db, s, give, get_res, amount)
	_button.disabled = result != Market.RESULT_OK
	_reason.visible = result != Market.RESULT_OK and result != Market.FAIL_AMOUNT
	_reason.text = UiText.trade_failure(db, result, give)
	# Tek tıkla takas düğmeleri.
	var quick := Market.quick_amount(db)
	_quick_title.visible = quick > 0
	_quick_row.visible = quick > 0
	if quick > 0:
		_quick_title.text = "Hızlı takas: %s ver → %s %s al" % [UiText.number(quick),
				UiText.number(Market.received(db, s, quick)), db.resources[get_res].name]
		for res_id: String in _quick_buttons:
			var button := _quick_buttons[res_id]
			button.visible = res_id != get_res
			button.text = "%s %s" % [UiText.number(quick), db.resources[res_id].name]
			button.disabled = Market.check_trade(db, s, res_id, get_res, quick) != Market.RESULT_OK
	# Alınacak miktar depoya sığmayacaksa uyar (takası engellemez).
	var space := maxi(0, floori(Economy.capacity(db, s, get_res) - s.resources.get(get_res, 0.0)))
	if result == Market.RESULT_OK and Market.received(db, s, amount) > space:
		_reason.visible = true
		_reason.text = "%s deposunda yalnızca %s yer var; fazlası kaybolur." % [db.resources[get_res].name,
				UiText.number(space)]


func _quick_trade(give: String) -> void:
	release_input_focus()
	if _ids.is_empty():
		return
	GameState.request_trade(give, _ids[_get.selected], Market.quick_amount(GameState.db))
	_update()


func _trade() -> void:
	release_input_focus()
	if _ids.is_empty():
		return
	if GameState.request_trade(_ids[_give.selected], _ids[_get.selected], int(_amount.value)):
		_amount.set_value_no_signal(0)
		_update()
