class_name HostPanel
extends VBoxContainer
## Açılış ekranının "Oyun kur (sunucu ol)" paneli. Oyun ayarları (GameSetupForm, çevrimiçi kip), kuranın adı ve
## şifresi, kaç arkadaş (davet kodu), bağlantı noktası. "Devam ettir" (şu anki sunucu dünyası) / "Yeni dünya kur"
## (eski dünya ve hesaplar kenara alınır) ve seçimin ne yapacağını anlatan satır. Bu bilgisayardaki sunucu dünyalarının
## listesi (Aç / Sil) 2026-12-13'ten beri anasayfanın Kayıtlı Oyunlar'ında (Görkem'in isteği); oradaki "Aç" bu paneli
## "Devam ettir" seçili açar. "Sunucuyu başlat": oyunun kendi exe'si
## sunucu kipinde ayrı bir konsol penceresinde açılır (Sunucu_Baslat.bat'taki pencerenin aynısı; o pencere açık
## kaldıkça arkadaşlar bağlanabilir, oyun kapansa da çalışır); bağlantı noktası açılınca davet kodları sunucunun veri
## klasöründen (user://server/accounts.json) okunur, kuran kendi koduyla (veya hesabı varsa koduz) bağlanır. Bağlanınca
## arkadaşlara verilecek davet kodları ve bu bilgisayarın adresleri (Tailscale 100.x önde) kopyalanabilir gösterilir.

signal back_requested()
signal finished()

const DATA_DIR := "user://server"
const DEFAULT_PORT := 7777
## Sunucunun portu açması için en uzun bekleme: kayıtlı dünyada kapalıyken geçen süre açılışta işlenir (×200 hızda
## yarım gün ~35 sn sürebilir), port ancak ondan sonra açılır.
const READY_TIMEOUT_SEC := 300.0
## Bu kadar beklendikten sonra durum satırı neden beklendiğini söyler.
const SLOW_NOTICE_SEC := 6.0
const POLL_SEC := 0.5
## Dünya listesinin bir satırının yaklaşık yüksekliği ve kaydırmadan gösterilen en fazla satır.
const WORLD_ROW_HEIGHT := 76
const WORLD_ROWS_VISIBLE := 3

var _setup := GameSetupForm.new()
var _existing_box := VBoxContainer.new()
var _worlds_scroll := ScrollContainer.new()
var _worlds_list := VBoxContainer.new()
var _continue_world := Button.new()
## Seçimin ne yapacağı ("şu anki dünya sürer: …" / "yeni dünya lobide kurulur, eskisi Kayıtlı Oyunlar'a kalkar").
var _choice_note := Label.new()
var _new_world := Button.new()
var _name := LineEdit.new()
var _password := LineEdit.new()
var _friends := SpinBox.new()
var _friends_label := Label.new()
## Yapay zekâ oyuncu sayısı (yalnızca test araçları açıkken ve yeni dünyada; bkz. Bots).
var _bots := SpinBox.new()
var _bots_label := Label.new()
var _port := LineEdit.new()
var _start := Button.new()
var _status := Label.new()
var _form := VBoxContainer.new()
var _done := VBoxContainer.new()
var _codes_box := VBoxContainer.new()
var _addresses_box := VBoxContainer.new()

var _hosting := false
var _summary: Dictionary = {}
var _use_existing := false
var _wait_left := 0.0
var _poll_left := 0.0
var _probe: StreamPeerTCP = null
var _needs_invite := true
## Bu panelin başlattığı sunucu sürecinin kimliği (0 = yok).
var server_pid := 0


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	EventBus.net_status.connect(_on_net_status)
	set_process(false)


## Kurulumun sonunda (davet kodları gösterilirken) açılış ekranı kapanmasın.
func is_hosting() -> bool:
	return _hosting


## Paneli yeniden doldurur (kayıtlı dünya, varsayılan ayarlar). Açılış ekranı panel açılırken çağırır.
func open(player_name: String, use_existing: bool = false) -> void:
	_hosting = false
	_done.hide()
	_form.show()
	_status.text = ""
	_start.disabled = false
	_setup.setup(GameData.db, GameStateData.MODE_MULTIPLAYER)
	if _name.text.is_empty():
		_name.text = player_name
	_fill_worlds()
	_select_existing(use_existing)


## Sunucu dünyalarının listesi; şu anki dünyanın özeti `_summary`'de ("Devam ettir").
func _fill_worlds() -> void:
	for child in _worlds_list.get_children():
		_worlds_list.remove_child(child)
		child.queue_free()
	var worlds := ServerSettings.list_worlds(DATA_DIR)
	_summary = worlds[0] if not worlds.is_empty() and worlds[0]["current"] else {}
	_existing_box.visible = not worlds.is_empty()
	_continue_world.visible = not _summary.is_empty()
	for world: Dictionary in worlds:
		_worlds_list.add_child(_world_row(world))
	_worlds_scroll.custom_minimum_size = Vector2.ZERO


func _world_row(world: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var title := Label.new()
	var names: PackedStringArray = world["names"]
	title.text = "%s  ·  %d oyuncu%s" % ["Şu anki dünya" if world["current"] else "Kaydedildi %s" % UiText.date_time(
			float(world["saved"])), int(world["players"]), ": " + ", ".join(names) if not names.is_empty() else ""]
	title.clip_text = true
	title.tooltip_text = ", ".join(names)
	texts.add_child(title)
	var info := Label.new()
	info.theme_type_variation = &"MutedLabel"
	info.text = "turun %d. günü  ·  ×%d  ·  %s  ·  %s" % [int(world["day"]), int(world["speed"]),
			UiText.map_size_name(int(world["map_size"])), GameData.db.teams.mode(str(world.get("team_mode", "")))["name"]]
	texts.add_child(info)
	var id := str(world["id"])
	if not world["current"]:
		var open_button := Button.new()
		open_button.text = "Aç"
		open_button.focus_mode = Control.FOCUS_NONE
		open_button.tooltip_text = "Bu dünyayı şu anki yap (şu anki dünya listeye kaldırılır); sonra sunucuyu başlat"
		open_button.pressed.connect(func() -> void:
			if _server_running():
				return
			if ServerSettings.activate_world(DATA_DIR, id):
				_fill_worlds()
				_select_existing(true)
				_show_status("Dünya açıldı; \"Sunucuyu başlat\" ile devam et.", false)
			else:
				_show_status("Dünya açılamadı.", true))
		row.add_child(open_button)
	var remove := Button.new()
	remove.text = "Sil"
	remove.theme_type_variation = &"GhostButton"
	remove.focus_mode = Control.FOCUS_NONE
	remove.tooltip_text = "Dünyayı ve hesaplarını çöp kutusuna taşır (iki kez bas)"
	remove.pressed.connect(func() -> void:
		if remove.text == "Sil":
			remove.text = "Emin misin?"
			return
		if _server_running():
			return
		if ServerSettings.delete_world(DATA_DIR, id):
			_fill_worlds()
			_select_existing(not _summary.is_empty())
			_show_status("Dünya çöp kutusuna taşındı.", false)
		else:
			_show_status("Dünya silinemedi.", true))
	row.add_child(remove)
	return card


## Bağlantı noktasında bir sunucu çalışıyor mu (anasayfanın Kayıtlı Oyunlar'ı dünya dosyalarına dokunmadan sorar).
func server_running() -> bool:
	var port := int(_port.text) if _port.text.is_valid_int() else DEFAULT_PORT
	var probe := TCPServer.new()
	var free := probe.listen(port, "127.0.0.1") == OK
	probe.stop()
	return not free


## Bağlantı noktasında bir sunucu çalışıyor mu (çalışırken dünya dosyalarına dokunulmaz; durumu yazar).
func _server_running() -> bool:
	var port := int(_port.text) if _port.text.is_valid_int() else DEFAULT_PORT
	var probe := TCPServer.new()
	var free := probe.listen(port, "127.0.0.1") == OK
	probe.stop()
	if not free:
		_show_status("Bu bilgisayarda %d portunda bir sunucu çalışıyor; önce sunucu penceresini kapat." % port, true)
	return not free


func _build() -> void:
	var heading := Label.new()
	heading.text = "ÇEVRİMİÇİ OYUN KUR"
	heading.theme_type_variation = &"TitleLabel"
	add_child(heading)
	_form.add_theme_constant_override("separation", 10)
	_form.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_form)

	_existing_box.add_theme_constant_override("separation", 6)
	_existing_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var worlds_title := _eyebrow("SUNUCU DÜNYASI")
	_existing_box.add_child(worlds_title)
	_worlds_scroll.visible = false   # liste Kayıtlı Oyunlar'da
	_worlds_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_worlds_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_worlds_list.add_theme_constant_override("separation", 6)
	_worlds_scroll.add_child(_worlds_list)
	_existing_box.add_child(_worlds_scroll)
	var choice := HBoxContainer.new()
	choice.add_theme_constant_override("separation", 6)
	choice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair: Array in [[_continue_world, "Devam ettir", true], [_new_world, "Yeni dünya kur", false]]:
		var b: Button = pair[0]
		b.text = pair[1]
		b.toggle_mode = true
		b.theme_type_variation = &"TabButton"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 36)
		b.pressed.connect(_select_existing.bind(pair[2]))
		choice.add_child(b)
	_existing_box.add_child(choice)
	_choice_note.theme_type_variation = &"MutedLabel"
	_choice_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_existing_box.add_child(_choice_note)
	_form.add_child(_existing_box)
	_form.add_child(_setup)
	_setup.team_mode_changed.connect(_on_team_mode_changed)

	var fields := GridContainer.new()
	fields.columns = 2
	fields.add_theme_constant_override("h_separation", 10)
	fields.add_theme_constant_override("v_separation", 6)
	fields.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.placeholder_text = "Adın (%d–%d karakter)" % [ServerAccounts.NAME_MIN, ServerAccounts.NAME_MAX]
	_password.placeholder_text = "Şifren (en az %d karakter)" % ServerAccounts.PASSWORD_MIN
	_password.secret = true
	_port.text = str(DEFAULT_PORT)
	_friends.min_value = 0
	_friends.max_value = 11
	_friends.value = 3
	_friends.tooltip_text = "Bu kadar davet kodu üretilir; her arkadaşın bir kodla ilk kez girer."
	_bots.min_value = 0
	# Yazılan sayı Enter'a basmadan da geçerli olsun (yoksa "3" yazılıp başlatılınca 0 yapay zekâyla kuruluyordu).
	_bots.update_on_text_changed = true
	_friends.update_on_text_changed = true
	_bots.max_value = 11
	_bots.value = 0
	_bots.tooltip_text = "Deneme için: dünya kurulurken bu kadar yapay zekâ oyuncu eklenir (takımlı modda boş yerleri " \
			+ "doldurur). Köylerini valinin kurallarıyla geliştirir, rakip oyunculara saldırır, takım arkadaşına destek yollar."
	_bots.value_changed.connect(func(_v: float) -> void: _on_team_mode_changed(_setup.team_mode()))
	for pair: Array in [["Adın", _name], ["Şifren", _password], ["Kaç arkadaş", _friends], ["Yapay zekâ oyuncu", _bots],
			["Bağlantı noktası", _port]]:
		var label := _bots_label if pair[1] == _bots else (_friends_label if pair[1] == _friends else Label.new())
		label.text = pair[0]
		label.theme_type_variation = &"MutedLabel"
		fields.add_child(label)
		var field: Control = pair[1]
		field.custom_minimum_size = Vector2(300, 36)
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fields.add_child(field)
	_form.add_child(fields)

	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.theme_type_variation = &"MutedLabel"
	_form.add_child(_status)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start.text = "Sunucuyu başlat"
	_start.focus_mode = Control.FOCUS_NONE
	_start.custom_minimum_size = Vector2(0, 44)
	_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start.pressed.connect(_on_start)
	buttons.add_child(_start)
	_form.add_child(buttons)

	_done.add_theme_constant_override("separation", 8)
	_done.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_done.visible = false
	var ok := Label.new()
	ok.text = "Sunucu açık ve bağlandın. Sunucu ayrı bir pencerede çalışıyor: o pencere açık kaldıkça arkadaşların " \
			+ "bağlanabilir (oyunu kapatsan da). Kapatmak için o pencereyi kapat."
	ok.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ok.theme_type_variation = &"SuccessLabel"
	_done.add_child(ok)
	_done.add_child(_eyebrow("ARKADAŞLARINA VER: DAVET KODLARI (her biri bir kişi, yalnızca ilk girişte)"))
	_done.add_child(_codes_box)
	_done.add_child(_eyebrow("BU BİLGİSAYARIN ADRESİ (arkadaşların \"Çevrimiçi oyna\"da sunucu adresine yazar)"))
	_done.add_child(_addresses_box)
	var go := Button.new()
	go.text = "Oyuna geç"
	go.focus_mode = Control.FOCUS_NONE
	go.custom_minimum_size = Vector2(0, 44)
	go.pressed.connect(func() -> void:
		_hosting = false
		finished.emit())
	_done.add_child(go)
	add_child(_done)


## Arkadaş sayısı (davet kodu) serbest: yeni dünyada takımlar, hız, harita ve yapay zekâ lobide seçilir.
func _on_team_mode_changed(_mode_id: String) -> void:
	var total := 0
	_friends.editable = total <= 0
	if total > 0:
		_bots.max_value = total - 1
		_friends.value = maxi(0, total - 1 - int(_bots.value))
	else:
		_bots.max_value = 11


## Yapay zekâ satırı yalnızca test araçları açıkken ve kayıtlı dünyaya devam ederken (eksik yapay zekâlar sunucu
## açılırken eklenir); yeni dünyada yapay zekâ lobide eklenir.
func _refresh_bots_row() -> void:
	var shown := GameData.db.balance.test_tools and _use_existing
	_bots.visible = shown
	_bots_label.visible = shown
	_bots_label.text = "Yapay zekâ (eksikse eklenir)" if _use_existing else "Yapay zekâ oyuncu"
	if not shown:
		_bots.value = 0


func _eyebrow(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"EyebrowLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _select_existing(use_existing: bool) -> void:
	_use_existing = use_existing and not _summary.is_empty()
	_continue_world.set_pressed_no_signal(_use_existing)
	_new_world.set_pressed_no_signal(not _use_existing)
	_setup.visible = false   # yeni dünyanın ayarları (düzen, hız, harita, medeniyet) lobide seçilir
	# "Kaç arkadaş" yalnızca yeni dünyada (o kadar davet kodu üretilir); kayıtlı dünyada hesaplar zaten var.
	_friends.visible = not _use_existing
	_friends_label.visible = not _use_existing
	if _use_existing:
		var names: PackedStringArray = _summary.get("names", PackedStringArray())
		_choice_note.text = "Şu anki dünya sürer: %d oyuncu%s, turun %d. günü. Adın ve şifrenle bağlanırsın." % [
				int(_summary.get("players", 0)), " (" + ", ".join(names) + ")" if not names.is_empty() else "",
				int(_summary.get("day", 1))]
	else:
		_choice_note.text = ("Yeni dünya: \"Sunucuyu başlat\" deyince oyun öncesi lobi açılır; düzen, hız ve harita orada "
				+ "seçilir, arkadaşların davet koduyla katılır.%s") % (
				" Şu anki dünya ve hesapları Kayıtlı Oyunlar'a kalkar." if not _summary.is_empty() else "")
	_refresh_bots_row()
	_on_team_mode_changed(_setup.team_mode())


func _on_start() -> void:
	var player_name := ServerAccounts.clean_name(_name.text)
	if player_name.length() < ServerAccounts.NAME_MIN or player_name.length() > ServerAccounts.NAME_MAX:
		_show_status(UiText.net_error(ServerAccounts.FAIL_BAD_NAME), true)
		return
	if _password.text.length() < ServerAccounts.PASSWORD_MIN:
		_show_status(UiText.net_error(ServerAccounts.FAIL_BAD_PASSWORD), true)
		return
	var port := int(_port.text) if _port.text.is_valid_int() else 0
	if port < 1024 or port > 65535:
		_show_status("Bağlantı noktası 1024–65535 arasında bir sayı olmalı.", true)
		return
	_port.text = str(port)
	# Bağlantı noktası doluysa bu bilgisayarda bir sunucu zaten çalışıyor: yalnızca bağlanılır.
	var probe := TCPServer.new()
	var free := probe.listen(port, "127.0.0.1") == OK
	probe.stop()
	if not free:
		if not _use_existing:
			# Yeni dünya istenirken eski sunucuya sessizce bağlanıyordu ("Yeni dünya kur çalışmıyor", 2026-12-13).
			_show_status(("Bu bilgisayarda %d portunda bir sunucu zaten çalışıyor; yeni dünya kurmak için önce o sunucu "
					+ "penceresini kapat (ya da başka bir bağlantı noktası seç).") % port, true)
			return
		_show_status("Bu bilgisayarda %d portunda bir sunucu zaten çalışıyor; ona bağlanılıyor (ayarlar değişmez)…" % port, false)
		_begin_wait(false)
		return
	var accounts := ServerAccounts.load_file(DATA_DIR + "/accounts.json")
	_needs_invite = not _use_existing or not accounts.users.has(player_name.to_lower())
	_friends.apply()
	_bots.apply()
	var invites := (int(_friends.value) if not _use_existing else 0) + (1 if _needs_invite else 0)
	var options := _setup.options()
	var bots := int(_bots.value) if _bots.visible else 0
	var rules := GameData.db.world.size_def(int(options["size"]))
	if rules != null and GameData.db.teams.player_count(str(options["team_mode"])) <= 0 \
			and 1 + int(_friends.value) + bots > rules.max_players():
		_show_status("Bu haritada en fazla %d oyuncu olabilir (sen + arkadaşlar + yapay zekâ)." % rules.max_players(), true)
		return
	var err := _launch_server(port, int(options["speed"]), int(options["size"]),
			ServerLobby.MODE_TEAMS if not _use_existing else str(options["team_mode"]), bots, maxi(1, invites),
			not _use_existing)
	if err != OK:
		_show_status("Sunucu başlatılamadı (%s)." % error_string(err), true)
		return
	_show_status("Sunucu açılıyor…", false)
	_begin_wait(true)


## Oyunun kendi exe'sini sunucu kipinde, konsol penceresiyle başlatır.
func _launch_server(port: int, speed: int, size: int, team_mode: String, bots: int, invites: int,
		new_world: bool) -> Error:
	var path := OS.get_executable_path()
	var args := PackedStringArray()
	if OS.has_feature("template"):
		var console := path.get_basename() + ".console.exe"
		if FileAccess.file_exists(console):
			path = console
		args.append_array(["--headless", "--"])
	else:
		# Editörden çalışırken de konsollu Godot (yoksa sunucu penceresiz, arka planda çalışıyordu).
		var console := path.get_basename() + "_console.exe"
		if FileAccess.file_exists(console):
			path = console
		args.append_array(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--"])
	args.append_array([Main.SERVER_FLAG, "--port", str(port), "--speed", str(speed), "--map", str(size),
			"--teams", team_mode, "--bots", str(bots), "--players", "--invite", str(invites)])
	if new_world:
		args.append_array(["--new-world", "--lobby"])   # yeni dünya oyun öncesi lobide kurulur
	var pid := OS.create_process(path, args, true)
	server_pid = maxi(pid, 0)
	return OK if pid > 0 else FAILED


func _begin_wait(launched: bool) -> void:
	_hosting = true
	_needs_invite = _needs_invite and launched
	_start.disabled = true
	_wait_left = READY_TIMEOUT_SEC
	_poll_left = POLL_SEC if launched else 0.0
	_probe = null
	set_process(true)


## Bağlantı noktası açılana kadar bekler, sonra bağlanır.
func _process(delta: float) -> void:
	_wait_left -= delta
	if _use_existing and _wait_left < READY_TIMEOUT_SEC - SLOW_NOTICE_SEC and _wait_left + delta >= READY_TIMEOUT_SEC - SLOW_NOTICE_SEC:
		_show_status("Sunucu açılıyor: dünya kapalıyken geçen süre işleniyor, bu biraz sürebilir (sunucu penceresinde "
				+ "ilerlemeyi görebilirsin)…", false)
	if _wait_left <= 0.0:
		set_process(false)
		_hosting = false
		_start.disabled = false
		_show_status("Sunucu %d saniyede açılmadı. Açılan pencerede hata var mı bak." % roundi(READY_TIMEOUT_SEC), true)
		return
	if _probe != null:
		_probe.poll()
		match _probe.get_status():
			StreamPeerTCP.STATUS_CONNECTED:
				_probe.disconnect_from_host()
				_probe = null
				set_process(false)
				_connect()
				return
			StreamPeerTCP.STATUS_ERROR, StreamPeerTCP.STATUS_NONE:
				_probe = null
	_poll_left -= delta
	if _probe == null and _poll_left <= 0.0:
		_poll_left = POLL_SEC
		_probe = StreamPeerTCP.new()
		if _probe.connect_to_host("127.0.0.1", int(_port.text)) != OK:
			_probe = null


func _connect() -> void:
	var invite := ""
	if _needs_invite:
		var codes := _unused_codes()
		if codes.is_empty():
			_fail("Sunucu davet kodu üretmedi.")
			return
		invite = codes[0]
	_show_status("Bağlanılıyor…", false)
	var config := ConfigFile.new()
	config.load(TitleScreen.CLIENT_CONFIG)
	config.set_value("online", "url", _local_url())
	config.set_value("online", "name", ServerAccounts.clean_name(_name.text))
	config.save(TitleScreen.CLIENT_CONFIG)
	GameState.connect_online(_local_url(), ServerAccounts.clean_name(_name.text), _password.text, invite,
			_setup.civilization(), _setup.team() if not _use_existing else -1)


func _local_url() -> String:
	return "ws://127.0.0.1:%s" % _port.text


func _unused_codes() -> PackedStringArray:
	var accounts := ServerAccounts.load_file(DATA_DIR + "/accounts.json")
	var codes := PackedStringArray()
	for code: String in accounts.invites:
		if str(accounts.invites[code]) == "":
			codes.append(code)
	codes.sort()
	return codes


func _on_net_status(state: String, detail: String) -> void:
	if not _hosting:
		return
	match state:
		"lobby":
			# Yeni dünya: lobi ekranı açılır (davet kodları ve adres orada); kurulum paneli kapanır.
			_password.text = ""
			_hosting = false
			finished.emit()
		"online":
			_password.text = ""
			_show_done()
		"error", "closed":
			_fail(UiText.net_error(detail) if state == "error" else "Sunucuyla bağlantı koptu.")


func _fail(text: String) -> void:
	_hosting = false
	set_process(false)
	_start.disabled = false
	_show_status(text, true)


func _show_done() -> void:
	_form.hide()
	_done.show()
	for box: VBoxContainer in [_codes_box, _addresses_box]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	var codes := _unused_codes()
	if codes.is_empty():
		_codes_box.add_child(_muted("Kullanılmamış davet kodu yok (Sunucu_Baslat.bat ile yenisi üretilebilir)."))
	for code in codes:
		_codes_box.add_child(_copy_row(code))
	var addresses := host_addresses()
	if addresses.is_empty():
		_addresses_box.add_child(_muted("Ağ adresi bulunamadı."))
	var port_suffix := "" if int(_port.text) == DEFAULT_PORT else ":%s" % _port.text
	for address in addresses:
		var note := " (Tailscale: internet üzerinden)" if address.begins_with("100.") else " (aynı ev ağı)"
		_addresses_box.add_child(_copy_row(address + port_suffix, note))


func _copy_row(text: String, note: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"ValueLabel"
	label.custom_minimum_size = Vector2(180, 0)
	row.add_child(label)
	var copy := Button.new()
	copy.text = "Kopyala"
	copy.theme_type_variation = &"GhostButton"
	copy.focus_mode = Control.FOCUS_NONE
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(text)
		EventBus.notification_posted.emit("Kopyalandı: %s" % text, "info"))
	row.add_child(copy)
	if not note.is_empty():
		row.add_child(_muted(note))
	return row


func _muted(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"MutedLabel"
	return label


func _show_status(text: String, error: bool) -> void:
	_status.text = text
	_status.theme_type_variation = &"DangerLabel" if error else &"MutedLabel"


## Bu bilgisayarın IPv4 adresleri: Tailscale (100.64–100.127) önce, sonra ev ağı; geri döngü ve APIPA hariç.
static func host_addresses() -> PackedStringArray:
	var tailscale := PackedStringArray()
	var local := PackedStringArray()
	for address in IP.get_local_addresses():
		if address.contains(":") or address.begins_with("127.") or address.begins_with("169.254."):
			continue
		var parts := address.split(".")
		if parts.size() == 4 and parts[0] == "100" and int(parts[1]) >= 64 and int(parts[1]) <= 127:
			tailscale.append(address)
		else:
			local.append(address)
	tailscale.sort()
	local.sort()
	tailscale.append_array(local)
	return tailscale


## Geri (açılış ekranının kartındaki sol üst "Geri" düğmesi çağırır; önceden formun altında kendi düğmesi vardı).
func go_back() -> void:
	set_process(false)
	back_requested.emit()
