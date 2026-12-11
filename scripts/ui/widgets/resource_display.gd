class_name ResourceDisplay
extends PanelContainer
## Üst çubuktaki tek kaynak kutusu: ad, saatlik net değişim, miktar / kapasite, doluluk çubuğu; ipucunda üretimin
## dökümü (araziler, vahalar, binalar, araştırma ağacı, haraç …).

## Doluluk bu oranı aşınca çubuk uyarı rengine döner.
const NEARLY_FULL := 0.92

## Kaynak simgesi (piksel).
const ICON_SIZE := 22
## Üretim dökümü ipucunun en az genişliği (piksel).
const TOOLTIP_WIDTH := 340

var resource_id: String = ""

var _rate_label := Label.new()
var _value_label := Label.new()
var _bar := ProgressBar.new()
var _fill := StyleBoxFlat.new()
var _base_color: Color


func setup(def: ResourceDef) -> void:
	resource_id = def.id
	_base_color = def.color
	theme_type_variation = &"CardPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tooltip_text = def.name

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	header.add_child(Icons.rect(GameData.db, def.id, ICON_SIZE, def.color))
	var name_label := Label.new()
	name_label.text = def.name
	name_label.theme_type_variation = &"MutedLabel"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)
	_rate_label.theme_type_variation = &"MutedLabel"
	header.add_child(_rate_label)

	_value_label.theme_type_variation = &"ValueLabel"
	column.add_child(_value_label)

	_bar.show_percentage = false
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.custom_minimum_size = Vector2(0, 6)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.set_corner_radius_all(3)
	_bar.add_theme_stylebox_override("fill", _fill)
	column.add_child(_bar)


func update_values(amount: float, capacity: int, net_per_hour: float) -> void:
	_value_label.text = "%s / %s" % [UiText.number(amount), UiText.number(capacity)]
	var ratio := amount / capacity if capacity > 0 else 0.0
	_bar.value = ratio
	_fill.bg_color = get_theme_color("font_color", &"WarningLabel") if ratio > NEARLY_FULL else _base_color
	# Tüketilen kaynakta (tahıl) değer tüketim düşülmüş nettir; sağ paneldeki Üretim listesi brüt gösterir, karışmasın.
	var is_net := GameData.is_valid() and resource_id == GameData.db.balance.upkeep_resource
	_rate_label.text = ("net " if is_net else "") + UiText.rate(net_per_hour)
	_rate_label.theme_type_variation = &"DangerLabel" if net_per_hour < 0.0 else &"MutedLabel"


## Fare üstüne gelince üretimin dökümü (UiText.production_tooltip): ipucu açıldığı anki durumdan hesaplanır.
func _make_custom_tooltip(_for_text: String) -> Object:
	if resource_id.is_empty() or not GameState.is_running():
		return null
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2(TOOLTIP_WIDTH, 0)
	label.text = UiText.production_tooltip(GameState.db, GameState.data, resource_id)
	return label
