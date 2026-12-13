extends ColorRect
## "Sen yokken neler oldu?" (Görkem'in isteği, 2026-12-11): oyun açılınca çevrimdışı geçen sürede olanları vali
## anlatır. Solda valinin portresi (medeniyete göre, visuals.json › portraits "vali_<medeniyet>"), sağda geçen süre ve
## bölümler (İnşaat, Ordu ve seferler, Araştırma, Kahraman ve yükseliş; UiText.away_summary_sections). Açılış ekranının
## altında durur (HUD'da ondan önce): açılış ekranı kapanınca görünür. Durumu yalnızca okur.

const CARD_WIDTH := 760
const PORTRAIT_SIZE := 150
const LIST_HEIGHT := 420

var _portrait_box := Control.new()
var _subtitle := Label.new()
var _list := VBoxContainer.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0.05, 0.07, 0.1, 0.55)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	hide()
	EventBus.away_summary_ready.connect(_open)
	if not GameState.away_summary.is_empty():
		_open(GameState.away_summary)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("clear_selection"):
		hide()
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	center.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	card.add_child(row)
	_portrait_box.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_portrait_box)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	row.add_child(column)
	var eyebrow := Label.new()
	eyebrow.text = "VALİ BİLDİRİYOR"
	eyebrow.theme_type_variation = &"EyebrowLabel"
	column.add_child(eyebrow)
	var title := Label.new()
	title.text = "Sen yokken neler oldu?"
	title.theme_type_variation = &"TitleLabel"
	column.add_child(title)
	_subtitle.theme_type_variation = &"MutedLabel"
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_subtitle)
	column.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	var ok := Button.new()
	ok.text = "Tamam"
	ok.focus_mode = Control.FOCUS_NONE
	ok.custom_minimum_size = Vector2(0, 44)
	ok.pressed.connect(hide)
	column.add_child(ok)


func _open(summary: Dictionary) -> void:
	var db := GameState.db
	if db == null or summary.is_empty():
		return
	if GameState.is_running() and Victory.is_finished(GameState.data):
		return   # biten oyunda yalnızca kazanan sayfası (RoundEndWindow)
	for child in _portrait_box.get_children():
		child.queue_free()
	_portrait_box.add_child(Portraits.rect(db, Portraits.governor_id(db, GameState.data.civilization), PORTRAIT_SIZE))
	_subtitle.text = "Hoş geldin! Sen yokken %s geçti. Olanlar şunlar:" % UiText.long_duration(float(summary.get("away", 0.0)))
	for child in _list.get_children():
		child.queue_free()
	for section: Dictionary in UiText.away_summary_sections(db, summary):
		var heading := Label.new()
		heading.text = str(section["title"])
		heading.theme_type_variation = &"EyebrowLabel"
		_list.add_child(heading)
		for line: String in section["lines"]:
			var label := Label.new()
			label.text = "•  " + line
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_list.add_child(label)
	show()
