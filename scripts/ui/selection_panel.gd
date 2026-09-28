extends PanelContainer
## Seçili bina, alan veya birliğin ayrıntıları.
##   Bina/alan: seviye, açıklama, şimdiki ve sonraki etki/üretim, süre, maliyet, yükselt düğmesi.
##   Birlik: özellikler, köydeki/eğitimdeki adet, "kaç birlik" alanı, toplam maliyet ve süre, eğit düğmesi.
## Yetmeyen kaynak kırmızı yazılır; düğme kapalıysa nedeni altında görünür.
## Faz 4'te harita kareleri de eklenecek.

const KIND_BUILDING := "building"
const KIND_FIELD := "field"
const KIND_UNIT := "unit"
const KINDS: Array[String] = [KIND_BUILDING, KIND_FIELD, KIND_UNIT]
const MAX_TRAIN_INPUT := 9999

var _kind: String = ""
var _id: String = ""

var _eyebrow := Label.new()
var _title := Label.new()
var _description := Label.new()
var _details := GridContainer.new()
var _train_row := HBoxContainer.new()
var _count := SpinBox.new()
var _max_button := Button.new()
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
	EventBus.troops_changed.connect(_refresh)
	EventBus.training_changed.connect(_refresh)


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

	# Birlik eğitimi: adet alanı + "en fazla" düğmesi.
	_train_row.add_theme_constant_override("separation", 8)
	_train_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var count_label := Label.new()
	count_label.text = "Kaç birlik?"
	count_label.theme_type_variation = &"MutedLabel"
	_count.min_value = 0
	_count.max_value = MAX_TRAIN_INPUT
	_count.rounded = true
	_count.custom_minimum_size = Vector2(110, 0)
	_count.value_changed.connect(func(_value: float) -> void: _refresh_live())
	_count.get_line_edit().text_submitted.connect(func(_text: String) -> void: _on_button_pressed())
	_max_button.theme_type_variation = &"GhostButton"
	_max_button.focus_mode = Control.FOCUS_NONE
	_max_button.pressed.connect(_on_max_pressed)
	_train_row.add_child(count_label)
	_train_row.add_child(_count)
	_train_row.add_child(_max_button)
	column.add_child(_train_row)

	_cost_title.theme_type_variation = &"EyebrowLabel"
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
	var changed := kind != _kind or id != _id
	_kind = kind if kind in KINDS else ""
	_id = id if not _kind.is_empty() else ""
	visible = not _kind.is_empty()
	if changed:
		_count.get_line_edit().release_focus()
		_count.set_value_no_signal(1)
	_refresh()


func _on_button_pressed() -> void:
	match _kind:
		KIND_BUILDING:
			GameState.request_upgrade_building(_id)
		KIND_FIELD:
			GameState.request_upgrade_field(int(_id))
		KIND_UNIT:
			_count.get_line_edit().release_focus()
			GameState.request_train(_id, int(_count.value))


func _on_max_pressed() -> void:
	if GameState.is_running() and _kind == KIND_UNIT:
		_count.value = Training.max_affordable(GameState.db, GameState.data, _id)


## Seçim, seviye, hız, ordu veya kuyruk değişince tüm içeriği yeniden yazar.
func _refresh() -> void:
	if _kind.is_empty() or not GameState.is_running():
		return
	for child in _details.get_children():
		child.queue_free()
	_train_row.visible = _kind == KIND_UNIT
	match _kind:
		KIND_BUILDING:
			_fill_building(GameState.db, GameState.data)
		KIND_FIELD:
			_fill_field(GameState.db, GameState.data)
		KIND_UNIT:
			_fill_unit(GameState.db, GameState.data)
	_refresh_live()


func _fill_building(db: GameDb, s: GameStateData) -> void:
	var building := db.buildings[_id]
	var level := s.building_level(_id)
	_title.text = building.name
	_description.text = building.description
	_eyebrow.text = ("SEVİYE %d / %d" % [level, building.max_level]) if level > 0 else "İNŞA EDİLMEDİ"
	_add_detail("Şu an", "\n".join(UiText.building_effects(db, building, level)))
	if level < building.max_level:
		_add_detail("Seviye %d" % (level + 1), "\n".join(UiText.building_effects(db, building, level + 1)))
		_add_detail("İnşaat süresi", UiText.duration(Construction.building_time(db, s, _id)))
	_set_upgrade_button(level, level < building.max_level, level == 0)


func _fill_field(db: GameDb, s: GameStateData) -> void:
	var index := int(_id)
	var field_type := Construction.field_type(db, index)
	var resource_name := db.resources[field_type.resource].name
	var level := s.field_levels[index]
	_title.text = field_type.name
	_description.text = "%s üretir. Her seviye saatlik üretimi artırır." % resource_name
	_eyebrow.text = "SEVİYE %d / %d" % [level, db.fields.max_level]
	_add_detail("Şu an", "%s %s" % [resource_name, UiText.rate(Economy.field_production_per_hour(db, s, index))])
	if level < db.fields.max_level:
		_add_detail("Seviye %d" % (level + 1), "%s %s" % [resource_name,
				UiText.rate(Economy.field_production_per_hour(db, s, index, level + 1))])
		_add_detail("İnşaat süresi", UiText.duration(Construction.field_time(db, s, index)))
	_set_upgrade_button(level, level < db.fields.max_level, false)


func _fill_unit(db: GameDb, s: GameStateData) -> void:
	var unit := db.units[_id]
	var unlocked := Training.is_unlocked(db, s, _id)
	var queued := Training.queued_count(s, _id)
	_title.text = unit.name
	_description.text = unit.description
	if not unlocked:
		_eyebrow.text = "KİLİTLİ"
	else:
		_eyebrow.text = "KÖYDE %d" % s.troops.get(_id, 0)
		if queued > 0:
			_eyebrow.text += "  ·  EĞİTİMDE %d" % queued
	_add_detail("Saldırı", str(unit.attack))
	_add_detail("Savunma", "%d piyadeye, %d atlıya karşı" % [unit.defense_infantry, unit.defense_cavalry])
	_add_detail("Hız", "%s kare/sa" % UiText.number(unit.speed) + ("  ·  atlı" if unit.cavalry else ""))
	_add_detail("Taşıma", "keşifçi (ganimet taşımaz)" if unit.scout else UiText.number(unit.carry))
	_add_detail("Tüketim", "%s/sa %s" % [UiText.number(unit.upkeep * s.speed),
			db.resources[db.balance.upkeep_resource].name.to_lower()])
	_add_detail("Eğitim", "%s / birlik" % UiText.duration(Training.unit_time(db, s, _id)))
	_train_row.visible = unlocked
	_cost_title.visible = true
	_chips.visible = true
	_button.visible = true


func _set_upgrade_button(level: int, can_grow: bool, not_built: bool) -> void:
	_cost_title.text = "MALİYET"
	_cost_title.visible = can_grow
	_chips.visible = can_grow
	_button.visible = can_grow
	if not_built:
		_button.text = "İnşa et  ·  Space"
	else:
		_button.text = "Seviye %d%s yükselt  ·  Space" % [level + 1, UiText.dative_suffix(level + 1)]


## Her simülasyon adımında ve adet değişince: maliyet, düğme durumu ve neden.
func _refresh_live() -> void:
	if _kind.is_empty() or not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var reason := ""
	var cost: Dictionary[String, int] = {}
	match _kind:
		KIND_BUILDING:
			reason = UiText.building_block_reason(db, s, _id)
			if s.building_level(_id) < db.buildings[_id].max_level:
				cost = Construction.building_cost(db, s, _id)
		KIND_FIELD:
			var index := int(_id)
			reason = UiText.field_block_reason(db, s, index)
			if s.field_levels[index] < db.fields.max_level:
				cost = Construction.field_cost(db, s, index)
		KIND_UNIT:
			var count := int(_count.value)
			var shown := maxi(count, 1)
			var result := Training.check_train(db, s, _id, count)
			reason = "" if result == Training.RESULT_OK else UiText.training_failure(db, s, _id, result)
			cost = Training.total_cost(db, _id, shown)
			var max_count := Training.max_affordable(db, s, _id)
			_max_button.text = "En fazla (%d)" % max_count
			_cost_title.text = "MALİYET (%d BİRLİK · %s)" % [shown,
					UiText.duration(Training.unit_time(db, s, _id) * shown)]
			_button.text = "%d %s eğit" % [count, db.units[_id].name] if count > 0 else "Eğit"
	if not cost.is_empty():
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
