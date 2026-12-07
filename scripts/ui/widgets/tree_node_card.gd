class_name TreeNodeCard
extends PanelContainer
## Araştırma ağacında bir düğüm kartı: ad, seviye n / en fazla, ilerleme çubuğu, kısa etki. Tıklanınca `pressed`.
## Açılmamış düğüm soluk; araştırılan "Araştırılıyor" yazar; seçili kart vurgulu.

signal pressed(node_id: String)

var node_id := ""
var _name := Label.new()
var _level := Label.new()
var _bar := ProgressBar.new()
var _effect := Label.new()
var _selected_style: StyleBoxFlat = null


func setup(p_node_id: String, card_size: Vector2) -> void:
	node_id = p_node_id
	theme_type_variation = &"CardPanel"
	custom_minimum_size = card_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_name.clip_text = true
	column.add_child(_name)
	_level.theme_type_variation = &"MutedLabel"
	column.add_child(_level)
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 6)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_bar)
	_effect.theme_type_variation = &"MutedLabel"
	_effect.add_theme_font_size_override("font_size", 13)
	_effect.clip_text = true
	column.add_child(_effect)
	for child in column.get_children():
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh(title: String, level: int, max_level: int, effect: String, unlocked: bool, researching: bool,
		selected: bool) -> void:
	_name.text = title
	_level.text = "Araştırılıyor → %d" % (level + 1) if researching else (
			"Seviye %d / %d" % [level, max_level] if unlocked else "Kilitli · %d / %d" % [level, max_level])
	_level.theme_type_variation = &"AccentLabel" if researching else (
			&"SuccessLabel" if level >= max_level else &"MutedLabel")
	_bar.max_value = max_level
	_bar.value = level
	_effect.text = effect
	# Opak kalır (arkadaki bağ çizgileri görünmesin); kilitliyse grileşir.
	modulate = Color(1, 1, 1, 1) if unlocked or researching else Color(0.78, 0.78, 0.8, 1)
	_name.theme_type_variation = &"" if unlocked or researching else &"MutedLabel"
	if selected:
		if _selected_style == null:
			var base := get_theme_stylebox("panel", &"CardPanel")
			_selected_style = (base.duplicate() if base is StyleBoxFlat else StyleBoxFlat.new()) as StyleBoxFlat
			_selected_style.border_color = Color(0.09, 0.54, 0.54)
			_selected_style.set_border_width_all(3)
		add_theme_stylebox_override("panel", _selected_style)
	else:
		remove_theme_stylebox_override("panel")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		EventBus.sound_requested.emit("click")
		pressed.emit(node_id)
