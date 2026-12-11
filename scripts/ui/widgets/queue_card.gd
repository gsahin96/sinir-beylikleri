class_name QueueCard
extends PanelContainer
## Zamanlı bir iş yuvası: hedef → seviye, geri sayım, ilerleme çubuğu, bitiş saati, iptal.
## İnşaat kuyruğu (show_job), Silahhane (show_research) ve Medrese araştırması (show_tree) için kullanılır.
## Yuva boşsa yalnızca "… kuyruğu boş" yazar.

signal cancel_pressed(slot: String)

var slot: String = ""
var _slot_title: String = ""
var _busy := false
var _start_time := 0.0
var _end_time := 0.0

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


## Boş yuva metnini ve iptal ipucunu değiştirir (varsayılan: inşaat).
func set_texts(empty_text: String, cancel_tooltip: String) -> void:
	_empty.text = empty_text
	_cancel.tooltip_text = cancel_tooltip


## İnşaat işini gösterir (`job` null ise boş yuva). `target_name` ör. "Merkez Konak".
func show_job(job: ConstructionJob, target_name: String, now: float) -> void:
	if job == null:
		_show_timed("", "", 0.0, 0.0, now, false)
		return
	_show_timed("%s → %d" % [target_name, job.to_level], "%s kuyruğu" % _slot_title,
			job.start_time, job.end_time, now, true)


## Araştırmayı gösterir (`job` null ise boş yuva). `unit_name` ör. "Mızrakçı".
func show_research(job: ResearchJob, unit_name: String, now: float) -> void:
	if job == null:
		_show_timed("", "", 0.0, 0.0, now, false)
		return
	_show_timed("%s donanımı → %d" % [unit_name, job.to_level], _slot_title, job.start_time, job.end_time, now, true)


## Medrese araştırmasını gösterir (`job` null ise boş yuva). `node_name` ör. "Bereket".
func show_tree(job: TreeJob, node_name: String, now: float) -> void:
	if job == null:
		_show_timed("", "", 0.0, 0.0, now, false)
		return
	_show_timed("%s → %d" % [node_name, job.to_level], _slot_title, job.start_time, job.end_time, now, true)


## Alt satırdaki yer adını değiştirir (ör. ibadethanenin adı medeniyete göre: Cami / Templum / Hof).
func setup_title(slot_title: String) -> void:
	_slot_title = slot_title


## İbadethanede araştırılan güçlendirmeyi gösterir (`job` null ise boş).
func show_blessing(job: BlessingJob, blessing_name: String, now: float) -> void:
	if job == null:
		_show_timed("", "", 0.0, 0.0, now, false)
		return
	_show_timed("%s → %d" % [blessing_name, job.to_level], _slot_title, job.start_time, job.end_time, now, true)


## Sarayda yetişen hükümdarı gösterir (`job` null ise boş); `place` alt satırdaki bina adı (medeniyete göre).
func show_ruler(job: RulerJob, ruler_name: String, place: String, now: float) -> void:
	if job == null:
		_show_timed("", "", 0.0, 0.0, now, false)
		return
	_show_timed("Yetişiyor: %s" % ruler_name, place if not place.is_empty() else _slot_title, job.start_time,
			job.end_time, now, true)


func _show_timed(title: String, footer_prefix: String, start: float, end: float, now: float, busy: bool) -> void:
	_busy = busy
	_start_time = start
	_end_time = end
	_empty.visible = not busy
	_busy_box.visible = busy
	if not busy:
		return
	_title.text = title
	_footer.text = "%s · bitiş %s" % [footer_prefix, UiText.clock(end)]
	update_time(now)


## Geri sayımı ve ilerleme çubuğunu günceller (her simülasyon adımında çağrılır).
func update_time(now: float) -> void:
	if not _busy:
		return
	_countdown.text = UiText.duration(_end_time - now)
	var d := _end_time - _start_time
	_bar.value = 1.0 if d <= 0.0 else clampf((now - _start_time) / d, 0.0, 1.0)
