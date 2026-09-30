extends PanelContainer
## Üstteki kırmızı uyarı şeridi: eşkıya baskınından warning_seconds önce ve bir rakip ordusu köye yürürken
## (yürüyüşün tamamı) görünür; geri sayım, gelenler ve köyün savunması. İkisi birden varsa iki satır.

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
	var lines: PackedStringArray = []
	var home := 0
	for unit_id: String in s.troops:
		home += s.troops[unit_id]
	var defense := "%d birlik" % home if home > 0 else "birlik yok"
	for army in s.rival_attacks:
		var site := Rivals.site_of(s, army)
		lines.append("%s ordusu geliyor!  %s  ·  %s  ·  Köydeki savunma: %s" % [
				UiText.with_genitive(site.name if site != null else "Rakip beylik"),
				UiText.duration(maxf(0.0, army.end_time - now)), UiText.troops_text(db, army.troops), defense])
	if Raids.warning_active(db, s, now):
		lines.append("Eşkıya baskını yaklaşıyor!  %s  ·  %s geliyor  ·  Köydeki savunma: %s" % [
				UiText.duration(s.raid_next - now), UiText.troops_text(db, Raids.attackers(db, s)), defense])
	visible = not lines.is_empty()
	_label.text = "\n".join(lines)
