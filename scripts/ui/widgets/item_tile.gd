class_name ItemTile
extends PanelContainer
## Kahraman eşyası kutusu: eşyanın yuva simgesi, derece renginde çerçeve; boş yuvada soluk yuva simgesi.
## Tıklanınca `pressed`. Seçili kutu kalın çerçeveli.

signal pressed

const BORDER := 3
const SELECTED_BORDER := 5

var _icon := TextureRect.new()
var _caption := Label.new()
var _style := StyleBoxFlat.new()
var _tooltip_bbcode := ""


func setup(tile_size: int, caption: String = "") -> void:
	custom_minimum_size = Vector2(tile_size, tile_size + (22 if not caption.is_empty() else 0))
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style.bg_color = Color(1, 1, 1, 0.75)
	_style.set_corner_radius_all(8)
	_style.set_content_margin_all(6)
	add_theme_stylebox_override("panel", _style)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	add_child(column)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_icon)
	_caption.text = caption
	_caption.visible = not caption.is_empty()
	_caption.theme_type_variation = &"MutedLabel"
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 13)
	column.add_child(_caption)


## `item_id` boşsa: `slot_id`'nin soluk simgesi (boş yuva) veya hiçbir şey (boş çanta kutusu).
func show_item(db: GameDb, item_id: String, slot_id: String, selected: bool) -> void:
	var it := HeroItems.item(db, item_id)
	var slot := str(it["slot"]) if not it.is_empty() else slot_id
	_icon.texture = Icons.texture(db, "item_" + slot, 96) if not slot.is_empty() else null
	_icon.modulate = Color(1, 1, 1, 1) if not it.is_empty() else Color(0.4, 0.4, 0.45, 0.35)
	var border: Color = db.hero.items.tiers[int(it["tier"])]["color"] if not it.is_empty() else Color(0.6, 0.6, 0.65, 0.5)
	if border.get_luminance() > 0.85:
		border = Color(0.62, 0.64, 0.68)   # beyaz (Genel) çerçeve açık zeminde görünsün
	_style.border_color = border if not selected else border.darkened(0.25)
	_style.set_border_width_all(SELECTED_BORDER if selected else BORDER)
	tooltip_text = "%s\n%s" % [UiText.item_name(db, item_id), UiText.item_effects_text(db, item_id)] \
			if not it.is_empty() else ""
	_tooltip_bbcode = "%s\n%s" % [UiText.item_bbcode(db, item_id), UiText.item_effects_text(db, item_id)] \
			if not it.is_empty() else ""


## İpucunda eşyanın adı nadirlik renginde.
func _make_custom_tooltip(_for_text: String) -> Object:
	if _tooltip_bbcode.is_empty():
		return null
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2(240, 0)
	label.text = _tooltip_bbcode
	return label


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		EventBus.sound_requested.emit("click")
		pressed.emit()
