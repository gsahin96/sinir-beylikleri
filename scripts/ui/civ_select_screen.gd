class_name CivSelectScreen
extends Control
## Başlangıç menüsü: medeniyet seçimi (Görkem'in isteği, 2026-12-11; Gemini tasarımı 2026-12-13, §4.41).
## Arka plan medeniyetin Gemini seçim ekranı çizimi (`assets/ui/secim_<kimlik>.jpg`, tools/secim_resimleri.py): solda
## kahraman ve şehir; 2026-12-13'ten beri Görkem'in temiz arka planları (kart, düğme ve yazı yok; başlık
## "MEDENİYETİNİ SEÇ" oyunda çizilir). Kart ve sancaklar çizimin sağına ve sol altına oturur: veriden kart
## (amblem, ad, kahramanın adı, şehir önizlemesi — civilizations.json › preview, özel birim — rolü `yeniceri` olan
## birim, bonuslar, hükümdarlar, tanıtım, "Geri" / "ONAYLA") ve altta her medeniyet için sancak (amblem + ad; seçili
## olan parlar). Çizimi olmayan medeniyette eski görünüm: koyu zemin, renkli ışık ve kahramanın tam boy figürü.
## Durumu değiştirmez: `confirmed(civ)` ve `cancelled` sinyalleriyle bildirir.

signal confirmed(civ: String)
signal cancelled
## Kurulum adımında "BAŞLA" (Görkem'in isteği, 2026-12-13: hız, oyun modu ve harita aynı ekranın kartında seçilir).
signal start_requested(options: Dictionary)

## Geri düğmesinin çizimdeki yeri (sol üst köşe, çizimin oranı olarak): başlığın ("MEDENİYETİNİ SEÇ") altı.
const BACK_POSITION := Vector2(0.026, 0.115)
## Başlığın sol üst köşesi (çizimin oranı olarak; eski tasarım çizimlerindeki başlığın yeri).
const TITLE_POSITION := Vector2(0.026, 0.03)
const EMBLEM_PREFIX := "civ_"
const SPECIAL_ROLE := "yeniceri"
const BACKGROUND_PATH := "res://assets/ui/secim_%s.jpg"
## Hareketli arka plan (Görkem'in isteği, 2026-12-13: Gemini Omni videosu, kahraman nefes alır, pelerin ve alev
## kıpırdar): varsa resmin üstünde, aynı yerde, sessiz ve döngüde oynar; yoksa yalnızca resim. Godot yalnızca Ogg
## Theora oynatır: Omni'nin MP4'ü tools/video_cevir.py ile .ogv'ye çevrilir.
const VIDEO_PATH := "res://assets/ui/secim_%s.ogv"
## Çizimlerin tasarım boyutu; aşağıdaki oranlar bunun kesri. Kart ve sancaklar çizimdeki bulanık bölgelere oturur.
const DESIGN_SIZE := Vector2(1920, 1080)
const CARD_RECT := Rect2(0.617, 0.05, 0.368, 0.84)
## Sancak sırası sol altta (Görkem, 2026-12-13; önceden ortadaydı): sol kenar ve dikey orta, çizimin oranı olarak.
const BANNER_POSITION := Vector2(0.03, 0.9)
## Çizimsiz görünümde kahramanın durduğu bölge.
const STAGE_RECT := Rect2(0.02, 0.08, 0.57, 0.76)
const SCREEN_MARGIN := 12.0
const FIGURE_HEIGHT := 720
const SHOWCASE_TIER := 3
const BANNER_SIZE := Vector2(142, 142)
const PREVIEW_HEIGHT := 330.0   # temsili köy net görünsün (Görkem, 2026-12-13)
const SETUP_PREVIEW_HEIGHT := 200.0
## Sol üst başlığın ("MEDENİYETİNİ SEÇ") sol kenarı, çizim genişliğinin oranı olarak (kırpma bunu kesmez).
const TITLE_LEFT := TITLE_POSITION.x
const GOLD := Color("#D9A93A")
const TEXT := Color("#F4ECDD")
const MUTED := Color("#CDBFA8")
const BONUS := Color("#9BD8A4")
const RULER_PORTRAIT := 64
## Ekran 16:9 değilse çizimin yanında kalan kenarlar: aynı çizimin çok küçültülüp büyütülmüş (bulanık), koyu kopyası.
const FILL_SIZE := Vector2i(64, 36)
const FILL_TINT := Color(0.5, 0.5, 0.5)

var _db: GameDb
var _selected := ""
var _has_picture := false
var _layout_queued := false
var _backdrop := TextureRect.new()
var _video := VideoStreamPlayer.new()
## Sol üstteki "Geri" (Görkem'in isteği, 2026-12-13; önceden kartta ONAYLA'nın yanındaydı).
var _back := Button.new()
var _fill := TextureRect.new()
var _fill_cache: Dictionary[String, Texture2D] = {}
var _stage := Control.new()
var _glow := TextureRect.new()
var _figure := HeroFigure.new()
var _heading := Label.new()
var _card := PanelContainer.new()
var _card_header := PanelContainer.new()
## Kartın iki adımı: medeniyetin özeti (ONAYLA) ve kurulum (oyun modu, hız, harita; BAŞLA).
var _info_box := VBoxContainer.new()
var _setup_box := VBoxContainer.new()
var _setup_form := GameSetupForm.new()
var _setup_note := Label.new()
var _setup_preview := TextureRect.new()
var _note_text := ""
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


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_queue_layout()


## Ekranı kurar ve `civ`'i seçer (boşsa varsayılan medeniyet).
func open(db: GameDb, civ: String = "", note: String = "") -> void:
	_note_text = note
	_show_info_page()
	_db = db
	if get_child_count() == 0:
		_build()
	_build_banners()
	select(db.civilizations.valid_or_default(civ))
	show()


func selected() -> String:
	return _selected


func _build() -> void:
	var base := ColorRect.new()
	base.color = Color("#16141B")
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_fill.modulate = FILL_TINT
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fill)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	_video.expand = true
	_video.volume = 0.0
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.visible = false
	if "loop" in _video:
		_video.set("loop", true)
	_video.finished.connect(func() -> void:
		if _video.visible:
			_video.play())
	add_child(_video)
	visibility_changed.connect(_update_video)

	# Çizimsiz görünüm: kahraman ve arkasında ışık, üstte başlık.
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_glow)
	var figure_center := CenterContainer.new()
	figure_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	figure_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(figure_center)
	_figure.setup(FIGURE_HEIGHT)
	figure_center.add_child(_figure)
	_heading.text = "MEDENİYETİNİ SEÇ"
	_heading.position = Vector2(48, 28)
	_heading.add_theme_font_size_override("font_size", 34)
	_heading.add_theme_color_override("font_color", GOLD)
	# Temiz arka planın açık göğünde de okunsun.
	_heading.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.04, 0.9))
	_heading.add_theme_constant_override("outline_size", 8)
	_heading.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	_heading.add_theme_constant_override("shadow_offset_x", 2)
	_heading.add_theme_constant_override("shadow_offset_y", 3)
	_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_heading)

	_build_card()
	add_child(_card)
	_card.minimum_size_changed.connect(_queue_layout)

	_banner_row.add_theme_constant_override("separation", 16)
	_banner_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner_row)
	_banner_row.minimum_size_changed.connect(_queue_layout)
	_back.text = "Geri"
	_back.icon = Icons.texture(GameData.db, "back", 22) if GameData.is_valid() else null
	_back.expand_icon = false
	_back.add_theme_constant_override("icon_max_width", 22)
	_back.add_theme_constant_override("h_separation", 10)
	_back.focus_mode = Control.FOCUS_NONE
	_back.custom_minimum_size = Vector2(150, 46)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		_back.add_theme_stylebox_override(state, TitleScreen._plank_style(state))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_back.add_theme_color_override(key, TitleScreen.CREAM)
	_back.add_theme_font_size_override("font_size", 20)
	_back.pressed.connect(func() -> void:
		if _setup_box.visible:
			_show_info_page()
			return
		hide()
		cancelled.emit())
	add_child(_back)


## Sağdaki medeniyet kartı: koyu, altın kenarlı; başlığı medeniyetin renginde.
func _build_card() -> void:
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	var card_column := VBoxContainer.new()
	card_column.add_theme_constant_override("separation", 9)
	card_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(card_column)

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
	titles.add_theme_constant_override("separation", 0)
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(titles)
	_civ_name.add_theme_font_size_override("font_size", 34)
	_civ_name.add_theme_color_override("font_color", Color("#F6DFA0"))
	titles.add_child(_civ_name)
	_hero_line.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	titles.add_child(_hero_line)

	_info_box.add_theme_constant_override("separation", 9)
	_info_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_column.add_child(_info_box)
	var preview_frame := PanelContainer.new()
	preview_frame.add_theme_stylebox_override("panel", _frame_style())
	preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_box.add_child(preview_frame)
	var preview_box := Control.new()
	preview_box.custom_minimum_size = Vector2(0, PREVIEW_HEIGHT)
	preview_box.clip_contents = true
	preview_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_frame.add_child(preview_box)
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
	_info_box.add_child(special_row)
	_special_portrait.custom_minimum_size = Vector2(72, 72)
	_special_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_special_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_special_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_special_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_special_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	special_row.add_child(_special_portrait)
	var special_text := VBoxContainer.new()
	special_text.alignment = BoxContainer.ALIGNMENT_CENTER
	special_text.add_theme_constant_override("separation", 1)
	special_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	special_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	special_row.add_child(special_text)
	special_text.add_child(_section_title("ÖZEL BİRİM"))
	_special_name.add_theme_font_size_override("font_size", 20)
	_special_name.add_theme_color_override("font_color", TEXT)
	special_text.add_child(_special_name)
	_style_text(_special_info, MUTED, 15)
	special_text.add_child(_special_info)

	_info_box.add_child(_section_title("MEDENİYET BONUSLARI"))
	_style_text(_bonuses, BONUS, 16)
	_info_box.add_child(_bonuses)
	_info_box.add_child(_section_title("HÜKÜMDARLAR (SARAYDA)"))
	_rulers.add_theme_constant_override("separation", 8)
	_rulers.alignment = BoxContainer.ALIGNMENT_CENTER
	_rulers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_box.add_child(_rulers)
	_style_text(_description, TEXT, 15)
	_info_box.add_child(_description)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_box.add_child(spacer)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_box.add_child(buttons)
	var confirm := Button.new()
	confirm.text = "ONAYLA"
	confirm.focus_mode = Control.FOCUS_NONE
	confirm.custom_minimum_size = Vector2(0, 52)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.add_theme_font_size_override("font_size", 22)
	confirm.pressed.connect(_show_setup_page)
	buttons.add_child(confirm)

	_build_setup_page(card_column)

## Kurulum adımı: medeniyetin başlığı kalır, altında oyun modu, hız ve harita (GameSetupForm, medeniyet satırı yok),
## not (şu anki oyun kaldırılır) ve BAŞLA. Koyu kartta okunur tema.
func _build_setup_page(card_column: VBoxContainer) -> void:
	_setup_box.add_theme_constant_override("separation", 12)
	_setup_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_setup_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_box.visible = false
	_setup_box.theme = _setup_theme()
	card_column.add_child(_setup_box)
	# Medeniyetin köyü üstte kalır (özetin yerinden seçiliyor hissi), altında seçenekler.
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _frame_style())
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_box.add_child(frame)
	_setup_preview.custom_minimum_size = Vector2(0, SETUP_PREVIEW_HEIGHT)
	_setup_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_setup_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_setup_preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_setup_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_setup_preview)
	var heading := _section_title("OYUNU KUR")
	heading.add_theme_font_size_override("font_size", 18)
	_setup_box.add_child(heading)
	_setup_form.show_civ = false
	_setup_box.add_child(_setup_form)
	_style_text(_setup_note, Color("#F0B49A"), 15)
	_setup_box.add_child(_setup_note)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_box.add_child(spacer)
	var start := Button.new()
	start.text = "BAŞLA"
	start.focus_mode = Control.FOCUS_NONE
	start.custom_minimum_size = Vector2(0, 52)
	start.add_theme_font_size_override("font_size", 22)
	start.pressed.connect(func() -> void:
		hide()
		start_requested.emit(_setup_form.options()))
	_setup_box.add_child(start)


## Koyu kartta kurulum formu: açık yazılar, seçenekler tahta düğme (seçili açık tahta).
static func _setup_theme() -> Theme:
	var theme := Theme.new()
	for type: String in ["Label", "ValueLabel"]:
		theme.set_color("font_color", type, TEXT)
	theme.set_color("font_color", "MutedLabel", MUTED)
	theme.set_color("font_color", "EyebrowLabel", Color(GOLD, 0.95))
	theme.set_color("font_color", "TooltipLabel", Color(0.9569, 0.9686, 0.9843))
	# Kart geniş ve boş kalmasın: yazılar ve seçenekler iri.
	theme.set_font_size("font_size", "Label", 18)
	theme.set_font_size("font_size", "MutedLabel", 17)
	theme.set_font_size("font_size", "EyebrowLabel", 16)
	theme.set_font_size("font_size", "TabButton", 20)
	theme.set_constant("separation", "VBoxContainer", 12)
	# Seçenekler parşömen tomarı, seçili olan kırmızı (Görkem'in örneği, 2026-12-13).
	UiSkin.apply_scroll_buttons(theme)
	return theme


## Kurulum adımı: sancaklar gizlenir (medeniyet seçildi), Geri özete döner.
func _show_setup_page() -> void:
	_setup_form.setup(_db, GameStateData.MODE_SINGLE, _selected)
	_setup_preview.texture = _preview.texture
	for button in _setup_form.find_children("*", "Button", true, false):
		(button as Button).custom_minimum_size.y = 48
	_setup_note.text = _note_text
	_setup_note.visible = not _note_text.is_empty()
	_info_box.hide()
	_setup_box.show()
	_banner_row.hide()


func _show_info_page() -> void:
	_setup_box.hide()
	_info_box.show()
	_banner_row.show()


func _section_title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(GOLD, 0.9))
	return label


static func _style_text(label: Label, color: Color, font_size: int) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)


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
		emblem.custom_minimum_size = Vector2(84, 84)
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
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		label.add_theme_constant_override("outline_size", 4)
		label.add_theme_font_size_override("font_size", 17)
		box.add_child(label)
		var id := civ
		banner.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				if id == _selected:
					return   # zaten seçili: kartı yeniden kurmaya gerek yok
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
	var picture_path := BACKGROUND_PATH % civ
	_has_picture = ResourceLoader.exists(picture_path)
	if _has_picture:
		_backdrop.texture = load(picture_path) as Texture2D
		_fill.texture = _blurred(civ, _backdrop.texture)
	else:
		_backdrop.texture = _gradient([color.darkened(0.55), Color("#16141B")], false)
		_glow.texture = _gradient([Color(color.lightened(0.35), 0.55), Color(color, 0.0)], true)
		_figure.show_kit(_db, civ, SHOWCASE_TIER)
	_fill.visible = _has_picture
	_update_video()
	_stage.visible = not _has_picture
	_card.add_theme_stylebox_override("panel", _card_style(color))
	_card_header.add_theme_stylebox_override("panel", _header_style(color))
	_emblem.texture = Icons.texture(_db, EMBLEM_PREFIX + civ, 256)
	_civ_name.text = _db.civilizations.names[civ]
	var hero := str(_db.civilizations.hero_names.get(civ, "Bey"))
	_hero_line.text = "Kahramanın: %s" % hero
	var preview := str(_db.civilizations.previews.get(civ, ""))
	_preview.texture = load(preview) as Texture2D if not preview.is_empty() and ResourceLoader.exists(preview) else null
	# Şehir çizimi (jpg) çerçeveyi doldurur; saydam zeminli bina çizimi (png) kesilmeden ortalanır.
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if preview.ends_with(".jpg") \
			else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var special := _db.unit_for_role(civ, SPECIAL_ROLE)
	_special_name.text = _db.units[special].name if _db.units.has(special) else "—"
	_special_portrait.texture = Portraits.texture(_db, special, 112) if _db.units.has(special) else null
	_special_info.text = _db.units[special].description if _db.units.has(special) else ""
	var bonuses := UiText.civ_bonuses_text(_db, civ)
	_bonuses.text = UiText.upper_tr(bonuses.left(1)) + bonuses.substr(1) if not bonuses.is_empty() else ""
	for child in _rulers.get_children():
		_rulers.remove_child(child)
		child.queue_free()
	var ruler_ids := _db.rulers.ids_of(civ)
	var tile_width := floorf((CARD_RECT.size.x * DESIGN_SIZE.x - 40.0) / maxf(1.0, ruler_ids.size())) - 8.0
	for ruler_id in ruler_ids:
		var tile := VBoxContainer.new()
		tile.add_theme_constant_override("separation", 2)
		tile.custom_minimum_size = Vector2(tile_width, 0)
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		tile.tooltip_text = "%s\n%s" % [str(_db.rulers.rulers[ruler_id]["name"]), UiText.ruler_effects_text(_db, ruler_id, "\n")]
		var portrait := Portraits.rect(_db, Portraits.ruler_id(ruler_id), RULER_PORTRAIT)
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tile.add_child(portrait)
		var label := Label.new()
		label.text = str(_db.rulers.rulers[ruler_id]["name"])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_text(label, TEXT, 15)
		tile.add_child(label)
		_rulers.add_child(tile)
	_description.text = _db.civilizations.descriptions[civ]
	_queue_layout()


## Seçili medeniyetin videosu varsa ve ekran görünüyorsa oynatır; değilse durdurur (gizliyken çözülmesin).
func _update_video() -> void:
	var path := VIDEO_PATH % _selected
	var wanted := _has_picture and is_visible_in_tree() and not _selected.is_empty() and ResourceLoader.exists(path)
	if not wanted:
		_video.stop()
		_video.visible = false
		return
	var stream := load(path) as VideoStream
	if _video.stream != stream:
		_video.stream = stream
	_video.visible = true
	if not _video.is_playing():
		_video.play()


func _queue_layout() -> void:
	if _layout_queued:
		return
	_layout_queued = true
	_layout.call_deferred()


## Çizim bütünüyle görünür (oran korunur; ekran 16:9 değilse yanları ya da altı-üstü bulanık kopyayla dolar); kart ve
## sancaklar çizimdeki yerlerine oturur.
func _layout() -> void:
	_layout_queued = false
	if _db == null:
		return
	var view := size
	# Çizim ekranı kaplar (Görkem, 2026-12-13: yanlarda boş kalmasın); taşan kenar kırpılır, kart ve sancaklar ekranda
	# kalacak biçimde sınırlanır.
	var fit := maxf(view.x / DESIGN_SIZE.x, view.y / DESIGN_SIZE.y)
	var picture := Rect2((view - DESIGN_SIZE * fit) / 2.0, DESIGN_SIZE * fit)
	# Çizimin üstü (gök, başlık) kesilmesin: dikeyde taşan kısım yalnızca alttan, yatayda çoğu sağdan (kart orada,
	# ekranda sınırlanır).
	if picture.size.y > view.y:
		picture.position.y = 0.0
	if picture.size.x > view.x:
		# Ortadaki başlık kaymasın diye taşma iki yana bölünür, ama soldan en fazla sol başlık kesilmeyecek kadar.
		var overflow := picture.size.x - view.x
		var left := minf(overflow / 2.0, maxf(0.0, picture.size.x * TITLE_LEFT - SCREEN_MARGIN))
		picture.position.x = -left
	if _has_picture:
		_backdrop.position = picture.position
		_backdrop.size = picture.size
		_video.position = picture.position
		_video.size = picture.size
	else:
		_backdrop.position = Vector2.ZERO
		_backdrop.size = view
		_stage.position = picture.position + picture.size * STAGE_RECT.position
		_stage.size = picture.size * STAGE_RECT.size

	var banner_size := _banner_row.get_combined_minimum_size()
	var banner_pos := (picture.position + picture.size * BANNER_POSITION - Vector2(0.0, banner_size.y / 2.0)).round()
	banner_pos.x = clampf(banner_pos.x, SCREEN_MARGIN, maxf(SCREEN_MARGIN, view.x - banner_size.x - SCREEN_MARGIN))
	banner_pos.y = minf(banner_pos.y, view.y - banner_size.y - SCREEN_MARGIN)
	_banner_row.position = banner_pos
	_banner_row.size = banner_size
	_heading.position = (picture.position + picture.size * TITLE_POSITION).round()
	_heading.position.x = maxf(_heading.position.x, SCREEN_MARGIN)
	_heading.position.y = maxf(_heading.position.y, SCREEN_MARGIN)
	# Geri: sol üstte, başlığın altında (anasayfa kartlarındaki gibi oklu tahta düğme).
	var back_size := _back.get_combined_minimum_size()
	_back.position = (picture.position + picture.size * BACK_POSITION).round()
	_back.position.x = maxf(_back.position.x, SCREEN_MARGIN)
	_back.position.y = maxf(_back.position.y, SCREEN_MARGIN)
	_back.size = back_size

	var card_width := CARD_RECT.size.x * DESIGN_SIZE.x
	_card.custom_minimum_size = Vector2(card_width, CARD_RECT.size.y * DESIGN_SIZE.y)
	var card_size := _card.get_combined_minimum_size()
	var target := Rect2(picture.position + picture.size * CARD_RECT.position, picture.size * CARD_RECT.size)
	var card_pos := target.get_center() - card_size / 2.0
	card_pos.y = target.position.y
	card_pos.x = clampf(card_pos.x, SCREEN_MARGIN, maxf(SCREEN_MARGIN, view.x - card_size.x - SCREEN_MARGIN))
	# Kart sancakların üstüne binmesin; yer yoksa yukarı kayar.
	var bottom_limit := view.y - SCREEN_MARGIN
	if card_pos.x < banner_pos.x + banner_size.x:
		bottom_limit = minf(bottom_limit, banner_pos.y - 8.0)
	card_pos.y = maxf(SCREEN_MARGIN, minf(card_pos.y, bottom_limit - card_size.y))
	_card.position = card_pos.round()
	_card.size = card_size
	# Kart aynı boyda kalsa da içi yeniden dizilsin: hükümdar kutucukları yeniden kurulurken etiketleri bir an çok uzun
	# ölçülüp kartın içini büyütüyordu; boyut değişmeyince sütun eski (uzun) hâlinde kalıp ONAYLA kartın dışına
	# düşüyordu (Görkem, 2026-12-13: aynı medeniyete ikinci kez basınca ONAYLA kayboluyordu).
	_card.queue_sort()


## Kenar dolgusu: çizimin çok küçültülmüş kopyası (doğrusal süzgeçle büyütülünce bulanık görünür).
func _blurred(civ: String, texture: Texture2D) -> Texture2D:
	if _fill_cache.has(civ):
		return _fill_cache[civ]
	var image := texture.get_image() if texture != null else null
	if image == null:
		return null
	if image.is_compressed():
		image.decompress()
	image.resize(FILL_SIZE.x, FILL_SIZE.y, Image.INTERPOLATE_LANCZOS)
	var blurred := ImageTexture.create_from_image(image)
	_fill_cache[civ] = blurred
	return blurred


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
	style.set_corner_radius_all(12)
	style.set_border_width_all(4 if selected else 2)
	style.border_color = GOLD if selected else Color(GOLD, 0.45)
	style.shadow_color = Color(GOLD, 0.5) if selected else Color(0, 0, 0, 0.45)
	style.shadow_size = 16 if selected else 6
	style.set_content_margin_all(8)
	return style


## Kart: medeniyetin renginin çok koyusu, altın kenar, gölge.
static func _card_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.darkened(0.8).lerp(Color("#15120F"), 0.4), 0.95)
	style.set_corner_radius_all(10)
	style.set_border_width_all(3)
	style.border_color = GOLD
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 18
	style.set_content_margin_all(16)
	return style


static func _header_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(6)
	style.border_width_bottom = 2
	style.border_color = Color(GOLD, 0.8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


## Şehir önizlemesinin çerçevesi: açık parşömen zemin (saydam bina çizimleri bunun üstünde durur), altın kenar.
static func _frame_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#E8DDC6")
	style.set_border_width_all(2)
	style.border_color = Color(GOLD, 0.75)
	style.set_content_margin_all(2)
	return style
