class_name CivSelectScreen
extends Control
## Başlangıç menüsü: medeniyet seçimi (Görkem'in isteği, 2026-12-11; düzen strateji oyunlarının seçim ekranlarından
## esinli, görseller ve renkler bu oyunun). Solda medeniyetin kahramanı en iyi teçhizatıyla (HeroFigure.show_kit),
## arkasında medeniyetin renginde ışık; sağda kart: amblem, ad, kahramanın adı, şehir önizlemesi (civilizations.json ›
## preview), özel birim (rolü `yeniceri` olan birim: portre ve ad), bonuslar, hükümdarlar, tanıtım; "Onayla" ve
## "Geri". Altta her medeniyet için bir sancak (amblem + ad; seçili olan parlar). Veriden; durumu değiştirmez:
## `confirmed(civ)` ve `cancelled` sinyalleriyle bildirir.

signal confirmed(civ: String)
signal cancelled

const EMBLEM_PREFIX := "civ_"
const SPECIAL_ROLE := "yeniceri"
const FIGURE_HEIGHT := 760
const SHOWCASE_TIER := 3
const BANNER_SIZE := Vector2(150, 150)
const PREVIEW_HEIGHT := 250.0
const GOLD := Color("#D9A93A")
const RULER_PORTRAIT := 72
const RULER_TILE_WIDTH := 150

var _db: GameDb
var _selected := ""
var _backdrop := TextureRect.new()
var _glow := TextureRect.new()
var _figure := HeroFigure.new()
var _card_header := PanelContainer.new()
var _emblem := TextureRect.new()
var _civ_name := Label.new()
var _hero_line := Label.new()
var _preview := TextureRect.new()
var _special_portrait := TextureRect.new()
var _special_name := Label.new()
var _special_info := Label.new()
var _bonuses := Label.new()
var _rulers := HBoxContainer.new()
var _description := Label.new()
var _banners: Dictionary[String, PanelContainer] = {}
var _banner_row := HBoxContainer.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


## Ekranı kurar ve `civ`'i seçer (boşsa varsayılan medeniyet).
func open(db: GameDb, civ: String = "") -> void:
	_db = db
	if get_child_count() == 0:
		_build()
	_build_banners()
	select(db.civilizations.valid_or_default(civ))
	show()


func selected() -> String:
	return _selected


func _build() -> void:
	# Arka plan: koyu zemin ve üstünde medeniyetin renginde yukarıdan aşağı geçiş.
	var base := ColorRect.new()
	base.color = Color("#16141B")
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		root.add_theme_constant_override("margin_" + side, 48 if side in ["left", "right"] else 28)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(column)

	var heading := Label.new()
	heading.text = "MEDENİYETİNİ SEÇ"
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", GOLD)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(heading)

	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 40)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(middle)

	# Sol: kahraman ve arkasında ışık.
	var stage := Control.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(stage)
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_glow)
	var figure_center := CenterContainer.new()
	figure_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	figure_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(figure_center)
	_figure.setup(FIGURE_HEIGHT)
	figure_center.add_child(_figure)

	# Sağ: medeniyet kartı.
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	card.custom_minimum_size = Vector2(720, 0)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	middle.add_child(card)
	var card_column := VBoxContainer.new()
	card_column.add_theme_constant_override("separation", 12)
	card_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(card_column)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 14)
	header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_header.add_child(header_row)
	_card_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_column.add_child(_card_header)
	_emblem.custom_minimum_size = Vector2(72, 72)
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(_emblem)
	var titles := VBoxContainer.new()
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(titles)
	_civ_name.add_theme_font_size_override("font_size", 34)
	_civ_name.add_theme_color_override("font_color", Color.WHITE)
	titles.add_child(_civ_name)
	_hero_line.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	titles.add_child(_hero_line)

	var preview_box := Control.new()
	preview_box.custom_minimum_size = Vector2(0, PREVIEW_HEIGHT)
	preview_box.clip_contents = true
	preview_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_column.add_child(preview_box)
	_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_box.add_child(_preview)
	# Özel birim: portre, ad ve tanıtım.
	var special_row := HBoxContainer.new()
	special_row.add_theme_constant_override("separation", 12)
	special_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_column.add_child(special_row)
	_special_portrait.custom_minimum_size = Vector2(72, 72)
	_special_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_special_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_special_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_special_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	special_row.add_child(_special_portrait)
	var special_text := VBoxContainer.new()
	special_text.alignment = BoxContainer.ALIGNMENT_CENTER
	special_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	special_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	special_row.add_child(special_text)
	special_text.add_child(_section_title("ÖZEL BİRİM"))
	_special_name.theme_type_variation = &"ValueLabel"
	special_text.add_child(_special_name)
	_special_info.theme_type_variation = &"MutedLabel"
	_special_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	special_text.add_child(_special_info)
	card_column.add_child(_section_title("MEDENİYET BONUSLARI"))
	_bonuses.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bonuses.theme_type_variation = &"SuccessLabel"
	card_column.add_child(_bonuses)
	card_column.add_child(_section_title("HÜKÜMDARLAR (SARAYDA)"))
	_rulers.add_theme_constant_override("separation", 12)
	_rulers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_column.add_child(_rulers)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.theme_type_variation = &"MutedLabel"
	card_column.add_child(_description)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_column.add_child(buttons)
	var back := Button.new()
	back.text = "Geri"
	back.theme_type_variation = &"GhostButton"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(140, 54)
	back.pressed.connect(func() -> void:
		hide()
		cancelled.emit())
	buttons.add_child(back)
	var confirm := Button.new()
	confirm.text = "ONAYLA"
	confirm.focus_mode = Control.FOCUS_NONE
	confirm.custom_minimum_size = Vector2(0, 54)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.add_theme_font_size_override("font_size", 22)
	confirm.pressed.connect(func() -> void:
		hide()
		confirmed.emit(_selected))
	buttons.add_child(confirm)

	# Alt: sancaklar.
	var banner_center := CenterContainer.new()
	banner_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(banner_center)
	_banner_row.add_theme_constant_override("separation", 18)
	_banner_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_center.add_child(_banner_row)


func _section_title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"EyebrowLabel"
	return label


func _build_banners() -> void:
	for child in _banner_row.get_children():
		_banner_row.remove_child(child)
		child.queue_free()
	_banners.clear()
	for civ in _db.civilizations.ids:
		var banner := PanelContainer.new()
		banner.custom_minimum_size = BANNER_SIZE
		banner.mouse_filter = Control.MOUSE_FILTER_STOP
		banner.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		banner.tooltip_text = _db.civilizations.names[civ]
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 4)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(box)
		var emblem := TextureRect.new()
		emblem.custom_minimum_size = Vector2(88, 88)
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		emblem.texture = Icons.texture(_db, EMBLEM_PREFIX + civ, 256)
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(emblem)
		var label := Label.new()
		label.text = _db.civilizations.names[civ]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_font_size_override("font_size", 18)
		box.add_child(label)
		var id := civ
		banner.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				EventBus.sound_requested.emit("click")
				select(id))
		_banner_row.add_child(banner)
		_banners[civ] = banner


func select(civ: String) -> void:
	_selected = civ
	var color: Color = _db.civilizations.colors.get(civ, Color("#4A4A5A"))
	for key: String in _banners:
		_banners[key].add_theme_stylebox_override("panel", _banner_style(_db.civilizations.colors.get(key, color),
				key == civ))
	_backdrop.texture = _gradient([color.darkened(0.55), Color("#16141B")], false)
	_glow.texture = _gradient([Color(color.lightened(0.35), 0.55), Color(color, 0.0)], true)
	_card_header.add_theme_stylebox_override("panel", _header_style(color))
	_figure.show_kit(_db, civ, SHOWCASE_TIER)
	_emblem.texture = Icons.texture(_db, EMBLEM_PREFIX + civ, 256)
	_civ_name.text = _db.civilizations.names[civ]
	var hero := str(_db.civilizations.hero_names.get(civ, "Bey"))
	_hero_line.text = "Kahramanın: %s" % hero
	var preview := str(_db.civilizations.previews.get(civ, ""))
	_preview.texture = load(preview) as Texture2D if not preview.is_empty() and ResourceLoader.exists(preview) else null
	var special := _db.unit_for_role(civ, SPECIAL_ROLE)
	_special_name.text = _db.units[special].name if _db.units.has(special) else "—"
	_special_portrait.texture = Portraits.texture(_db, special, 112) if _db.units.has(special) else null
	_special_info.text = _db.units[special].description if _db.units.has(special) else ""
	var bonuses := UiText.civ_bonuses_text(_db, civ)
	_bonuses.text = UiText.upper_tr(bonuses.left(1)) + bonuses.substr(1) if not bonuses.is_empty() else ""
	for child in _rulers.get_children():
		_rulers.remove_child(child)
		child.queue_free()
	for ruler_id in _db.rulers.ids_of(civ):
		var tile := VBoxContainer.new()
		tile.add_theme_constant_override("separation", 2)
		tile.custom_minimum_size = Vector2(RULER_TILE_WIDTH, 0)
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		tile.tooltip_text = "%s\n%s" % [str(_db.rulers.rulers[ruler_id]["name"]), UiText.ruler_effects_text(_db, ruler_id, "\n")]
		var portrait := Portraits.rect(_db, Portraits.ruler_id(ruler_id), RULER_PORTRAIT)
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tile.add_child(portrait)
		var label := Label.new()
		label.text = str(_db.rulers.rulers[ruler_id]["name"])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.theme_type_variation = &"MutedLabel"
		tile.add_child(label)
		_rulers.add_child(tile)
	_description.text = _db.civilizations.descriptions[civ]


## Doğrusal (yukarıdan aşağı) ya da dairesel geçiş dokusu.
static func _gradient(stops: Array[Color], radial: bool) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, stops[0])
	gradient.set_color(1, stops[1])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	if radial:
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.55)
		texture.fill_to = Vector2(0.5, 0.05)
	else:
		texture.fill_from = Vector2(0.5, 0.0)
		texture.fill_to = Vector2(0.5, 1.0)
	return texture


## Sancak: medeniyetin renginde, altın kenarlı; seçili olan parlak ve kalın kenarlı.
static func _banner_style(color: Color, selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color if selected else color.darkened(0.35)
	style.set_corner_radius_all(14)
	style.set_border_width_all(4 if selected else 2)
	style.border_color = GOLD if selected else Color(GOLD, 0.35)
	style.shadow_color = Color(GOLD, 0.45) if selected else Color(0, 0, 0, 0.3)
	style.shadow_size = 14 if selected else 4
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


static func _header_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style
