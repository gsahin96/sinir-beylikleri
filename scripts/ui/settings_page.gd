extends PanelContainer
## Ayarlar sayfası (üst çubuktaki "Ayarlar" düğmesiyle açılır): köy adı, oyun hızı, oyunu durdurma,
## eşkıya baskınları aç/kapa, test araçları (balance.test_tools açıksa: tüm hammaddeleri doldur),
## yeni oyun (onay ister; eski kayıt silinmez, kenara alınır).

const PAGE_ID := "settings"
## Anasayfada gömülü kullanım (TitleScreen): `embedded` eklenmeden önce true yapılır; görünürlüğü sekmeler değil
## anasayfa yönetir (`open`), "×" ve Esc `closed` yayınlar.
signal closed
var embedded := false

var _name := LineEdit.new()
var _speed := OptionButton.new()
## Oyunu durdur / devam ettir (Görkem, 2026-12-15: üst çubuktan buraya taşındı).
var _pause := Button.new()
var _pause_row: HBoxContainer
var _raids := CheckButton.new()
var _rival_attacks := CheckButton.new()
var _new_game := Button.new()
var _test_row: HBoxContainer


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(func(view_id: String) -> void:
		if embedded:
			return
		visible = view_id == PAGE_ID
		_refresh())
	EventBus.state_loaded.connect(_refresh)
	EventBus.game_speed_changed.connect(func(_speed_value: int) -> void: _refresh())
	EventBus.raid_changed.connect(_refresh)
	EventBus.village_renamed.connect(_refresh)
	EventBus.pause_changed.connect(func(_paused: bool) -> void: _refresh())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		_close_page()


## Anasayfada açılır (gömülü).
func open() -> void:
	show()
	_refresh()


func _close_page() -> void:
	if embedded:
		closed.emit()
	else:
		EventBus.view_requested.emit("")


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "Ayarlar"
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.pressed.connect(_close_page)
	close.visible = not embedded   # anasayfada geri, kartın sol üstündeki düğmeyle
	header.add_child(title)
	header.add_child(close)
	column.add_child(header)
	column.add_child(HSeparator.new())

	var name_row := _row("Köy adı")
	_name.custom_minimum_size = Vector2(280, 0)
	_name.text_submitted.connect(func(_t: String) -> void: _save_name())
	var save := Button.new()
	save.text = "Kaydet"
	save.theme_type_variation = &"GhostButton"
	save.focus_mode = Control.FOCUS_NONE
	save.pressed.connect(_save_name)
	name_row.add_child(_name)
	name_row.add_child(save)
	column.add_child(name_row)

	var speed_row := _row("Oyun hızı")
	_speed.focus_mode = Control.FOCUS_NONE
	_speed.item_selected.connect(func(index: int) -> void:
		GameState.request_set_speed(_speed.get_item_id(index))
		_refresh())
	speed_row.add_child(_speed)
	column.add_child(speed_row)

	_pause_row = _row("Oyunu durdur")
	_pause.focus_mode = Control.FOCUS_NONE
	_pause.theme_type_variation = &"GhostButton"
	_pause.pressed.connect(func() -> void:
		if GameState.is_paused():
			GameState.request_resume()
		else:
			GameState.request_pause()
		_refresh())
	_pause_row.add_child(_pause)
	column.add_child(_pause_row)

	var raid_row := _row("Eşkıya baskınları")
	_raids.text = "Açık"
	_raids.focus_mode = Control.FOCUS_NONE
	_raids.theme_type_variation = &"GhostButton"  # aksi halde temanın mavi düğme stilini alır
	_raids.toggled.connect(func(on: bool) -> void: GameState.request_set_raids_enabled(on))
	raid_row.add_child(_raids)
	column.add_child(raid_row)

	var rival_row := _row("Rakip saldırıları")
	_rival_attacks.text = "Açık"
	_rival_attacks.focus_mode = Control.FOCUS_NONE
	_rival_attacks.theme_type_variation = &"GhostButton"
	_rival_attacks.tooltip_text = "Kapatınca yoldaki rakip orduları geri çekilir; rakipler büyümeye devam eder."
	_rival_attacks.toggled.connect(func(on: bool) -> void: GameState.request_set_rival_attacks_enabled(on))
	rival_row.add_child(_rival_attacks)
	column.add_child(rival_row)

	var note := Label.new()
	note.theme_type_variation = &"MutedLabel"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = ("Oyun otomatik kaydedilir. Tek oyunculuda oyun kapalıyken ve anasayfadayken zaman durur; "
			+ "çevrimiçi sunucuda sürer.")
	column.add_child(note)
	var note_line := HSeparator.new()
	column.add_child(note_line)
	if embedded:   # anasayfada yalnızca ses ve görüntü; oyuna özgü ayarlar oyunun içindeki Ayarlar'da
		for control: Control in [name_row, speed_row, _pause_row, raid_row, rival_row, note, note_line]:
			control.hide()

	var display_row := _row("Görüntü")
	var effects := CheckBox.new()
	effects.text = "Ortam efektleri (bacalardan duman, rüzgârda sallanan ağaçlar ve bayraklar)"
	effects.theme_type_variation = &"GhostButton"
	effects.focus_mode = Control.FOCUS_NONE
	effects.tooltip_text = "Yalnızca görünüş; zayıf bilgisayarda kapatılabilir."
	effects.button_pressed = Ambience.is_enabled()
	effects.toggled.connect(func(on: bool) -> void: Ambience.set_enabled(on))
	var checks := VBoxContainer.new()
	display_row.add_child(checks)
	checks.add_child(effects)
	var sky := CheckBox.new()
	sky.text = "Gün ve gece, mevsim renkleri, bulut gölgeleri, kuşlar"
	sky.theme_type_variation = &"GhostButton"
	sky.focus_mode = Control.FOCUS_NONE
	sky.tooltip_text = "Oyun saatine göre sabah, öğle, akşam ve gece tonu; kayan bulut gölgeleri; geçen kuş sürüleri. Yalnızca görünüş."
	sky.button_pressed = SkyFx.is_enabled()
	sky.toggled.connect(func(on: bool) -> void: SkyFx.set_enabled(on))
	checks.add_child(sky)
	# Defter görünümü ve parşömen harita (Görkem, 2026-12-16; UiSkin).
	for option: Array in [[UiSkin.BOOK_KEY, "Sayfalar defter gibi", "Ordu, Kahraman, Raporlar ve öteki sayfalar masadaki açık bir defterde."],
			[UiSkin.PARCHMENT_KEY, "Harita parşömen gibi", "Harita eski bir parşömen haritası gibi: sepya ton, kâğıt dokusu, yanık kenarlar."],
			[UiSkin.DIVAN_KEY, "Raporlar divan masasında", "Rapor türleri tahta bölmeler, raporlar mühürlü tomarlar, okunan rapor masada açılan tomar."]]:
		var check := CheckBox.new()
		check.text = str(option[1])
		check.theme_type_variation = &"GhostButton"
		check.focus_mode = Control.FOCUS_NONE
		check.tooltip_text = str(option[2])
		check.button_pressed = UiSkin.display_option(str(option[0]))
		var key := str(option[0])
		check.toggled.connect(func(on: bool) -> void: UiSkin.set_display_option(key, on))
		checks.add_child(check)
	column.add_child(display_row)
	column.add_child(HSeparator.new())

	_build_sound(column)
	column.add_child(HSeparator.new())

	var help_row := _row("Yardım")
	var help := Button.new()
	help.text = "Nasıl oynanır"
	help.theme_type_variation = &"GhostButton"
	help.focus_mode = Control.FOCUS_NONE
	help.pressed.connect(func() -> void: EventBus.view_requested.emit("help"))
	help_row.add_child(help)
	var overview := Button.new()
	overview.text = "Genel bakış (birlikler ve binalar)"
	overview.theme_type_variation = &"GhostButton"
	overview.focus_mode = Control.FOCUS_NONE
	overview.pressed.connect(func() -> void: EventBus.overview_requested.emit("", ""))
	help_row.add_child(overview)
	column.add_child(help_row)
	var help_line := HSeparator.new()
	column.add_child(help_line)
	if embedded:   # anasayfada: Nasıl Oynanır menüde, genel bakış oyunun içinde
		help_row.hide()
		help_line.hide()

	_test_row = _row("Test araçları")
	var fill := Button.new()
	fill.text = "Tüm hammaddeleri doldur"
	fill.theme_type_variation = &"GhostButton"
	fill.focus_mode = Control.FOCUS_NONE
	fill.tooltip_text = "Kereste, kil, demir ve tahılı depo kapasitesine kadar doldurur (yalnızca test için)."
	fill.pressed.connect(func() -> void: GameState.request_fill_resources())
	_test_row.add_child(fill)
	column.add_child(_test_row)

	_new_game.text = "Yeni oyuna başla"
	_new_game.theme_type_variation = &"GhostButton"
	_new_game.focus_mode = Control.FOCUS_NONE
	_new_game.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_new_game.tooltip_text = "Oyun modunu, hızı ve harita boyutunu seçip yeni oyun kurar (eski kayıt yedeklenir)."
	_new_game.pressed.connect(func() -> void: EventBus.new_game_setup_requested.emit())
	column.add_child(_new_game)
	_new_game.visible = not embedded


func _row(label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(180, 0)
	label.theme_type_variation = &"MutedLabel"
	row.add_child(label)
	return row


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	if _name.max_length != db.balance.village_name_max_length:   # atamak imleci sıfırlar
		_name.max_length = db.balance.village_name_max_length
	if not _name.has_focus():
		_name.text = s.village_name
	if _speed.item_count == 0:
		for option in db.balance.speed_options:
			_speed.add_item("×%d" % option, option)
	_speed.select(_speed.get_item_index(s.speed))
	_raids.set_pressed_no_signal(s.raid_enabled)
	_raids.text = "Açık" if s.raid_enabled else "Kapalı"
	_rival_attacks.set_pressed_no_signal(s.rival_attacks_enabled)
	_rival_attacks.text = "Açık" if s.rival_attacks_enabled else "Kapalı"
	# Çevrimiçide yönetici ayarları (hız, rakip saldırıları, test araçları) sunucunundur.
	_speed.disabled = GameState.online
	_rival_attacks.disabled = GameState.online or s.round_over
	# Tur bitince baskınlar ve rakip saldırıları sona erer (Victory.end_hostilities); yeniden açılmaz.
	_raids.disabled = s.round_over or s.is_multiplayer()
	_raids.tooltip_text = "Tur bitti: eşkıya baskınları sona erdi." if s.round_over \
			else ("Çevrimiçi oyunda eşkıya baskınları kapatılamaz." if s.is_multiplayer() else "")
	if s.round_over:
		_rival_attacks.tooltip_text = "Tur bitti: rakip saldırıları sona erdi."
	_test_row.visible = db.balance.test_tools and not GameState.online and not embedded
	_pause_row.visible = GameState.can_control_pause() and not embedded
	_pause.text = "Devam et" if GameState.is_paused() else "Durdur"
	_pause.tooltip_text = ("Oyunu devam ettir: zaman durduğu andan sürer" if GameState.is_paused()
			else "Oyunu durdur: zaman durur, her şey kilitlenir" + (" (yalnızca kurucu)" if GameState.online else ""))


func _save_name() -> void:
	_name.release_focus()
	if GameState.request_rename(_name.text):
		EventBus.notification_posted.emit("Köyün adı artık %s" % GameState.data.village_name, "success")
	_refresh()


## Ses: dört ses seviyesi (Sound.volumes), sesi kapat, olay seslerini tek tek dinleme.
func _build_sound(column: VBoxContainer) -> void:
	if not Sound.enabled:
		var off := _row("Ses")
		var note := Label.new()
		note.text = "Ses bu çalışmada kapalı (sunucu veya headless)."
		note.theme_type_variation = &"MutedLabel"
		off.add_child(note)
		column.add_child(off)
		return
	for pair: Array in [["master", "Genel ses"], ["music", "Müzik"], ["effects", "Efektler"], ["ambience", "Ortam sesleri"]]:
		var key: String = pair[0]
		var row := _row(pair[1])
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.value = roundf(Sound.volumes.get(key, 1.0) * 100.0)
		slider.custom_minimum_size = Vector2(260, 0)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.focus_mode = Control.FOCUS_NONE
		var value := Label.new()
		value.text = "%d%%" % int(slider.value)
		value.custom_minimum_size = Vector2(56, 0)
		slider.value_changed.connect(func(v: float) -> void:
			value.text = "%d%%" % int(v)
			Sound.set_volume(key, v / 100.0))
		row.add_child(slider)
		row.add_child(value)
		column.add_child(row)
	var mute_row := _row("")
	var mute := CheckBox.new()
	mute.text = "Sesi kapat"
	mute.theme_type_variation = &"GhostButton"
	mute.focus_mode = Control.FOCUS_NONE
	mute.button_pressed = Sound.muted
	mute.toggled.connect(func(on: bool) -> void: Sound.set_muted(on))
	mute_row.add_child(mute)
	column.add_child(mute_row)
	var listen_row := _row("Sesleri dinle")
	var choice := OptionButton.new()
	choice.focus_mode = Control.FOCUS_NONE
	for id in AudioDef.SOUND_IDS:
		choice.add_item(UiText.sound_name(id))
		choice.set_item_metadata(choice.item_count - 1, id)
	var civs := GameData.db.civilizations
	for key in GameData.db.audio.civ_sound_keys():
		choice.add_item("%s · %s" % [civs.names.get(key.get_slice(":", 0), key.get_slice(":", 0)),
				UiText.sound_name(key.get_slice(":", 1))])
		choice.set_item_metadata(choice.item_count - 1, key)
	var listen := Button.new()
	listen.text = "▶ Dinle"
	listen.theme_type_variation = &"GhostButton"
	listen.focus_mode = Control.FOCUS_NONE
	listen.set_meta("no_click_sound", true)
	listen.pressed.connect(func() -> void:
		var key := str(choice.get_item_metadata(choice.selected))
		if ":" in key:
			Sound.play_key(key)
		else:
			Sound.play(key))
	listen_row.add_child(choice)
	listen_row.add_child(listen)
	column.add_child(listen_row)

