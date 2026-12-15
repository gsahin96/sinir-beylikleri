class_name RulerBox
extends VBoxContainer
## Saray panelindeki "HÜKÜMDAR" bölümü (bkz. Rulers): sahip olunan hükümdarlar, süren eğitim (ilerleme,
## İptal), medeniyetin hükümdarları (ad, açıklama, güçlendirmeler, bedel, süre, "Yetiştir" veya neden). Durumu yalnızca
## okur, değişiklikleri GameState.request_* ister. Yapı imza değişince yeniden kurulur, canlı kısımlar her yenilemede.

var _info := Label.new()
var _dynamic := VBoxContainer.new()
var _progress: ProgressBar = null
var _progress_label: Label = null
var _rows: Array[Dictionary] = []   # {id, button, reason}
var _signature := ""

## Portre boyutları (piksel): şu anki hükümdar ve listedekiler.
const CURRENT_PORTRAIT := 88
const LIST_PORTRAIT := 64


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(HSeparator.new())
	var title := Label.new()
	title.text = "HÜKÜMDAR"
	title.theme_type_variation = &"EyebrowLabel"
	add_child(title)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.theme_type_variation = &"MutedLabel"
	add_child(_info)
	_dynamic.add_theme_constant_override("separation", 8)
	_dynamic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dynamic)


func refresh(db: GameDb, s: GameStateData) -> void:
	var job := s.ruler_job
	var signature := "%s|%s|%s|%d|%s" % [",".join(s.rulers), job.ruler_id if job != null else "", s.civilization,
			Rulers.palace_level(db, s), ",".join(Rulers.marching(s))]   # seferdekiler: "seferde" etiketi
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
	var b := Rulers.building(db)
	_info.text = ("Sarayda hükümdarlar birer birer yetiştirilir ve kalır. Başkentten çıkan yağma seferine katılabilirler: "
			+ "savaş güçlendirmeleri (saldırı, hız, surlu hedef, fetih, iyileşme) yalnızca katıldıkları orduda, diğerleri "
			+ "her yerde geçerlidir. Ordularının hiçbir askeri sağ kalmazsa düşerler ve yeniden yetiştirilmeleri gerekir. "
			+ "%s %d. seviyede açılır, bedel başkentten ödenir.") % [b.name if b != null else "Saray", Rulers.unlock_level(db)]
	var all_ids := Rulers.ids(db, s)
	var owned_label := Label.new()
	owned_label.text = "Hükümdarların: %d / %d%s" % [s.rulers.size(), all_ids.size(),
			(" · " + ", ".join(s.rulers.map(func(id: String) -> String: return Rulers.name_of(db, id)))) if not s.rulers.is_empty() else ""]
	owned_label.theme_type_variation = &"ValueLabel"
	owned_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dynamic.add_child(owned_label)
	if s.ruler_job != null:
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
		cancel.pressed.connect(func() -> void: GameState.request_cancel_ruler())
		_dynamic.add_child(cancel)
	for ruler_id in Rulers.ids(db, s):
		_dynamic.add_child(HSeparator.new())
		var info := _portrait_row(db, ruler_id, LIST_PORTRAIT, _dynamic)
		var name_label := Label.new()
		name_label.text = Rulers.name_of(db, ruler_id) + ("" if ruler_id not in s.rulers
				else "  ✓ hükümdarın" + (" · seferde" if not Rulers.is_home(s, ruler_id) else ""))
		name_label.theme_type_variation = &"ValueLabel"
		info.add_child(name_label)
		var description := Label.new()
		description.text = str(db.rulers.rulers[ruler_id]["description"])
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.theme_type_variation = &"MutedLabel"
		info.add_child(description)
		info.add_child(_effects_label(db, ruler_id, &"SuccessLabel" if ruler_id in s.rulers else &"AccentLabel"))
		if ruler_id in s.rulers:
			continue
		var chips := CostChips.new()
		var cost := Rulers.cost(db)
		var available := s.capital().resources.duplicate()
		if db.rulers.gold_cost > 0:
			cost[Gold.ID] = db.rulers.gold_cost
			available[Gold.ID] = s.gold
		chips.show_cost(db, cost, available)
		info.add_child(chips)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var button := Button.new()
		button.text = "Yetiştir · %s" % UiText.duration(Rulers.time(db, s))
		button.focus_mode = Control.FOCUS_NONE
		var id := ruler_id
		button.pressed.connect(func() -> void: GameState.request_train_ruler(id))
		row.add_child(button)
		var reason := Label.new()
		reason.theme_type_variation = &"MutedLabel"
		reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reason.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(reason)
		info.add_child(row)
		_rows.append({"id": ruler_id, "button": button, "reason": reason})


func _refresh_live(db: GameDb, s: GameStateData) -> void:
	var job := s.ruler_job
	if job != null and _progress != null:
		var now := GameClock.now()
		_progress.value = job.progress(now) * 100.0
		_progress_label.text = "Yetişiyor: %s · %s kaldı" % [Rulers.name_of(db, job.ruler_id),
				UiText.duration(maxf(0.0, job.end_time - now))]
	for row in _rows:
		var code := Rulers.check(db, s, str(row["id"]))
		(row["button"] as Button).disabled = code != Rulers.RESULT_OK
		(row["reason"] as Label).text = "" if code == Rulers.RESULT_OK else UiText.ruler_failure(db, s, code)


func _effects_label(db: GameDb, ruler_id: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = UiText.ruler_effects_text(db, ruler_id)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = variation
	return label


## Solda hükümdarın portresi (Gemini; visuals.json › portraits "hukumdar_<kimlik>"), sağda bilgi sütunu (döner).
func _portrait_row(db: GameDb, ruler_id: String, size: int, parent: Container) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var portrait := Portraits.rect(db, Portraits.ruler_id(ruler_id), size)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(portrait)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	return info
