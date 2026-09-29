extends PanelContainer
## Üst çubuk: oyun ve köy adı, dört kaynak (miktar / kapasite, doluluk, saatlik net),
## nüfus, oyun hızı seçimi ve ayarlar düğmesi.

var _displays: Array[ResourceDisplay] = []

@onready var _village_name: Label = %VillageName
@onready var _resources_row: HBoxContainer = %Resources
@onready var _population: Label = %Population
@onready var _speed: OptionButton = %Speed
@onready var _settings: Button = %Settings


func _ready() -> void:
	_speed.focus_mode = Control.FOCUS_NONE
	_speed.item_selected.connect(_on_speed_selected)
	_settings.focus_mode = Control.FOCUS_NONE
	_settings.tooltip_text = "Köy adı, oyun hızı, baskınlar, yeni oyun"
	_settings.pressed.connect(func() -> void: EventBus.view_requested.emit("settings"))
	EventBus.state_loaded.connect(_rebuild)
	EventBus.resources_changed.connect(_refresh)
	EventBus.game_speed_changed.connect(func(_speed_value: int) -> void: _refresh_speed())
	if GameState.is_running():
		_rebuild()


func _rebuild() -> void:
	var db := GameState.db
	if _displays.is_empty():
		for res_id in db.resource_ids:
			var display := ResourceDisplay.new()
			display.setup(db.resources[res_id])
			_resources_row.add_child(display)
			_displays.append(display)
	_speed.clear()
	for option in db.balance.speed_options:
		_speed.add_item("Hız ×%d" % option, option)
	_refresh_speed()
	_refresh()


func _refresh() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var net := Economy.net_per_hour(db, s)
	_village_name.text = s.village_name
	for display in _displays:
		display.update_values(s.resources[display.resource_id], Economy.capacity(db, s, display.resource_id),
				net[display.resource_id])
	_population.text = "Nüfus %d" % Economy.population(db, s)
	_population.tooltip_text = "Saatlik tüketim: %s %s" % [
			UiText.number(Economy.upkeep_per_hour(db, s)), db.resources[db.balance.upkeep_resource].name]


func _refresh_speed() -> void:
	if GameState.is_running():
		_speed.select(_speed.get_item_index(GameState.data.speed))


func _on_speed_selected(index: int) -> void:
	if not GameState.request_set_speed(_speed.get_item_id(index)):
		_refresh_speed()
