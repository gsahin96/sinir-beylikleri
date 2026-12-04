extends PanelContainer
## Sıralama sayfası (üst çubuktaki unvan/ZP düğmesiyle açılır; tur bitince kendiliğinden): turun kalan süresi
## veya sonucu, dört sıralama (ZP, nüfus, saldırı, savunma; sen + rakip beylikler) ve oyuncunun yerleri, kısa
## kural özeti ve unvanlar (şartlar, köy hakkı, açtıkları, sıradakine ilerleme). Yalnızca okur.

const PAGE_ID := "standings"
const CATEGORY_NAMES := {"vp": "ZP", "population": "Nüfus", "attack": "Saldırı", "defense": "Savunma"}
## Özet satırında kategori adı bulunma ekiyle.
const CATEGORY_LOCATIVE := {"vp": "ZP'de", "population": "nüfusta", "attack": "saldırıda", "defense": "savunmada"}

var _status := Label.new()
var _result := Label.new()
var _summary := Label.new()
var _sort_key := "vp"
var _category_buttons: Dictionary[String, Button] = {}
var _grid := GridContainer.new()
var _titles := GridContainer.new()
var _title_progress := Label.new()


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(func(view_id: String) -> void:
		visible = view_id == PAGE_ID
		_refresh())
	EventBus.state_loaded.connect(_refresh)
	EventBus.round_ended.connect(_refresh)
	EventBus.title_changed.connect(_refresh)
	EventBus.simulation_advanced.connect(func(_now: float) -> void:
		if visible:
			_refresh())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		EventBus.view_requested.emit("")


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "Sıralama"
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.pressed.connect(func() -> void: EventBus.view_requested.emit(""))
	header.add_child(title)
	header.add_child(close)
	column.add_child(header)
	_status.theme_type_variation = &"MutedLabel"
	column.add_child(_status)
	column.add_child(HSeparator.new())
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.visible = false
	column.add_child(_result)
	var categories := HBoxContainer.new()
	categories.add_theme_constant_override("separation", 8)
	for key in Victory.RANK_KEYS:
		var button := Button.new()
		button.text = CATEGORY_NAMES[key]
		button.toggle_mode = true
		button.theme_type_variation = &"TabButton"
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void:
			_sort_key = key
			_refresh())
		categories.add_child(button)
		_category_buttons[key] = button
	column.add_child(categories)
	column.add_child(_summary)
	_grid.columns = 8
	_grid.add_theme_constant_override("h_separation", 28)
	_grid.add_theme_constant_override("v_separation", 8)
	column.add_child(_grid)
	column.add_child(HSeparator.new())
	var rules := Label.new()
	rules.text = "Haritadaki her rakip beylik bir bölgenin merkezidir. Merkezi tutan her gün ZP biriktirir; ZP merkezde " \
			+ "durur. Bir beyliği Subaşı ile fethedersen birikmiş ZP'siyle birlikte senin olur. Tabi beylik ZP'sini " \
			+ "kendine biriktirmeye devam eder. Başkentin ve kurduğun köyler ZP vermez. Tur bitince en çok ZP'si olan kazanır. " \
			+ "Saldırı ve savunma puanı savaşta öldürülen düşmanlardan gelir; beyliklerin nüfusu, fethedilince dönüşecekleri köyün nüfusudur."
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.theme_type_variation = &"MutedLabel"
	column.add_child(rules)
	column.add_child(HSeparator.new())
	var titles_title := Label.new()
	titles_title.text = "UNVANLAR"
	titles_title.theme_type_variation = &"EyebrowLabel"
	column.add_child(titles_title)
	_title_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title_progress)
	_titles.columns = 4
	_titles.add_theme_constant_override("h_separation", 28)
	_titles.add_theme_constant_override("v_separation", 8)
	column.add_child(_titles)


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var rows: Array[Dictionary] = s.round_result.duplicate() if s.round_over else Victory.standings(db, s)
	var won_rows := rows.duplicate()   # kazanan her zaman ZP'ye göre
	Victory.sort_standings(rows, _sort_key)
	for key in _category_buttons:
		_category_buttons[key].set_pressed_no_signal(key == _sort_key)
	var places: PackedStringArray = []
	for key in Victory.RANK_KEYS:
		places.append("%s %d." % [CATEGORY_LOCATIVE[key], Victory.player_rank(rows, key)])
	_summary.text = "Yerin: %s" % ", ".join(places)
	if s.round_over:
		_status.text = "Tur bitti (%s oyun günü)." % UiText.number(roundi(db.victory.round_days))
		_result.visible = true
		var won := Victory.player_won(s)
		_result.text = "Kazandın! En çok Zafer Puanı senin." if won \
				else "Turu %s kazandı." % str(won_rows[0]["name"]) if not won_rows.is_empty() else "Tur bitti."
		_result.theme_type_variation = &"SuccessLabel" if won else &"WarningLabel"
	else:
		_result.visible = false
		_status.text = "Tur: %s kaldı (%s / %s oyun günü)" % [UiText.duration(
				Victory.days_left(db, s) * Victory.SECONDS_PER_DAY / maxf(s.speed, 0.001)),
				UiText.number(floori(s.round_elapsed_days)), UiText.number(roundi(db.victory.round_days))]
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for heading: String in ["", "Beylik", "ZP", "Günde", "Nüfus", "Saldırı", "Savunma", "Bölge"]:
		_cell(_grid, heading, &"EyebrowLabel")
	for i in rows.size():
		var row: Dictionary = rows[i]
		var mine: bool = row["kind"] == Victory.HOLDER_PLAYER
		var variation := &"AccentLabel" if mine else &""
		_cell(_grid, "%d." % (i + 1), variation)
		_cell(_grid, "Sen · %s" % row["name"] if mine else str(row["name"]), variation)
		_cell(_grid, UiText.number(floori(float(row.get("vp", 0.0)))), variation)
		_cell(_grid, "+%s" % UiText.decimal(float(row.get("vp_per_day", 0.0))), variation)
		_cell(_grid, UiText.number(int(row.get("population", 0))), variation)
		_cell(_grid, UiText.number(floori(float(row.get("attack", 0.0)))), variation)
		_cell(_grid, UiText.number(floori(float(row.get("defense", 0.0)))), variation)
		_cell(_grid, str(int(row.get("regions", 0))), variation)
	_refresh_titles(db, s)


## Unvan tablosu: unvan, şartlar, köy hakkı, açtıkları; alınanlar yeşil, şu anki vurgulu.
func _refresh_titles(db: GameDb, s: GameStateData) -> void:
	var population := Titles.total_population(db, s)
	var regions := Titles.regions_held(s)
	var next := Titles.next(db, s)
	if next.is_empty():
		_title_progress.text = "En yüksek unvandasın: %s." % Titles.current(db, s)["name"]
	else:
		var need: PackedStringArray = ["nüfus %s / %s" % [UiText.number(population), UiText.number(int(next["min_population"]))]]
		if int(next["min_regions"]) > 0:
			need.append("bölge %d / %d" % [regions, int(next["min_regions"])])
		_title_progress.text = "Unvanın %s. Sıradaki %s: %s." % [Titles.current(db, s)["name"], next["name"], ", ".join(need)]
	for child in _titles.get_children():
		_titles.remove_child(child)
		child.queue_free()
	for heading: String in ["Unvan", "Şart", "Köy hakkı", "Açtıkları"]:
		_cell(_titles, heading, &"EyebrowLabel")
	for rank in db.titles.titles.size():
		var title: Dictionary = db.titles.titles[rank]
		var variation := &"AccentLabel" if rank == s.title_rank else (&"SuccessLabel" if rank < s.title_rank else &"")
		var needs: PackedStringArray = []
		if int(title["min_population"]) > 0:
			needs.append("nüfus %s" % UiText.number(int(title["min_population"])))
		if int(title["min_regions"]) > 0:
			needs.append("%d bölge" % int(title["min_regions"]))
		var unlocks: PackedStringArray = []
		for unit_id in db.unit_ids:
			if db.units[unit_id].requires_title == title["id"]:
				unlocks.append(db.units[unit_id].name)
		for building_id in db.building_ids:
			if db.buildings[building_id].requires_title == title["id"]:
				unlocks.append(db.buildings[building_id].name)
		_cell(_titles, ("✓ " if rank <= s.title_rank else "") + str(title["name"]), variation)
		_cell(_titles, ", ".join(needs) if not needs.is_empty() else "başlangıç", variation)
		_cell(_titles, str(int(title["village_slots"])), variation)
		_cell(_titles, ", ".join(unlocks) if not unlocks.is_empty() else "—", variation)


func _cell(grid: GridContainer, text: String, variation: StringName) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	grid.add_child(label)
