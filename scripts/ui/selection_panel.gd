extends PanelContainer
## Seçili binanın ayrıntıları: seviye, açıklama, şimdiki ve sonraki etki, süre, maliyet
## (yetmeyen kaynak kırmızı), yükselt düğmesi ve düğme kapalıysa nedeni.
## Faz 2'de alanlar, Faz 4'te harita kareleri için de kullanılacak.

var _building_id: String = ""

var _eyebrow := Label.new()
var _title := Label.new()
var _description := Label.new()
var _details := GridContainer.new()
var _cost_title := Label.new()
var _chips := CostChips.new()
var _reason := Label.new()
var _button := Button.new()


func _ready() -> void:
	_build()
	hide()
	EventBus.selection_changed.connect(_on_selection_changed)
	EventBus.state_loaded.connect(func() -> void: _show_building(""))
	EventBus.resources_changed.connect(_refresh_live)
	EventBus.construction_changed.connect(_refresh)
	EventBus.building_level_changed.connect(func(_id: String, _level: int) -> void: _refresh())
	EventBus.game_speed_changed.connect(func(_speed: int) -> void: _refresh())


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyebrow.theme_type_variation = &"EyebrowLabel"
	_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.pressed.connect(func() -> void: EventBus.selection_requested.emit("", ""))
	header.add_child(_eyebrow)
	header.add_child(close)
	column.add_child(header)

	_title.theme_type_variation = &"TitleLabel"
	column.add_child(_title)
	_description.theme_type_variation = &"MutedLabel"
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_description)
	column.add_child(HSeparator.new())

	_details.columns = 2
	_details.add_theme_constant_override("h_separation", 16)
	_details.add_theme_constant_override("v_separation", 6)
	_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_details)

	_cost_title.theme_type_variation = &"EyebrowLabel"
	_cost_title.text = "MALİYET"
	column.add_child(_cost_title)
	column.add_child(_chips)

	_reason.theme_type_variation = &"DangerLabel"
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_reason)

	_button.focus_mode = Control.FOCUS_NONE
	_button.custom_minimum_size = Vector2(0, 44)
	_button.pressed.connect(func() -> void: GameState.request_upgrade_building(_building_id))
	column.add_child(_button)


func _on_selection_changed(kind: String, id: String) -> void:
	_show_building(id if kind == "building" else "")


func _show_building(building_id: String) -> void:
	_building_id = building_id
	visible = not building_id.is_empty()
	_refresh()


## Seçim, seviye veya kuyruk değişince tüm içeriği yeniden yazar.
func _refresh() -> void:
	if _building_id.is_empty() or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var building := db.buildings[_building_id]
	var level := s.building_level(_building_id)
	var at_max := level >= building.max_level

	_eyebrow.text = ("SEVİYE %d / %d" % [level, building.max_level]) if level > 0 else "İNŞA EDİLMEDİ"
	_title.text = building.name
	_description.text = building.description

	for child in _details.get_children():
		child.queue_free()
	_add_detail("Şu an", "\n".join(UiText.building_effects(db, building, level)))
	if not at_max:
		_add_detail("Seviye %d" % (level + 1), "\n".join(UiText.building_effects(db, building, level + 1)))
		_add_detail("İnşaat süresi", UiText.duration(Construction.building_time(db, s, _building_id)))

	_cost_title.visible = not at_max
	_chips.visible = not at_max
	_button.visible = not at_max
	if level == 0:
		_button.text = "İnşa et  ·  Space"
	else:
		_button.text = "Seviye %d%s yükselt  ·  Space" % [level + 1, UiText.dative_suffix(level + 1)]
	_refresh_live()


## Her simülasyon adımında: maliyet çiplerinin renkleri, düğme durumu ve neden.
func _refresh_live() -> void:
	if _building_id.is_empty() or not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var reason := UiText.building_block_reason(db, s, _building_id)
	var at_max := s.building_level(_building_id) >= db.buildings[_building_id].max_level
	if not at_max:
		_chips.show_cost(db, Construction.building_cost(db, s, _building_id), s.resources)
	_button.disabled = not reason.is_empty()
	_reason.text = reason
	_reason.visible = not reason.is_empty()


func _add_detail(label_text: String, value_text: String) -> void:
	var label := Label.new()
	label.text = label_text
	label.theme_type_variation = &"MutedLabel"
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var value := Label.new()
	value.text = value_text
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_child(label)
	_details.add_child(value)
