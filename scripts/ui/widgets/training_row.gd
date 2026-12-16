class_name TrainingRow
extends PanelContainer
## Kışla panelindeki tek birlik satırı: ad, köydeki/eğitimdeki adet, maliyet (adet × birim),
## birim süresi, "Kaç birlik?" alanı, "En fazla" ve "Eğit". Kilitliyse yalnızca gereksinimi yazar.

## Adın yanındaki küçük portre (piksel).
const PORTRAIT_SIZE := 44

var unit_id: String = ""

var _name := LinkButton.new()
var _counts := Label.new()
var _chips := CostChips.new()
var _time := Label.new()
var _count := SpinBox.new()
var _max_button := Button.new()
var _train_button := Button.new()
var _locked := Label.new()
var _cost_row := HBoxContainer.new()
var _controls := HBoxContainer.new()
## Köy emri: bu birimi sürekli üret (köy başına tek tür; bkz. AutoTrain).
var _auto := CheckBox.new()
## Köy emrinin eşiği (balance.auto_train_thresholds): emir bu birimdeyken görünür.
var _threshold_row := HBoxContainer.new()
var _threshold_buttons: Dictionary[float, Button] = {}


func setup(p_unit_id: String, unit_name: String) -> void:
	unit_id = p_unit_id
	theme_type_variation = &"CardPanel"
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(Portraits.rect(GameData.db, unit_id, PORTRAIT_SIZE))
	_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_counts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name.text = unit_name
	_name.tooltip_text = "Genel bakışta aç"
	_name.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	_name.focus_mode = Control.FOCUS_NONE
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.pressed.connect(func() -> void: EventBus.overview_requested.emit("unit", unit_id))
	_counts.theme_type_variation = &"MutedLabel"
	header.add_child(_name)
	header.add_child(_counts)
	column.add_child(header)

	_cost_row.add_theme_constant_override("separation", 8)
	_cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time.theme_type_variation = &"MutedLabel"
	_time.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cost_row.add_child(_chips)
	_cost_row.add_child(_time)

	_controls.add_theme_constant_override("separation", 8)
	_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.min_value = 0
	_count.max_value = 9999
	NumberInput.setup(_count)
	_count.value = 1
	_count.custom_minimum_size = Vector2(96, 0)
	_count.tooltip_text = "Kaç birlik?"
	_count.value_changed.connect(func(_value: float) -> void: _on_count_changed())
	_count.get_line_edit().text_submitted.connect(func(_text: String) -> void: _train())
	_max_button.theme_type_variation = &"GhostButton"
	_max_button.focus_mode = Control.FOCUS_NONE
	_max_button.pressed.connect(func() -> void:
		_count.value = Training.max_affordable(GameState.db, GameState.data, unit_id))
	_train_button.focus_mode = Control.FOCUS_NONE
	_train_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_train_button.pressed.connect(_train)
	_controls.add_child(_count)
	_controls.add_child(_max_button)
	_controls.add_child(_train_button)
	column.add_child(_controls)
	# Maliyet adet kutusunun altında (Görkem, 2026-12-13: adet artınca maliyet çipleri genişleyip ikinci satıra
	# taşıyor, üstteyken adet kutusunu aşağı itiyordu; ok tıklaması kutunun eski yerine düşüp boşa gidiyordu).
	column.add_child(_cost_row)

	_auto.text = "Sürekli üret (köy emri)"
	_auto.tooltip_text = ("Eğitim sırası boşaldıkça kaynak yettiği kadar bu birimden eğitilir; valinin sıradaki "
			+ "inşaatına ayrılan kaynağa dokunulmaz, net tahıl sıfırın altına inmez. Köy başına tek tür.")
	_auto.focus_mode = Control.FOCUS_NONE
	_auto.theme_type_variation = &"GhostButton"
	_auto.toggled.connect(func(on: bool) -> void: GameState.request_set_auto_train(unit_id if on else ""))
	column.add_child(_auto)

	_threshold_row.add_theme_constant_override("separation", 6)
	_threshold_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var threshold_label := Label.new()
	threshold_label.text = "Eşik:"
	threshold_label.theme_type_variation = &"MutedLabel"
	threshold_label.tooltip_text = ("Kaynaklar depo kapasitesinin bu oranını geçince üretir: bu oran köyde kalır, "
			+ "yalnızca üstündeki kısım askere harcanır.")
	threshold_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_threshold_row.add_child(threshold_label)
	if GameData.is_valid():
		for ratio in GameData.db.balance.auto_train_thresholds:
			var b := Button.new()
			b.text = "%%%s" % UiText.percent(ratio) if ratio > 0.0 else "Hemen"
			b.tooltip_text = "Kaynak yettikçe hemen üret"
			if ratio > 0.0:
				b.tooltip_text = "Kaynaklar kapasitenin %%%s'ini geçince üret" % UiText.percent(ratio)
			b.toggle_mode = true
			b.focus_mode = Control.FOCUS_NONE
			b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
			b.theme_type_variation = &"TabButton"
			var value := ratio
			b.pressed.connect(func() -> void: GameState.request_set_auto_train_threshold(value))
			_threshold_row.add_child(b)
			_threshold_buttons[ratio] = b
	column.add_child(_threshold_row)

	_locked.theme_type_variation = &"DangerLabel"
	column.add_child(_locked)


## Adetler, kilit ve süre (ordu, bina seviyesi veya hız değişince).
func refresh(db: GameDb, s: GameStateData) -> void:
	var locked := not Training.is_unlocked(db, s, unit_id)
	var queued := Training.queued_count(s, unit_id)
	_counts.text = "Köyde %s%s" % [UiText.number(s.troops.get(unit_id, 0)),
			"  (+%d eğitimde)" % queued if queued > 0 else ""]
	_locked.visible = locked
	_locked.text = "Gerekli: %s" % UiText.unit_lock_text(db, s, unit_id)
	_cost_row.visible = not locked
	_controls.visible = not locked
	_auto.visible = not locked and AutoTrain.is_orderable(db, unit_id)
	_auto.set_pressed_no_signal(s.village.auto_train == unit_id)
	_threshold_row.visible = _auto.visible and s.village.auto_train == unit_id
	for ratio: float in _threshold_buttons:
		_threshold_buttons[ratio].set_pressed_no_signal(is_equal_approx(ratio, s.village.auto_train_threshold))
	_time.text = "%s / birlik" % UiText.duration(Training.unit_time(db, s, unit_id))
	refresh_live(db, s)


## Kaynaklar veya adet değişince: maliyet çipleri, "en fazla" ve düğme durumu.
func refresh_live(db: GameDb, s: GameStateData) -> void:
	if not _controls.visible:
		return
	var count := int(_count.value)
	var cost := Training.total_cost(db, unit_id, maxi(count, 1))
	var available := s.resources.duplicate()
	if db.units[unit_id].gold > 0:   # seçkin birlik: altın çipi (hazineden)
		cost[Gold.ID] = db.units[unit_id].gold * maxi(count, 1)
		available[Gold.ID] = s.gold
	var animals := Livestock.unit_cost(db, unit_id, maxi(count, 1))   # atlı at, kuşatma makinesi sığır ister
	for animal: String in animals:
		cost[animal] = animals[animal]
		available[animal] = float(Livestock.count(s, animal))
	_chips.show_cost(db, cost, available)
	_max_button.text = "En fazla (%d)" % Training.max_affordable(db, s, unit_id)
	var result := Training.check_train(db, s, unit_id, count)
	_train_button.disabled = result != Training.RESULT_OK
	_train_button.text = "%d eğit" % count if count > 0 else "Eğit"
	_train_button.tooltip_text = "" if result == Training.RESULT_OK else UiText.training_failure(db, s, unit_id, result)


func release_input_focus() -> void:
	_count.get_line_edit().release_focus()


func _on_count_changed() -> void:
	if GameState.is_running():
		refresh_live(GameState.db, GameState.data)


func _train() -> void:
	var count := NumberInput.read(_count)
	release_input_focus()
	GameState.request_train(unit_id, count)
