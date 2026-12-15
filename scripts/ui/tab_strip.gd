extends HBoxContainer
## Sekmeler: Araziler, Köy, Harita, Ordu, Kahraman, Raporlar, Görevler, İstatistikler, Beylik (kısayol 1–9).
## Sekmeye basmak EventBus.view_requested gönderir; basılı sekme view_changed ile güncellenir.
## Henüz hazır olmayan sekmeler geleceği fazı ipucunda gösterir.

## [görünüm kimliği, ad, gelecek faz (0 = hazır)]
const TABS: Array = [
	["fields", "Araziler", 0],
	["village", "Köy", 0],
	["map", "Harita", 0],
	["army", "Ordu", 0],
	["hero", "Kahraman", 0],
	["reports", "Raporlar", 0],
	["quests", "Görevler", 0],
	["standings", "İstatistikler", 0],
	["realm", "Beylik", 0],
]

## Sekme simgeleri: görünüm kimliği → visuals.json › icons'taki "tab_<ad>".
const TAB_ICONS := {"fields": "fields", "village": "village", "map": "map", "army": "army", "hero": "hero",
		"reports": "reports",
		"quests": "quests", "standings": "stats", "realm": "realm"}
const ICON_SIZE := 24

var _buttons: Dictionary[String, Button] = {}
var _names: Dictionary[String, String] = {}


## Rozetlerin en sık yenilenme aralığı (ms).
const BADGE_INTERVAL_MS := 1000
var _last_badge_ms := 0
var _badges_queued := false


func _ready() -> void:
	var group := ButtonGroup.new()
	for i in TABS.size():
		var tab: Array = TABS[i]
		var view_id: String = tab[0]
		var tab_name: String = tab[1]
		var phase: int = tab[2]
		var button := Button.new()
		button.text = "%d  %s" % [i + 1, tab_name]
		button.theme_type_variation = &"TabButton"
		button.icon = Icons.texture(GameData.db, "tab_" + TAB_ICONS.get(view_id, view_id), ICON_SIZE) \
				if GameData.is_valid() else null
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.disabled = phase > 0
		if phase > 0:
			button.tooltip_text = "%s sekmesi Faz %d%s gelecek." % [tab_name, phase, UiText.locative_suffix(phase)]
		else:
			button.tooltip_text = "%s (%d)" % [tab_name, i + 1]
		button.pressed.connect(func() -> void: EventBus.view_requested.emit(view_id))
		add_child(button)
		_buttons[view_id] = button
		_names[view_id] = "%d  %s" % [i + 1, tab_name]
	EventBus.view_changed.connect(_on_view_changed)
	for sig: Signal in [EventBus.reports_changed, EventBus.state_loaded, EventBus.quests_changed,
			EventBus.troops_changed, EventBus.moves_changed, EventBus.sites_changed, EventBus.hero_changed,
			EventBus.research_changed, EventBus.governor_changed, EventBus.adventures_changed,
			EventBus.villages_changed, EventBus.title_changed]:
		sig.connect(_queue_badges)
	# Görev koşullarının bir kısmı (sayaçlar, işaretler) ayrı sinyalle gelmez: rozetler en geç saniyede bir yenilenir.
	EventBus.simulation_advanced.connect(func(_now: float) -> void:
		var tick := Time.get_ticks_msec()
		if tick - _last_badge_ms >= BADGE_INTERVAL_MS:
			_refresh_badges())
	EventBus.building_level_changed.connect(func(_id: String, _level: int) -> void: _queue_badges())
	EventBus.field_level_changed.connect(func(_index: int, _level: int) -> void: _queue_badges())


## Aynı karede gelen sinyaller (sunucu görüntüsü bir kerede birçoğunu yayınlar) tek yenilemede toplanır. Kaynaklar
## rozetleri etkilemez; onlar saniyede bir yenilemeye kalır (önceden her simülasyon adımında yenileniyordu).
func _queue_badges() -> void:
	if _badges_queued:
		return
	_badges_queued = true
	_refresh_badges.call_deferred()


## Rozetler: Raporlar'da okunmamış rapor, Görevler'de alınmayı bekleyen ödül sayısı, Kahraman'da dağıtılmamış
## puanlar.
func _refresh_badges() -> void:
	_badges_queued = false
	if not GameState.is_running():
		return
	_last_badge_ms = Time.get_ticks_msec()
	var points := Hero.free_points(GameState.db, GameState.data)
	_buttons["hero"].text = _names["hero"] + ("  (%d)" % points if points > 0 else "")
	_buttons["hero"].tooltip_text = "Kahramanın dağıtılmamış %d puanı var" % points if points > 0 else "Kahraman (5)"
	var unread := Expeditions.unread_count(GameState.data)
	_buttons["reports"].text = _names["reports"] + ("  (%d)" % unread if unread > 0 else "")
	var claimable := Quests.claimable_count(GameState.db, GameState.data)
	_buttons["quests"].text = _names["quests"] + ("  (%d)" % claimable if claimable > 0 else "")


func _on_view_changed(view_id: String) -> void:
	# set_pressed_no_signal düğme grubunu güncellemez; her sekme açıkça ayarlanır.
	for id: String in _buttons:
		_buttons[id].set_pressed_no_signal(id == view_id)


func _unhandled_input(event: InputEvent) -> void:
	for i in TABS.size():
		if event.is_action_pressed("tab_%d" % (i + 1)):
			get_viewport().set_input_as_handled()
			var button := _buttons[TABS[i][0]]
			if button.disabled:
				EventBus.notification_posted.emit(button.tooltip_text, "info")
			else:
				EventBus.view_requested.emit(TABS[i][0])
			return
