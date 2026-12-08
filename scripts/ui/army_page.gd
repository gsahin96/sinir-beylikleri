extends PanelContainer
## Ordu sekmesi (yalnızca arayüz): üstte Kahraman sekmesine bağlantı (kahraman kartı ve envanter orada, HeroPage),
## altında her birlik için kart (özellikler, köydeki/eğitimdeki adet,
## kilit) ve ordu özeti. Eğitim burada değil, eğitim binası (Kışla) seçilince seçim panelinden
## yapılır; karttaki düğme Köy'e geçip o binayı seçer. Esc veya × önceki sekmeye döner.

const PAGE_ID := "army"
const CARD_COLUMNS := 2

## Kaydırılan alanın yüksekliği (piksel; sayfa başlığı ve özetle birlikte 1080'e sığar).
const SCROLL_HEIGHT := 740

var _cards: Array[UnitCard] = []
## Kartların kurulduğu medeniyet (yeni oyunda medeniyet değişirse kartlar yeniden kurulur).
var _cards_civ: String = ""
var _grid := GridContainer.new()
var _summary := Label.new()


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(_on_view_changed)
	EventBus.state_loaded.connect(_refresh)
	EventBus.troops_changed.connect(_refresh)
	EventBus.training_changed.connect(_refresh)
	EventBus.research_changed.connect(_refresh)
	EventBus.hero_changed.connect(_refresh)
	EventBus.moves_changed.connect(_refresh)
	EventBus.building_level_changed.connect(func(_building_id: String, _level: int) -> void: _refresh())
	EventBus.game_speed_changed.connect(func(_speed: int) -> void: _refresh())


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
	title.text = "Ordu"
	title.theme_type_variation = &"TitleLabel"
	var subtitle := Label.new()
	subtitle.theme_type_variation = &"MutedLabel"
	titles.add_child(title)
	titles.add_child(subtitle)
	subtitle.text = "Köydeki birlikler ve özellikleri. Eğitim için eğitim binasını seç."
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
	# Birlik kartları (portreli) 1080 piksele sığmaz: kaydırılır.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, SCROLL_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(content)
	column.add_child(scroll)
	var hero_link := Button.new()
	hero_link.text = "Kahraman, teçhizat ve çanta → Kahraman sekmesi (5)"
	hero_link.theme_type_variation = &"GhostButton"
	hero_link.focus_mode = Control.FOCUS_NONE
	hero_link.icon = Icons.texture(GameData.db, "unit_hero", 48)
	hero_link.expand_icon = true
	hero_link.add_theme_constant_override("icon_max_width", 24)
	hero_link.alignment = HORIZONTAL_ALIGNMENT_LEFT
	hero_link.pressed.connect(func() -> void: EventBus.view_requested.emit(HeroPage.PAGE_ID))
	content.add_child(hero_link)

	_grid.columns = CARD_COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_grid)

	column.add_child(HSeparator.new())
	_summary.theme_type_variation = &"MutedLabel"
	column.add_child(_summary)


func _on_view_changed(view_id: String) -> void:
	visible = view_id == PAGE_ID
	_refresh()


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	if _cards_civ != s.civilization:
		for card in _cards:
			card.queue_free()
		_cards.clear()
		_cards_civ = s.civilization
	if _cards.is_empty():
		for unit_id in Civilizations.units(db, s):
			var card := UnitCard.new()
			card.setup(db, unit_id)
			card.train_pressed.connect(_on_train_pressed)
			_grid.add_child(card)
			_cards.append(card)
	for card in _cards:
		card.refresh(db, s)
	var total := 0
	for unit_id: String in s.troops:
		total += s.troops[unit_id]
	var in_training := 0
	for batch in s.training_queue:
		in_training += batch.remaining
	_summary.text = "Köyde toplam %s birlik%s  ·  Ordu tüketimi %s %s" % [
			UiText.number(total), ", eğitimde %d" % in_training if in_training > 0 else "",
			UiText.rate(-Economy.army_upkeep(db, s) * s.speed),
			db.resources[db.balance.upkeep_resource].name.to_lower()]


## Karttaki "…'da eğit": Köy'e geç ve eğitim binasını seç.
func _on_train_pressed(unit_id: String) -> void:
	var building_id := Training.training_building(GameState.db, unit_id)
	EventBus.view_requested.emit("village")
	EventBus.selection_requested.emit("building", building_id)
