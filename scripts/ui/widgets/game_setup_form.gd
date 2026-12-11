class_name GameSetupForm
extends VBoxContainer
## Oyun kurulum seçenekleri (yeni oyun ve çevrimiçi oyun kurma): oyun modu, hız, harita boyutu. Seçenekler veriden
## (balance.json › game_speed, world.json › map_sizes); altlarında tahmini tur süresi ve haritadaki yerler.
## Durumu değiştirmez; seçilenler speed(), map_size(), game_mode() ile okunur.

const MODE_VP := "vp"

## Medeniyet başlangıç menüsünde (CivSelectScreen) seçildiyse formda yalnızca adı ve "Değiştir" görünür.
signal civ_change_requested

var _db: GameDb
var _mode := GameStateData.MODE_SINGLE
var _speed := 0
var _size := 0
var _speed_buttons: Dictionary[int, Button] = {}
var _size_buttons: Dictionary[int, Button] = {}
var _speed_info := Label.new()
var _size_info := Label.new()
var _civ := CivPicker.new()
var _fixed_civ := ""


## `mode`: GameStateData.MODE_SINGLE veya MODE_MULTIPLAYER (seçilebilen boyutlar ve varsayılanlar kipe göre).
## `fixed_civ` verilirse medeniyet seçici yerine o medeniyet ve "Değiştir" (civ_change_requested).
func setup(db: GameDb, mode: String, fixed_civ: String = "") -> void:
	_db = db
	_mode = mode
	_fixed_civ = fixed_civ
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_speed_buttons.clear()
	_size_buttons.clear()
	_speed_info = Label.new()
	_size_info = Label.new()
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var multiplayer_mode := mode == GameStateData.MODE_MULTIPLAYER
	_speed = db.balance.multiplayer_default_speed if multiplayer_mode else db.balance.default_speed
	_size = db.world.default_size(mode)

	_heading("OYUN MODU")
	var modes := _button_row()
	var vp := _toggle("Zafer Puanı", modes)
	vp.set_pressed_no_signal(true)
	vp.tooltip_text = "Şimdilik tek mod; başka modlar sonra eklenecek."
	vp.pressed.connect(func() -> void: vp.set_pressed_no_signal(true))
	_info("Haritadaki her rakip (%s) bir bölgenin merkezidir. %d oyun gününde en çok Zafer Puanı (ZP) toplayan kazanır."
			% [Civilizations.rival_kinds_text(db), roundi(db.victory.round_days)])

	_heading("MEDENİYET" if not multiplayer_mode else "MEDENİYETİN (her oyuncu kendininkini seçer)")
	_civ = CivPicker.new()
	if _fixed_civ.is_empty():
		add_child(_civ)
		_civ.setup(db)
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		var emblem := TextureRect.new()
		emblem.custom_minimum_size = Vector2(40, 40)
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		emblem.texture = Icons.texture(db, CivPicker.EMBLEM_PREFIX + _fixed_civ, 256)
		row.add_child(emblem)
		var name_label := Label.new()
		name_label.text = db.civilizations.names.get(_fixed_civ, _fixed_civ)
		name_label.theme_type_variation = &"ValueLabel"
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var change := Button.new()
		change.text = "Değiştir"
		change.theme_type_variation = &"GhostButton"
		change.focus_mode = Control.FOCUS_NONE
		change.pressed.connect(func() -> void: civ_change_requested.emit())
		row.add_child(change)

	_heading("OYUN HIZI")
	var speeds := _button_row()
	for option in db.balance.speed_options:
		var b := _toggle("×%d" % option, speeds)
		b.pressed.connect(_select_speed.bind(option))
		_speed_buttons[option] = b
	_speed_info.theme_type_variation = &"MutedLabel"
	_speed_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_speed_info)

	_heading("HARİTA")
	var sizes := _button_row()
	for size in db.world.sizes_for(mode):
		var b := _toggle(UiText.map_size_name(size), sizes)
		b.custom_minimum_size = Vector2(96, 36)
		b.pressed.connect(_select_size.bind(size))
		_size_buttons[size] = b
	_size_info.theme_type_variation = &"MutedLabel"
	_size_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_size_info)
	_select_speed(_speed)
	_select_size(_size)


func speed() -> int:
	return _speed


func map_size() -> int:
	return _size


func game_mode() -> String:
	return MODE_VP


func civilization() -> String:
	return _fixed_civ if not _fixed_civ.is_empty() else _civ.selected()


## Seçilenler sunucu argümanı / yeni oyun seçenekleri olarak.
func options() -> Dictionary:
	return {"speed": _speed, "size": _size, "mode": MODE_VP, "civ": civilization()}


func _select_speed(option: int) -> void:
	_speed = option
	for key: int in _speed_buttons:
		_speed_buttons[key].set_pressed_no_signal(key == option)
	var seconds := _db.victory.round_days * 86400.0 / maxf(option, 1.0)
	_speed_info.text = "Her şey %d kat hızlı akar: tur (%d oyun günü) gerçekte yaklaşık %s sürer." % [option,
			roundi(_db.victory.round_days), UiText.long_duration(seconds)]


func _select_size(size: int) -> void:
	_size = size
	for key: int in _size_buttons:
		_size_buttons[key].set_pressed_no_signal(key == size)
	var rules := _db.world.size_def(size)
	if rules == null:
		_size_info.text = ""
		return
	var text := "%s kare · %d eşkıya obası, %d vaha, %d rakip (= bölge)" % [UiText.number(size * size),
			rules.camps, rules.oases, rules.rivals]
	if _mode == GameStateData.MODE_MULTIPLAYER:
		text += " · en fazla %d oyuncu" % rules.max_players()
	_size_info.text = text


func _heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"EyebrowLabel"
	add_child(label)


func _info(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"MutedLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)


func _button_row() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	return row


func _toggle(text: String, parent: Control) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.theme_type_variation = &"TabButton"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(64, 36)
	parent.add_child(b)
	return b
