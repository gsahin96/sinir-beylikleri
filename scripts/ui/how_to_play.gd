class_name HowToPlay
extends VBoxContainer
## "Nasıl oynanır" kısa özeti (Görkem'in isteği, 2026-12-13): tıklayarak geçilen altı sayfa, Giriş → Gelişme →
## Sonuç. Okuyan oyunun amacını anlasın: tur sonunda en çok Zafer Puanı (ZP) biriktiren kazanır; bunun için ekonomi,
## askerî güç ve diplomasi. Her sayfada oyunun kendi çizimleri (Osmanlı binaları, asker çizimleri, simgeler). Sayılar
## veriden. Ayrıntılı kılavuz HelpPage'in uzun metnidir ("Ayrıntılı kılavuz" düğmesi `details_requested` yayınlar).

signal finished
signal details_requested

const IMAGE_HEIGHT := 190
const BUILDING := "res://assets/buildings/osmanli/%s.png"
const FIGURE := "res://assets/figures/%s.png"
const CITY := "res://assets/ui/sehir_osmanli.png"

var _index := 0
var _section := Label.new()
var _counter := Label.new()
var _title := Label.new()
var _images := HBoxContainer.new()
var _text := Label.new()
var _dots := Label.new()
var _prev := Button.new()
var _next := Button.new()


func _init() -> void:
	add_theme_constant_override("separation", 14)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_section.theme_type_variation = &"EyebrowLabel"
	_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_counter.theme_type_variation = &"MutedLabel"
	top.add_child(_section)
	top.add_child(_counter)
	add_child(top)
	_title.theme_type_variation = &"TitleLabel"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_title)
	_images.alignment = BoxContainer.ALIGNMENT_CENTER
	_images.add_theme_constant_override("separation", 18)
	_images.custom_minimum_size = Vector2(0, IMAGE_HEIGHT)
	_images.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_images)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(560, 150)
	_text.add_theme_font_size_override("font_size", 17)
	add_child(_text)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prev.text = "‹ Önceki"
	_prev.focus_mode = Control.FOCUS_NONE
	_prev.custom_minimum_size = Vector2(140, 46)
	_prev.pressed.connect(func() -> void: _show(_index - 1))
	_dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dots.theme_type_variation = &"MutedLabel"
	_dots.add_theme_font_size_override("font_size", 20)
	_next.focus_mode = Control.FOCUS_NONE
	_next.custom_minimum_size = Vector2(160, 46)
	_next.pressed.connect(func() -> void:
		if _index >= _slides().size() - 1:
			finished.emit()
		else:
			_show(_index + 1))
	nav.add_child(_prev)
	nav.add_child(_dots)
	nav.add_child(_next)
	add_child(nav)
	var details := Button.new()
	details.text = "Ayrıntılı kılavuz"
	details.theme_type_variation = &"GhostButton"
	details.focus_mode = Control.FOCUS_NONE
	details.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	details.tooltip_text = "Tüm kurallar tek sayfada"
	details.pressed.connect(func() -> void: details_requested.emit())
	add_child(details)


## Baştan açar.
func restart() -> void:
	_show(0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	if event.keycode == KEY_RIGHT:
		get_viewport().set_input_as_handled()
		_next.pressed.emit()
	elif event.keycode == KEY_LEFT and _index > 0:
		get_viewport().set_input_as_handled()
		_show(_index - 1)


func _show(index: int) -> void:
	var slides := _slides()
	_index = clampi(index, 0, slides.size() - 1)
	var slide: Dictionary = slides[_index]
	_section.text = str(slide["section"])
	_counter.text = "%d / %d" % [_index + 1, slides.size()]
	_title.text = str(slide["title"])
	_text.text = str(slide["text"])
	for child in _images.get_children():
		_images.remove_child(child)
		child.queue_free()
	for path: String in slide["images"]:
		var texture := BuildingImages.texture(path)
		if texture == null:
			continue
		var rect := TextureRect.new()
		rect.texture = texture
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ratio := texture.get_width() / float(maxi(1, texture.get_height()))
		rect.custom_minimum_size = Vector2(roundf(IMAGE_HEIGHT * minf(ratio, 2.6)), IMAGE_HEIGHT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_images.add_child(rect)
	var dots := PackedStringArray()
	for i in slides.size():
		dots.append("●" if i == _index else "○")
	_dots.text = " ".join(dots)
	_prev.disabled = _index == 0
	_next.text = "Bitir" if _index == slides.size() - 1 else "Sonraki ›"


## Sayfalar: {section, title, text, images}. Sayılar veriden.
func _slides() -> Array[Dictionary]:
	var days := 30
	var db: GameDb = GameData.db if GameData.is_valid() else null
	if db != null:
		days = roundi(db.victory.round_days)
	return [
		{"section": "GİRİŞ", "title": "Amacın: en çok Zafer Puanı",
			"text": ("Sınır boylarında küçük bir köyle başlarsın. Bir tur %d oyun günü sürer. Tur bitince en çok Zafer "
					+ "Puanı (ZP) biriktiren kazanır. Köyünü büyüt, ordunu kur, komşularını alt et: hepsi ZP içindir.") % days,
			"images": [CITY]},
		{"section": "GİRİŞ", "title": "Zafer Puanı nereden gelir?",
			"text": ("Harita rakip beyliklerin çevresinde bölgelere ayrılır. Bölgede nüfusu en yüksek olan bölgeyi "
					+ "tutar ve her gün ZP kazanır; ZP o bölgedeki köylerinde birikir. Bir köyü Reis'le fethedersen "
					+ "birikmiş ZP'si de seninle gelir; köyünü kaybedersen içindeki ZP de gider. Mancınık bir köyün "
					+ "Konak'ını yıkarsa ZP'si silinir."),
			"images": [BUILDING % "saray_3", FIGURE % "subasi"]},
		{"section": "GELİŞME", "title": "Ekonomi: kaynak, depo, bina",
			"text": ("Dört kaynak var: kereste, kil, demir ve tahıl. Araziler sekmesindeki alanları yükselterek üretimi "
					+ "artır; Depo ve Tahıl Ambarı ne kadar saklayacağını belirler. Merkez Konak inşaatı hızlandırır ve "
					+ "yeni binaların yolunu açar. Vali atarsan sıradaki işleri sen yokken de yapar."),
			"images": [BUILDING % "konak_3", BUILDING % "depo_3", BUILDING % "ambar_3"]},
		{"section": "GELİŞME", "title": "Askerî güç: ordu ve fetih",
			"text": ("Kışla ve Ahır'da asker eğit. Eşkıya obalarını yağmala, vahaları kahramanınla ilhak et. Sur ve Sığınak "
					+ "köyünü korur. Güçlenince Reis'li ordularla rakip beylikleri fethet: bölgede nüfusun artar, "
					+ "biriken ZP'leri de senin olur."),
			"images": [FIGURE % "mizrakci", FIGURE % "kilic", FIGURE % "akinci"]},
		{"section": "GELİŞME", "title": "Diplomasi: takım",
			"text": ("Yendiğin beylik her yenilgide daha çok savunma askeri yetiştirir; Reis'le fethetmek kalıcıdır. Çevrimiçi oyunda takım "
					+ "arkadaşlarına destek birlikleri gönderir, birlikte savunursun. Sarayda yetiştirdiğin hükümdarlar "
					+ "ordularına katılıp onları güçlendirir."),
			"images": [BUILDING % "pazar_3", BUILDING % "cami_3"]},
		{"section": "SONUÇ", "title": "Tur sonu: kazanan belli olur",
			"text": ("%d. günün sonunda ZP donar ve sıralama çıkar: en çok ZP'si olan oyuncu (takımlı oyunda takım) "
					+ "kazanır. Yol boyunca kazandığın unvanlar yeni köy hakları ve birlikler açar. Hazırsan Yeni Oyun ile "
					+ "başla; ayrıntılar için Ayrıntılı kılavuz'a bakabilirsin.") % days,
			"images": [BUILDING % "kisla_3", BUILDING % "sur_3", BUILDING % "medrese_3"]},
	]
