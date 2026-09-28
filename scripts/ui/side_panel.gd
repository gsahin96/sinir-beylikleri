extends PanelContainer
## Sağ kenar paneli: inşaat kuyrukları (geri sayım, ilerleme, iptal).
## Faz 3'te kışla eğitim kuyruğu ve köydeki ordu, Faz 4'te yoldaki seferler eklenecek.

var _cards: Dictionary[String, QueueCard] = {}


func _ready() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	var title := Label.new()
	title.text = "İNŞAAT"
	title.theme_type_variation = &"EyebrowLabel"
	column.add_child(title)

	for slot in GameStateData.SLOTS:
		var card := QueueCard.new()
		card.setup(slot, "Arazi" if slot == GameStateData.SLOT_FIELD else "Köy")
		card.cancel_pressed.connect(func(card_slot: String) -> void: GameState.request_cancel_construction(card_slot))
		column.add_child(card)
		_cards[slot] = card

	EventBus.state_loaded.connect(_refresh)
	EventBus.construction_changed.connect(_refresh)
	EventBus.simulation_advanced.connect(_on_tick)
	if GameState.is_running():
		_refresh()


func _refresh() -> void:
	if not GameState.is_running():
		return
	var now := GameClock.now()
	for slot: String in _cards:
		var job := GameState.data.job_in(slot)
		_cards[slot].show_job(job, UiText.job_target_name(GameState.db, job) if job != null else "", now)


func _on_tick(now: float) -> void:
	for slot: String in _cards:
		_cards[slot].update_time(now)
