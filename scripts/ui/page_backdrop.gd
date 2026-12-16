extends ColorRect
## Bir arayüz sayfası (Ordu, Kahraman, Raporlar, …) açıkken arkadaki 3B görünümü örter ve boş alanlara yapılan
## tıklamaların dünyaya geçmesini engeller. Defter görünümünde (Görkem, 2026-12-16; UiSkin) arkada ahşap masa,
## sayfalar masadaki açık defter (UiSkin.book_style); kapalıyken eskisi gibi karartma ve tahta çerçeveli parşömen.

var _desk := TextureRect.new()
var _pages: Array[PanelContainer] = []


func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_desk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_desk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(UiSkin.DESK_TEXTURE):
		_desk.texture = load(UiSkin.DESK_TEXTURE)
	add_child(_desk)
	EventBus.view_changed.connect(func(view_id: String) -> void: visible = view_id in Main.PAGE_TABS)
	EventBus.display_changed.connect(_apply)
	_find_pages.call_deferred()


## HUD'daki sayfalar: PAGE_ID'si PAGE_TABS'ta olan PanelContainer'lar.
func _find_pages() -> void:
	for node in get_parent().find_children("*", "PanelContainer", true, false):
		var script := node.get_script() as Script
		if script == null:
			continue
		var constants := script.get_script_constant_map()
		if constants.has("PAGE_ID") and str(constants["PAGE_ID"]) in Main.PAGE_TABS:
			_pages.append(node as PanelContainer)
	# Defter görünümünde sekmeler defterin kenarında yer imi (BookmarkStrip).
	for node in get_parent().find_children("*", "HBoxContainer", true, false):
		if node.get_script() != null and str(node.get_script().resource_path).ends_with("tab_strip.gd"):
			var marks := BookmarkStrip.new()
			get_parent().add_child(marks)
			marks.setup(node, _pages)
			break
	_apply()


func _apply() -> void:
	var book := UiSkin.display_option(UiSkin.BOOK_KEY) and ResourceLoader.exists(UiSkin.BOOK_TEXTURE)
	_desk.visible = book and _desk.texture != null
	color = Color(0.05, 0.03, 0.02, 0.15) if book else Color(0.05, 0.07, 0.1, 0.45)
	var style := UiSkin.book_style() if book else null
	for page in _pages:
		if page.has_method("own_backdrop") and page.call("own_backdrop"):
			page.add_theme_stylebox_override("panel", StyleBoxEmpty.new())   # Raporlar divan masasında
		elif book:
			page.add_theme_stylebox_override("panel", style)
		else:
			page.remove_theme_stylebox_override("panel")
