extends ColorRect
## Biten oyunun sayfası (Görkem'in isteği, 2026-12-13: "biten oyunda yalnızca kazanan medeniyetin kazandığını gösteren
## bir sayfa"; önceden tur sonu penceresi özet, sıralama ve "Oynamaya devam et" içeriyordu). Tur bitince dünya durur
## (Victory.is_finished, Simulation) ve bu sayfa oyunun önünde kalır: arkada anasayfanın taş salonu, ortada parşömen
## kartta kazanan medeniyetin köy çizimi (civilizations.json › preview), amblemi ve "Kazanan: <medeniyet>", kazananın
## adı ("Kazandın!" / "X kazandı") ve toplam ZP;
## tek düğme "Anasayfa". Biten bir oyun kayıtlı oyunlardan açılınca da görünür. Durumu yalnızca okur.

const EMBLEM_SIZE := 96
const CITY_HEIGHT := 260
const CARD_WIDTH := 760

var _background := TextureRect.new()
var _emblem := TextureRect.new()
var _city := TextureRect.new()
var _civ := Label.new()
var _winner := Label.new()
var _detail := Label.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	color = Color(0.04, 0.035, 0.03, 1.0)
	_build()
	hide()
	EventBus.round_ended.connect(_refresh)
	EventBus.state_loaded.connect(_refresh)


## Açıkken klavye kısayolları oyuna geçmesin (Esc de kapatmaz: oyun bitti).
func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		get_viewport().set_input_as_handled()


func _build() -> void:
	_background.set_anchors_preset(Control.PRESET_FULL_RECT)
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.texture = load(TitleScreen.BACKGROUND) as Texture2D if ResourceLoader.exists(TitleScreen.BACKGROUND) else null
	add_child(_background)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.025, 0.02, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	card.add_theme_stylebox_override("panel", TitleScreen._card_style())
	card.theme = TitleScreen._card_theme()
	center.add_child(card)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var eyebrow := Label.new()
	eyebrow.text = "OYUN BİTTİ"
	eyebrow.theme_type_variation = &"EyebrowLabel"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(eyebrow)
	_city.custom_minimum_size = Vector2(0, CITY_HEIGHT)
	_city.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_city.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_city.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_city.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_city)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 16)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title_row)
	_emblem.custom_minimum_size = Vector2(EMBLEM_SIZE, EMBLEM_SIZE)
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(_emblem)
	_civ.theme_type_variation = &"TitleLabel"
	_civ.add_theme_font_size_override("font_size", 40)
	title_row.add_child(_civ)
	_winner.theme_type_variation = &"ValueLabel"
	_winner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_winner.add_theme_font_size_override("font_size", 24)
	column.add_child(_winner)
	_detail.theme_type_variation = &"MutedLabel"
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_detail)
	var home := Button.new()
	home.text = "Anasayfa"
	home.focus_mode = Control.FOCUS_NONE
	home.custom_minimum_size = Vector2(260, 52)
	home.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	home.pressed.connect(func() -> void: EventBus.home_requested.emit())
	column.add_child(home)


## Oyun bittiyse kazananı gösterir, bitmediyse gizlenir (her durum yüklenişinde ve tur bitince).
func _refresh() -> void:
	if not GameState.is_running() or not Victory.is_finished(GameState.data):
		hide()
		return
	var db := GameState.db
	var s := GameState.data
	var winner := Victory.winner_row(s)
	if winner.is_empty():
		winner = s.round_result[0]
	var civ := UiText.winner_civ(db, s, winner)
	var city := str(db.civilizations.previews.get(civ, ""))
	_city.texture = load(city) as Texture2D if not city.is_empty() and ResourceLoader.exists(city) else null
	_city.visible = _city.texture != null
	_emblem.texture = Icons.texture(db, "civ_" + civ, 256)
	_civ.text = "Kazanan: %s" % UiText.standings_row_civ(db, s, winner)
	var won := Victory.player_won(s)
	var team: bool = winner.get("kind", "") == Victory.HOLDER_ALLIANCE
	_winner.text = ("Kazandınız! (%s)" % winner["name"] if team else "Kazandın!") if won \
			else "%s kazandı" % str(winner.get("name", ""))
	_detail.text = "%d oyun günü sonunda %s Zafer Puanı" % [roundi(db.victory.round_days),
			UiText.number(floori(float(winner.get("vp", 0.0))))]
	show()
