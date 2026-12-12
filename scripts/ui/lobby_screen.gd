class_name LobbyScreen
extends ColorRect
## Oyun öncesi lobi ekranı (çevrimiçi; ServerLobby): sunucuya bağlanan herkes burada toplanır. Takım 1 / Takım 2
## sütunları (ya da herkes tek listesi), her oyuncu kendi takımını ve medeniyetini seçer; kurucu modu, hızı ve
## haritayı değiştirir, oyuncuları taşır, yapay zekâ ekler/çıkarır (test araçları açıkken), davet kodlarını ve bu
## bilgisayarın adresini görür ve "Oyunu başlat"la herkesi aynı anda oyuna sokar. Durumu değiştirmez: her işlem
## GameState.lobby_command ile sunucuya gider, ekran sunucudan gelen durumla (EventBus.lobby_changed) yeniden çizilir.

const CARD_WIDTH := 1180.0
const COLUMN_WIDTH := 540.0

var _state: Dictionary = {}
var _card_column := VBoxContainer.new()
var _scroll := ScrollContainer.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	color = Color(0.05, 0.07, 0.1, 0.82)
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	center.add_child(card)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_right", 14)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(pad)
	_card_column.add_theme_constant_override("separation", 12)
	_card_column.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	_card_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(_card_column)
	_card_column.minimum_size_changed.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	EventBus.lobby_changed.connect(func(state: Dictionary) -> void:
		_state = state
		visible = true
		_rebuild())
	EventBus.net_status.connect(func(state: String, _detail: String) -> void:
		if state in ["online", "closed", "error"]:
			visible = false)


func _fit() -> void:
	var content := (_card_column.get_parent() as Control).get_combined_minimum_size()
	_scroll.custom_minimum_size = Vector2(content.x, minf(content.y, get_viewport_rect().size.y - 60.0))


func _rebuild() -> void:
	for child in _card_column.get_children():
		_card_column.remove_child(child)
		child.queue_free()
	var db: GameDb = GameData.db
	var is_host := bool(_state.get("is_host", false))
	var members: Array = _state.get("members", [])
	var title := Label.new()
	title.text = "LOBİ"
	title.theme_type_variation = &"TitleLabel"
	_card_column.add_child(title)
	_card_column.add_child(_muted("Kurucu: %s  ·  %d / %d oyuncu  ·  oyun, kurucu başlatınca herkes için aynı anda başlar" % [
			str(_state.get("host_name", "")), members.size(), int(_state.get("max_players", 0))]))
	_card_column.add_child(_settings_row(db, is_host))
	_card_column.add_child(HSeparator.new())
	if str(_state.get("mode", "")) == ServerLobby.MODE_TEAMS:
		var columns := HBoxContainer.new()
		columns.add_theme_constant_override("separation", 24)
		columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for team in 2:
			columns.add_child(_team_column(db, team, members, is_host))
		_card_column.add_child(columns)
	else:
		_card_column.add_child(_team_column(db, -1, members, is_host))
	if is_host:
		_card_column.add_child(HSeparator.new())
		_card_column.add_child(_host_info())
	_card_column.add_child(HSeparator.new())
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var leave := Button.new()
	leave.text = "Lobiden ayrıl"
	leave.theme_type_variation = &"GhostButton"
	leave.focus_mode = Control.FOCUS_NONE
	leave.pressed.connect(func() -> void:
		visible = false
		GameState.leave_online()
		EventBus.net_status.emit("left", ""))   # açılış ekranı geri gelir
	footer.add_child(leave)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(spacer)
	if is_host:
		var start := Button.new()
		start.text = "OYUNU BAŞLAT"
		start.focus_mode = Control.FOCUS_NONE
		start.custom_minimum_size = Vector2(260, 48)
		start.pressed.connect(func() -> void: GameState.lobby_command("start"))
		footer.add_child(start)
	else:
		footer.add_child(_muted("Oyunu kuranın başlatması bekleniyor…"))
	_card_column.add_child(footer)


## Mod, hız ve harita (kurucu değiştirir; diğerleri yalnızca görür).
func _settings_row(db: GameDb, is_host: bool) -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mode := str(_state.get("mode", ""))
	grid.add_child(_eyebrow("DÜZEN"))
	var modes := _button_row(900.0)
	for pair: Array in [[ServerLobby.MODE_TEAMS, "Takım 1 / Takım 2"], [ServerLobby.MODE_FFA, "Herkes tek"]]:
		modes.add_child(_choice(str(pair[1]), mode == pair[0], is_host, {"mode": pair[0]}))
	grid.add_child(modes)
	grid.add_child(_eyebrow("OYUN HIZI"))
	var speeds := _button_row(900.0)
	for option in db.balance.speed_options:
		speeds.add_child(_choice("×%d" % option, int(_state.get("speed", 0)) == option, is_host, {"speed": option}))
	grid.add_child(speeds)
	grid.add_child(_eyebrow("HARİTA"))
	var sizes := _button_row(900.0)
	for size in db.world.sizes_for(GameStateData.MODE_MULTIPLAYER):
		sizes.add_child(_choice(UiText.map_size_name(size), int(_state.get("map_size", 0)) == size, is_host,
				{"map_size": size}))
	grid.add_child(sizes)
	if not is_host:
		grid.add_child(Control.new())
		grid.add_child(_muted("Ayarları oyunu kuran değiştirir."))
	return grid


func _choice(text: String, selected: bool, enabled: bool, settings: Dictionary) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.theme_type_variation = &"TabButton"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(64, 34)
	b.set_pressed_no_signal(selected)
	b.disabled = not enabled and not selected
	if enabled:
		b.pressed.connect(func() -> void:
			b.set_pressed_no_signal(selected)
			GameState.lobby_command("settings", settings))
	else:
		b.pressed.connect(func() -> void: b.set_pressed_no_signal(selected))
	return b


## Bir takımın sütunu (herkes tekte `team` −1: tek liste): üyeler, boş yerler, "Bu takıma geç", "YZ ekle".
func _team_column(db: GameDb, team: int, members: Array, is_host: bool) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.custom_minimum_size = Vector2(COLUMN_WIDTH if team >= 0 else CARD_WIDTH, 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var limit := int(_state.get("team_limit", 0))
	var count := 0
	var mine := false
	for m: Dictionary in members:
		if team < 0 or int(m["team"]) == team:
			count += 1
			mine = mine or bool(m.get("you", false))
	var heading := "TAKIM %d · %s  (%d / %d)" % [team + 1, db.teams.team_names[team] if team < db.teams.team_names.size()
			else "", count, limit] if team >= 0 else "OYUNCULAR (%d / %d)" % [count, limit]
	column.add_child(_eyebrow(heading))
	for i in members.size():
		var m: Dictionary = members[i]
		if team >= 0 and int(m["team"]) != team:
			continue
		column.add_child(_member_row(db, i, m, is_host, team))
	for i in maxi(0, mini(limit, 6) - count):
		var empty := Label.new()
		empty.text = "— boş —"
		empty.theme_type_variation = &"MutedLabel"
		empty.custom_minimum_size = Vector2(0, 40)
		column.add_child(empty)
	var actions := _button_row()
	if team >= 0 and not mine and count < limit:
		var join := Button.new()
		join.text = "Bu takıma geç"
		join.focus_mode = Control.FOCUS_NONE
		join.pressed.connect(func() -> void: GameState.lobby_command("set_team", {"team": team}))
		actions.add_child(join)
	if is_host and bool(_state.get("bots_allowed", false)) and count < limit \
			and members.size() < int(_state.get("max_players", 0)):
		var bot := Button.new()
		bot.text = "YZ oyuncu ekle"
		bot.theme_type_variation = &"GhostButton"
		bot.focus_mode = Control.FOCUS_NONE
		bot.pressed.connect(func() -> void: GameState.lobby_command("add_bot", {"team": team}))
		actions.add_child(bot)
	column.add_child(actions)
	return column


func _member_row(db: GameDb, index: int, m: Dictionary, is_host: bool, team: int) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var civ := str(m.get("civ", ""))
	var emblem := TextureRect.new()
	emblem.custom_minimum_size = Vector2(32, 32)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	emblem.texture = Icons.texture(db, CivPicker.EMBLEM_PREFIX + civ, 64)
	row.add_child(emblem)
	var name_label := Label.new()
	name_label.text = ("★ " if bool(m.get("host", false)) else "") + str(m["name"]) \
			+ ("  (sen)" if bool(m.get("you", false)) else "")
	name_label.tooltip_text = "Oyunu kuran" if bool(m.get("host", false)) else ""
	name_label.theme_type_variation = &"ValueLabel"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	row.add_child(name_label)
	var editable := bool(m.get("you", false)) or (is_host and bool(m.get("bot", false)))
	var civs := OptionButton.new()
	civs.focus_mode = Control.FOCUS_NONE
	civs.fit_to_longest_item = false
	civs.custom_minimum_size = Vector2(150, 0)
	for id in db.civilizations.ids:
		civs.add_item(str(db.civilizations.names.get(id, id)))
		civs.set_item_metadata(civs.item_count - 1, id)
		if id == civ:
			civs.select(civs.item_count - 1)
	civs.disabled = not editable
	civs.item_selected.connect(func(item: int) -> void:
		var args := {"civ": civs.get_item_metadata(item)}
		if not bool(m.get("you", false)):
			args["index"] = index
		GameState.lobby_command("set_civ", args))
	row.add_child(civs)
	if is_host and team >= 0:
		var move := Button.new()
		move.text = "→ Takım %d" % (2 - team)
		move.theme_type_variation = &"GhostButton"
		move.focus_mode = Control.FOCUS_NONE
		move.tooltip_text = "Öbür takıma taşı"
		move.pressed.connect(func() -> void: GameState.lobby_command("move", {"index": index, "team": 1 - team}))
		row.add_child(move)
	if is_host and bool(m.get("bot", false)):
		var remove := Button.new()
		remove.text = "×"
		remove.theme_type_variation = &"GhostButton"
		remove.focus_mode = Control.FOCUS_NONE
		remove.tooltip_text = "Yapay zekâyı çıkar"
		remove.pressed.connect(func() -> void: GameState.lobby_command("remove", {"index": index}))
		row.add_child(remove)
	return card


## Kurucu için: davet kodları ve bu bilgisayarın adresleri (arkadaşlar "Çevrimiçi oyna"da yazar).
func _host_info() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_eyebrow("ARKADAŞLARINA VER: DAVET KODLARI (her biri bir kişi) VE BU BİLGİSAYARIN ADRESİ"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 6)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var codes: Array = _state.get("codes", [])
	if codes.is_empty():
		flow.add_child(_muted("Kullanılmamış davet kodu yok."))
	for code: Variant in codes:
		flow.add_child(_copy_button(str(code)))
	for address in HostPanel.host_addresses():
		flow.add_child(_copy_button(address))
	box.add_child(flow)
	return box


func _copy_button(text: String) -> Button:
	var b := Button.new()
	b.text = "%s  ⧉" % text
	b.theme_type_variation = &"GhostButton"
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "Kopyala"
	b.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(text)
		EventBus.notification_posted.emit("Kopyalandı: %s" % text, "info"))
	return b


func _button_row(min_width: float = 0.0) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(min_width, 0)
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


func _eyebrow(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"EyebrowLabel"
	return label


func _muted(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"MutedLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
