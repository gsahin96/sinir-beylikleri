extends PanelContainer
## Üstteki kırmızı baskın uyarı şeridi: baskından warning_seconds önce görünür; geri sayım,
## gelen eşkıya sayısı ve köyün savunması.

var _label := Label.new()


func _ready() -> void:
	theme_type_variation = &"DangerBanner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.theme_type_variation = &"BannerLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	hide()
	EventBus.simulation_advanced.connect(_on_tick)
	EventBus.raid_changed.connect(func() -> void: _on_tick(GameClock.now()))


func _on_tick(now: float) -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var active := Raids.warning_active(db, s, now)
	visible = active
	if not active:
		return
	var home := 0
	for unit_id: String in s.troops:
		home += s.troops[unit_id]
	_label.text = "Eşkıya baskını yaklaşıyor!  %s  ·  %s geliyor  ·  Köydeki savunma: %s" % [
			UiText.duration(s.raid_next - now), UiText.troops_text(db, Raids.attackers(db, s)),
			"%d birlik" % home if home > 0 else "birlik yok"]
