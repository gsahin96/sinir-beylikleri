extends PanelContainer
## Raporlar sekmesi (yalnızca arayüz): solda rapor listesi (yeniler üstte, okunmamışlar "●"),
## sağda seçili raporun ayrıntısı. Sayfa açılınca raporlar okundu sayılır; açılış anındaki
## "yeni" işaretleri sayfa açık kaldıkça görünür. Esc veya × önceki sekmeye döner.

const PAGE_ID := "reports"
const LIST_WIDTH := 400.0

var _selected_id: int = -1
## Sayfa açıldığında okunmamış olan raporların kimlikleri.
var _fresh: Dictionary[int, bool] = {}
var _list := VBoxContainer.new()
var _detail := VBoxContainer.new()
var _empty := Label.new()
var _body := HBoxContainer.new()


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(_on_view_changed)
	EventBus.reports_changed.connect(_refresh)
	EventBus.state_loaded.connect(_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		EventBus.view_requested.emit("")


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "Raporlar"
	title.theme_type_variation = &"TitleLabel"
	var subtitle := Label.new()
	subtitle.text = "Keşif ve yağma sonuçları. Yeniler üstte."
	subtitle.theme_type_variation = &"MutedLabel"
	titles.add_child(title)
	titles.add_child(subtitle)
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(func() -> void: EventBus.view_requested.emit(""))
	header.add_child(titles)
	header.add_child(close)
	column.add_child(header)
	column.add_child(HSeparator.new())

	_empty.theme_type_variation = &"MutedLabel"
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.text = "Henüz rapor yok. Keşifçi gönderdiğinde ya da yağmaya çıktığında raporlar burada birikir."
	column.add_child(_empty)

	_body.add_theme_constant_override("separation", 16)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.add_theme_constant_override("separation", 4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_body.add_child(scroll)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail.add_theme_constant_override("separation", 10)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(_detail)
	_body.add_child(detail_scroll)
	column.add_child(_body)


func _on_view_changed(view_id: String) -> void:
	var was_visible := visible
	visible = view_id == PAGE_ID
	if visible and not was_visible and GameState.is_running():
		_fresh.clear()
		for report in GameState.data.reports:
			if not report.get("read", false):
				_fresh[int(report["id"])] = true
		_selected_id = int(GameState.data.reports[0]["id"]) if not GameState.data.reports.is_empty() else -1
		GameState.request_mark_reports_read()
	_refresh()


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	var db := GameState.db
	var reports := GameState.data.reports
	_empty.visible = reports.is_empty()
	_body.visible = not reports.is_empty()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var selected: Dictionary = {}
	for report in reports:
		var id := int(report["id"])
		if id == _selected_id:
			selected = report
		var button := Button.new()
		button.theme_type_variation = &"TabButton"
		button.toggle_mode = true
		button.button_pressed = id == _selected_id
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.text = "%s%s  ·  %s  ·  %s" % ["● " if _fresh.has(id) else "", _outcome(report),
				UiText.report_title(db, report), UiText.clock(float(report["time"]))]
		button.tooltip_text = UiText.report_title(db, report)
		button.pressed.connect(func() -> void:
			_selected_id = id
			_refresh())
		_list.add_child(button)
	if selected.is_empty() and not reports.is_empty():
		selected = reports[0]
		_selected_id = int(selected["id"])
	_show_detail(db, selected)


func _show_detail(db: GameDb, report: Dictionary) -> void:
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	if report.is_empty():
		return
	var eyebrow := Label.new()
	eyebrow.theme_type_variation = &"EyebrowLabel"
	eyebrow.text = "%s  ·  %s  ·  %s" % [UiText.upper_tr(_outcome(report)), UiText.clock(float(report["time"])),
			UiText.ago(float(report["time"]), GameClock.now())]
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text = UiText.report_title(db, report)
	_detail.add_child(eyebrow)
	_detail.add_child(title)
	var hero_line := UiText.hero_report_line(report)
	if not hero_line.is_empty():
		var hero_label := Label.new()
		hero_label.text = "KAHRAMAN"
		hero_label.theme_type_variation = &"EyebrowLabel"
		var hero_text := Label.new()
		hero_text.text = hero_line
		hero_text.theme_type_variation = &"DangerLabel" if report["hero"].get("died", false) else &"SuccessLabel"
		_detail.add_child(hero_label)
		_detail.add_child(hero_text)

	match str(report.get("kind", "")):
		Expeditions.REPORT_SCOUT:
			_add_troop_table(db, "GÖNDERİLEN", report.get("sent", {}), {})
			_add_troop_table(db, "HEDEFTE GÖRÜLEN", report.get("defenders", {}), {})
			_add_resources(db, "GÖRÜLEN GANİMET", report.get("stash", {}))
		Expeditions.REPORT_ADVENTURE:
			_add_resources(db, "ÖDÜL", report.get("loot", {}))
		Expeditions.REPORT_REBELLION:
			_add_note("Beylik isyan etti: haraç kesildi, yeniden rakibin. Tekrar tabi etmek için savunmasını kır.", &"DangerLabel")
		Expeditions.REPORT_DEFENSE:
			var attacker_name := str(report.get("site_name", ""))
			_add_troop_table(db, "SALDIRAN: %s" % (UiText.upper_tr(attacker_name) if not attacker_name.is_empty() else "EŞKIYALAR"),
					report.get("sent", {}), report.get("lost", {}))
			_add_troop_table(db, "SAVUNAN: KÖYÜN", report.get("defenders", {}), report.get("defender_losses", {}),
					report.get("healed", {}))
			_add_resources(db, "ÇALINAN", report.get("loot", {}))
			_add_power(report)
		_:
			var conquest_note := UiText.conquest_note(report)
			if not conquest_note.is_empty():
				var conquered := str(report["conquest"].get("result", "")) == "conquered"
				var warn := str(report["conquest"].get("result", "")) in ["no_slot", "no_conqueror"]
				_add_note(conquest_note, &"SuccessLabel" if conquered else (&"WarningLabel" if warn else &""))
			match str(report.get("vassal", "")):
				"vassal":
					_add_note("Beylik sana tabi oldu: haraç ödeyecek, saldırmayacak.", &"SuccessLabel")
				"no_slot":
					_add_note("Tabi etmek için boş hakkın yoktu (Konak her 3 seviyede 1 hak verir).", &"WarningLabel")
			_add_troop_table(db, "SALDIRAN: SEN", report.get("sent", {}), report.get("lost", {}), report.get("healed", {}))
			_add_troop_table(db, "SAVUNAN", report.get("defenders", {}), report.get("defender_losses", {}))
			_add_resources(db, "GANİMET", report.get("loot", {}))
			_add_power(report)


## `healed` boş değilse (Hamam) dördüncü sütun "İyileşen" eklenir.
func _add_troop_table(db: GameDb, heading: String, troops: Dictionary, losses: Dictionary,
		healed: Dictionary = {}) -> void:
	var label := Label.new()
	label.text = heading
	label.theme_type_variation = &"EyebrowLabel"
	_detail.add_child(label)
	var rows: Array[String] = []
	for unit_id: Variant in troops:
		if int(troops[unit_id]) > 0 and db.units.has(str(unit_id)):
			rows.append(str(unit_id))
	if rows.is_empty():
		var none := Label.new()
		none.text = "Birlik yok"
		none.theme_type_variation = &"MutedLabel"
		_detail.add_child(none)
		return
	var grid := GridContainer.new()
	var show_healed := not healed.is_empty()
	grid.columns = 4 if show_healed else 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	var heads: Array[String] = ["Birlik", "Sayı", "Kayıp"]
	if show_healed:
		heads.append("İyileşen")
	for text: String in heads:
		var head := Label.new()
		head.text = text
		head.theme_type_variation = &"MutedLabel"
		grid.add_child(head)
	for unit_id in rows:
		var name_label := Label.new()
		name_label.text = db.units[unit_id].name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var count := Label.new()
		count.text = UiText.number(int(troops[unit_id]))
		var loss := Label.new()
		var lost := int(losses.get(unit_id, 0))
		loss.text = UiText.number(lost)
		loss.theme_type_variation = &"DangerLabel" if lost > 0 else &"MutedLabel"
		grid.add_child(name_label)
		grid.add_child(count)
		grid.add_child(loss)
		if show_healed:
			var heal := Label.new()
			var n := int(healed.get(unit_id, 0))
			heal.text = UiText.number(n)
			heal.theme_type_variation = &"SuccessLabel" if n > 0 else &"MutedLabel"
			grid.add_child(heal)
	_detail.add_child(grid)


func _add_resources(db: GameDb, heading: String, amounts: Dictionary) -> void:
	var total := 0
	var clean: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		clean[res_id] = int(amounts.get(res_id, 0))
		total += clean[res_id]
	if total <= 0:
		return
	var label := Label.new()
	label.text = "%s (%s)" % [heading, UiText.number(total)]
	label.theme_type_variation = &"EyebrowLabel"
	_detail.add_child(label)
	var chips := CostChips.new()
	_detail.add_child(chips)
	chips.show_cost(db, clean)


func _add_power(report: Dictionary) -> void:
	var power := Label.new()
	power.theme_type_variation = &"MutedLabel"
	power.text = "Saldırı gücü %s  ·  Savunma gücü %s" % [UiText.number(float(report.get("attack", 0))),
			UiText.number(float(report.get("defense", 0)))]
	var points: Dictionary = report.get("points", {})
	for key: String in points:
		if float(points[key]) > 0.0:
			power.text += "  ·  +%s %s puanı" % [UiText.decimal(float(points[key])), "saldırı" if key == "attack" else "savunma"]
	_detail.add_child(power)


func _add_note(text: String, variation: StringName) -> void:
	var note := Label.new()
	note.text = text
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.theme_type_variation = variation
	_detail.add_child(note)


static func _outcome(report: Dictionary) -> String:
	if report.get("kind") == Expeditions.REPORT_REBELLION:
		return "İsyan"
	if report.get("kind") == Expeditions.REPORT_SCOUT:
		return "Keşif"
	if report.get("kind") == Expeditions.REPORT_DEFENSE:
		return "Savunma" if report.get("win", false) else "Baskın"
	if report.get("kind") == Expeditions.REPORT_ADVENTURE:
		return "Macera" if report.get("win", false) else "Kahraman düştü"
	return "Zafer" if report.get("win", false) else "Yenilgi"
