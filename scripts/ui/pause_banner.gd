class_name PauseBanner
extends PanelContainer
## Oyun durdurulmuşken üst çubuğun altındaki şerit (bkz. Pause): her şey kilitli, yalnızca bakılır. Tek oyunculuda ve
## çevrimiçi kurucuda "Devam et" düğmesi; diğer oyunculara kurucunun devam ettirmesi beklenir.

var _label := Label.new()
var _resume := Button.new()


func _ready() -> void:
	theme_type_variation = &"DangerBanner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_label.theme_type_variation = &"BannerLabel"
	row.add_child(_label)
	_resume.text = "Devam et"
	_resume.focus_mode = Control.FOCUS_NONE
	_resume.pressed.connect(func() -> void: GameState.request_resume())
	row.add_child(_resume)
	hide()
	EventBus.pause_changed.connect(func(_paused: bool) -> void: _refresh())
	EventBus.state_loaded.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = GameState.is_paused()
	if not visible:
		return
	var host := GameState.can_control_pause()
	_resume.visible = host
	_label.text = "OYUN DURDURULDU · zaman akmıyor, her şey kilitli" + (
			"" if host else " · kurucu devam ettirince sürer")
