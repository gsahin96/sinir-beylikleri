class_name BlessingBox
extends VBoxContainer
## İbadethane (Cami / Templum / Hof) panelindeki "GÜÇLENDİRMELER" bölümü (bkz. Blessings): bu köyün güçlendirmeleri,
## her biri için seviye (en fazla ibadethanenin seviyesi), şu anki ve sonraki etki, bedel, süre, "Seviye N'e çıkar"
## veya neden; süren araştırma (ilerleme, İptal). Durumu yalnızca okur, GameState.request_* ister. Yapı imza değişince
## yeniden kurulur, düğmeler ve ilerleme her yenilemede.

var _info := Label.new()
var _dynamic := VBoxContainer.new()
var _progress: ProgressBar = null
var _progress_label: Label = null
var _rows: Array[Dictionary] = []   # {id, button, reason, chips}
var _signature := ""


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(HSeparator.new())
	var title := Label.new()
	title.text = "GÜÇLENDİRMELER"
	title.theme_type_variation = &"EyebrowLabel"
	add_child(title)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.theme_type_variation = &"MutedLabel"
	add_child(_info)
	_dynamic.add_theme_constant_override("separation", 8)
	_dynamic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dynamic)


func refresh(db: GameDb, s: GameStateData) -> void:
	var b := Blessings.building(db)
	var job := s.village.blessing_job
	var levels := PackedStringArray()
	for id in Blessings.ids(db, s.civilization):
		levels.append("%s=%d" % [id, Blessings.level(db, s, id)])
	var signature := "%d|%s|%s|%d|%s|%d" % [s.village.id, s.civilization, ",".join(levels),
			s.building_level(b.id) if b != null else 0, job.blessing if job != null else "", int(s.speed)]
	if signature != _signature:
		_signature = signature
		_rebuild(db, s)
	_refresh_live(db, s)


func _rebuild(db: GameDb, s: GameStateData) -> void:
	for child in _dynamic.get_children():
		_dynamic.remove_child(child)
		child.queue_free()
	_rows.clear()
	_progress = null
	_progress_label = null
	var b := Blessings.building(db)
	if b == null:
		return
	var cap := s.building_level(b.id)
	_info.text = ("Güçlendirmeler Silahhane gibi tek tek araştırılır ve yalnızca bu köyde geçerlidir; her biri en fazla "
			+ "%s seviyesine (şu an %d) çıkar. Aynı anda tek araştırma, iptalde bedel iade edilir.") % [b.name, cap]
	var job := s.village.blessing_job
	if job != null:
		_progress_label = Label.new()
		_progress_label.theme_type_variation = &"ValueLabel"
		_dynamic.add_child(_progress_label)
		_progress = ProgressBar.new()
		_progress.show_percentage = false
		_progress.custom_minimum_size = Vector2(0, 10)
		_dynamic.add_child(_progress)
		var cancel := Button.new()
		cancel.text = "İptal (bedel iade edilir)"
		cancel.theme_type_variation = &"GhostButton"
		cancel.focus_mode = Control.FOCUS_NONE
		cancel.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		cancel.pressed.connect(func() -> void: GameState.request_cancel_blessing())
		_dynamic.add_child(cancel)
	for id in Blessings.ids(db, s.civilization):
		_dynamic.add_child(HSeparator.new())
		var level := Blessings.level(db, s, id)
		var name_label := Label.new()
		name_label.text = "%s · seviye %d / %d" % [UiText.blessing_name(s.civilization, id), level, Blessings.max_level(db)]
		name_label.theme_type_variation = &"ValueLabel"
		_dynamic.add_child(name_label)
		var now_label := Label.new()
		now_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if level > 0:
			now_label.text = UiText.blessing_effects_text(db, s.civilization, id, level)
			now_label.theme_type_variation = &"SuccessLabel"
		else:
			now_label.text = "Henüz araştırılmadı"
			now_label.theme_type_variation = &"MutedLabel"
		_dynamic.add_child(now_label)
		if level >= Blessings.max_level(db):
			continue
		var next_label := Label.new()
		next_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		next_label.theme_type_variation = &"MutedLabel"
		next_label.text = "Seviye %d: %s" % [level + 1, UiText.blessing_effects_text(db, s.civilization, id, level + 1, " · ")]
		_dynamic.add_child(next_label)
		var chips := CostChips.new()
		chips.show_cost(db, Blessings.cost(db, s, id), s.resources)
		_dynamic.add_child(chips)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var button := Button.new()
		button.text = "Seviye %d%s çıkar · %s" % [level + 1, UiText.dative_suffix(level + 1),
				UiText.duration(Blessings.time(db, s, id))]
		button.focus_mode = Control.FOCUS_NONE
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS   # panel sık yenilenir: basınca tetiklensin
		var blessing := id
		button.pressed.connect(func() -> void: GameState.request_research_blessing(blessing))
		row.add_child(button)
		var reason := Label.new()
		reason.theme_type_variation = &"MutedLabel"
		reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reason.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(reason)
		_dynamic.add_child(row)
		_rows.append({"id": id, "button": button, "reason": reason, "chips": chips})


func _refresh_live(db: GameDb, s: GameStateData) -> void:
	var job := s.village.blessing_job
	if job != null and _progress != null:
		var now := GameClock.now()
		_progress.value = job.progress(now) * 100.0
		_progress_label.text = "Araştırılıyor: %s → seviye %d · %s kaldı" % [UiText.blessing_name(s.civilization,
				job.blessing), job.to_level, UiText.duration(maxf(0.0, job.end_time - now))]
	for row in _rows:
		var id := str(row["id"])
		var code := Blessings.check(db, s, id)
		var level := Blessings.level(db, s, id)
		var queued_level := Governor.projected_level(s, Governor.SLOT_BLESSING, "", -1, -1, id)
		# Başlayamıyorsa ve vali atandıysa seviye seviye sıraya eklenir (Görkem'in isteği, 2026-12-11).
		var queueable := Governor.is_appointed(s) and queued_level < Blessings.max_level(db) and code in [
				Blessings.FAIL_BUSY, Blessings.FAIL_BUILDING_LEVEL, Blessings.FAIL_CAPACITY, Blessings.FAIL_RESOURCES]
		# Bedelin renkleri kaynaklarla birlikte (yalnızca yeniden kurulunca boyanıyordu, kırmızı takılı kalıyordu).
		(row["chips"] as CostChips).show_cost(db, Blessings.cost(db, s, id), s.resources)
		var button: Button = row["button"]
		button.disabled = code != Blessings.RESULT_OK and not queueable
		if code == Blessings.RESULT_OK:
			button.text = "Seviye %d%s çıkar · %s" % [level + 1, UiText.dative_suffix(level + 1),
					UiText.duration(Blessings.time(db, s, id))]
		elif queueable:
			button.text = "Sıraya ekle → seviye %d" % (queued_level + 1)
		var running := s.village.blessing_job != null and s.village.blessing_job.blessing == id
		var in_plan := queued_level - level - (1 if running else 0)
		var reason := "" if code == Blessings.RESULT_OK else UiText.blessing_failure(db, s, id, code)
		if in_plan > 0:
			reason = ("%s · " % reason if not reason.is_empty() else "") + "valinin sırasında %d seviye" % in_plan
		(row["reason"] as Label).text = reason
