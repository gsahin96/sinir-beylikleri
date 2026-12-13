extends VBoxContainer
## Alttaki kısa süreli bildirimler. Türüne göre kenar rengi değişir (Theme › Toast renkleri).

@export var visible_seconds: float = 3.8
@export var fade_seconds: float = 0.4
@export var max_toasts: int = 5


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.notification_posted.connect(_show)


func _show(text: String, kind: String) -> void:
	print("[Bildirim/%s] %s" % [kind, text])
	if kind == "error" and GameState.is_paused():
		return   # durdurulmuşken reddedilen komutların hata metinleri (yerine tek "Oyun durduruldu" uyarısı)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"ToastPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var label := Label.new()
	label.text = GameState.civ_text(text)   # Roma oyuncusunda Roma adları
	label.theme_type_variation = &"ToastLabel"
	panel.add_child(label)
	add_child(panel)
	# Tema yalnızca ağaçtayken okunabilir; kenar rengini bildirimin türüne göre değiştir.
	var style := panel.get_theme_stylebox("panel", &"ToastPanel").duplicate() as StyleBoxFlat
	if style != null and has_theme_color(kind, &"Toast"):
		style.border_color = get_theme_color(kind, &"Toast")
		panel.add_theme_stylebox_override("panel", style)

	while get_child_count() > max_toasts:
		get_child(0).free()

	var tween := panel.create_tween()
	tween.tween_interval(visible_seconds)
	tween.tween_property(panel, "modulate:a", 0.0, fade_seconds)
	tween.tween_callback(panel.queue_free)
