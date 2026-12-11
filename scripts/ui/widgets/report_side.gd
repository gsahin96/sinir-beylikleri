class_name ReportSide
extends VBoxContainer
## Savaş raporunun bir tarafı: üstte renkli etiket ("Saldıran" kırmızı / "Savunan" yeşil) ve başlık, altında
## çizgili tablo. Tablonun ilk bölümünde sütun başlıkları birliklerin küçük simgeleri (visuals.json › icons
## `unit_<kimlik>`, kahraman `unit_hero`; simgesi olmayan birlikte adı),
## satırlar Askerler / Kayıplar / (varsa) İyileşen; sıfırlar soluk. İkinci bölüm iki sütunlu bilgi satırları
## (Ganimet, Bilgi …). Başlıksız kullanılırsa yalnızca bilgi satırlarından oluşan bir tablodur (Konu, Gönderildi).

const ROLE_ATTACKER := "attacker"
const ROLE_DEFENDER := "defender"
## Kahraman sütununun kimliği (portre kimliğiyle aynı; birlik kimliği olamaz).
const HERO_COLUMN := VisualsDef.HERO_PORTRAIT
const ICON_SIZE := 28
## Birlik simgesinin visuals.json › icons önekidir: unit_<birlik kimliği>, kahraman unit_hero.
const ICON_PREFIX := "unit_"
const LABEL_WIDTH := 132.0
const COLUMN_WIDTH := 56.0
## Sayı hücrelerinin yazı boyu (sıfır, kayıp ve asker aynı boyda).
const NUMBER_FONT_SIZE := 16

var _table: PanelContainer
var _rows: VBoxContainer


func _init() -> void:
	add_theme_constant_override("separation", 6)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Renkli etiket ve yanında başlık (ör. "Saldıran" · "Bey · köyü: Kızılöz"). `tile_id` ("x,y") verilirse başlık
## bağlantıdır: tıklayınca harita açılır ve o kare seçilir (Görkem'in isteği, 2026-12-11: baskın yapan obayı bulup
## temizleyebilmek için).
func set_header(role: String, badge_text: String, title: String, tile_id: String = "") -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := PanelContainer.new()
	badge.theme_type_variation = &"AttackerBadge" if role == ROLE_ATTACKER else &"DefenderBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_label := Label.new()
	badge_label.theme_type_variation = &"BadgeLabel"
	badge_label.text = badge_text
	badge.add_child(badge_label)
	header.add_child(badge)
	if tile_id.is_empty():
		var title_label := Label.new()
		title_label.theme_type_variation = &"AccentLabel"
		title_label.text = title
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		header.add_child(title_label)
	else:
		var link := LinkButton.new()
		link.text = title + "  ›  haritada göster"
		link.tooltip_text = "Haritayı aç ve bu kareyi seç"
		link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
		link.focus_mode = Control.FOCUS_NONE
		link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		link.pressed.connect(func() -> void:
			EventBus.view_requested.emit("map")
			EventBus.selection_requested.emit("tile", tile_id))
		header.add_child(link)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(spacer)
	add_child(header)
	move_child(header, 0)


## Birlik tablosu. `columns`: birlik kimlikleri ve isteğe bağlı HERO_COLUMN (kahraman: 1 asker, öldüyse 1 kayıp).
## `healed` içinde sıfırdan büyük değer varsa "İyileşen" satırı eklenir. Sütun yoksa "Askerler: yok" satırı.
func set_troops(db: GameDb, columns: Array[String], troops: Dictionary, losses: Dictionary,
		healed: Dictionary = {}, hero: Dictionary = {}) -> void:
	if columns.is_empty():
		add_info_text("Askerler", "Birlik yok", &"MutedLabel")
		return
	var grid := GridContainer.new()
	grid.columns = columns.size() + 1
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_table().add_child(grid)
	_table.get_child(0).move_child(grid, 0)

	grid.add_child(_label_cell(""))
	for id in columns:
		grid.add_child(_icon_cell(db, id))
	var show_healed := false
	for id: Variant in healed:
		if int(healed[id]) > 0:
			show_healed = true
	var rows: Array = [["Askerler", troops, &""], ["Kayıplar", losses, &"DangerLabel"]]
	if show_healed:
		rows.append(["İyileşen", healed, &"SuccessLabel"])
	var hero_died := bool(hero.get("died", false))
	for row: Array in rows:
		grid.add_child(_label_cell(row[0]))
		var values: Dictionary = row[1]
		for id in columns:
			var n := 0
			if id == HERO_COLUMN:
				match str(row[0]):
					"Askerler":
						n = 1
					"Kayıplar":
						n = 1 if hero_died else 0
			else:
				n = int(values.get(id, 0))
			grid.add_child(_number_cell(n, row[2]))


## İki sütunlu bilgi satırı: solda başlık, sağda verilen düğüm.
func add_info(label: String, content: Control) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(_label_cell(label))
	var cell := _cell(&"ReportCell")
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_child(content)
	grid.add_child(cell)
	_ensure_table().add_child(grid)


func add_info_text(label: String, text: String, variation: StringName = &"") -> void:
	var content := Label.new()
	content.text = text
	content.theme_type_variation = variation
	content.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_info(label, content)


func _ensure_table() -> VBoxContainer:
	if _table == null:
		_table = PanelContainer.new()
		_table.theme_type_variation = &"ReportTable"
		_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rows = VBoxContainer.new()
		_rows.add_theme_constant_override("separation", 0)
		_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_table.add_child(_rows)
		add_child(_table)
	return _rows


static func _cell(variation: StringName) -> PanelContainer:
	var cell := PanelContainer.new()
	cell.theme_type_variation = variation
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cell


static func _label_cell(text: String) -> PanelContainer:
	var cell := _cell(&"ReportHeadCell")
	cell.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cell.add_child(label)
	return cell


static func _icon_cell(db: GameDb, id: String) -> PanelContainer:
	var cell := _cell(&"ReportHeadCell")
	cell.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	var unit_name := "Kahraman" if id == HERO_COLUMN else (db.units[id].name if db.units.has(id) else id)
	cell.tooltip_text = unit_name
	var tex := Icons.texture(db, ICON_PREFIX + id, ICON_SIZE * 2)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
	else:
		var label := Label.new()
		label.text = unit_name
		label.theme_type_variation = &"EyebrowLabel"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
		label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell.add_child(label)
	return cell


## Sayı hücresi: sıfır soluk, sıfırdan büyükse `variation` (boşsa varsayılan yazı).
static func _number_cell(n: int, variation: StringName) -> PanelContainer:
	var cell := _cell(&"ReportCell")
	cell.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label := Label.new()
	label.text = UiText.number(n)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.theme_type_variation = &"ZeroLabel" if n == 0 else variation
	label.add_theme_font_size_override("font_size", NUMBER_FONT_SIZE)
	cell.add_child(label)
	return cell
