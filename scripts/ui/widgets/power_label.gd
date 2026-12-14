class_name PowerLabel
extends Label
## Raporun altındaki "Saldırı gücü X" / "Savunma gücü Y": üstüne gelince gücün dökümü ipucu olarak açılır
## (BattlePower; raporda "power"; Görkem, 2026-12-14: "saatlik üretimin üstüne gelince kaynakların görünmesi gibi").

const TOOLTIP_WIDTH := 400

## Dökümün tarafı ({"total", "lines"}) ve saldıran mı.
var side: Dictionary = {}
var attacking := true


func setup(p_side: Dictionary, p_attacking: bool) -> void:
	side = p_side
	attacking = p_attacking
	text = "%s gücü %s" % ["Saldırı" if attacking else "Savunma", UiText.number(roundi(float(side.get("total", 0.0))))]
	tooltip_text = text   # ipucunun açılması için boş olmamalı; içeriği _make_custom_tooltip
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_HELP


func _make_custom_tooltip(_for_text: String) -> Object:
	if side.is_empty() or not GameState.is_running():
		return null
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(TOOLTIP_WIDTH, 0)
	label.text = UiText.power_tooltip(GameState.db, side, attacking)
	return label
