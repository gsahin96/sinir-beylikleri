extends PanelContainer
## Üst çubuk: oyun ve köy adı, dört kaynak (miktar / kapasite, doluluk, saatlik net),
## nüfus, oyun hızı seçimi ve ayarlar düğmesi. Birden çok köy varsa köy adının yerine köy seçici
## (ad + koordinat); PageUp / PageDown ile köyler arasında geçilir. Zafer Puanı düğmesi (ZP, günlük kazanç,
## turun kalanı) Zafer Puanı sayfasını açar. "Durdur" / "Devam et" (tek oyunculuda ve çevrimiçi kurucuda; bkz. Pause) ve
## "Anasayfa" (açılış ekranına döner: kayıtlı oyunlar, yeni oyun, çevrimiçi) ayarların yanında; durdurulmuşken altta
## PauseBanner.

## Üst çubuk simgeleri (piksel).
const ICON_SIZE := 22

var _displays: Array[ResourceDisplay] = []
var _village_select := OptionButton.new()
var _vp := Button.new()
var _pause := Button.new()
var _home := Button.new()
var _pause_banner := PauseBanner.new()
## Oyun saati (SkyFx.hour_of_day; gök efektleri kapalıyken gizli).
var _clock := Button.new()
## Hazine (altın; Görkem 2026-12-15): simge ve miktar, ipucunda saatlik gelir.
var _gold := Button.new()
## Sürü (Görkem 2026-12-16; Livestock): köyün toplam hayvanı, ipucunda koyun/sığır/at dökümü; tıklayınca Ağıl.
var _herd := Button.new()
## Nüfus uçan simgeleri (FxLayer, Görkem 2026-12-14): simgeler yoldayken artış bekletilir, vardıkça sayılır.
const POPULATION_GROUP := &"population_display"
const PULSE_SCALE := 1.45
const PULSE_TIME := 0.22
var _population_icon: Control
var _pop_pending := 0.0
var _pop_held := 0
var _pop_pulse: Tween

@onready var _village_name: Label = %VillageName
@onready var _resources_row: HBoxContainer = %Resources
@onready var _population: Label = %Population
@onready var _speed: OptionButton = %Speed
@onready var _settings: Button = %Settings


func _ready() -> void:
	_speed.focus_mode = Control.FOCUS_NONE
	_speed.item_selected.connect(_on_speed_selected)
	# Hız ve durdurma Ayarlar'da (Görkem, 2026-12-15: "üst menü çok kalabalık"); durunca şeritte "Devam et" var.
	_speed.visible = false
	_settings.focus_mode = Control.FOCUS_NONE
	_settings.tooltip_text = "Köy adı, oyun hızı, oyunu durdurma, baskınlar, yeni oyun"
	_settings.pressed.connect(func() -> void: EventBus.view_requested.emit("settings"))
	for button: Button in [_home]:
		button.focus_mode = Control.FOCUS_NONE
		button.theme_type_variation = &"GhostButton"
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_settings.add_sibling(button)
		_settings.get_parent().move_child(button, _settings.get_index())
	_home.text = "Anasayfa"
	_home.tooltip_text = "Anasayfaya dön: kayıtlı oyunlar, yeni oyun, çevrimiçi oyna"
	_home.pressed.connect(func() -> void: EventBus.home_requested.emit())
	_pause.pressed.connect(func() -> void:
		if GameState.is_paused():
			GameState.request_resume()
		else:
			GameState.request_pause())
	EventBus.pause_changed.connect(func(_paused: bool) -> void: _refresh_pause())
	add_sibling.call_deferred(_pause_banner)   # üst çubuğun hemen altında
	_village_select.focus_mode = Control.FOCUS_NONE
	_village_select.tooltip_text = "Köylerin arasında geç (PageUp / PageDown)"
	_village_select.item_selected.connect(func(index: int) -> void:
		GameState.request_switch_village(_village_select.get_item_id(index)))
	_village_name.add_sibling(_village_select)
	_vp.focus_mode = Control.FOCUS_NONE
	_vp.theme_type_variation = &"GhostButton"
	_vp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vp.icon = Icons.texture(GameData.db, "vp", ICON_SIZE)
	_settings.icon = Icons.texture(GameData.db, "settings", ICON_SIZE)
	_vp.tooltip_text = "Unvanın ve Zafer Puanı (sıralama sayfasını açar): bölgesinde en yüksek nüfusa sahip olan her gün ZP kazanır, ZP köylerde birikir; tur bitince en çok ZP'si olan kazanır"
	_vp.pressed.connect(func() -> void: EventBus.view_requested.emit("standings"))
	# ZP düğmesiyle aynı çerçeve: koyu tahtada net okunur (Görkem, 2026-12-15: "ilkbahar ve saat net gözükmüyor").
	_clock.theme_type_variation = &"GhostButton"
	_clock.focus_mode = Control.FOCUS_NONE
	_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_clock.icon = Icons.texture(GameData.db, "time", ICON_SIZE)
	_clock.tooltip_text = "Oyun saati: sabah, öğle, akşam ve gece yalnızca görünüştür, kuralları değiştirmez"
	_speed.add_sibling(_clock)
	_speed.get_parent().move_child(_clock, _speed.get_index())
	_population.get_parent().add_child(_vp)
	_population.get_parent().move_child(_vp, _population.get_index())
	_gold.theme_type_variation = &"GhostButton"
	_gold.focus_mode = Control.FOCUS_NONE
	_gold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gold.icon = Icons.texture(GameData.db, Gold.ID, ICON_SIZE)
	_gold.pressed.connect(func() -> void: EventBus.view_requested.emit(BazaarPage.PAGE_ID))   # Görkem, 2026-12-18
	_population.get_parent().add_child(_gold)
	_population.get_parent().move_child(_gold, _vp.get_index())
	_herd.theme_type_variation = &"GhostButton"
	_herd.focus_mode = Control.FOCUS_NONE
	_herd.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_herd.icon = Icons.texture(GameData.db, "herd", ICON_SIZE)
	_herd.pressed.connect(func() -> void:
		var homes := GameData.db.buildings_with_effect("herd")
		if not homes.is_empty():
			EventBus.view_requested.emit("village")
			EventBus.selection_requested.emit("building", homes[homes.size() - 1].id))
	_population.get_parent().add_child(_herd)
	_population.get_parent().move_child(_herd, _gold.get_index())
	# Nüfus simgesi yazının hemen solunda (ZP düğmesi yerleştikten sonra).
	var population_icon := Icons.rect(GameData.db, "population", ICON_SIZE)
	_population_icon = population_icon
	add_to_group(POPULATION_GROUP)
	EventBus.active_village_changed.connect(func() -> void:
		_pop_pending = 0.0
		_pop_held = 0)
	_population.get_parent().add_child(population_icon)
	_population.get_parent().move_child(population_icon, _population.get_index())
	EventBus.simulation_advanced.connect(func(_now: float) -> void: _refresh_vp())
	EventBus.round_ended.connect(_refresh_vp)
	EventBus.title_changed.connect(_refresh_vp)
	EventBus.villages_changed.connect(_refresh_villages)
	EventBus.village_renamed.connect(_refresh_villages)
	EventBus.state_loaded.connect(_rebuild)
	EventBus.resources_changed.connect(_refresh)
	EventBus.game_speed_changed.connect(func(_speed_value: int) -> void: _refresh_speed())
	if GameState.is_running():
		_rebuild()


func _refresh_pause() -> void:
	_pause.visible = GameState.can_control_pause()
	_pause.text = "Devam et" if GameState.is_paused() else "Durdur"
	_pause.tooltip_text = ("Oyunu devam ettir: zaman durduğu andan sürer" if GameState.is_paused()
			else "Oyunu durdur: zaman durur, her şey kilitlenir" + (" (yalnızca kurucu)" if GameState.online else ""))


func _rebuild() -> void:
	_refresh_pause()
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
	_refresh_villages()
	_refresh()
	_refresh_vp()


func _refresh_villages() -> void:
	if not GameState.is_running():
		return
	var s := GameState.data
	var many := s.villages.size() > 1
	_village_select.visible = many
	_village_name.visible = not many
	_village_select.clear()
	for v in s.villages:
		_village_select.add_item("%s %s%s" % [v.name, UiText.coord(v.x, v.y), "  ★" if v.capital else ""], v.id)
	_village_select.select(_village_select.get_item_index(s.village.id))


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and (key.keycode == KEY_PAGEUP or key.keycode == KEY_PAGEDOWN):
		GameState.request_cycle_village(-1 if key.keycode == KEY_PAGEUP else 1)
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var net := Economy.net_per_hour(db, s)
	_village_name.text = s.village_name
	_refresh_gold()
	for display in _displays:
		display.update_values(s.resources[display.resource_id], Economy.capacity(db, s, display.resource_id),
				net[display.resource_id])
	_population.text = "Nüfus %d" % maxi(0, Economy.population(db, s) - roundi(_pop_pending))
	_population.tooltip_text = "Saatlik tüketim: %s %s" % [
			UiText.number(Economy.upkeep_per_hour(db, s)), db.resources[db.balance.upkeep_resource].name]


## Hazine düğmesi: altın miktarı; ipucunda gelir dökümü ve nereden bulunduğu.
func _refresh_gold() -> void:
	var db := GameState.db
	var s := GameState.data
	_gold.text = UiText.number(Gold.amount(s))
	var income := Gold.income_breakdown(db, s)
	var lines := PackedStringArray(["%s: %s (hazine; depoya girmez, yağmalanmaz)" % [db.gold.name,
			UiText.number(Gold.amount(s))]])
	var total: float = income["vein"] + income["tribute"]
	lines.append("Saatlik gelir: %s" % UiText.decimal(total))
	if int(income["veins"]) > 0:
		lines.append("  %d altın damarı: %s/sa" % [income["veins"], UiText.decimal(income["vein"])])
	if int(income["vassals"]) > 0:
		lines.append("  %d tabi beylik haracı: %s/sa" % [income["vassals"], UiText.decimal(income["tribute"])])
	lines.append("Altın damarlarını ilhak et, obaları ve beylikleri yağmala, maceralarda kese bul.")
	lines.append("Seçkin birlikler ve hükümdarlar altın da ister.")
	lines.append("Tıkla: Çarşı")
	_gold.tooltip_text = "\n".join(lines)
	_refresh_herd(db, s)


## Sürü düğmesi: köyün toplam hayvanı; ipucunda tür başına adet / kapasite, saatlik doğum, faydalar, kış yemi.
func _refresh_herd(db: GameDb, s: GameStateData) -> void:
	_herd.text = UiText.number(Livestock.total(db, s))
	_herd.tooltip_text = UiText.herd_tooltip(db, s)


## Uçan nüfus simgelerinin hedefi: nüfus simgesinin ortası.
func icon_center() -> Vector2:
	return _population_icon.get_global_rect().get_center()


## `count` simge `amount` nüfusu taşıyor: varana dek sayı eksik gösterilir.
func population_hold(count: int, amount: float) -> void:
	_pop_held += count
	_pop_pending += amount
	_refresh()


## Bir simge vardı: payı sayıya eklenir, simge zıplar.
func arrive(part: float) -> void:
	_pop_held = maxi(0, _pop_held - 1)
	_pop_pending = 0.0 if _pop_held == 0 else maxf(0.0, _pop_pending - part)
	_refresh()
	if _pop_pulse != null:
		_pop_pulse.kill()
	_population_icon.pivot_offset = _population_icon.size / 2.0
	_population_icon.scale = Vector2.ONE * PULSE_SCALE
	_pop_pulse = create_tween()
	_pop_pulse.tween_property(_population_icon, "scale", Vector2.ONE, PULSE_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_vp() -> void:
	if not GameState.is_running():
		return
	_refresh_gold()
	var db := GameState.db
	var s := GameState.data
	var minutes := floori(SkyFx.hour_of_day(s) * 60.0)
	var season := Seasons.current(db, s)
	_clock.text = "%s · %02d:%02d" % [season["name"], minutes / 60, minutes % 60] if SkyFx.is_enabled() \
			else str(season["name"])
	_clock.tooltip_text = "%s (%s gün kaldı)%s\nOyun saati: sabah, öğle, akşam ve gece yalnızca görünüştür." % [
			season["name"], UiText.decimal(Seasons.days_left(db, s)), UiText.season_effects_suffix(db, season)]
	var vp := floori(Victory.player_vp(s))
	var title := str(Titles.current(db, s)["name"])
	if s.round_over:
		_vp.text = "%s · ZP %s · tur bitti" % [title, UiText.number(vp)]
	else:
		_vp.text = "%s · ZP %s · %s gün" % [title, UiText.number(vp), UiText.number(ceili(Victory.days_left(db, s)))]


func _refresh_speed() -> void:
	if GameState.is_running():
		_speed.select(_speed.get_item_index(GameState.data.speed))


func _on_speed_selected(index: int) -> void:
	if not GameState.request_set_speed(_speed.get_item_id(index)):
		_refresh_speed()
