class_name CivPicker
extends VBoxContainer
## Medeniyet seçici (yeni oyun, çevrimiçi oyun kurma ve katılma): her medeniyet için bir düğme, altında tanıtım ve
## bonuslar. Veriden (civilizations.json). Durumu değiştirmez; seçilen selected() ile okunur.

signal changed(civ: String)

var _db: GameDb
var _selected := ""
var _buttons: Dictionary[String, Button] = {}
var _info := Label.new()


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
		b.custom_minimum_size = Vector2(110, 36)
		b.pressed.connect(select.bind(civ))
		row.add_child(b)
		_buttons[civ] = b
	_info = Label.new()
	_info.theme_type_variation = &"MutedLabel"
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_info)
	select(db.civilizations.valid_or_default(selected))


func selected() -> String:
	return _selected


func select(civ: String) -> void:
	_selected = civ
	for key: String in _buttons:
		_buttons[key].set_pressed_no_signal(key == civ)
	_info.text = "%s Bonuslar: %s." % [_db.civilizations.descriptions[civ], UiText.civ_bonuses_text(_db, civ)]
	changed.emit(civ)
