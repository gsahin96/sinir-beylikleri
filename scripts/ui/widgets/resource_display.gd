class_name ResourceDisplay
extends PanelContainer
## Üst çubuktaki tek kaynak kutusu: ad, saatlik net değişim, miktar / kapasite, doluluk çubuğu; ipucunda üretimin
## dökümü (araziler, vahalar, binalar, araştırma ağacı, haraç …).
##
## Canlı sayılar (Görkem'in isteği, 2026-12-14 "olaylar canlansın"): gösterilen miktar gerçeğine akarak yaklaşır
## (harcama ve kazanç sayıyı yuvarlar). Görev ödülünde FxLayer simgeleri bu kutuya uçurur: uçuş sürerken artış
## bekletilir (`hold`), her simge varınca payı eklenir ve kutu hafifçe zıplar (`arrive`).

## FxLayer'ın kutuları bulduğu grup.
const GROUP := &"resource_displays"
## Gösterilen miktar gerçeğine her saniye farkın bu katı kadar yaklaşır.
const FLOW_RATE := 6.0
## Bundan küçük fark akıtılmaz, hemen gösterilir.
const SNAP := 0.5
## Simge varınca kaynak simgesinin büyüdüğü oran ve süre (sn).
const PULSE_SCALE := 1.45
const PULSE_TIME := 0.22
## Simge varınca kutunun bir an parladığı renk.
const FLASH := Color(1.22, 1.18, 1.05)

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
var _icon: Control
## Gerçek miktar ve kapasite (update_values) ile ekranda gösterilen miktar (< 0: henüz gösterilmedi).
var _amount := 0.0
var _capacity := 0
## Saatlik üretim artınca yeşil parlayıp büyür (Görkem, 2026-12-15). Önceki değer; köy/hız değişince ve yüklenince
## sıfırlanır (NAN: karşılaştırma yok).
var _last_rate := NAN
var _rate_tween: Tween
const RATE_GROW := 1.6
const RATE_GREEN := Color("#2E9E4F")
var _shown := -1.0
## Yolda olan uçan simge sayısı: sıfırdan büyükken artış bekletilir.
var _held := 0
var _pulse: Tween


func setup(def: ResourceDef) -> void:
	resource_id = def.id
	for sig: Signal in [EventBus.active_village_changed, EventBus.state_loaded]:
		sig.connect(func() -> void: _last_rate = NAN)
	EventBus.game_speed_changed.connect(func(_v: int) -> void: _last_rate = NAN)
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
	_icon = Icons.rect(GameData.db, def.id, ICON_SIZE, def.color)
	header.add_child(_icon)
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
	_bar.add_theme_stylebox_override("fill", _fill)
	column.add_child(_bar)
	add_to_group(GROUP)
	# Köy değişince ya da oyun yüklenince sayı akmasın: yeni köyün miktarı hemen görünür.
	EventBus.active_village_changed.connect(_reset)
	EventBus.state_loaded.connect(_reset)


func _reset() -> void:
	_shown = -1.0
	_held = 0


func update_values(amount: float, capacity: int, net_per_hour: float) -> void:
	_amount = amount
	_capacity = capacity
	if _shown < 0.0:
		_shown = amount
	_show()
	# Tüketilen kaynakta (tahıl) değer tüketim düşülmüş nettir; sağ paneldeki Üretim listesi brüt gösterir, karışmasın.
	var is_net := GameData.is_valid() and resource_id == GameData.db.balance.upkeep_resource
	_rate_label.text = ("net " if is_net else "") + UiText.rate(net_per_hour)
	_rate_label.theme_type_variation = &"DangerLabel" if net_per_hour < 0.0 else &"MutedLabel"
	if not is_nan(_last_rate) and net_per_hour > _last_rate + 0.05:
		_flash_rate()
	_last_rate = net_per_hour


## Üretim arttı: saatlik değer yeşile döner ve büyüyüp yerine oturur.
func _flash_rate() -> void:
	if _rate_tween != null:
		_rate_tween.kill()
	_rate_label.pivot_offset = _rate_label.size / 2.0
	_rate_label.add_theme_color_override("font_color", RATE_GREEN)
	_rate_label.scale = Vector2.ONE
	_rate_tween = create_tween()
	_rate_tween.tween_property(_rate_label, "scale", Vector2.ONE * RATE_GROW, 0.18).set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)
	_rate_tween.tween_property(_rate_label, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
	_rate_tween.tween_interval(1.2)
	_rate_tween.tween_callback(func() -> void: _rate_label.remove_theme_color_override("font_color"))


func _process(delta: float) -> void:
	if _shown < 0.0 or is_equal_approx(_shown, _amount):
		return
	var diff := _amount - _shown
	if _held > 0 and diff > 0.0:
		return   # simgeler yolda: artış onlar vardıkça
	_shown = _amount if absf(diff) <= SNAP else _shown + diff * minf(1.0, FLOW_RATE * delta)
	_show()


func _show() -> void:
	var text := "%s / %s" % [UiText.number(_shown), UiText.number(_capacity)]
	if _value_label.text != text:
		_value_label.text = text
	var ratio := _shown / _capacity if _capacity > 0 else 0.0
	_bar.value = ratio
	_fill.bg_color = get_theme_color("font_color", &"WarningLabel") if ratio > NEARLY_FULL else _base_color


## Uçan simgelerin hedefi: kaynak simgesinin ortası (ekran koordinatı).
func icon_center() -> Vector2:
	return _icon.get_global_rect().get_center()


## `count` simge yola çıktı: varana dek artış bekletilir.
func hold(count: int) -> void:
	_held += count


## Bir simge vardı: payı (`part`) eklenir, simge büyüyüp küçülür, kutu bir an parlar.
func arrive(part: float) -> void:
	_held = maxi(0, _held - 1)
	if _shown >= 0.0:
		_shown = minf(_shown + part, _amount) if _held > 0 else _shown
		_show()
	if _pulse != null:
		_pulse.kill()
	_icon.pivot_offset = _icon.size / 2.0
	_icon.scale = Vector2.ONE * PULSE_SCALE
	self_modulate = FLASH
	_pulse = create_tween().set_parallel()
	_pulse.tween_property(_icon, "scale", Vector2.ONE, PULSE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse.tween_property(self, "self_modulate", Color.WHITE, PULSE_TIME * 1.5)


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
