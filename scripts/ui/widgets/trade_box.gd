class_name TradeBox
extends VBoxContainer
## Pazar panelindeki "Takas" bölümü: ver (kaynak + miktar), al (kaynak), alınacak miktar ve oran,
## "Takas et". Takas yapan bina yoksa kapalıdır ve nedenini yazar.

var _give := OptionButton.new()
var _get := OptionButton.new()
var _amount := SpinBox.new()
var _preview := Label.new()
## Çok alınan kaynakların pahalılığı (takastan sonra belirir, zamanla düzelir). Kendi satırında ve satır kaydırır:
## önizlemeye eklenince her alınan kaynakla paneli genişletiyor, yüzdeler düzeldikçe menüyü kaydırıyordu (Görkem,
## 2026-12-21: "pazarda takas yaparken menü sürekli kayıyor").
var _dear := Label.new()
var _reason := Label.new()
var _button := Button.new()
var _ids: Array[String] = []
## Tek tıkla takas: her kaynak için "500 X ver" düğmesi (seçili "Al" kaynağına).
var _quick_title := Label.new()
var _quick_row := HBoxContainer.new()
var _quick_buttons: Dictionary[String, Button] = {}
## Diğer köylere otomatik hammadde (kervan; bkz. Caravans).
var _supply := CheckBox.new()
var _supply_info := Label.new()
var _reserve := OptionButton.new()
var _reserve_row := HBoxContainer.new()
var _reserve_options: Array[float] = []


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
		option.add_theme_constant_override("icon_max_width", 18)   # kaynak simgeleri
		option.get_popup().add_theme_constant_override("icon_max_width", 18)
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
	NumberInput.setup(_amount, 50)
	_amount.custom_minimum_size = Vector2(120, 0)
	_amount.value_changed.connect(func(_v: float) -> void: _update())
	_amount.get_line_edit().text_submitted.connect(func(_t: String) -> void: _trade())
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # kendi satırında; paneli genişletmesin
	amount_row.add_child(amount_label)
	amount_row.add_child(_amount)
	add_child(amount_row)
	add_child(_preview)
	_dear.theme_type_variation = &"MutedLabel"
	_dear.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_dear)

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
	_supply.text = "Diğer köylere otomatik hammadde yolla"
	_supply.focus_mode = Control.FOCUS_NONE
	_supply.theme_type_variation = &"GhostButton"
	_supply.toggled.connect(func(on: bool) -> void: GameState.request_set_auto_supply(on))
	add_child(_supply)
	_supply_info.theme_type_variation = &"MutedLabel"
	_supply_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_supply_info)
	_reserve_row.add_theme_constant_override("separation", 8)
	_reserve_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var reserve_label := Label.new()
	reserve_label.text = "Köyde bırak"
	reserve_label.theme_type_variation = &"MutedLabel"
	_reserve.focus_mode = Control.FOCUS_NONE
	_reserve.tooltip_text = "Kervanlar her kaynakta deponun bu oranını bu köyde bırakır, fazlasını gönderir."
	_reserve.item_selected.connect(func(i: int) -> void:
		GameState.request_set_supply_reserve(roundi(_reserve_options[i] * 100.0)))
	_reserve_row.add_child(reserve_label)
	_reserve_row.add_child(_reserve)
	add_child(_reserve_row)


func refresh(db: GameDb) -> void:
	if _ids.is_empty():
		_ids = db.resource_ids.duplicate()
		for res_id in _ids:
			var icon := Icons.texture(db, res_id, 32)
			_give.add_icon_item(icon, db.resources[res_id].name)
			_get.add_icon_item(icon, db.resources[res_id].name)
		_get.select(_ids.size() - 1)
		for res_id in _ids:
			var button := Button.new()
			button.theme_type_variation = &"GhostButton"
			button.focus_mode = Control.FOCUS_NONE
			button.icon = Icons.texture(db, res_id, 32)
			button.expand_icon = false
			button.add_theme_constant_override("icon_max_width", 18)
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
	var rate := Market.rate(db, s) * Market.price_factor(db, s, get_res)
	_preview.text = "Alacağın: %s %s  (oran %%%d)" % [UiText.number(Market.received(db, s, amount, get_res)),
			db.resources[get_res].name, roundi(rate * 100)]
	# Enflasyon: çok alınan kaynakların fiyatı (zamanla düzelir).
	var dear := PackedStringArray()
	for res_id in db.resource_ids:
		var factor := Market.price_factor(db, s, res_id)
		if factor < 0.995:
			dear.append("%s −%%%d" % [db.resources[res_id].name, roundi((1.0 - factor) * 100.0)])
	_dear.visible = not dear.is_empty()
	_dear.text = "Çok alındığı için pahalı: %s (zamanla düzelir)" % ", ".join(dear)
	var result := Market.check_trade(db, s, give, get_res, amount)
	_button.disabled = result != Market.RESULT_OK
	_reason.visible = result != Market.RESULT_OK and result != Market.FAIL_AMOUNT
	_reason.text = UiText.trade_failure(db, result, give)
	# Otomatik hammadde (birden çok köy varken).
	var multi := s.villages.size() > 1 and Caravans.building(db) != null
	_supply.visible = multi
	_supply_info.visible = multi
	_reserve_row.visible = multi
	if multi:
		_supply.set_pressed_no_signal(s.village.auto_supply)
		var ratio := Caravans.reserve_of(db, s.village)
		_supply_info.text = ("Valisi kaynak bekleyen köylerine eksiğini kervanla yollar (bir kervan en fazla %s; "
				+ "deponun %%%d'si bu köye kalır).") % [UiText.number(Caravans.capacity(db, s, s.village)),
				roundi(ratio * 100.0)]
		if _reserve_options.is_empty():
			_reserve_options = Caravans.reserve_options(db)
			for option in _reserve_options:
				_reserve.add_item("%%%d" % roundi(option * 100.0))
		for i in _reserve_options.size():
			if is_equal_approx(_reserve_options[i], ratio) and _reserve.selected != i:
				_reserve.select(i)
	# Tek tıkla takas düğmeleri.
	var quick := Market.quick_amount(db)
	_quick_title.visible = quick > 0
	_quick_row.visible = quick > 0
	if quick > 0:
		_quick_title.text = "Hızlı takas: %s ver → %s %s al" % [UiText.number(quick),
				UiText.number(Market.received(db, s, quick, get_res)), db.resources[get_res].name]
		for res_id: String in _quick_buttons:
			var button := _quick_buttons[res_id]
			button.visible = res_id != get_res
			button.text = "%s %s" % [UiText.number(quick), db.resources[res_id].name]
			button.disabled = Market.check_trade(db, s, res_id, get_res, quick) != Market.RESULT_OK
	# Alınacak miktar depoya sığmayacaksa uyar (takası engellemez).
	var space := maxi(0, floori(Economy.capacity(db, s, get_res) - s.resources.get(get_res, 0.0)))
	if result == Market.RESULT_OK and Market.received(db, s, amount, get_res) > space:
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
	var amount := NumberInput.read(_amount)
	release_input_focus()
	if _ids.is_empty():
		return
	if GameState.request_trade(_ids[_give.selected], _ids[_get.selected], amount):
		_update()   # yazılan miktar kalır (Görkem, 2026-12-15: "50 yazdıysak 50 kalsın")
