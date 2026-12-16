class_name UiSkin
## Arayüzün tahta ve parşömen dokuları (Görkem'in örnekleri, 2026-12-13; tools/oyun_ici_arayuz.py üretir).
## Oyun içi genel görünüm main_theme.tres'te; burada kodla kurulan temalar için yardımcılar: kurulum seçeneklerinin
## parşömen tomarı düğmeleri (seçili olan kırmızı, altın kenarlı).

const SCROLL := {
	"normal": "res://assets/ui/tomar.png",
	"hover": "res://assets/ui/tomar_acik.png",
	"pressed": "res://assets/ui/tomar_secili.png",
}
## Dokunun gerilmeyen kenarları (sol, üst, sağ, alt): uçlardaki rulolar ve gövdenin üst/alt payı.
const SCROLL_TEXTURE_MARGIN := [13, 8, 13, 8]
const SCROLL_CONTENT_MARGIN := [18, 5, 18, 5]
const INK := Color(0.23, 0.15, 0.08)
const CREAM := Color(0.98, 0.95, 0.88)


## Tomar düğmesinin bir durumu (normal, hover, pressed, hover_pressed, disabled).
static func scroll_style(state: String) -> StyleBoxTexture:
	var key := "pressed" if state in ["pressed", "hover_pressed"] else ("hover" if state == "hover" else "normal")
	var box := StyleBoxTexture.new()
	box.texture = load(SCROLL[key])
	var sides := [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
	for i in 4:
		box.set_texture_margin(sides[i], SCROLL_TEXTURE_MARGIN[i])
		box.set_content_margin(sides[i], SCROLL_CONTENT_MARGIN[i])
	if state == "disabled":
		box.modulate_color = Color(1, 1, 1, 0.55)
	return box


## `type` düğmelerini (varsayılan TabButton: hız, harita, oyun modu gibi seçenekler) tomar yapar.
static func apply_scroll_buttons(theme: Theme, type: String = "TabButton") -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, type, scroll_style(state))
	theme.set_stylebox("focus", type, StyleBoxEmpty.new())
	for key: String in ["font_color", "font_hover_color", "font_focus_color"]:
		theme.set_color(key, type, INK)
	for key: String in ["font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(key, type, CREAM)
	theme.set_color("font_disabled_color", type, Color(INK, 0.5))

# --- Defter görünümü (Görkem'in isteği, 2026-12-16; örnek art/gemini/kitap_tasarim_fikri.jpeg) ---
## Sayfalar (Ordu, Kahraman, Raporlar, …) masadaki açık bir defter; harita parşömen. Dokular tools/defter_dokusu.py.
## Ayarlar › Görüntü'den kapanır (user://settings.cfg [display] book, map_parchment; açık varsayılan).
const BOOK_TEXTURE := "res://assets/ui/defter.png"
const DESK_TEXTURE := "res://assets/ui/masa.jpg"
const BOOK_TEXTURE_MARGIN := [64, 56, 64, 64]
const BOOK_CONTENT_MARGIN := [78, 62, 78, 72]
const BOOK_KEY := "book"
const PARCHMENT_KEY := "map_parchment"

static var _display: Dictionary = {}


static func display_option(key: String) -> bool:
	if not _display.has(key):
		var config := ConfigFile.new()
		config.load(Ambience.SETTINGS_PATH)
		_display[key] = bool(config.get_value(Ambience.SETTINGS_SECTION, key, true))
	return _display[key]


static func set_display_option(key: String, on: bool) -> void:
	_display[key] = on
	var config := ConfigFile.new()
	config.load(Ambience.SETTINGS_PATH)
	config.set_value(Ambience.SETTINGS_SECTION, key, on)
	config.save(Ambience.SETTINGS_PATH)
	EventBus.display_changed.emit()


## Açık defterin dokuz parçalı kutusu (sayfa içeriği iki sayfanın içine oturur).
static func book_style() -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(BOOK_TEXTURE)
	var sides := [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
	for i in 4:
		box.set_texture_margin(sides[i], BOOK_TEXTURE_MARGIN[i])
		box.set_content_margin(sides[i], BOOK_CONTENT_MARGIN[i])
	return box

# --- Divan masası (Raporlar; Görkem, 2026-12-16; örnek art/gemini/kitap_tasarim_fikri_raporlar.jpeg) ---
## Rapor türleri tahta bölmeler (boş / birkaç / dolu tomar), raporlar masadaki tomarlar (okunmamış mühürlü), okunan
## rapor açılmış tomar. Dokular tools/divan_dokulari.py; Gemini'den gelince değiştirilir (GEMINI_PROMPTLARI §22).
const DIVAN_KEY := "reports_divan"
const COMPARTMENT := {"bos": "res://assets/ui/bolme_bos.png", "az": "res://assets/ui/bolme_az.png",
		"cok": "res://assets/ui/bolme_cok.png"}
const SCROLL_ITEM := {"sealed": "res://assets/ui/tomar_muhurlu.png", "open": "res://assets/ui/tomar_okunmus.png"}
const SHEET := "res://assets/ui/tomar_sayfa.png"
const SHEET_TEXTURE_MARGIN := [74, 34, 74, 34]
const SHEET_CONTENT_MARGIN := [78, 34, 78, 34]
## Bölme dokusunun yazı levhası alttadır: yazı aşağıda dursun diye üst pay.
const COMPARTMENT_CONTENT_MARGIN := [10, 112, 10, 18]
## Tomarın kurdelesi soldadır: yazı sağında.
const SCROLL_CONTENT_MARGIN_ITEM := [88, 8, 26, 14]


static func texture_box(path: String, texture_margin: Array, content_margin: Array, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(path)
	var sides := [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
	for i in 4:
		box.set_texture_margin(sides[i], texture_margin[i])
		box.set_content_margin(sides[i], content_margin[i])
	box.modulate_color = tint
	return box


## Düğmenin dört durumu aynı dokuyla; üstüne gelince ve basılıyken ışık (sıcak ton).
static func apply_texture_button(button: Button, path: String, texture_margin: Array, content_margin: Array) -> void:
	button.add_theme_stylebox_override("normal", texture_box(path, texture_margin, content_margin))
	button.add_theme_stylebox_override("hover", texture_box(path, texture_margin, content_margin, Color(1.12, 1.08, 1.0)))
	var lit := texture_box(path, texture_margin, content_margin, Color(1.25, 1.15, 0.92))
	button.add_theme_stylebox_override("pressed", lit)
	button.add_theme_stylebox_override("hover_pressed", lit)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", texture_box(path, texture_margin, content_margin, Color(1, 1, 1, 0.6)))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, INK)

