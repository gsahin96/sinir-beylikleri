class_name SlaughterBox
extends VBoxContainer
## Ağıl panelindeki "ÜRÜNLER VE KESİM" bölümü (Livestock): köydeki süt, deri, et ve kapasite, saatlik süt; kaç koyun
## kesileceği ve "Kes" düğmesi (kazanılacak deri ve et, kapasite uyarısı). Durumu yalnızca okur.

var _products := Label.new()
var _count := SpinBox.new()
var _button := Button.new()
var _reason := Label.new()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(HSeparator.new())
	var title := Label.new()
	title.text = "ÜRÜNLER VE KESİM"
	title.theme_type_variation = &"EyebrowLabel"
	add_child(title)
	_products.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_products)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NumberInput.setup(_count, 1)
	_count.min_value = 1
	_count.max_value = 1
	_count.custom_minimum_size = Vector2(110, 0)
	row.add_child(_count)
	_button.focus_mode = Control.FOCUS_NONE
	_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_button.pressed.connect(func() -> void: GameState.request_slaughter(NumberInput.read(_count)))
	row.add_child(_button)
	add_child(row)
	_reason.theme_type_variation = &"MutedLabel"
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_reason)


func refresh(db: GameDb, s: GameStateData) -> void:
	var l := db.livestock
	var cap := Livestock.product_capacity(db, s)
	var lines := PackedStringArray()
	for id in l.product_ids:
		var rate := Livestock.product_per_hour(db, s, id)
		lines.append("%s %s / %s%s" % [l.product_name(id), UiText.number(Livestock.product(s, id)), UiText.number(cap),
				" · saatte +%s" % UiText.decimal(rate) if rate > 0.0 else ""])
	lines.append("%s: ürün ×%s" % [Seasons.current(db, s)["name"], UiText.decimal(Livestock.season_product_factor(db, s))])
	_products.text = "\n".join(lines)
	var animal := l.slaughter_animal
	var have := Livestock.count(s, animal)
	_count.max_value = maxi(1, have)
	var n := clampi(int(_count.value), 1, maxi(1, have))
	var gains := PackedStringArray()
	for id: String in l.slaughter_yield:
		gains.append("+%d %s" % [l.slaughter_yield[id] * n, l.product_name(id).to_lower()])
	_button.text = "%d %s kes · %s" % [n, l.name_of(animal).to_lower(), ", ".join(gains)]
	var code := Livestock.check_slaughter(db, s, n)
	_button.disabled = code != Livestock.RESULT_OK
	var over := false
	for id: String in l.slaughter_yield:
		if Livestock.product(s, id) + l.slaughter_yield[id] * n > cap:
			over = true
	_reason.text = UiText.slaughter_failure(db, code) if code != Livestock.RESULT_OK \
			else ("Kapasite dolacak: fazlası kaybolur." if over else "Kesilen koyun sürüden çıkar (süt ve doğum azalır).")
