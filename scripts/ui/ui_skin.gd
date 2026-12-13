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
