class_name BookmarkStrip
extends VBoxContainer
## Defter görünümünde sekmeler defterin sağ kenarında yer imi (Görkem'in isteği, 2026-12-16; örnek
## art/gemini/kitap_tasarim_fikri.jpeg). Bir sayfa (Main.PAGE_TABS) açıkken ve "Sayfalar defter gibi" açıksa görünür;
## açık sayfanın sağ kenarına yapışır, üstteki sekme şeridi (TabStrip) o sırada görünmez (yeri korunur, sayfa
## kaymasın). Yazılar ve rozetler TabStrip'in düğmelerinden alınır; basınca aynı görünüm istenir; açık sayfanın yer imi
## kırmızı ve biraz dışarı taşar.

const WIDTH := 190
const HEIGHT := 50
const GAP := 8
## Yer imlerinin sayfanın sağ kenarına binen kısmı ve üstten başlangıcı (piksel).
const OVERLAP := 22
const TOP := 70
## Açık sayfanın yer imi bu kadar dışarı çıkar.
const ACTIVE_SHIFT := 14

var _strip: Node   # TabStrip
var _pages: Array[PanelContainer] = []
var _buttons: Dictionary[String, Button] = {}
var _view := ""


func setup(strip: Node, pages: Array[PanelContainer]) -> void:
	_strip = strip
	_pages = pages
	add_theme_constant_override("separation", GAP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	for tab: Array in strip.TABS:
		var view_id: String = tab[0]
		var button := Button.new()
		button.theme_type_variation = &"TabButton"
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(WIDTH, HEIGHT)
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		button.add_theme_font_size_override("font_size", 19)
		button.pressed.connect(func() -> void: EventBus.view_requested.emit(view_id))
		add_child(button)
		_buttons[view_id] = button
	EventBus.view_changed.connect(func(view_id: String) -> void:
		_view = view_id
		_update())
	EventBus.display_changed.connect(_update)
	_update()


func _update() -> void:
	var on := _view in Main.PAGE_TABS and UiSkin.display_option(UiSkin.BOOK_KEY) and _current_page() != null
	visible = on
	if _strip != null:
		(_strip as Control).modulate.a = 0.0 if on else 1.0
		for child in (_strip as Control).get_children():
			if child is Button:
				(child as Button).mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	for view_id: String in _buttons:
		_buttons[view_id].set_pressed_no_signal(view_id == _view)
		_buttons[view_id].custom_minimum_size.x = WIDTH + (ACTIVE_SHIFT if view_id == _view else 0)


func _process(_delta: float) -> void:
	if not visible:
		return
	var page := _current_page()
	if page == null:
		return
	var rect := page.get_global_rect()
	global_position = Vector2(rect.end.x - OVERLAP, rect.position.y + TOP)
	var source: Dictionary = _strip.get("_buttons") if _strip != null else {}
	for view_id: String in _buttons:
		var b := _buttons[view_id]
		var tab: Button = source.get(view_id)
		if tab != null:
			if b.text != tab.text:
				b.text = tab.text
			b.icon = tab.icon
			b.disabled = tab.disabled
			b.tooltip_text = tab.tooltip_text


func _current_page() -> PanelContainer:
	for page in _pages:
		if page.visible:
			return page
	return null
