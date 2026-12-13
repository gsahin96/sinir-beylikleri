class_name TeamPicker
extends VBoxContainer
## Çevrimiçi oyuna ilk girişte takım seçimi (katılma formu; denetim "yeni oyuncu" deyince görünür). Sunucuya kısa bir bağlantıyla
## {"t": "info"} sorar (ServerCore.info): herkes tek modunda yalnızca bilgi, takımlı modda her takım için bir düğme
## (üyeleri ve doluluğu; dolu takım seçilemez). Seçim `selected()` (−1: seçilmedi; sunucu boş olan ilk takımı seçer).

var _net: NetClient = null
var _url := ""
var _selected := -1
var _status := Label.new()
var _row := HFlowContainer.new()
var _buttons: Array[Button] = []


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var heading := HBoxContainer.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(heading)
	var title := Label.new()
	title.text = "TAKIMIN"
	title.theme_type_variation = &"EyebrowLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var refresh := Button.new()
	refresh.text = "Yenile"
	refresh.theme_type_variation = &"GhostButton"
	refresh.focus_mode = Control.FOCUS_NONE
	refresh.pressed.connect(func() -> void: fetch(_url))
	heading.add_child(refresh)
	_status.theme_type_variation = &"MutedLabel"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	_row.add_theme_constant_override("h_separation", 6)
	_row.add_theme_constant_override("v_separation", 6)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)


func selected() -> int:
	return _selected


## Sunucunun takımlarını sorar (`url` tamamlanmış adres).
func fetch(url: String) -> void:
	_url = url
	_selected = -1
	_clear()
	_status.text = "Sunucunun takımları soruluyor…"
	if _net == null:
		_net = NetClient.new()
		add_child(_net)
		_net.connected.connect(func() -> void: _net.send({"t": "info"}))
		_net.message_received.connect(_on_message)
		_net.closed.connect(func(_code: int, _reason: String) -> void:
			if _buttons.is_empty() and _status.text.ends_with("…"):
				_status.text = "Sunucuya ulaşılamadı; adresi denetleyip \"Yenile\"ye bas.")
	if _net.open(url) != OK:
		_status.text = "Sunucu adresi geçersiz."


func _on_message(msg: Dictionary) -> void:
	if str(msg.get("t", "")) != "info":
		return
	if _net != null:
		_net.close()
	_clear()
	if bool(msg.get("lobby", false)):
		_status.text = "Oyun henüz başlamadı: takımını bağlanınca lobide seçeceksin."
		return
	var teams: Array = msg.get("teams", []) if msg.get("teams") is Array else []
	if teams.is_empty():
		_status.text = "%s: takım yok, herkes kendi başına (en fazla %d oyuncu)." % [str(msg.get("mode_name", "")),
				int(msg.get("max_players", 0))]
		return
	_status.text = "%s: takımını seç. Takım arkadaşların yanında başlarsın." % str(msg.get("mode_name", ""))
	for entry: Variant in teams:
		if not entry is Dictionary:
			continue
		var team: Dictionary = entry
		var members: Array = team.get("members", [])
		var size := int(team.get("size", 0))
		var b := Button.new()
		b.toggle_mode = true
		b.theme_type_variation = &"TabButton"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(150, 40)
		b.text = "%s  %d/%d" % [str(team.get("name", "")), members.size(), size]
		b.tooltip_text = "Üyeler: " + (", ".join(PackedStringArray(members)) if not members.is_empty() else "henüz yok")
		b.disabled = members.size() >= size
		var index := int(team.get("index", 0))
		b.pressed.connect(_select.bind(index))
		b.set_meta("index", index)
		_row.add_child(b)
		_buttons.append(b)
	for b in _buttons:
		if not b.disabled:
			_select(int(b.get_meta("index")))
			break


func _select(index: int) -> void:
	_selected = index
	for b in _buttons:
		b.set_pressed_no_signal(int(b.get_meta("index")) == index)


func _clear() -> void:
	for b in _buttons:
		_row.remove_child(b)
		b.queue_free()
	_buttons.clear()
