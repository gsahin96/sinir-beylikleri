class_name TitleScreen
extends ColorRect
## Anasayfa (Görkem'in isteği, 2026-12-13; önceden "açılış ekranı" oyunun önünde yarı saydamdı): oyun açılınca tam
## ekran taş salon resmi (assets/ui/anasayfa.jpg, tools/anasayfa_resmi.py) ve ortasında menü; arkadaki oyun görünmez.
## Oyundan üst çubuktaki "Anasayfa" ile dönülür (EventBus.home_requested). "Çıkış" kaydedip kapatır. Kayıt varsa özeti (köy, unvan, turun günü,
## ZP) ve "Devam et"; ilk açılışta "Başla". "Yeni oyun" kurulum panelini açar (eski kayıt silinmez, kenara alınır),
## "Nasıl oynanır" yardım sayfasını açar. Oyun gerçek zamanlıdır: ekran açıkken de zaman akar.
## Kapanınca, oyuncu yardımı henüz görmediyse yardım bir kez açılır (GameState.request_mark_help_seen).
## Karartma rengi sahnede (hud.tscn › TitleScreen.color).
## Çevrimiçi (çok oyunculu adım 3): "Çevrimiçi oyna" formu (sunucu adresi, ad, şifre; davet kodu yok, ad ve
## şifre bağlanmadan denetlenir: LoginCheck);
## adres ve ad user://client.cfg'de hatırlanır (şifre saklanmaz). Bağlantı koparsa ekran yeniden açılır;
## "Tek oyunculuya dön" yerel kayda döner.
## Yeni oyun (ilk açılıştaki "Başla" da) kurulum panelini açar: oyun modu, hız, harita (GameSetupForm); Ayarlar ve
## tur sonu penceresi de EventBus.new_game_setup_requested ile açar.
## Çevrimiçi bölümünde "Oyun kur (sunucu ol)": HostPanel (sunucuyu bu bilgisayarda başlatır, kuranı bağlar).
## Yeni oyunda önce tam ekran medeniyet seçimi (CivSelectScreen; Görkem'in isteği, 2026-12-11), "Onayla"dan sonra
## kurulum paneli (hız, harita; medeniyet adı ve "Değiştir").

const CLIENT_CONFIG := "user://client.cfg"
const DEFAULT_URL := "ws://127.0.0.1:7777"
const SAVES_LIST_HEIGHT := 380
const BACKGROUND := "res://assets/ui/anasayfa.jpg"
## Hareketli arka plan (Görkem, 2026-12-15; Gemini Omni videosu: mumlar titrer, pencerede fırtına). Sesli (fırtına,
## Ortam sesleri kanalında), dikişsiz döngü (tools/video_cevir.py ... anasayfa --loop 1 --sound). İlk kare çözülene
## kadar durağan resim görünür; anasayfa gizliyken durur (sesiyle).
const BACKGROUND_VIDEO := "res://assets/ui/anasayfa.ogv"
## Videonun ilk karesi: video varken durağan resim bu (kadraj aynı; Gemini'nin durağan resmi biraz farklı kadrajlı,
## video başlarken sıçrıyordu).
const BACKGROUND_VIDEO_STILL := "res://assets/ui/anasayfa_video.jpg"
## Sol üst menü: kenar boşluğu, genişlik ve düğme yüksekliği (piksel).
const MENU_MARGIN := 56
const MENU_WIDTH := 340
const MENU_BUTTON_HEIGHT := 57
## Görkem'in örnek stilinden (art/gemini/kayıtlı_oyunlar_menüsü_örnek_görsel.jpeg; tools/anasayfa_resmi.py):
## parşömen kart (dokuz parça; kenarları korunur, orta dilim gerilir) ve tahta düğmeler.
const CARD_TEXTURE := "res://assets/ui/parsomen_kart.png"
const CARD_TEXTURE_MARGIN := [108, 111, 108, 103]   # sol, üst, sağ, alt (aracın yazdığı)
const CARD_CONTENT_MARGIN := [66, 60, 66, 56]
const CARD_WIDTH := 780   # kurulumun hız seçenekleri tek sırada sığsın
const PLANK := "res://assets/ui/tahta_dugme.png"
const PLANK_HOVER := "res://assets/ui/tahta_dugme_acik.png"
const PLANK_CAPS := [21, 31]   # sol / sağ başlık (gerilmez)
## Parşömen üstündeki yazı renkleri.
const INK := Color(0.23, 0.15, 0.08)
const INK_MUTED := Color(0.36, 0.27, 0.17)
const CREAM := Color(0.98, 0.95, 0.88)
const SETTINGS_PAGE := "res://scripts/ui/settings_page.gd"
const HELP_PAGE := "res://scripts/ui/help_page.gd"
const OVERVIEW_PAGE := "res://scripts/ui/overview_page.gd"
## Genel Bakış geniş içerik (değer tabloları, tam boy çizimler): kart açıkken genişler.
const WIDE_CARD_WIDTH := 1180

var _summary := Label.new()
var _continue := Button.new()
var _new_game := Button.new()
var _setup_box := VBoxContainer.new()
var _saves_button := Button.new()
var _saves_box := VBoxContainer.new()
var _saves_list := VBoxContainer.new()
## Kayıtlı oyunlardaki uyarı (sunucu çalışıyor, dünya açılamadı).
var _saves_note := Label.new()
var _setup_form := GameSetupForm.new()
var _setup_warning := Label.new()
var _host_panel := HostPanel.new()
var _main_box := VBoxContainer.new()
## Menünün yanındaki kart (yeni oyun, kayıtlı oyunlar, çevrimiçi; yalnızca biri açıkken).
var _card := PanelContainer.new()
## Oyun öncesi lobi (kartın içinde; Görkem'in isteği, 2026-12-13).
var _lobby := LobbyScreen.new()
## "Çevrimiçi Oyna"dan girişin bilgileri: giriş başarılı olunca Kayıtlı Oyunlar'a eklenir (bkz. _remember_joined).
var _pending_login: Dictionary = {}
var _card_width := CARD_WIDTH
## Kartın sol üstündeki "Geri" (oklu; tüm panellerde).
var _card_back := Button.new()
## Kartta açılan Ayarlar, Nasıl Oynanır ve Genel Bakış (ilk açılışta kurulur; yol → sayfa).
var _pages: Dictionary[String, PanelContainer] = {}
var _online_box := VBoxContainer.new()
var _online_button := Button.new()
var _leave_online := Button.new()
var _url := LineEdit.new()
var _name := LineEdit.new()
var _password := LineEdit.new()
## Ad ve şifrenin bağlanmadan önceki denetimi (sonuç gelince Bağlan çıkar; Görkem'in isteği, 2026-12-13).
var _login_check := LoginCheck.new()
## Son denetimin sonucu ("" = henüz yok).
var _check_result := ""
## Yeni hesabın medeniyeti (denetim "yeni oyuncu" deyince görünür).
var _civ_box := VBoxContainer.new()
var _civ := CivPicker.new()
## Yeni hesabın takımı (takımlı dünyada; sunucudan sorulur).
var _team := TeamPicker.new()
var _connect := Button.new()
var _status := Label.new()
var _civ_screen := CivSelectScreen.new()
## Kartın kaydırılan içeriği (bkz. _fit_card).
var _card_scroll := ScrollContainer.new()
var _card_column: VBoxContainer = null
## Kartın ekran kenarlarına en az uzaklığı (üst + alt toplamı).
const CARD_MARGIN := 80.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	hide()
	EventBus.state_loaded.connect(_on_first_load, CONNECT_ONE_SHOT)
	EventBus.net_status.connect(_on_net_status)
	EventBus.new_game_setup_requested.connect(func() -> void:
		show()
		_refresh()
		_show_setup())
	EventBus.lobby_changed.connect(func(_state: Dictionary) -> void: _open_lobby())
	EventBus.home_requested.connect(func() -> void:
		GameClock.freeze()   # anasayfadayken oyunun saati durur (Görkem, 2026-12-15)
		show()
		_refresh()
		_show_main())


## Oyun açılınca anasayfa: anasayfaya dönüşle aynı yol (saat durur, oyunun sesleri susar, anasayfa müziği çalar;
## Görkem 2026-12-15: açılışta anasayfada ezan okunuyordu).
func _on_first_load() -> void:
	EventBus.home_requested.emit()


## Açıkken klavye kısayolları dünyaya ve sekmelere geçmesin; Esc kartı geri alır.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("clear_selection") and _card.visible and not _civ_screen.visible:
			_go_back()


## Lobiyi kartta açar (anasayfa görünür kalır).
func _open_lobby() -> void:
	if _lobby.visible and _card.visible and visible:
		return
	show()
	_set_card(true)
	_set_card_width(WIDE_CARD_WIDTH)
	_lobby.show()


## Kartın sol üstündeki "Geri": sunucu kurma formundan çevrimiçi girişe, lobiden ayrılır, diğer panellerden menüye.
func _go_back() -> void:
	var overview: PanelContainer = _pages.get(OVERVIEW_PAGE, null)
	if _lobby.visible:
		_lobby.leave_lobby()
	elif _host_panel.visible:
		_host_panel.go_back()
	elif overview != null and overview.visible and overview.call("can_go_back"):
		overview.call("go_back")   # Genel Bakış'ta önce önceki kayda
	else:
		_show_main()


## Menünün yanındaki kartı açar / kapatır (menü hep görünür).
func _set_card(open: bool) -> void:
	_card.visible = open
	# Menü hep görünür: yeni panel açılınca öncekiler kapanır (açan işlev kendi panelini sonra gösterir).
	for box: Control in [_setup_box, _saves_box, _online_box, _host_panel, _lobby]:
		box.hide()
	for page: Control in _pages.values():
		page.hide()
	_set_card_width(CARD_WIDTH)


## Kartın genişliği (Genel Bakış geniş, diğerleri dar).
func _set_card_width(width: int) -> void:
	_card.custom_minimum_size.x = width
	_card_width = width
	# Ertelenir: _set_card bütün panelleri gizledikten hemen sonra ölçülünce kaydırma alanı yalnızca Geri kadar
	# kalıyordu (aynı düğmeye ikinci kez basınca panel "kayboluyordu"; Görkem, 2026-12-13).
	_fit_card.call_deferred()


## Menü düğmesi: tahta (üstüne gelince açık tahta), krem yazı.
static func _style_menu_button(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, _plank_style(state))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, CREAM)
	button.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.03, 0.85))
	button.add_theme_constant_override("outline_size", 4)
	button.add_theme_font_size_override("font_size", 21)


## Tahta düğme görünümü: normal, üstüne gelince / seçili (açık tahta), basılı (koyu), kapalı (soluk).
static func _plank_style(state: String) -> StyleBox:
	if state == "focus":
		return StyleBoxEmpty.new()
	var box := StyleBoxTexture.new()
	box.texture = load(PLANK_HOVER if state == "hover" else PLANK)
	box.texture_margin_left = PLANK_CAPS[0]
	box.texture_margin_right = PLANK_CAPS[1]
	box.content_margin_left = 24
	box.content_margin_right = 24
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	if state == "pressed":
		box.modulate_color = Color(0.78, 0.74, 0.70)
	elif state == "disabled":
		box.modulate_color = Color(1, 1, 1, 0.5)
	return box


## Parşömen kart (dokuz parça).
static func _card_style() -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(CARD_TEXTURE)
	var sides := [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
	for i in 4:
		box.set_texture_margin(sides[i], CARD_TEXTURE_MARGIN[i])
		box.set_content_margin(sides[i], CARD_CONTENT_MARGIN[i])
	return box


## Kartın içindeki denetimler parşömene göre: tahta düğmeler, koyu mürekkep yazılar, saydam alt paneller.
static func _card_theme() -> Theme:
	var theme := Theme.new()
	for type: String in ["Button", "GhostButton", "TabButton"]:
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			theme.set_stylebox(state, type, _plank_style(state))
		for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
				"font_hover_pressed_color"]:
			theme.set_color(key, type, CREAM)
		theme.set_color("font_disabled_color", type, Color(CREAM, 0.6))
	# Seçenek düğmeleri (hız, harita, oyun modu): parşömen tomarı, seçili olan kırmızı (Görkem'in örneği, 2026-12-13).
	UiSkin.apply_scroll_buttons(theme)
	for type: String in ["Label", "TitleLabel", "ValueLabel", "EyebrowLabel"]:
		theme.set_color("font_color", type, INK)
	theme.set_color("font_color", "MutedLabel", INK_MUTED)
	# İpuçları koyu zeminli kutuda: açık yazı (yoksa Label'ın koyu mürekkebi kalıyor, okunmuyordu).
	theme.set_color("font_color", "TooltipLabel", Color(0.9569, 0.9686, 0.9843))
	theme.set_color("font_color", "AccentLabel", Color(0.45, 0.22, 0.08))
	theme.set_color("font_color", "DangerLabel", Color(0.62, 0.12, 0.08))
	theme.set_color("font_color", "SuccessLabel", Color(0.18, 0.42, 0.16))
	theme.set_color("font_color", "WarningLabel", Color(0.58, 0.36, 0.05))
	var row := StyleBoxFlat.new()
	row.bg_color = Color(0.40, 0.27, 0.14, 0.12)
	row.border_color = Color(0.40, 0.27, 0.14, 0.45)
	row.set_border_width_all(1)
	row.set_content_margin_all(10)
	theme.set_stylebox("panel", "CardPanel", row)
	theme.set_stylebox("panel", "PanelContainer", StyleBoxEmpty.new())   # gömülü sayfaların beyaz zemini yok
	return theme


## Kartta Ayarlar ya da Nasıl Oynanır (gömülü sayfa; ilk açılışta kurulur).
func _open_page(path: String) -> void:
	var page: PanelContainer = _pages.get(path, null)
	if page == null:
		page = load(path).new()
		page.set("embedded", true)
		page.connect("closed", _show_main)
		_card_column.add_child(page)
		_pages[path] = page
	_set_card(true)
	_set_card_width(WIDE_CARD_WIDTH if path == OVERVIEW_PAGE else CARD_WIDTH)
	for box: Control in [_setup_box, _saves_box, _online_box, _host_panel]:
		box.hide()
	page.call("open")


## Koyu arka planın üstündeki yazı: açık renk, kenarlı. `size` 0 ise temanın boyutu.
static func _on_dark(label: Label, size: int) -> void:
	label.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.04, 0.9))
	label.add_theme_constant_override("outline_size", 8 if size > 0 else 5)
	if size > 0:
		label.add_theme_font_size_override("font_size", size)


## Menünün ana sayfası (alt paneller kapanır).
func _show_main() -> void:
	_setup_box.hide()
	_saves_box.hide()
	_online_box.hide()
	_host_panel.hide()
	_civ_screen.hide()
	_set_card(false)


func _add_background_video() -> void:
	var video := VideoStreamPlayer.new()
	video.stream = load(BACKGROUND_VIDEO) as VideoStream
	video.set_anchors_preset(Control.PRESET_FULL_RECT)
	video.expand = true
	# Videonun sesi kapalı (Görkem, 2026-12-16: "yıldırım sesi çok sık tekrar ediyor"): yağmur döngüsü ve seyrek gök
	# gürültüsü Sound'dan, videodan ayrı (anasayfadayken).
	video.bus = Sound.BUS_NAMES["ambience"]
	video.volume = 0.0
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if "loop" in video:
		video.set("loop", true)
	video.finished.connect(func() -> void:
		if is_visible_in_tree():
			video.play())
	add_child(video)
	var update := func() -> void:
		if is_visible_in_tree():
			if not video.is_playing():
				video.play()
			video.paused = false
		elif video.is_playing():
			video.paused = true
	visibility_changed.connect(update)
	update.call_deferred()


func _build() -> void:
	color = Color(0.05, 0.07, 0.1, 1.0)   # resim yüklenemezse koyu, saydam değil (oyun arkada görünmesin)
	var still := BACKGROUND_VIDEO_STILL if ResourceLoader.exists(BACKGROUND_VIDEO) \
			and ResourceLoader.exists(BACKGROUND_VIDEO_STILL) else BACKGROUND
	if ResourceLoader.exists(still):
		var background := TextureRect.new()
		background.texture = load(still)
		background.set_anchors_preset(Control.PRESET_FULL_RECT)
		background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(background)
	if ResourceLoader.exists(BACKGROUND_VIDEO):
		_add_background_video()
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, MENU_MARGIN if side != "right" else 40)
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	# Sol üst: oyunun adı, şu anki oyunun özeti ve menü düğmeleri.
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 12)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.custom_minimum_size = Vector2(MENU_WIDTH, 0)
	menu.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(menu)
	var title := Label.new()
	title.text = "Sınır Beylikleri"
	title.theme_type_variation = &"TitleLabel"
	_on_dark(title, 44)
	menu.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Anadolu'nun sınır boylarında bir beylik kur, büyüt ve sancakları fethet."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_on_dark(subtitle, 0)
	menu.add_child(subtitle)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_on_dark(_summary, 0)
	menu.add_child(_summary)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	menu.add_child(gap)
	_main_box.add_theme_constant_override("separation", 10)
	_main_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(_main_box)
	# Yanında: yeni oyun, kayıtlı oyunlar, çevrimiçi (yalnızca biri açıkken görünür).
	_card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_card.visible = false
	_card.add_theme_stylebox_override("panel", _card_style())
	_card.theme = _card_theme()
	row.add_child(_card)
	# Kartın içeriği ekrandan uzunsa (ör. çevrimiçi oyun kurma formu) kaydırılır.
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card.add_child(_card_scroll)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad := MarginContainer.new()   # kaydırma çubuğu kutuların üstüne binmesin
	pad.add_theme_constant_override("margin_right", 14)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_scroll.add_child(pad)
	pad.add_child(column)
	_card_column = column
	_card_back.text = "Geri"
	_card_back.icon = Icons.texture(GameData.db, "back", 22) if GameData.is_valid() else null
	_card_back.expand_icon = false
	_card_back.add_theme_constant_override("icon_max_width", 22)
	_card_back.add_theme_constant_override("h_separation", 10)
	_card_back.focus_mode = Control.FOCUS_NONE
	_card_back.custom_minimum_size = Vector2(150, 46)
	_card_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_card_back.tooltip_text = "Geri (Esc)"
	_card_back.pressed.connect(_go_back)
	column.add_child(_card_back)
	column.minimum_size_changed.connect(_fit_card)
	get_viewport().size_changed.connect(_fit_card)
	_build_online(column)
	_build_setup(column)
	_build_saves(column)
	_host_panel.visible = false
	_host_panel.back_requested.connect(func() -> void:
		_host_panel.hide()
		_online_box.show())
	_host_panel.finished.connect(func() -> void:
		_host_panel.hide()
		if not GameState.lobby_state.is_empty():
			_open_lobby()   # yeni dünya: lobi anasayfanın kartında
			return
		_set_card(false)
		_close())
	column.add_child(_host_panel)
	column.add_child(_lobby)
	_civ_screen.hide()
	_civ_screen.start_requested.connect(_start_with_options)
	_civ_screen.cancelled.connect(func() -> void:
		_setup_box.hide()
		_set_card(false))
	add_child(_civ_screen)
	_setup_form.civ_change_requested.connect(func() -> void:
		_civ_screen.open(GameState.db, _setup_form.civilization()))
	_continue.focus_mode = Control.FOCUS_NONE
	_continue.pressed.connect(func() -> void:
		if _is_fresh():
			_show_setup()
		else:
			_close())
	_new_game.text = "Yeni Oyun"
	_new_game.tooltip_text = "Medeniyeti, hızı ve harita boyutunu seçip yeni oyun kur"
	_new_game.pressed.connect(_show_setup)
	_saves_button.text = "Kayıtlı Oyunlar"
	_saves_button.tooltip_text = "Önceki oyunların: birini açınca bıraktığın andan sürer"
	_saves_button.pressed.connect(_show_saves)
	_online_button.text = "Çevrimiçi Oyna"
	_online_button.tooltip_text = "Arkadaşlarınla aynı dünyada: sunucu adresi, ad ve şifre (ilk girişte hesabın açılır)"
	_online_button.pressed.connect(func() -> void: _show_online(""))
	var settings := Button.new()
	settings.text = "Ayarlar"
	settings.tooltip_text = "Köy adı, oyun hızı, ses, görüntü"
	settings.pressed.connect(func() -> void: _open_page(SETTINGS_PAGE))
	var help := Button.new()
	help.text = "Nasıl Oynanır"
	help.pressed.connect(func() -> void:
		GameState.request_mark_help_seen()
		_open_page(HELP_PAGE))
	_leave_online.text = "Tek oyunculuya dön"
	_leave_online.pressed.connect(func() -> void:
		GameState.leave_online()
		_refresh())
	var overview := Button.new()
	overview.text = "Genel Bakış"
	overview.tooltip_text = "Medeniyetlerin askerleri, binaları, hükümdarları ve kahramanları"
	overview.pressed.connect(func() -> void: _open_page(OVERVIEW_PAGE))
	var quit := Button.new()
	quit.text = "Çıkış"
	quit.tooltip_text = "Oyunu kaydet ve kapat"
	quit.pressed.connect(func() -> void:
		if GameState.is_running():
			SaveSystem.save_state(GameState.data)
		get_tree().quit())
	for button: Button in [_continue, _new_game, _saves_button, _online_button, settings, help, overview, _leave_online,
			quit]:
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0, MENU_BUTTON_HEIGHT)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_menu_button(button)
		_main_box.add_child(button)


## Kartın yüksekliği içeriğe göre, ama en fazla ekranın yüksekliği kadar; fazlası kaydırılır.
func _fit_card() -> void:
	if _card_column == null:
		return
	var content := (_card_column.get_parent() as Control).get_combined_minimum_size()
	var limit := get_viewport_rect().size.y - CARD_MARGIN
	_card_scroll.custom_minimum_size = Vector2(maxf(content.x, _card_width - CARD_CONTENT_MARGIN[0]
			- CARD_CONTENT_MARGIN[2]), minf(content.y, limit))


## Yeni oyun kurulum paneli (gizli başlar).
func _build_setup(parent: VBoxContainer) -> void:
	_setup_box.add_theme_constant_override("separation", 12)
	_setup_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_box.visible = false
	parent.add_child(_setup_box)
	var heading := Label.new()
	heading.text = "YENİ OYUN"
	heading.theme_type_variation = &"TitleLabel"
	_setup_box.add_child(heading)
	_setup_box.add_child(_setup_form)
	_setup_warning.text = "Şu anki oyunun Kayıtlı oyunlar'a kaldırılır; oradan istediğin zaman devam edebilirsin."
	_setup_warning.theme_type_variation = &"DangerLabel"
	_setup_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_setup_box.add_child(_setup_warning)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var start := Button.new()
	start.text = "Başla"
	start.focus_mode = Control.FOCUS_NONE
	start.custom_minimum_size = Vector2(0, 48)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.pressed.connect(_start_new_game)
	buttons.add_child(start)
	_setup_box.add_child(buttons)


func _show_setup() -> void:
	if GameState.online or not GameState.is_running():
		return
	_civ_screen.open(GameState.db, GameState.data.civilization, "" if _is_fresh() else
			"Şu anki oyunun Kayıtlı Oyunlar'a kaldırılır; oradan istediğin zaman devam edebilirsin.")


## Medeniyet seçildi: kurulum paneli (hız, harita) o medeniyetle.
func _on_civ_confirmed(civ: String) -> void:
	_setup_form.setup(GameState.db, GameStateData.MODE_SINGLE, civ)
	_setup_warning.visible = not _is_fresh()
	_set_card(true)
	_online_box.hide()
	_setup_box.show()


## Seçeneklerle yeni oyun. İlk açılışta seçilenler hazır oyunla aynıysa (varsayılanlar) yeniden kurmaz.
func _start_new_game() -> void:
	_start_with_options(_setup_form.options())


## Medeniyet seçim ekranının kurulum adımından ("BAŞLA") ya da kart kurulumundan gelen seçeneklerle yeni oyun.
func _start_with_options(options: Dictionary) -> void:
	var s := GameState.data
	_setup_box.hide()
	_set_card(false)
	if not (_is_fresh() and s.speed == int(options["speed"]) and s.map_size == int(options["size"])
			and s.civilization == str(options["civ"])):
		GameState.request_new_game(options)
	else:
		GameState.mark_player_started()
	EventBus.view_requested.emit("fields")
	_close()


## Kayıtlı oyunlar paneli (gizli başlar): her oyun bir satır, "Aç" / "Sil".
func _build_saves(parent: VBoxContainer) -> void:
	_saves_box.add_theme_constant_override("separation", 10)
	_saves_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_saves_box.visible = false
	parent.add_child(_saves_box)
	var heading := Label.new()
	heading.text = "KAYITLI OYUNLAR"
	heading.theme_type_variation = &"TitleLabel"
	_saves_box.add_child(heading)
	var note := Label.new()
	note.text = "Oynamadığın oyunlar bekler: birini açınca bıraktığın andan sürer, şu anki oyunun da buraya kaldırılır."
	note.theme_type_variation = &"MutedLabel"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_saves_box.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, SAVES_LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_saves_box.add_child(scroll)
	_saves_note.theme_type_variation = &"DangerLabel"
	_saves_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_saves_box.add_child(_saves_note)
	_saves_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_saves_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_saves_list)


func _show_saves() -> void:
	if GameState.online or not GameState.is_running():
		return
	GameState.advance(GameClock.now())
	SaveSystem.save_state(GameState.data)   # şu anki oyunun özeti güncel olsun
	_saves_note.text = ""
	_fill_saves()
	_set_card(true)
	_online_box.hide()
	_saves_box.show()


func _fill_saves() -> void:
	for child in _saves_list.get_children():
		_saves_list.remove_child(child)
		child.queue_free()
	var db := GameState.db
	# Tek kişilik oyunlar ve bu bilgisayardaki çevrimiçi sunucu dünyaları (Görkem, 2026-12-13; önceden "Oyun kur"
	# panelindeydi) tek listede, en son oynanan önde.
	var entries: Array[Dictionary] = []
	for game: Dictionary in SaveSystem.list_games():
		if game["current"] and GameState.is_fresh():
			continue   # kendiliğinden kurulmuş, oynanmamış oyun
		entries.append({"online": false, "time": float(game["played"]), "game": game})
	for world: Dictionary in ServerSettings.list_worlds(HostPanel.DATA_DIR):
		entries.append({"online": true, "time": float(world["saved"]), "game": world})
	for joined in _joined_games():
		if not _is_local_url(str(joined["url"])):   # bu bilgisayardaki sunucu yukarıda dünya olarak
			entries.append({"online": true, "joined": true, "time": float(joined.get("time", 0.0)), "game": joined})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["time"] > b["time"])
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "Henüz kayıtlı oyunun yok. \"Yeni Oyun\" ile başla; oyunların burada en son oynadığın önde sıralanır."
		empty.theme_type_variation = &"MutedLabel"
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_saves_list.add_child(empty)
	for entry in entries:
		if entry.get("joined", false):
			_saves_list.add_child(_joined_row(db, entry["game"]))
		else:
			_saves_list.add_child(_world_row(db, entry["game"]) if entry["online"] else _save_row(db, entry["game"]))


## Kayıtlı oyun satırının zaman satırı (Görkem, 2026-12-13: bilgi satırının sonundayken kartın genişliğine sığmayıp
## kesiliyordu; artık kendi satırında).
static func _time_line(label: String, time: float) -> Label:
	var line := Label.new()
	line.theme_type_variation = &"MutedLabel"
	line.text = "%s: %s" % [label, UiText.date_time(time)]
	return line


func _save_row(db: GameDb, game: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var title := Label.new()
	var civ := str(game["civ"]) if db.civilizations.names.has(str(game["civ"])) else db.civilizations.default_id
	title.text = "Tek kişilik  ·  %s  ·  %s" % [game["name"], db.civilizations.names[civ]]
	title.clip_text = true
	texts.add_child(title)
	var info := Label.new()
	info.theme_type_variation = &"MutedLabel"
	var round_text := "tur bitti" if game["round_over"] else "turun %d. günü" % int(game["day"])
	info.text = "%d köy  ·  %s  ·  ×%d  ·  %d×%d harita" % [int(game["villages"]), round_text, int(game["speed"]),
			int(game["map_size"]), int(game["map_size"])]
	info.clip_text = true
	texts.add_child(info)
	texts.add_child(_time_line("Son oynanış", float(game["played"])))
	var newer := int(game["version"]) > SaveCodec.CURRENT_VERSION
	var open := Button.new()
	open.text = "Aç"
	open.focus_mode = Control.FOCUS_NONE
	open.custom_minimum_size = Vector2(80, 40)
	open.disabled = newer
	open.tooltip_text = "Oyunun daha yeni bir sürümüyle kaydedilmiş" if newer else "Bu oyuna geç; şu anki oyun buraya kaldırılır"
	var file := str(game["file"])
	open.pressed.connect(func() -> void:
		if game["current"]:   # anasayfaya oyundan dönüldüyse açık olan oyun: yalnızca kapanır
			_saves_box.hide()
			_set_card(false)
			_close()
		elif GameState.request_open_saved_game(file):
			_saves_box.hide()
			_set_card(false)
			_refresh()
			_close())
	row.add_child(open)
	var remove := Button.new()
	remove.text = "Sil"
	remove.theme_type_variation = &"GhostButton"
	remove.focus_mode = Control.FOCUS_NONE
	remove.custom_minimum_size = Vector2(80, 40)
	remove.tooltip_text = "Çöp kutusuna taşır (iki kez bas)"
	remove.pressed.connect(func() -> void:
		if remove.text == "Sil":
			remove.text = "Emin misin?"
			return
		if (GameState.request_delete_current() if game["current"] else GameState.request_delete_saved_game(file)):
			_fill_saves()
			_refresh())
	row.add_child(remove)
	return card


## Bu bilgisayardaki çevrimiçi sunucu dünyası: oyuncular, gün, hız, harita, takım düzeni. "Aç": dünyayı şu anki yapar
## ve sunucu kurma panelini "Devam ettir" seçili açar (ad, şifre, "Sunucuyu başlat"); "Sil": dünyayı ve hesaplarını
## çöp kutusuna. Sunucu çalışırken dünya dosyalarına dokunulmaz.
func _world_row(db: GameDb, world: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var names: PackedStringArray = world["names"]
	var title := Label.new()
	title.text = "Çevrimiçi  ·  %d oyuncu%s" % [int(world["players"]), ": " + ", ".join(names) if not names.is_empty() else ""]
	title.clip_text = true
	title.tooltip_text = ", ".join(names)
	texts.add_child(title)
	var info := Label.new()
	info.theme_type_variation = &"MutedLabel"
	info.text = "turun %d. günü  ·  ×%d  ·  %s  ·  %s" % [int(world["day"]), int(world["speed"]),
			UiText.map_size_name(int(world["map_size"])), db.teams.mode(str(world.get("team_mode", "")))["name"]]
	info.clip_text = true
	texts.add_child(info)
	texts.add_child(_time_line("Son kayıt", float(world["saved"])))
	var id := str(world["id"])
	var open := Button.new()
	open.text = "Aç"
	open.focus_mode = Control.FOCUS_NONE
	open.custom_minimum_size = Vector2(80, 40)
	open.tooltip_text = "Bu dünyanın sunucusunu bu bilgisayarda başlat (ad ve şifreyle)"
	open.pressed.connect(func() -> void:
		if _host_panel.server_running():
			_saves_note.text = "Bu bilgisayarda zaten bir sunucu çalışıyor; önce o sunucu penceresini kapat."
			return
		if not world["current"] and not ServerSettings.activate_world(HostPanel.DATA_DIR, id):
			_saves_note.text = "Dünya açılamadı."
			return
		_open_host(true))
	row.add_child(open)
	var remove := Button.new()
	remove.text = "Sil"
	remove.theme_type_variation = &"GhostButton"
	remove.focus_mode = Control.FOCUS_NONE
	remove.custom_minimum_size = Vector2(80, 40)
	remove.tooltip_text = "Dünyayı ve hesaplarını çöp kutusuna taşır (iki kez bas)"
	remove.pressed.connect(func() -> void:
		if remove.text == "Sil":
			remove.text = "Emin misin?"
			return
		if _host_panel.server_running():
			_saves_note.text = "Bu bilgisayarda bir sunucu çalışıyor; önce o sunucu penceresini kapat."
			return
		if ServerSettings.delete_world(HostPanel.DATA_DIR, id):
			_fill_saves()
		else:
			_saves_note.text = "Dünya silinemedi.")
	row.add_child(remove)
	return card


## Katılınan çevrimiçi oyun (Görkem, 2026-12-13): arkadaşlar ilk kez "Çevrimiçi Oyna"dan girer (adres, ad,
## şifre); giriş başarılı olunca bilgiler bu bilgisayarda (user://client.cfg › joined; şifre dahil) saklanır ve
## oyun Kayıtlı Oyunlar'da görünür. "Aç" aynı bilgilerle yeniden bağlanır, "Sil" kaydı unutur (sunucudaki oyun durur).
func _joined_row(db: GameDb, joined: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var civ := str(joined.get("civ", ""))
	var title := Label.new()
	title.text = "Çevrimiçi  ·  %s%s" % [str(joined.get("capital", joined["name"])),
			"  ·  " + db.civilizations.names[civ] if db.civilizations.names.has(civ) else ""]
	title.clip_text = true
	texts.add_child(title)
	var info := Label.new()
	info.theme_type_variation = &"MutedLabel"
	info.text = "sunucu %s  ·  adın %s  ·  ×%d  ·  %s" % [_url_host(str(joined["url"])),
			str(joined["name"]), int(joined.get("speed", 0)), UiText.map_size_name(int(joined.get("map_size", 0)))]
	info.clip_text = true
	texts.add_child(info)
	texts.add_child(_time_line("Son giriş", float(joined.get("time", 0.0))))
	var open := Button.new()
	open.text = "Aç"
	open.focus_mode = Control.FOCUS_NONE
	open.custom_minimum_size = Vector2(80, 40)
	open.tooltip_text = "Bu oyuna yeniden bağlan (sunucusu açık olmalı)"
	open.pressed.connect(func() -> void:
		_url.text = str(joined["url"])
		_name.text = str(joined["name"])
		_password.text = str(joined.get("password", ""))
		_show_online("", false)
		_on_connect())
	row.add_child(open)
	var remove := Button.new()
	remove.text = "Sil"
	remove.theme_type_variation = &"GhostButton"
	remove.focus_mode = Control.FOCUS_NONE
	remove.custom_minimum_size = Vector2(80, 40)
	remove.tooltip_text = "Bu bilgisayardan unut (sunucudaki oyunun silinmez; iki kez bas)"
	remove.pressed.connect(func() -> void:
		if remove.text == "Sil":
			remove.text = "Emin misin?"
			return
		_forget_joined(str(joined["key"]))
		_fill_saves())
	row.add_child(remove)
	return card


## Katılınan çevrimiçi oyunlar (user://client.cfg › joined): {key, url, name, password, time, capital, civ, speed,
## map_size}.
static func _joined_games() -> Array[Dictionary]:
	var config := ConfigFile.new()
	config.load(CLIENT_CONFIG)
	var result: Array[Dictionary] = []
	if not config.has_section("joined"):
		return result
	for key: String in config.get_section_keys("joined"):
		var value: Variant = config.get_value("joined", key)
		if value is Dictionary and value.has("url") and value.has("name"):
			var entry: Dictionary = value.duplicate()
			entry["key"] = key
			result.append(entry)
	return result


## Girişi başarılı olan "Çevrimiçi Oyna" bilgilerini (ve oyunun özetini) Kayıtlı Oyunlar için saklar.
func _remember_joined() -> void:
	if _pending_login.is_empty() or not GameState.is_running():
		return
	var s := GameState.data
	var key := ("%s|%s" % [_pending_login["url"], str(_pending_login["name"]).to_lower()]).replace("=", "-").replace(" ", "_")
	var entry := _pending_login.duplicate()
	entry["time"] = Time.get_unix_time_from_system()
	entry["capital"] = s.capital().name if s.capital() != null else ""
	entry["civ"] = s.civilization
	entry["speed"] = s.speed
	entry["map_size"] = s.map_size
	var config := ConfigFile.new()
	config.load(CLIENT_CONFIG)
	config.set_value("joined", key.uri_encode(), entry)
	config.save(CLIENT_CONFIG)
	_pending_login = {}


static func _forget_joined(key: String) -> void:
	var config := ConfigFile.new()
	config.load(CLIENT_CONFIG)
	if config.has_section_key("joined", key):
		config.erase_section_key("joined", key)
		config.save(CLIENT_CONFIG)


static func _is_local_url(url: String) -> bool:
	return url.contains("127.0.0.1") or url.contains("localhost")


## "ws://100.1.2.3:7777" → "100.1.2.3:7777".
static func _url_host(url: String) -> String:
	return url.get_slice("://", 1) if url.contains("://") else url


## Sunucu kurma paneli (`use_existing`: şu anki sunucu dünyasıyla devam; değilse yeni dünya).
func _open_host(use_existing: bool) -> void:
	_set_card(true)
	_host_panel.show()
	_host_panel.open(_name.text.strip_edges(), use_existing)


## Çevrimiçi giriş formu (gizli başlar).
func _build_online(parent: VBoxContainer) -> void:
	_online_box.add_theme_constant_override("separation", 10)
	_online_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_online_box.visible = false
	parent.add_child(_online_box)
	var heading := Label.new()
	heading.text = "ÇEVRİMİÇİ OYNA"
	heading.theme_type_variation = &"EyebrowLabel"
	_online_box.add_child(heading)
	var config := ConfigFile.new()
	config.load(CLIENT_CONFIG)
	for field: Array in [[_url, "Sunucu adresi", str(config.get_value("online", "url", DEFAULT_URL))],
			[_name, "Adın", str(config.get_value("online", "name", ""))], [_password, "Şifren", ""]]:
		var edit: LineEdit = field[0]
		edit.placeholder_text = field[1]
		edit.text = field[2]
		edit.custom_minimum_size = Vector2(0, 40)
		edit.text_changed.connect(func(_text: String) -> void: _schedule_check())
		_online_box.add_child(edit)
	_password.secret = true
	_password.text_submitted.connect(func(_text: String) -> void:
		if _connect.visible and _check_result in [ServerCore.CHECK_OK, ServerCore.CHECK_NEW, LoginCheck.OLD_SERVER]:
			_on_connect()
		else:
			_schedule_check(0.0))
	add_child(_login_check)
	_login_check.checked.connect(_on_checked)
	var civ_heading := Label.new()
	civ_heading.text = "MEDENİYETİN (yeni hesapta)"
	civ_heading.theme_type_variation = &"EyebrowLabel"
	_civ_box.add_child(civ_heading)
	_civ_box.add_child(_civ)
	_civ_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_civ.setup(GameState.db, str(config.get_value("online", "civ", "")))
	_civ_box.add_child(_team)
	_civ_box.visible = false
	_url.text_submitted.connect(func(_text: String) -> void:
		_url.text = normalize_url(_url.text)
		_schedule_check(0.0))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.theme_type_variation = &"MutedLabel"
	_online_box.add_child(_status)   # denetimin sonucu alanların hemen altında
	_online_box.add_child(_civ_box)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_connect.text = "Bağlan"
	_connect.focus_mode = Control.FOCUS_NONE
	_connect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_connect.visible = false
	_connect.pressed.connect(func() -> void:
		if _check_result == LoginCheck.UNREACHABLE:
			_schedule_check(0.0)   # "Yeniden dene"
		else:
			_on_connect())
	buttons.add_child(_connect)
	_online_box.add_child(buttons)
	_online_box.add_child(HSeparator.new())
	var host_note := Label.new()
	host_note.text = "Arkadaşlarınla oynamak için sunucu sen olabilirsin: ayarları seç, sunucu bu bilgisayarda açılsın."
	host_note.theme_type_variation = &"MutedLabel"
	host_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_online_box.add_child(host_note)
	var host := Button.new()
	host.text = "Oyun kur (sunucu ol)"
	host.theme_type_variation = &"GhostButton"
	host.focus_mode = Control.FOCUS_NONE
	host.pressed.connect(func() -> void: _open_host(false))
	_online_box.add_child(host)


## Çevrimiçi formu açar; `check`: ad ve şifre yazılıysa hemen denetlenir (kayıtlı oyunun "Aç"ı denetimsiz bağlanır).
func _show_online(status: String, check: bool = true) -> void:
	_set_card(true)
	_online_box.show()
	_connect.disabled = false
	if check:
		_schedule_check(0.0)
	if not status.is_empty():
		_set_status(status, &"DangerLabel")


## Ad/şifre denetimini yeniden başlatır (yazdıkça kısa bir gecikmeyle). Bağlan düğmesi sonuç gelene kadar gizli.
func _schedule_check(delay: float = LoginCheck.DELAY_SEC) -> void:
	_check_result = ""
	_connect.visible = false
	_civ_box.visible = false
	var url := _url.text.strip_edges()
	var player_name := _name.text.strip_edges()
	if url.is_empty() or player_name.is_empty() or _password.text.is_empty():
		_login_check.cancel()
		_set_status("Sunucu adresini, adını ve şifreni yaz. Bilgiler denetlenince \"Bağlan\" çıkar.", &"MutedLabel")
		return
	_set_status("Ad ve şifre denetleniyor…", &"MutedLabel")
	_login_check.request(normalize_url(url), player_name, _password.text, delay)


## Denetimin sonucu: doğruysa Bağlan, yeni adsa "Yeni oyuncu olarak katıl" (medeniyet ve takım seçimiyle), değilse
## neyin yanlış olduğu.
func _on_checked(result: String, lobby: bool) -> void:
	_check_result = result
	_connect.visible = false
	_civ_box.visible = false
	match result:
		ServerCore.CHECK_OK:
			_set_status("Ad ve şifre doğru.", &"SuccessLabel")
			_show_connect("Bağlan")
		ServerCore.CHECK_NEW:
			_set_status(("Bu adla kayıtlı oyuncu yok. Adını doğru yazdıysan yeni oyuncu olarak katılabilirsin: şifren "
					+ "bu ad için kaydedilir.%s") % (" Takımını ve medeniyetini lobide seçeceksin." if lobby else ""),
					&"MutedLabel")
			_show_connect("Yeni oyuncu olarak katıl")
			if not lobby:
				_civ_box.visible = true
				_team.fetch(normalize_url(_url.text))
		ServerAccounts.FAIL_WRONG_PASSWORD:
			_set_status("Şifre yanlış.", &"DangerLabel")
		ServerCore.FAIL_WORLD_FULL:
			_set_status("Kullanıcı adı yanlış: bu adla oyuncu yok, dünyada yeni oyuncuya yer de kalmadı.", &"DangerLabel")
		LoginCheck.UNREACHABLE:
			_set_status("Sunucuya ulaşılamadı. Adresi denetle; sunucu açık mı?", &"DangerLabel")
			_show_connect("Yeniden dene")
		LoginCheck.OLD_SERVER:
			_set_status("Sunucu eski sürüm: ad ve şifre bağlanmadan denetlenemiyor.", &"MutedLabel")
			_show_connect("Bağlan")
		_:
			_set_status(UiText.net_error(result), &"DangerLabel")


func _show_connect(text: String) -> void:
	_connect.text = text
	_connect.visible = true
	_connect.disabled = false


func _set_status(text: String, variation: StringName) -> void:
	_status.text = text
	_status.theme_type_variation = variation


## Kullanıcının yazdığı sunucu adresini tamamlar: "100.1.2.3" → "ws://100.1.2.3:7777" (şema ve port yoksa
## varsayılanlar; "http(s)://" yazıldıysa "ws(s)://"). Boşsa varsayılan adres.
static func normalize_url(text: String) -> String:
	var url := text.strip_edges()
	if url.is_empty():
		return DEFAULT_URL
	if url.begins_with("http://"):
		url = "ws://" + url.substr(7)
	elif url.begins_with("https://"):
		url = "wss://" + url.substr(8)
	elif not url.contains("://"):
		url = "ws://" + url
	var rest := url.substr(url.find("://") + 3)
	var host := rest.split("/")[0]
	if not host.contains(":"):
		var default_port := DEFAULT_URL.substr(DEFAULT_URL.rfind(":"))
		url = url.replace("://" + host, "://" + host + default_port)
	return url


func _on_connect() -> void:
	var config := ConfigFile.new()
	config.load(CLIENT_CONFIG)
	_url.text = normalize_url(_url.text)
	config.set_value("online", "url", _url.text)
	config.set_value("online", "name", _name.text.strip_edges())
	config.set_value("online", "civ", _civ.selected())
	config.save(CLIENT_CONFIG)
	_login_check.cancel()
	_connect.disabled = true
	_pending_login = {"url": _url.text.strip_edges(), "name": _name.text.strip_edges(), "password": _password.text}
	var is_new := _check_result == ServerCore.CHECK_NEW
	GameState.connect_online(_url.text.strip_edges(), _name.text.strip_edges(), _password.text,
			_civ.selected() if is_new else "", _team.selected() if is_new else -1)


func _on_net_status(state: String, detail: String) -> void:
	if _host_panel.is_hosting():
		return   # kurulum paneli kendisi gösterir (adresler, hata)
	match state:
		"connecting":
			_status.text = "Bağlanıyor…"
			_status.theme_type_variation = &"MutedLabel"
		"lobby":
			_password.text = ""
			_connect.disabled = false
			_open_lobby()
		"left":
			show()
			_refresh()
			_online_box.hide()
			_set_card(false)
		"online":
			_remember_joined()
			_password.text = ""
			_online_box.hide()
			_set_card(false)
			# Anasayfa yalnızca gizlenmemeli, kapanmalı (home_closed): Görkem, 2026-12-16, lobiden çevrimiçi oyuna
			# geçince anasayfanın yağmur sesi sürüyordu (Sound anasayfada sanıyordu).
			_close()
			EventBus.notification_posted.emit("Çevrimiçi: %s" % GameState.data.capital().name, "success")
		"error":
			if not _connect.visible:
				_show_connect("Bağlan")
			_connect.disabled = false
			_set_status(UiText.net_error(detail), &"DangerLabel")
			if not visible:
				show()
				_show_online(UiText.net_error(detail), false)
		"closed":
			show()
			_refresh()
			_show_online("Sunucuyla bağlantı koptu. Şifreni yazınca yeniden bağlanabilirsin.", false)


func _refresh() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var fresh := _is_fresh()
	_continue.text = "Oyuna dön"   # yalnızca çevrimiçide (tek oyunculuda Kayıtlı Oyunlar › şu anki oyun)
	_continue.visible = GameState.online
	_new_game.visible = not GameState.online
	_leave_online.visible = GameState.online
	_saves_button.visible = not GameState.online
	_online_button.text = "Yeniden Bağlan" if GameState.online else "Çevrimiçi Oyna"
	if fresh:
		_summary.text = "Kayıtlı Oyunlar'dan bir oyunu aç ya da Yeni Oyun ile başla."
	else:
		var round_text := "tur bitti" if s.round_over else "turun %d. günü" % (floori(s.round_elapsed_days) + 1)
		_summary.text = "Son oyun: %s · %s · %d köy · %s · ZP %s" % [s.capital().name, Titles.current(db, s)["name"],
				s.villages.size(), round_text, UiText.number(floori(Victory.player_vp(s)))]


## Henüz oynanmamış (ilk açılışta kendiliğinden kurulmuş) tek oyunculu oyun.
func _is_fresh() -> bool:
	return GameState.is_fresh()


func _close() -> void:
	hide()
	GameClock.unfreeze()
	EventBus.home_closed.emit()
	if GameState.is_running() and not GameState.data.help_seen:
		GameState.request_mark_help_seen()
		EventBus.view_requested.emit("help")
