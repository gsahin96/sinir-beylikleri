class_name QueueCard
extends PanelContainer
## İnşaat kuyruğunun bir yuvası: hedef → seviye, geri sayım, ilerleme çubuğu, bitiş saati, iptal.
## Yuva boşsa yalnızca "… kuyruğu boş" yazar.

signal cancel_pressed(slot: String)

var slot: String = ""
var _slot_title: String = ""
var _job: ConstructionJob = null

var _title := Label.new()
var _countdown := Label.new()
var _bar := ProgressBar.new()
var _footer := Label.new()
var _cancel := Button.new()
var _empty := Label.new()
var _busy_box := VBoxContainer.new()


func setup(p_slot: String, slot_title: String) -> void:
	slot = p_slot
	_slot_title = slot_title
	theme_type_variation = &"CardPanel"

	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_empty.theme_type_variation = &"MutedLabel"
	_empty.text = "%s kuyruğu boş" % slot_title
	root.add_child(_empty)

	_busy_box.add_theme_constant_override("separation", 6)
	_busy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_busy_box)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	_countdown.theme_type_variation = &"AccentLabel"
	top.add_child(_title)
	top.add_child(_countdown)
	_busy_box.add_child(top)

	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.custom_minimum_size = Vector2(0, 8)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy_box.add_child(_bar)

	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer.theme_type_variation = &"MutedLabel"
	_footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel.text = "İptal"
	_cancel.theme_type_variation = &"GhostButton"
	_cancel.focus_mode = Control.FOCUS_NONE
	_cancel.tooltip_text = "İnşaatı iptal et; kaynakların tamamı iade edilir."
	_cancel.pressed.connect(func() -> void: cancel_pressed.emit(slot))
	bottom.add_child(_footer)
	bottom.add_child(_cancel)
	_busy_box.add_child(bottom)
	show_job(null, "", 0.0)


## İşi gösterir (`job` null ise boş yuva). `target_name` ör. "Merkez Konak".
func show_job(job: ConstructionJob, target_name: String, now: float) -> void:
	_job = job
	_empty.visible = job == null
	_busy_box.visible = job != null
	if job == null:
		return
	_title.text = "%s → %d" % [target_name, job.to_level]
	_footer.text = "%s kuyruğu · bitiş %s" % [_slot_title, UiText.clock(job.end_time)]
	update_time(now)


## Geri sayımı ve ilerleme çubuğunu günceller (her simülasyon adımında çağrılır).
func update_time(now: float) -> void:
	if _job == null:
		return
	_countdown.text = UiText.duration(_job.end_time - now)
	_bar.value = _job.progress(now)
