class_name UnitCard
extends PanelContainer
## Ordu sayfasındaki birlik kartı: ad, durum (köyde / kilitli), açıklama, özellikler
## (saldırı ve savunma Silahhane donanımıyla yükseltilmiş halde), donanım seviyesi,
## eğitimdeki adet veya gereksinim ve "…'da eğit" düğmesi (eğitim binasını Köy'de seçer). Solda portre
## (visuals.json › portraits).

const PORTRAIT_SIZE := 112

signal train_pressed(unit_id: String)

var unit_id: String = ""

var _status := Label.new()
var _stats := GridContainer.new()
var _stat_values: Dictionary[String, Label] = {}
var _footer := Label.new()
var _button := Button.new()


func setup(db: GameDb, p_unit_id: String) -> void:
	unit_id = p_unit_id
	var unit := db.units[unit_id]
	theme_type_variation = &"CardPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(Portraits.rect(db, unit_id, PORTRAIT_SIZE))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = unit.name
	title.theme_type_variation = &"ValueLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var details := LinkButton.new()
	details.text = "Ayrıntı"
	details.tooltip_text = "Genel bakışta aç"
	details.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	details.focus_mode = Control.FOCUS_NONE
	details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details.pressed.connect(func() -> void: EventBus.overview_requested.emit("unit", unit_id))
	header.add_child(details)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(12, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(gap)
	header.add_child(_status)
	column.add_child(header)

	var description := Label.new()
	description.text = unit.description
	description.theme_type_variation = &"MutedLabel"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(description)

	_stats.columns = 4
	_stats.add_theme_constant_override("h_separation", 14)
	_stats.add_theme_constant_override("v_separation", 4)
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key: String in ["Saldırı", "Savunma", "Hız", "Taşıma", "Tüketim", "Eğitim", "Donanım"]:
		var label := Label.new()
		label.text = key
		label.theme_type_variation = &"MutedLabel"
		var value := Label.new()
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stats.add_child(label)
		_stats.add_child(value)
		_stat_values[key] = value
	column.add_child(_stats)

	var footer_row := HBoxContainer.new()
	footer_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_button.theme_type_variation = &"GhostButton"
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(func() -> void: train_pressed.emit(unit_id))
	footer_row.add_child(_footer)
	footer_row.add_child(_button)
	column.add_child(footer_row)


func refresh(db: GameDb, s: GameStateData) -> void:
	var unit := db.units[unit_id]
	var queued := Training.queued_count(s, unit_id)
	if Training.is_unlocked(db, s, unit_id):
		_status.text = "Köyde %s" % UiText.number(s.troops.get(unit_id, 0))
		_status.theme_type_variation = &"AccentLabel"
		_footer.text = "Eğitimde %d" % queued if queued > 0 else ""
		_footer.theme_type_variation = &"MutedLabel"
	else:
		_status.text = "Kilitli"
		_status.theme_type_variation = &"MutedLabel"
		_footer.text = "Gerekli: %s" % UiText.unit_lock_text(db, s, unit_id)
		_footer.theme_type_variation = &"DangerLabel"

	var factor := Research.stat_factor(db, s, unit_id)
	_stat_values["Saldırı"].text = UiText.decimal(unit.attack * factor)
	_stat_values["Savunma"].text = "%s / %s" % [UiText.decimal(unit.defense_infantry * factor),
			UiText.decimal(unit.defense_cavalry * factor)]
	_stat_values["Savunma"].tooltip_text = "Piyadeye / atlıya karşı"
	var level := Research.level(s, unit_id)
	_stat_values["Donanım"].text = "%d / %d%s" % [level, Research.max_level(db),
			"  (+%%%d)" % roundi((factor - 1.0) * 100.0) if level > 0 else ""]
	for key: String in ["Saldırı", "Savunma", "Donanım"]:
		_stat_values[key].theme_type_variation = &"SuccessLabel" if level > 0 else &""
	_stat_values["Hız"].text = "%s kare/sa%s" % [UiText.number(unit.speed), "  ·  atlı" if unit.cavalry else ""]
	_stat_values["Taşıma"].text = "keşifçi" if unit.scout else UiText.number(unit.carry)
	_stat_values["Tüketim"].text = "%s/sa" % UiText.decimal(Economy.unit_upkeep(db, s, unit_id) * s.speed)
	_stat_values["Eğitim"].text = "%s / birlik" % UiText.duration(Training.unit_time(db, s, unit_id))

	var building_id := Training.training_building(db, unit_id)
	_button.visible = not building_id.is_empty()
	if _button.visible:
		_button.text = "%s eğit" % UiText.with_locative(db.buildings[building_id].name)
