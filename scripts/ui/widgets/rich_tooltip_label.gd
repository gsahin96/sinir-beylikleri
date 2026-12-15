class_name RichTooltipLabel
extends Label
## Renkli (BBCode) ipucu gösteren etiket: fare üstüne gelince `tooltip_bbcode` bir RichTextLabel'da çizilir.
## Ör. kahraman kartında "Saldırı 530" → "430 [yeşil]+ 100 Ejder kılıcı bonusu[/yeşil]".

var tooltip_bbcode := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_tooltip_bbcode(bbcode: String) -> void:
	tooltip_bbcode = bbcode
	tooltip_text = " " if not bbcode.is_empty() else ""   # ipucu ancak metin varsa açılır


func _make_custom_tooltip(_for_text: String) -> Object:
	if tooltip_bbcode.is_empty():
		return null
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2(360, 0)
	label.add_theme_font_size_override("normal_font_size", 16)
	label.add_theme_font_size_override("bold_font_size", 17)
	label.text = tooltip_bbcode
	return label
