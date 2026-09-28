extends PanelContainer
## Seçili bina veya alanın ayrıntıları: seviye, açıklama, şimdiki ve sonraki etki/üretim, süre,
## maliyet (yetmeyen kaynak kırmızı), yükselt düğmesi ve düğme kapalıysa nedeni.
## Faz 4'te harita kareleri de eklenecek.

const KIND_BUILDING := "building"
const KIND_FIELD := "field"

var _kind: String = ""
var _id: String = ""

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
	EventBus.selection_changed.connect(_show)
	EventBus.state_loaded.connect(func() -> void: _show("", ""))
	EventBus.resources_changed.connect(_refresh_live)
	EventBus.construction_changed.connect(_refresh)
	EventBus.building_level_changed.connect(func(_building_id: String, _level: int) -> void: _refresh())
	EventBus.field_level_changed.connect(func(_index: int, _level: int) -> void: _refresh())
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
	_button.pressed.connect(_on_button_pressed)
	column.add_child(_button)


func _show(kind: String, id: String) -> void:
	_kind = kind if kind in [KIND_BUILDING, KIND_FIELD] else ""
	_id = id if not _kind.is_empty() else ""
	visible = not _kind.is_empty()
	_refresh()


func _on_button_pressed() -> void:
	match _kind:
		KIND_BUILDING:
			GameState.request_upgrade_building(_id)
		KIND_FIELD:
			GameState.request_upgrade_field(int(_id))


## Seçim, seviye, hız veya kuyruk değişince tüm içeriği yeniden yazar.
func _refresh() -> void:
	if _kind.is_empty() or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var level := 0
	var max_level := 1
	var details: Array[PackedStringArray] = []

	match _kind:
		KIND_BUILDING:
			var building := db.buildings[_id]
			level = s.building_level(_id)
			max_level = building.max_level
			_title.text = building.name
			_description.text = building.description
			details.append(PackedStringArray(["Şu an", "\n".join(UiText.building_effects(db, building, level))]))
			if level < max_level:
				details.append(PackedStringArray(["Seviye %d" % (level + 1),
						"\n".join(UiText.building_effects(db, building, level + 1))]))
				details.append(PackedStringArray(["İnşaat süresi", UiText.duration(Construction.building_time(db, s, _id))]))
		KIND_FIELD:
			var index := int(_id)
			var field_type := Construction.field_type(db, index)
			var resource_name := db.resources[field_type.resource].name
			level = s.field_levels[index]
			max_level = db.fields.max_level
			_title.text = field_type.name
			_description.text = "%s üretir. Her seviye saatlik üretimi artırır." % resource_name
			details.append(PackedStringArray(["Şu an", "%s %s" % [resource_name,
					UiText.rate(Economy.field_production_per_hour(db, s, index))]]))
			if level < max_level:
				details.append(PackedStringArray(["Seviye %d" % (level + 1), "%s %s" % [resource_name,
						UiText.rate(Economy.field_production_per_hour(db, s, index, level + 1))]]))
				details.append(PackedStringArray(["İnşaat süresi", UiText.duration(Construction.field_time(db, s, index))]))

	var at_max := level >= max_level
	if _kind == KIND_BUILDING and level == 0:
		_eyebrow.text = "İNŞA EDİLMEDİ"
	else:
		_eyebrow.text = "SEVİYE %d / %d" % [level, max_level]

	for child in _details.get_children():
		child.queue_free()
	for row in details:
		_add_detail(row[0], row[1])

	_cost_title.visible = not at_max
	_chips.visible = not at_max
	_button.visible = not at_max
	if _kind == KIND_BUILDING and level == 0:
		_button.text = "İnşa et  ·  Space"
	else:
		_button.text = "Seviye %d%s yükselt  ·  Space" % [level + 1, UiText.dative_suffix(level + 1)]
	_refresh_live()


## Her simülasyon adımında: maliyet çiplerinin renkleri, düğme durumu ve neden.
func _refresh_live() -> void:
	if _kind.is_empty() or not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var reason := ""
	var cost: Dictionary[String, int] = {}
	var at_max := false
	match _kind:
		KIND_BUILDING:
			reason = UiText.building_block_reason(db, s, _id)
			at_max = s.building_level(_id) >= db.buildings[_id].max_level
			if not at_max:
				cost = Construction.building_cost(db, s, _id)
		KIND_FIELD:
			var index := int(_id)
			reason = UiText.field_block_reason(db, s, index)
			at_max = s.field_levels[index] >= db.fields.max_level
			if not at_max:
				cost = Construction.field_cost(db, s, index)
	if not at_max:
		_chips.show_cost(db, cost, s.resources)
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
