class_name ItemTile
extends PanelContainer
## Kahraman eşyası kutusu: eşyanın kendi simgesi (yoksa yuvasınınki; Icons.item_texture) koyu zeminde, derece renginde
## çerçeve; boş yuvada açık zeminde soluk yuva simgesi.
## Tıklanınca `pressed`. Seçili kutu kalın çerçeveli.
## Sürükle-bırak (Görkem, 2026-12-15): `drag_source` () -> Dictionary sürüklenen şeyi verir (boş = sürüklenmez);
## `drop_check` (data) -> bool ve `drop_action` (data) bırakılanı karşılar. Veri sözlüğü sayfanındır
## ({"kind": "item" | "scroll" | …}).

signal pressed

const DRAG_PREVIEW := 72
var drag_source: Callable
var drop_check: Callable
var drop_action: Callable
## true: `pressed` bırakınca gelir ve sürüklemede gelmez (basınca durumu değişen kutu dışarı sürüklenebilsin).
var click_on_release := false
var _press_armed := false

const BORDER := 3
const SELECTED_BORDER := 5
const PLUS_COLOR := Color("#F4D27A")
const WELL_COLOR := Color("#221B16")
const WELL_EDGE := Color("#4A3B2E")
const GLOW_SHADER := "res://assets/shaders/plus_glow.gdshader"
## Artıya göre parıltı (Görkem 2026-12-15: "eşyalar + aldıkça parıltı"; aynı gün: "+4 ve üstü parlasın"): [en az artı,
## süzülen ışık, kenar, pırıltı, hız, renk]. +4..+6 altın ışık ve kenar, +7..+8 turuncu-altın atan kenar ve pırıltı,
## +9 mor-beyaz güçlü kenar ve bol pırıltı; +1..+3 parlamaz. Kahraman çiziminde de aynı tablo (HeroFigure).
const GLOW_LEVELS := [
	[9, 0.75, 0.95, 1.0, 0.5, Color(0.62, 0.3, 0.95)],
	[7, 0.65, 0.75, 0.7, 0.45, Color(0.95, 0.45, 0.1)],
	[4, 0.55, 0.45, 0.0, 0.35, Color(0.95, 0.72, 0.15)],
]


## Artının parıltı satırı ([] = parlamaz).
static func glow_level(plus: int) -> Array:
	for row: Array in GLOW_LEVELS:
		if plus >= int(row[0]):
			return row
	return []

var _icon := TextureRect.new()
## Simgenin koyu zemini (Görkem'in beğendiği simge tarzı, 2026-12-16: metal silahlar koyu zeminde parlar); alt yazı dışında.
var _well := PanelContainer.new()
var _well_style := StyleBoxFlat.new()
var _caption := Label.new()
var _plus := Label.new()
var _glow := ColorRect.new()
var _style := StyleBoxFlat.new()
var _tooltip_bbcode := ""


func setup(tile_size: int, caption: String = "") -> void:
	custom_minimum_size = Vector2(tile_size, tile_size + (22 if not caption.is_empty() else 0))
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style.bg_color = Color(1, 1, 1, 0.75)
	_style.set_content_margin_all(6)
	add_theme_stylebox_override("panel", _style)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	add_child(column)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_well_style.set_corner_radius_all(3)
	_well_style.set_content_margin_all(1)
	_well.add_theme_stylebox_override("panel", _well_style)
	_set_well(false)
	_well.add_child(_icon)
	column.add_child(_well)
	# Artı rozeti (+ basma): sağ üst köşede altın renkli "+N".
	_plus.add_theme_font_size_override("font_size", maxi(14, tile_size / 4))
	_plus.add_theme_color_override("font_color", PLUS_COLOR)
	_plus.add_theme_color_override("font_outline_color", Color("#2A1B12"))
	_plus.add_theme_constant_override("outline_size", 5)
	_plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plus.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_plus.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_plus.offset_top = -6
	_plus.offset_right = 2
	_icon.add_child(_plus)
	# Artı parıltısı: kutunun içinde, simgenin üstünde (toplamalı; artı yoksa gizli).
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.visible = false
	if ResourceLoader.exists(GLOW_SHADER):
		var material := ShaderMaterial.new()
		material.shader = load(GLOW_SHADER)
		_glow.material = material
	add_child(_glow)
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
	_icon.texture = Icons.item_texture(db, item_id if not it.is_empty() else "", slot, 96)
	_icon.modulate = Color(1, 1, 1, 1) if not it.is_empty() else Color(0.4, 0.4, 0.45, 0.35)
	_set_well(not it.is_empty())
	var plus := HeroItems.plus_of(item_id) if not it.is_empty() else 0
	_plus.text = "+%d" % plus
	_plus.visible = plus > 0
	_set_glow(plus)
	var border: Color = db.hero.items.tiers[int(it["tier"])]["color"] if not it.is_empty() else Color(0.6, 0.6, 0.65, 0.5)
	if border.get_luminance() > 0.85:
		border = Color(0.62, 0.64, 0.68)   # beyaz (Genel) çerçeve açık zeminde görünsün
	_style.border_color = border if not selected else border.darkened(0.25)
	_style.set_border_width_all(SELECTED_BORDER if selected else BORDER)
	tooltip_text = "%s\n%s" % [UiText.item_name(db, item_id), UiText.item_effects_text(db, item_id)] \
			if not it.is_empty() else ""
	_tooltip_bbcode = "%s\n%s" % [UiText.item_bbcode(db, item_id), UiText.item_effects_text(db, item_id)] \
			if not it.is_empty() else ""


## Alt yazıyı değiştirir (setup'ta verildiyse).
func set_caption(text: String) -> void:
	_caption.text = text


## Sağ üst köşedeki rozet ("×3"; boşsa gizli; show_item'dan sonra çağrılır).
func set_badge(text: String) -> void:
	_plus.text = text
	_plus.visible = not text.is_empty()


## Parşömen yığını: simge, derece renginde çerçeve, sağ üstte "×N" (count ≤ 0: yazısız).
func show_scroll(db: GameDb, tier: int, count: int, selected: bool) -> void:
	var t: Dictionary = db.hero.items.tiers[clampi(tier, 0, db.hero.items.tiers.size() - 1)]
	_icon.texture = Icons.texture(db, "item_scroll", 96)
	_icon.modulate = Color.WHITE
	_set_well(true)
	_plus.text = "×%d" % count
	_plus.visible = count > 0
	_set_glow(0)
	var border: Color = t["color"]
	if border.get_luminance() > 0.85:
		border = Color(0.62, 0.64, 0.68)
	_style.border_color = border if not selected else border.darkened(0.25)
	_style.set_border_width_all(SELECTED_BORDER if selected else BORDER)
	tooltip_text = "%s × %d\n%s" % [UiText.scroll_name(db, tier), count, UiText.scroll_odds_text(db, tier)]
	_tooltip_bbcode = "%s × %d\n%s" % [UiText.scroll_bbcode(db, tier), count, UiText.scroll_odds_text(db, tier)]


## Yemek yığını (Aşhane; Workshop): simge, sıcak çerçeve, sağ üstte "×N".
func show_food(db: GameDb, food_id: String, count: int, selected: bool) -> void:
	var f: Dictionary = db.livestock.foods.get(food_id, {})
	_icon.texture = Icons.texture(db, "food_" + food_id, 96)
	_icon.modulate = Color.WHITE
	_set_well(false)
	_plus.text = "×%d" % count
	_plus.visible = count > 0
	_set_glow(0)
	var border := Color("#C8783C")
	_style.border_color = border if not selected else border.darkened(0.25)
	_style.set_border_width_all(SELECTED_BORDER if selected else BORDER)
	tooltip_text = "%s × %d
Kahraman yiyince +%d can" % [str(f.get("name", food_id)), count, roundi(float(f.get("heal", 0)))]
	_tooltip_bbcode = tooltip_text


## Canlandırma parşömeni yığını (Görkem, 2026-12-16): simge, altın çerçeve, sağ üstte "×N".
func show_revive(db: GameDb, count: int, selected: bool) -> void:
	var tex := Icons.texture(db, "item_revive_scroll", 96)
	_icon.texture = tex if tex != null else Icons.texture(db, "item_scroll", 96)
	_icon.modulate = Color.WHITE
	_set_well(true)
	_plus.text = "×%d" % count
	_plus.visible = count > 0
	_set_glow(0)
	var border := Color("#D4A017")
	_style.border_color = border if not selected else border.darkened(0.25)
	_style.set_border_width_all(SELECTED_BORDER if selected else BORDER)
	tooltip_text = "%s × %d\nKahraman ölüyken anında, bedelsiz diriltir" % [db.hero.items.revive_name, count]
	_tooltip_bbcode = tooltip_text


## Puan sıfırlama parşömeni yığını (Görkem, 2026-12-18): canlandırmanın simgesi, turkuaz çerçeve.
func show_reset(db: GameDb, count: int, selected: bool) -> void:
	show_revive(db, count, selected)
	var border := Color("#178A8A")
	_style.border_color = border if not selected else border.darkened(0.25)
	tooltip_text = "%s × %d\nKahramanın dağıtılmış bütün puanlarını geri verir" % [db.hero.items.reset_name, count]
	_tooltip_bbcode = tooltip_text


## Eşya dışı bir simge (+ basma ekranındaki parşömen yuvası): konmuşsa tam renk ve altın çerçeve, değilse soluk.
func show_icon(texture: Texture2D, placed: bool) -> void:
	_icon.texture = texture
	_icon.modulate = Color.WHITE if placed else Color(0.55, 0.5, 0.45, 0.45)
	_set_well(placed)
	_plus.visible = false
	_set_glow(0)
	_style.border_color = PLUS_COLOR if placed else Color(0.6, 0.6, 0.65, 0.5)
	_style.set_border_width_all(SELECTED_BORDER if placed else BORDER)
	tooltip_text = ""
	_tooltip_bbcode = ""


## Simgenin zemini: eşya/parşömen varken koyu (ortası hafif aydınlık), boşken saydam.
func _set_well(dark: bool) -> void:
	_well_style.bg_color = WELL_COLOR if dark else Color(0, 0, 0, 0)
	_well_style.border_color = WELL_EDGE
	_well_style.set_border_width_all(1 if dark else 0)


## Artıya göre parıltıyı kurar (0 = yok).
func _set_glow(plus: int) -> void:
	var level := glow_level(plus)
	_glow.visible = not level.is_empty() and _glow.material != null
	if not _glow.visible:
		return
	var material := _glow.material as ShaderMaterial
	material.set_shader_parameter("strength", level[1])
	material.set_shader_parameter("rim", level[2])
	material.set_shader_parameter("sparkle", level[3])
	material.set_shader_parameter("speed", level[4])
	material.set_shader_parameter("glow_color", level[5])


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


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not drag_source.is_valid():
		return null
	var data: Variant = drag_source.call()
	if not (data is Dictionary) or (data as Dictionary).is_empty():
		return null
	var holder := Control.new()
	var preview := TextureRect.new()
	preview.texture = _icon.texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size = Vector2(DRAG_PREVIEW, DRAG_PREVIEW)
	preview.position = -preview.size / 2.0
	preview.modulate = Color(1, 1, 1, 0.85)
	holder.add_child(preview)
	set_drag_preview(holder)
	return data


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return drop_check.is_valid() and data is Dictionary and bool(drop_check.call(data))


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if drop_action.is_valid():
		drop_action.call(data)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_press_armed = false


func _gui_input(event: InputEvent) -> void:
	if click_on_release and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			_press_armed = true
		elif _press_armed:
			_press_armed = false
			if Rect2(Vector2.ZERO, size).has_point(event.position):
				EventBus.sound_requested.emit("click")
				pressed.emit()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		EventBus.sound_requested.emit("click")
		pressed.emit()
