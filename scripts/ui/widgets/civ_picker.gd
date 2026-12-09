class_name CivPicker
extends VBoxContainer
## Medeniyet seçici (yeni oyun, çevrimiçi oyun kurma ve katılma): her medeniyet için bir düğme, altında tanıtım ve
## bonuslar. Veriden (civilizations.json). Durumu değiştirmez; seçilen selected() ile okunur.

signal changed(civ: String)

## Amblemler visuals.json › icons `civ_<kimlik>` (Gemini PNG'leri, tools/amblem_resimleri.py).
const EMBLEM_PREFIX := "civ_"
const EMBLEM_SIZE := 256
const BUTTON_EMBLEM := 28
const INFO_EMBLEM := 72

var _db: GameDb
var _selected := ""
var _buttons: Dictionary[String, Button] = {}
var _info := Label.new()
var _emblem := TextureRect.new()


func setup(db: GameDb, selected: String = "") -> void:
	_db = db
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_buttons.clear()
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	for civ in db.civilizations.ids:
		var b := Button.new()
		b.text = db.civilizations.names[civ]
		b.toggle_mode = true
		b.theme_type_variation = &"TabButton"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(110, 40)
		b.icon = _small(Icons.texture(db, EMBLEM_PREFIX + civ, EMBLEM_SIZE), BUTTON_EMBLEM)
		b.pressed.connect(select.bind(civ))
		row.add_child(b)
		_buttons[civ] = b
	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 10)
	info_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(info_row)
	_emblem = TextureRect.new()
	_emblem.custom_minimum_size = Vector2(INFO_EMBLEM, INFO_EMBLEM)
	_emblem.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_row.add_child(_emblem)
	_info = Label.new()
	_info.theme_type_variation = &"MutedLabel"
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_child(_info)
	select(db.civilizations.valid_or_default(selected))


func selected() -> String:
	return _selected


func select(civ: String) -> void:
	_selected = civ
	for key: String in _buttons:
		_buttons[key].set_pressed_no_signal(key == civ)
	_emblem.texture = Icons.texture(_db, EMBLEM_PREFIX + civ, EMBLEM_SIZE)
	_emblem.visible = _emblem.texture != null
	_info.text = "%s Bonuslar: %s." % [_db.civilizations.descriptions[civ], UiText.civ_bonuses_text(_db, civ)]
	changed.emit(civ)


## Düğme simgesi için küçültülmüş kopya (büyük PNG'yi düğme kendisi tutarlı ölçeklemiyor).
static func _small(tex: Texture2D, size: int) -> Texture2D:
	if tex == null:
		return null
	var image := tex.get_image()
	if image == null:
		return tex
	if image.is_compressed():
		image.decompress()
	image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)
