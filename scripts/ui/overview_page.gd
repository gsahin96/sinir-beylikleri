extends PanelContainer
## Genel Bakış (oyun içi ansiklopedi): birlikler (beylik askerleri, eşkıyalar, doğa) ve binalar (kaynak ve üretim,
## askerî, altyapı). Ana sayfa → grup listesi → kayıt. Birlik kaydında başlıkta simge ve ad, değer tablosu (saldırı,
## iki savunma, maliyet), hız / taşıma / tüketim / eğitim süresi, sağda tam boy çizim (visuals.json › figures),
## açıklama ve gereksinimler; altta önceki / ana sayfa / sonraki. Tüm sayılar ve gruplar veriden: bina grubu
## etkilerinden, NPC grubu `animal` alanından. EventBus.overview_requested(kind, id) bir kaydı açar.

const PAGE_ID := "overview"
## Anasayfada gömülü kullanım (TitleScreen; Görkem'in isteği, 2026-12-13): `embedded` eklenmeden önce true yapılır;
## görünürlüğü anasayfa yönetir (`open`), geri anasayfanın sol üstündeki düğmeyle (`can_go_back` / `go_back`; geçmiş
## boşsa `closed`).
signal closed
var embedded := false
const KIND_HOME := ""
const KIND_GROUP := "group"
const KIND_UNIT := "unit"
const KIND_BUILDING := "building"
const KIND_RULER := "ruler"
## Medeniyetin kahramanı (Bey / Tribunus / Hövding); kimlik medeniyetin kimliği.
const KIND_HERO := "hero"

const GROUP_PLAYER := "player_units"
const GROUP_BANDITS := "bandits"
const GROUP_NATURE := "nature"
const GROUP_ECONOMY := "economy"
const GROUP_MILITARY := "military"
const GROUP_INFRASTRUCTURE := "infrastructure"
const UNIT_GROUPS: Array[String] = [GROUP_PLAYER, GROUP_BANDITS, GROUP_NATURE]
const BUILDING_GROUPS: Array[String] = [GROUP_ECONOMY, GROUP_MILITARY, GROUP_INFRASTRUCTURE]
const GROUP_RULERS := "rulers"
const GROUP_HERO := "hero"
const PERSON_GROUPS: Array[String] = [GROUP_RULERS, GROUP_HERO]
const GROUP_NAMES := {
	GROUP_PLAYER: "Beylik askerleri", GROUP_BANDITS: "Eşkıyalar", GROUP_NATURE: "Doğa",
	GROUP_ECONOMY: "Kaynak ve üretim", GROUP_MILITARY: "Askerî", GROUP_INFRASTRUCTURE: "Altyapı",
	GROUP_RULERS: "Hükümdarlar", GROUP_HERO: "Kahraman",
}
## Medeniyete göre değişen gruplar (sayfalarında medeniyet seçici çıkar).
const CIV_GROUPS: Array[String] = [GROUP_PLAYER, GROUP_ECONOMY, GROUP_MILITARY, GROUP_INFRASTRUCTURE, GROUP_RULERS,
		GROUP_HERO]
const PORTRAIT_SIZE := 150
## Altyapı sayılan bina etkileri (önce bakılır: Merkez Konak göçmen/reis eğitse de altyapıdır).
const INFRASTRUCTURE_EFFECTS: Array[String] = ["construction_time_factor"]
## Askerî sayılan bina etkileri (eğitim binaları ayrıca Training.units_trained_at ile bulunur).
const MILITARY_EFFECTS: Array[String] = ["unit_upgrades", "defense", "heal_per_level", "cavalry_upkeep_reduction",
		"training_time_factor"]
const ECONOMY_EFFECTS: Array[String] = ["storage", "production_bonus"]
## Değer tablosu sütunları: simge kimliği → ipucu.
const STAT_COLUMNS := [["stat_attack", "Saldırı"], ["stat_def_inf", "Piyadeye karşı savunma"],
		["stat_def_cav", "Atlıya karşı savunma"]]
const FIGURE_WIDTH := 210
const HEAD_ICON := 34
const TABLE_ICON := 26
const LIST_ICON := 24
const HOME_FIGURES: Array[String] = ["mizrakci", "kilic", "akinci"]

var _kind := KIND_HOME
## İncelenen medeniyet (Görkem'in isteği, 2026-12-11: tüm medeniyetler görülebilsin): oyuncu birlikleri, bina adları ve
## resimleri, hükümdarlar ve kahraman buna göre. Sayfa dışarıdan açılınca oyuncunun medeniyeti.
var _civ := ""
var _id := ""
## Sayfa içi geçmiş ([tür, kimlik]); "Geri" önce buradan döner, boşsa sayfanın açıldığı yere.
var _history: Array = []
## Sayfanın açıldığı görünüm ve o andaki seçim (ör. köy + Kışla): "Geri" oraya döner.
var _origin_view := ""
var _origin_selection: Array = ["", ""]
var _current_view := ""
var _selection: Array = ["", ""]
var _back := Button.new()
var _head_icon := TextureRect.new()
var _title := Label.new()
var _group_label := Label.new()
var _body := VBoxContainer.new()
var _prev := Button.new()
var _home := Button.new()
var _next := Button.new()
var _scroll := ScrollContainer.new()
static var _figure_cache: Dictionary = {}


func _ready() -> void:
	_build()
	hide()
	EventBus.overview_requested.connect(func(kind: String, id: String) -> void:
		if embedded:
			return
		if visible:
			_open(kind, id)
			return
		_origin_selection = _selection.duplicate()   # seçim görünüm değişince temizlenir: önce sakla
		_history.clear()
		_kind = kind
		_id = id
		EventBus.view_requested.emit(PAGE_ID))
	EventBus.selection_changed.connect(func(kind: String, id: String) -> void:
		_selection = [kind, id])
	EventBus.view_changed.connect(func(view_id: String) -> void:
		if embedded:
			return
		var was_visible := visible
		visible = view_id == PAGE_ID
		if visible and not was_visible:
			_civ = GameState.data.civilization if GameState.is_running() else ""
			_origin_view = _current_view
			if _current_view.is_empty() or _current_view == PAGE_ID:
				_origin_view = ""
		_current_view = view_id
		if visible:
			_fill())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		if embedded:
			go_back()
		else:
			EventBus.view_requested.emit("")


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head_icon.custom_minimum_size = Vector2(HEAD_ICON, HEAD_ICON)
	_head_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_head_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_head_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.theme_type_variation = &"TitleLabel"
	_group_label.theme_type_variation = &"MutedLabel"
	_group_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_group_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(func() -> void: EventBus.view_requested.emit(""))
	close.visible = not embedded
	_back.text = "‹ Geri"
	_back.theme_type_variation = &"GhostButton"
	_back.focus_mode = Control.FOCUS_NONE
	_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back.pressed.connect(_go_back)
	_back.visible = not embedded   # anasayfada geri, kartın sol üstündeki düğmeyle
	header.add_child(_back)
	header.add_child(_head_icon)
	header.add_child(_title)
	header.add_child(_group_label)
	header.add_child(close)
	column.add_child(header)
	column.add_child(HSeparator.new())
	_scroll.custom_minimum_size = Vector2(0, 700)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_theme_constant_override("separation", 12)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	column.add_child(_scroll)
	column.add_child(HSeparator.new())
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 16)
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair: Array in [[_prev, "«", "Önceki"], [_home, "Genel bakış", "Ana sayfa"], [_next, "»", "Sonraki"]]:
		var button: Button = pair[0]
		button.text = pair[1]
		button.tooltip_text = pair[2]
		button.theme_type_variation = &"GhostButton"
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(56, 0)
		nav.add_child(button)
	_prev.pressed.connect(func() -> void: _step(-1))
	_next.pressed.connect(func() -> void: _step(1))
	_home.pressed.connect(func() -> void: _open(KIND_HOME, ""))
	column.add_child(nav)


## Anasayfada açılır (gömülü): ana sayfa, oyuncunun medeniyeti (oyun yoksa varsayılan).
func open() -> void:
	_civ = GameState.data.civilization if GameState.is_running() else ""
	_kind = KIND_HOME
	_id = ""
	_history.clear()
	show()
	_fill()


## Sayfa içinde geri gidilecek kayıt var mı (gömülüyken anasayfanın Geri'si önce buradan döner).
func can_go_back() -> bool:
	return not _history.is_empty()


func go_back() -> void:
	if _history.is_empty() and embedded:
		closed.emit()
		return
	_go_back()


func _open(kind: String, id: String) -> void:
	if kind != _kind or id != _id:
		_history.append([_kind, _id])
	_kind = kind
	_id = id
	_fill()


## Önceki kayda; geçmiş boşsa sayfanın açıldığı yere (seçimiyle birlikte) döner.
func _go_back() -> void:
	if not _history.is_empty():
		var previous: Array = _history.pop_back()
		_kind = previous[0]
		_id = previous[1]
		_fill()
		return
	var selection := _origin_selection.duplicate()
	EventBus.view_requested.emit(_origin_view)
	if not str(selection[0]).is_empty():
		EventBus.selection_requested.emit(selection[0], selection[1])


## Aynı gruptaki önceki/sonraki kayda (grup listesinde önceki/sonraki gruba) geçer.
func _step(delta: int) -> void:
	var db := GameState.db
	if _kind == KIND_GROUP:
		var groups: Array[String] = UNIT_GROUPS + BUILDING_GROUPS + PERSON_GROUPS
		var gi := groups.find(_id)
		_id = groups[posmod(gi + delta, groups.size())]
		_fill()
		return
	var entries := _entries(db, _group_of(db, _kind, _id))
	var i := entries.find(_id)
	if i < 0 or entries.is_empty():
		return
	_id = entries[posmod(i + delta, entries.size())]
	_fill()


func _fill() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0
	var valid := (_kind == KIND_UNIT and db.units.has(_id)) or (_kind == KIND_BUILDING and db.buildings.has(_id)) \
			or (_kind == KIND_GROUP and GROUP_NAMES.has(_id)) or (_kind == KIND_RULER and db.rulers.has(_id)) \
			or (_kind == KIND_HERO and db.civilizations.has(_id))
	if not valid:
		_kind = KIND_HOME
		_id = ""
	_back.tooltip_text = "Önceki sayfa" if not _history.is_empty() else "Geldiğin yere dön"
	_prev.disabled = _kind == KIND_HOME
	_next.disabled = _kind == KIND_HOME
	_home.disabled = _kind == KIND_HOME
	if _civ.is_empty():
		_civ = GameState.data.civilization
	# Bina ve unvan adları incelenen medeniyetten (etiketler kurulurken okunur), sonra oyuncununkine döner.
	db.set_display_civ(_civ)
	match _kind:
		KIND_UNIT:
			_fill_unit(db, db.units[_id])
		KIND_BUILDING:
			_fill_building(db, db.buildings[_id])
		KIND_GROUP:
			_fill_group(db, _id)
		KIND_RULER:
			_fill_ruler(db, _id)
		KIND_HERO:
			_fill_hero(db, _id)
		_:
			_fill_home(db)
	db.set_display_civ(GameState.data.civilization)


# --- Ana sayfa ve gruplar -------------------------------------------------------------------------------------


func _fill_home(db: GameDb) -> void:
	_set_header(null, "Genel bakış", "")
	var intro := _paragraph("Oyundaki birlikleri ve binaları buradan inceleyebilirsin: değerleri, maliyetleri, "
			+ "gereksinimleri ve ne işe yaradıkları. Sayılar oyunun verisinden gelir; süreler şu anki oyun hızıyla.")
	_body.add_child(intro)
	_body.add_child(_civ_selector(db))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lists := VBoxContainer.new()
	lists.add_theme_constant_override("separation", 4)
	lists.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lists.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for section: Array in [["BİRLİKLER", UNIT_GROUPS], ["BİNALAR", BUILDING_GROUPS],
			["HÜKÜMDARLAR VE KAHRAMAN", PERSON_GROUPS]]:
		var heading := Label.new()
		heading.text = section[0]
		heading.theme_type_variation = &"EyebrowLabel"
		lists.add_child(heading)
		var groups: Array[String] = section[1]
		for group in groups:
			var count := _entries(db, group).size()
			if count == 0:
				continue
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 8)
			line.add_child(_link("•  %s" % _group_name(group), KIND_GROUP, group))
			var n := Label.new()
			n.text = "(%d)" % count
			n.theme_type_variation = &"MutedLabel"
			line.add_child(n)
			lists.add_child(line)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 10)
		lists.add_child(gap)
	row.add_child(lists)
	var figures := HBoxContainer.new()
	figures.add_theme_constant_override("separation", 0)
	figures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for role in HOME_FIGURES:
		var fig := _figure(db, db.unit_for_role(_civ, role), 130)
		if fig != null:
			figures.add_child(fig)
	row.add_child(figures)
	_body.add_child(row)


func _fill_group(db: GameDb, group: String) -> void:
	_set_header(null, _group_name(group), "")
	if group in CIV_GROUPS:
		_body.add_child(_civ_selector(db))
	if group in PERSON_GROUPS:
		_fill_person_group(db, group)
		return
	var units := group in UNIT_GROUPS
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	for id in _entries(db, group):
		var icon_id := ReportSide.ICON_PREFIX + id if units else "build"
		grid.add_child(_icon(db, icon_id, LIST_ICON))
		grid.add_child(_link(db.units[id].name if units else db.buildings[id].name,
				KIND_UNIT if units else KIND_BUILDING, id))
		var desc := Label.new()
		desc.text = db.units[id].description if units else db.buildings[id].description
		if units and db.units[id].trainable:
			desc.text = "Hız %s kare/sa  ·  %s" % [UiText.decimal(db.units[id].speed), desc.text]
		desc.theme_type_variation = &"MutedLabel"
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(560, 0)
		grid.add_child(desc)
	_body.add_child(grid)


# --- Birlik ---------------------------------------------------------------------------------------------------


func _fill_unit(db: GameDb, unit: UnitDef) -> void:
	var s := GameState.data
	var group := _group_of(db, KIND_UNIT, unit.id)
	_set_header(Icons.texture(db, ReportSide.ICON_PREFIX + unit.id, HEAD_ICON * 2), unit.name,
			"(%s)" % _group_name(group))
	# Değer tablosu: saldırı, iki savunma ve (eğitilebilirse) maliyet.
	var columns: Array = []
	var values: Array = []
	for stat: Array in STAT_COLUMNS:
		columns.append(stat)
	# Oyuncunun medeniyetinin birliği değilse temel değerler (geliştirmeler o birliğe uygulanmaz).
	var own := unit.trainable and unit.id in db.units_of(s.civilization)
	if not own and unit.trainable:
		values.append_array([UiText.number(unit.attack), UiText.number(unit.defense_infantry),
				UiText.number(unit.defense_cavalry)])
		columns.append(["stat_speed", "Hız (kare/sa); ordu en yavaş birliğinin hızıyla yürür"])
		values.append(UiText.decimal(unit.speed))
		for res_id in db.resource_ids:
			columns.append([res_id, "Maliyet: %s" % db.resources[res_id].name])
			values.append(UiText.number(unit.cost.get(res_id, 0)))
		if unit.gold > 0:
			columns.append([Gold.ID, "Maliyet: %s (hazineden)" % db.gold.name])
			values.append(UiText.number(unit.gold))
	elif unit.trainable:
		# Oyuncunun geliştirmeleriyle: temel değer + yeşil artış (Silahhane donanımı + Medrese ağacı).
		var attack_factor := Research.battle_factor(db, s, unit.id, true)
		var defense_factor := Research.battle_factor(db, s, unit.id, false)
		values.append(_boosted(unit.attack, attack_factor, _combat_breakdown(db, s, unit, true)))
		values.append(_boosted(unit.defense_infantry, defense_factor, _combat_breakdown(db, s, unit, false)))
		values.append(_boosted(unit.defense_cavalry, defense_factor, _combat_breakdown(db, s, unit, false)))
	else:
		values.append_array([UiText.number(unit.attack), UiText.number(unit.defense_infantry),
				UiText.number(unit.defense_cavalry)])
	if own:
		var march := March.march_bonus(db, s)
		columns.append(["stat_speed", "Hız (kare/sa); ordu en yavaş birliğinin hızıyla yürür"])
		values.append([UiText.decimal(unit.speed), "+" + UiText.decimal(unit.speed * march) if march > 0.0 else "",
				"Hız %s kare/sa%s\nOrdu, içindeki en yavaş birliğin (ve kahramanın) hızıyla yürür." % [
				UiText.decimal(unit.speed * (1.0 + march)),
				"  (%s)" % _march_breakdown(db, s) if not _march_breakdown(db, s).is_empty() else ""]])
		for res_id in db.resource_ids:
			columns.append([res_id, "Maliyet: %s" % db.resources[res_id].name])
			values.append(UiText.number(unit.cost.get(res_id, 0)))
		if unit.gold > 0:
			columns.append([Gold.ID, "Maliyet: %s (hazineden)" % db.gold.name])
			values.append(UiText.number(unit.gold))
	_body.add_child(_stat_table(db, columns, values))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 10)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var facts := GridContainer.new()
	facts.columns = 3
	facts.add_theme_constant_override("h_separation", 10)
	facts.add_theme_constant_override("v_separation", 8)
	if not own and unit.trainable:
		_fact(db, facts, "stat_speed", "Hız", "%s kare/sa" % UiText.decimal(unit.speed))
		_fact(db, facts, "stat_carry", "Taşıma", "%s kaynak" % UiText.number(unit.carry) if unit.carry > 0 else "Ganimet taşımaz")
		_fact(db, facts, "crop", "Tüketim", "%s tahıl/sa" % UiText.decimal(unit.upkeep))
		_fact(db, facts, "time", "Eğitim süresi", "%s  (×%s hızda)" % [UiText.duration(unit.train_time_sec / s.speed),
				UiText.decimal(s.speed)])
	elif unit.trainable:
		var march := March.march_bonus(db, s)
		_fact_bonus(db, facts, "stat_speed", "Hız", UiText.decimal(unit.speed),
				"+" + UiText.decimal(unit.speed * march) if march > 0.0 else "", " kare/sa",
				_march_breakdown(db, s))
		var carry := Combat.carry_factor(db, s) - 1.0
		if unit.carry > 0:
			_fact_bonus(db, facts, "stat_carry", "Taşıma", UiText.number(unit.carry),
					"+" + UiText.decimal(unit.carry * carry) if carry > 0.0 else "", " kaynak",
					"Medrese › Heybe +%%%s" % UiText.percent(carry))
		else:
			_fact(db, facts, "stat_carry", "Taşıma", "Ganimet taşımaz")
		var upkeep := Economy.unit_upkeep(db, s, unit.id)
		_fact_bonus(db, facts, "crop", "Tüketim", UiText.decimal(unit.upkeep),
				"−%%%s" % UiText.percent(1.0 - upkeep / unit.upkeep) if upkeep < unit.upkeep - 0.001 else "", " tahıl/sa",
				"Medrese › Erzak%s" % (", Ahır" if unit.cavalry else ""))
		var base_time := unit.train_time_sec / s.speed
		var time := Training.unit_time(db, s, unit.id)
		_fact_bonus(db, facts, "time", "Eğitim süresi", UiText.duration(base_time),
				"−" + UiText.duration(base_time - time) if time < base_time - 0.5 else "",
				"  (×%s hızda)" % UiText.decimal(s.speed), "Eğitim binasının seviyesi ve Medrese › Talimhane")
	else:
		_fact(db, facts, "stat_carry", "Taşıma", "%s kaynak" % UiText.number(unit.carry) if unit.carry > 0 else "Ganimet taşımaz")
	if unit.scout:
		_fact(db, facts, ReportSide.ICON_PREFIX + unit.id, "Gözleme gücü", "%s  (keşifte gözcüler bununla karşılaşır)"
				% UiText.number(unit.scout_power))
	info.add_child(facts)
	if own:
		info.add_child(_upgrade_buttons(db, s, unit))
	info.add_child(_paragraph(unit.description if not unit.description.is_empty() else "—"))
	info.add_child(_heading("GEREKSİNİMLER" if unit.trainable else "NEREDE KARŞILAŞILIR"))
	if own:
		info.add_child(_unit_requirements(db, s, unit))
	elif unit.trainable:
		info.add_child(_paragraph("%s medeniyetinin birliğidir; o medeniyetle oynayınca eğitilir. Gerekli binalar: %s." % [
				db.civilizations.names.get(_unit_civ(db, unit.id), ""),
				", ".join(_requirement_names(db, unit))]))
	elif unit.animal:
		info.add_child(_paragraph("Vahaların bekçileridir. Vahayı ilhak etmek için önce onları temizlemen, sonra kahramanını göndermen gerekir."))
	else:
		info.add_child(_paragraph("Eşkıya obalarında yaşarlar ve ara sıra köylere baskın yaparlar. Obaları yağmalayarak "
				+ "hem ganimet hem deneyim kazanırsın."))
	row.add_child(info)
	var fig := _figure(db, unit.id, FIGURE_WIDTH)
	if fig != null:
		row.add_child(fig)
	_body.add_child(row)


func _unit_requirements(db: GameDb, s: GameStateData, unit: UnitDef) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for building_id: String in unit.requires:
		box.add_child(_requirement_line(db.buildings[building_id].name, KIND_BUILDING, building_id,
				"Seviye %d" % unit.requires[building_id], s.building_level(building_id) >= unit.requires[building_id]))
	if not unit.requires_title.is_empty():
		box.add_child(_requirement_line("Unvan: %s" % Titles.title_name(db, unit.requires_title), "", "", "",
				Training.missing_title(db, s, unit.id).is_empty()))
	var trained_at := Training.training_building(db, unit.id)
	if not trained_at.is_empty():
		var where := Label.new()
		where.text = "Eğitildiği yer: %s" % db.buildings[trained_at].name
		where.theme_type_variation = &"MutedLabel"
		box.add_child(where)
	return box


# --- Bina -----------------------------------------------------------------------------------------------------


## Binanın aşama resimleri (medeniyete özgü çizim varsa): her biri altında "Seviye N+".
func _add_stage_images(db: GameDb, _s: GameStateData, building_id: String) -> void:
	var entity := db.visuals.entity_for(_civ, building_id)
	var rules: Array = db.visuals.entity_rules.get(entity, [])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	for rule: Dictionary in rules:
		var texture := BuildingImages.texture(str(rule.get("params", {}).get("image", "")))
		if texture == null:
			continue
		var cell := VBoxContainer.new()
		var image := TextureRect.new()
		image.texture = texture
		image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size = Vector2(190, 140)
		cell.add_child(image)
		var caption := Label.new()
		caption.text = "Seviye %d+" % maxi(1, int(rule["min_level"]))
		caption.theme_type_variation = &"MutedLabel"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(caption)
		row.add_child(cell)
	if row.get_child_count() > 0:
		_body.add_child(_heading("GÖRÜNÜM"))
		_body.add_child(row)
	else:
		row.free()


func _fill_building(db: GameDb, building: BuildingDef) -> void:
	var s := GameState.data
	var group := _group_of(db, KIND_BUILDING, building.id)
	_set_header(Icons.texture(db, "build", HEAD_ICON * 2), db.building_title_for(_civ, building.id),
			"(%s)" % _group_name(group))
	var columns: Array = []
	var values: Array[String] = []
	var cost := Construction.building_cost_at(db, building.id, 0)
	for res_id in db.resource_ids:
		columns.append([res_id, "Seviye 1 maliyeti: %s" % db.resources[res_id].name])
		values.append(UiText.number(cost.get(res_id, 0)))
	columns.append(["time", "Seviye 1 inşaat süresi (bu köyün Konak'ıyla, şu anki hızda)"])
	values.append(UiText.duration(Construction.building_time_at(db, s, building.id, 0)))
	_body.add_child(_stat_table(db, columns, values))

	var facts := GridContainer.new()
	facts.columns = 3
	facts.add_theme_constant_override("h_separation", 10)
	facts.add_theme_constant_override("v_separation", 8)
	_fact(db, facts, "build", "En yüksek seviye", str(building.max_level))
	_fact(db, facts, "build", "Bu köyde", "Seviye %d" % s.building_level(building.id))
	_body.add_child(facts)
	_add_stage_images(db, s, building.id)
	_body.add_child(_paragraph(building.description if not building.description.is_empty() else "—"))
	var first := UiText.building_effects(db, building, 1)
	if not first.is_empty():
		_body.add_child(_heading("ETKİSİ"))
		var effects := GridContainer.new()
		effects.columns = 2
		effects.add_theme_constant_override("h_separation", 24)
		effects.add_theme_constant_override("v_separation", 4)
		var last := UiText.building_effects(db, building, building.max_level)
		for head: String in ["Seviye 1", "Seviye %d" % building.max_level]:
			var h := Label.new()
			h.text = head
			h.theme_type_variation = &"MutedLabel"
			effects.add_child(h)
		for i in first.size():
			effects.add_child(_paragraph(first[i]))
			effects.add_child(_paragraph(last[i] if i < last.size() else ""))
		_body.add_child(effects)
	var trains := Training.units_trained_at(db, building.id, _civ)
	if not trains.is_empty():
		_body.add_child(_heading("EĞİTTİĞİ BİRLİKLER"))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		for unit_id in trains:
			line.add_child(_icon(db, ReportSide.ICON_PREFIX + unit_id, LIST_ICON))
			line.add_child(_link(db.units[unit_id].name, KIND_UNIT, unit_id))
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(12, 0)
			line.add_child(gap)
		_body.add_child(line)
	if building.has_effect("ruler"):
		_body.add_child(_heading("YETİŞTİRDİĞİ HÜKÜMDARLAR"))
		var rulers := HBoxContainer.new()
		rulers.add_theme_constant_override("separation", 16)
		for ruler_id in db.rulers.ids_of(_civ):
			rulers.add_child(_link(Rulers.name_of(db, ruler_id), KIND_RULER, ruler_id))
		_body.add_child(rulers)
	if building.has_effect("blessings"):
		_body.add_child(_heading("GÜÇLENDİRMELER (araştırılır)"))
		for blessing in Blessings.ids(db, _civ):
			_body.add_child(_paragraph("%s  (seviye %d)" % [UiText.blessing_effects_text(db, _civ, blessing,
					Blessings.max_level(db), " · "), Blessings.max_level(db)]))
	_body.add_child(_heading("GEREKSİNİMLER"))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	if building.requires.is_empty() and building.requires_fields.is_empty() and building.requires_title.is_empty():
		box.add_child(_paragraph("Yok: hemen inşa edilebilir."))
	for building_id: String in building.requires:
		box.add_child(_requirement_line(db.buildings[building_id].name, KIND_BUILDING, building_id,
				"Seviye %d" % building.requires[building_id],
				s.building_level(building_id) >= building.requires[building_id]))
	for type_id: String in building.requires_fields:
		var level: int = building.requires_fields[type_id]
		box.add_child(_requirement_line("Bir %s" % db.fields.types[type_id].name, "", "", "Seviye %d" % level,
				Construction.highest_field_level(db, s, type_id) >= level))
	if not building.requires_title.is_empty():
		box.add_child(_requirement_line("Unvan: %s" % Titles.title_name(db, building.requires_title), "", "", "",
				Construction.missing_title(db, s, building.id).is_empty()))
	_body.add_child(box)


# --- Medeniyet seçici, hükümdarlar, kahraman ---------------------------------------------------------------------


## Medeniyet düğmeleri (amblemli); seçilen medeniyet incelenir, sayfa yeniden dolar.
func _civ_selector(db: GameDb) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = "Medeniyet:"
	label.theme_type_variation = &"MutedLabel"
	row.add_child(label)
	for civ in db.civilizations.ids:
		var button := Button.new()
		button.text = str(db.civilizations.names[civ])
		button.icon = Icons.texture(db, "civ_" + civ, 40)
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width", 22)
		button.toggle_mode = true
		button.button_pressed = civ == _civ
		button.theme_type_variation = &"TabButton"
		button.focus_mode = Control.FOCUS_NONE
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		var id := civ
		button.pressed.connect(func() -> void:
			_civ = id
			_fill())
		row.add_child(button)
	return row


## Hükümdarlar ve kahraman grubu: portre, ad (bağlantı), kısa bilgi.
func _fill_person_group(db: GameDb, group: String) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	for id in _entries(db, group):
		var is_ruler := group == GROUP_RULERS
		var portrait := Portraits.rect(db, Portraits.ruler_id(id) if is_ruler else Portraits.hero_id(db, id), 64)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(portrait)
		grid.add_child(_link(Rulers.name_of(db, id) if is_ruler else _hero_name(db, id), KIND_RULER if is_ruler else KIND_HERO, id))
		var desc := Label.new()
		desc.text = UiText.ruler_effects_text(db, id) if is_ruler else ("Oyunun başından köyünde, ücretsiz: güçlü bir "
				+ "savaşçı ve ordu komutanı. Maceralara gider, eşya bulur, seviye atlar.")
		desc.theme_type_variation = &"MutedLabel"
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(520, 0)
		grid.add_child(desc)
	_body.add_child(grid)


func _hero_name(db: GameDb, civ: String) -> String:
	return str(db.civilizations.hero_names.get(civ, db.hero.name))


func _fill_ruler(db: GameDb, ruler_id: String) -> void:
	var s := GameState.data
	var ruler: Dictionary = db.rulers.rulers[ruler_id]
	var civ := str(ruler["civ"])
	_set_header(null, Rulers.name_of(db, ruler_id), "(%s · %s)" % [GROUP_NAMES[GROUP_RULERS],
			db.civilizations.names.get(civ, civ)])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var portrait := Portraits.rect(db, Portraits.ruler_id(ruler_id), PORTRAIT_SIZE)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 10)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_paragraph(str(ruler["description"])))
	info.add_child(_heading("GÜÇLENDİRMELERİ"))
	var effects := Label.new()
	effects.text = UiText.ruler_effects_text(db, ruler_id, "\n")
	effects.theme_type_variation = &"SuccessLabel"
	info.add_child(effects)
	info.add_child(_paragraph("Yetiştirdiğin her hükümdar kalır. Başkentten çıkan yağma seferine katılabilir: savaş "
			+ "güçlendirmeleri yalnızca katıldığı orduda, diğerleri her yerde geçerlidir. Ordusunun hiçbir askeri sağ "
			+ "kalmazsa düşer ve Sarayda yeniden yetiştirilir."))
	var columns: Array = []
	var values: Array = []
	for res_id in db.resource_ids:
		columns.append([res_id, "Bedel: %s (başkentten)" % db.resources[res_id].name])
		values.append(UiText.number(db.rulers.cost_each))
	columns.append(["time", "Yetişme süresi (şu anki hızda)"])
	values.append(UiText.duration(db.rulers.train_hours * 3600.0 / s.speed))
	info.add_child(_stat_table(db, columns, values))
	info.add_child(_heading("GEREKSİNİMLER"))
	var palace := Rulers.building(db)
	if palace != null:
		var palace_name := db.building_name_for(civ, palace.id)
		info.add_child(_requirement_line(palace_name + " (yalnızca başkentte)", KIND_BUILDING, palace.id,
				"Seviye %d" % Rulers.unlock_level(db), Rulers.palace_level(db, s) >= Rulers.unlock_level(db)
				and civ == s.civilization))
	if civ == s.civilization:
		var owned := Label.new()
		owned.text = "✓ Bu hükümdar sende" if ruler_id in s.rulers else "Henüz yetiştirmedin"
		owned.theme_type_variation = &"SuccessLabel" if ruler_id in s.rulers else &"MutedLabel"
		info.add_child(owned)
	else:
		info.add_child(_paragraph("%s medeniyetinin hükümdarıdır; o medeniyetle oynayınca yetiştirilir." % \
				db.civilizations.names.get(civ, civ)))
	row.add_child(info)
	_body.add_child(row)


## Medeniyetin kahramanı: değerler, puanlar, teçhizat, maceralar; oyuncunun kendi medeniyetindeyse şu anki durumu.
func _fill_hero(db: GameDb, civ: String) -> void:
	var s := GameState.data
	var hero := db.hero
	_set_header(Icons.texture(db, "unit_hero", HEAD_ICON * 2), _hero_name(db, civ), "(%s · %s)" % [
			GROUP_NAMES[GROUP_HERO], db.civilizations.names.get(civ, civ)])
	var columns: Array = [["stat_attack", "Saldırı (piyade sayılır)"], ["stat_def_inf", "Savunma"],
			["stat_speed", "Hız (kare/sa)"], ["crop", "Tüketim (tahıl/sa)"]]
	var values: Array = [UiText.number(hero.attack), UiText.number(hero.defense), UiText.decimal(hero.speed),
			UiText.decimal(hero.upkeep)]
	_body.add_child(_stat_table(db, columns, values))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 10)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_paragraph(("Oyunun başından köyünde, ücretsiz. Güçlü bir savaşçıdır ve katıldığı seferde ordunun "
			+ "saldırısını, köydeyken savunmasını artırır. Can %s; savaşta tarafının kayıp oranı kadar can kaybeder, "
			+ "saatte %s iyileşir (oyun hızıyla). Ölürse seviyesi ve puanları korunarak diriltilir.") % [
			UiText.number(hero.max_health), UiText.decimal(hero.regen_per_hour)]))
	info.add_child(_heading("SEVİYE VE PUANLAR"))
	var points := PackedStringArray()
	for key: String in hero.point_names:
		points.append("%s (puan başına %s)" % [hero.point_names[key], _point_value_text(key, float(hero.point_values[key]))])
	info.add_child(_paragraph("Öldürdüğü düşmanlardan ve maceralardan deneyim kazanır; en fazla %d. seviye. Her seviye %d "
			% [hero.max_level, hero.points_per_level] + "puan verir: " + ", ".join(points) + "."))
	info.add_child(_heading("TEÇHİZAT VE MACERALAR"))
	var slots := PackedStringArray()
	for slot_id in hero.items.slot_ids:
		slots.append(str(hero.items.slot_names[slot_id]))
	info.add_child(_paragraph(("Haritada çıkan maceralara yalnızca kahraman gider; sağ dönerse deneyim, kaynak ve %%%s "
			+ "olasılıkla eşya getirir. Yuvalar: %s. Aynı eşyadan %d tane bir üst nadirliğe birleşir.") % [
			UiText.percent(hero.items.find_chance), ", ".join(slots), hero.items.merge_count]))
	if civ == s.civilization:
		info.add_child(_heading("SENİN KAHRAMANIN"))
		var status := "%s · seviye %d · can %d / %d" % [s.hero_name, Hero.level(db, s), roundi(s.hero_health),
				roundi(hero.max_health)]
		if s.hero_dead:
			status += " · ölü"
		info.add_child(_paragraph(status))
		var open := Button.new()
		open.text = "Kahraman sekmesini aç"
		open.theme_type_variation = &"GhostButton"
		open.focus_mode = Control.FOCUS_NONE
		open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		open.pressed.connect(func() -> void: EventBus.view_requested.emit(HeroPage.PAGE_ID))
		open.visible = not embedded   # anasayfada oyunun sekmelerine geçilmez
		info.add_child(open)
	row.add_child(info)
	var figure := HeroFigure.new()
	figure.setup(420)
	figure.show_kit(db, civ, db.hero.items.tiers.size() - 1)
	figure.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(figure)
	_body.add_child(row)


static func _point_value_text(key: String, value: float) -> String:
	return "+%s" % UiText.number(value) if key == "strength" else "+%%%s" % UiText.percent(value)


## Birliğin medeniyeti (veride `civ`; yoksa varsayılan).
static func _unit_civ(db: GameDb, unit_id: String) -> String:
	for civ in db.civilizations.ids:
		if unit_id in db.units_of(civ):
			return civ
	return db.civilizations.default_id


## Birliğin gerektirdiği binaların adları (incelenen medeniyetin adlarıyla) ve seviyeleri.
static func _requirement_names(db: GameDb, unit: UnitDef) -> PackedStringArray:
	var names := PackedStringArray()
	for building_id: String in unit.requires:
		names.append("%s %d" % [db.buildings[building_id].name, unit.requires[building_id]])
	return names


# --- Veri: gruplar ---------------------------------------------------------------------------------------------


func _entries(db: GameDb, group: String) -> Array[String]:
	var result: Array[String] = []
	match group:
		GROUP_PLAYER:
			result.assign(db.units_of(_civ))
		GROUP_RULERS:
			result.assign(db.rulers.ids_of(_civ))
		GROUP_HERO:
			result.append(db.civilizations.valid_or_default(_civ))
		GROUP_BANDITS, GROUP_NATURE:
			for id in db.npc_unit_ids:
				if db.units[id].animal == (group == GROUP_NATURE):
					result.append(id)
		_:
			for id in db.building_ids:
				if _building_group(db, id) == group:
					result.append(id)
	return result


static func _group_of(db: GameDb, kind: String, id: String) -> String:
	if kind == KIND_BUILDING:
		return _building_group(db, id)
	if kind == KIND_RULER:
		return GROUP_RULERS
	if kind == KIND_HERO:
		return GROUP_HERO
	if kind == KIND_UNIT:
		var unit := db.units[id]
		if unit.trainable:
			return GROUP_PLAYER
		return GROUP_NATURE if unit.animal else GROUP_BANDITS
	return id


static func _building_group(db: GameDb, id: String) -> String:
	var building := db.buildings[id]
	for key in INFRASTRUCTURE_EFFECTS:
		if building.has_effect(key):
			return GROUP_INFRASTRUCTURE
	for key in ECONOMY_EFFECTS:
		if building.has_effect(key):
			return GROUP_ECONOMY
	if not Training.units_trained_at(db, id).is_empty():
		return GROUP_MILITARY
	for key in MILITARY_EFFECTS:
		if building.has_effect(key):
			return GROUP_MILITARY
	return GROUP_INFRASTRUCTURE


# --- Yapı taşları ---------------------------------------------------------------------------------------------


func _set_header(icon: Texture2D, title: String, group: String) -> void:
	_head_icon.texture = icon
	_head_icon.visible = icon != null
	_title.text = title
	_group_label.text = group


## Temel değer + geliştirmelerden gelen artış: [temel, "+artış" ("" = yok), ipucu] (_stat_table hücresi).
func _boosted(base: float, factor: float, tooltip: String) -> Array:
	var extra := base * (factor - 1.0)
	return [UiText.number(base), "+" + UiText.decimal(extra) if extra > 0.04 else "", tooltip]


## Savaş değeri artışının kaynakları: Silahhane donanımı, Medrese düğümleri ve Cami (saldırıda, etkin köy).
func _combat_breakdown(db: GameDb, s: GameStateData, unit: UnitDef, attacking: bool) -> String:
	var parts := PackedStringArray()
	var level := Research.level(s, unit.id)
	var armory := Research.building(db)
	if armory != null and unit.upgradable():
		parts.append("%s donanımı seviye %d: +%%%s" % [armory.name, level,
				UiText.percent(Research.stat_factor(db, s, unit.id) - 1.0)])
	var tree := ResearchTree.unit_factors(db, s, unit.id)
	var tree_bonus := (tree.x if attacking else tree.y) - 1.0
	if tree_bonus > 0.0:
		parts.append("Medrese: +%%%s" % UiText.percent(tree_bonus))
	var civ_bonus := CivEffects.village(db, s, CivEffects.ATTACK) if attacking else 0.0
	if civ_bonus > 0.0:   # Cami › Gazâ ruhu (etkin köy)
		var cami := db.buildings_with_effect("civ_effects")
		parts.append("%s (bu köy): +%%%s" % [cami[0].name if not cami.is_empty() else "Cami", UiText.percent(civ_bonus)])
	var ruler := Rulers.owned_bonus(db, s, RulersDef.ATTACK) if attacking else 0.0
	if ruler > 0.0:
		parts.append("Hükümdar orduya katılırsa: +%%%s" % UiText.percent(ruler))
	var civ := Civilizations.bonus(db, s, "attack") if attacking else 0.0
	if civ > 0.0:
		parts.append("%s: +%%%s" % [Civilizations.name_of(db, s.civilization), UiText.percent(civ)])
	return "\n".join(parts) if not parts.is_empty() else "Henüz geliştirme yok"


## Ordu hızı artışının kaynakları (March.march_bonus; ayakkabı March.hero_bonus, kahraman katılırsa).
static func _march_breakdown(db: GameDb, s: GameStateData) -> String:
	var parts := PackedStringArray()
	var tree := ResearchTree.bonus(db, s, ResearchTree.MARCH_SPEED)
	if tree > 0.0:
		parts.append("Medrese › Yol bilgisi +%%%s" % UiText.percent(tree))
	var ruler := Rulers.owned_bonus(db, s, RulersDef.MARCH_SPEED)
	if ruler > 0.0:
		parts.append("hükümdar orduya katılırsa +%%%s" % UiText.percent(ruler))
	var civ := Civilizations.bonus(db, s, "march_speed")
	if civ > 0.0:
		parts.append("%s +%%%s" % [Civilizations.name_of(db, s.civilization), UiText.percent(civ)])
	var boots := March.hero_bonus(db, s)   # ayakkabı (Görkem, 2026-12-16): yalnızca kahraman orduya katılırsa
	if boots > 0.0:
		parts.append("kahraman orduya katılırsa ayakkabısı +%%%s" % UiText.percent(boots))
	return ", ".join(parts)


## Silahhane (donanım) ve Medrese (araştırma ağacı) düğmeleri: geliştirmeyi yapıp etkisini burada görmek için.
func _upgrade_buttons(db: GameDb, s: GameStateData, unit: UnitDef) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var armory := Research.building(db)
	if armory != null and unit.upgradable():
		var b := Button.new()
		b.text = "%s · donanım %d / %d" % [armory.name, Research.level(s, unit.id), Research.max_level(db)]
		b.tooltip_text = "Köyde %s'yi aç: bu birliğin donanımını güçlendir (her seviye +%%%s)" % [armory.name,
				UiText.percent(float(Research.rules(db).get("per_level", 0.0)))]
		b.theme_type_variation = &"GhostButton"
		b.focus_mode = Control.FOCUS_NONE
		b.icon = Icons.texture(db, "stat_attack", 40)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 20)
		b.pressed.connect(func() -> void:
			EventBus.view_requested.emit("village")
			EventBus.selection_requested.emit("building", armory.id))
		b.disabled = embedded   # anasayfada yalnızca bilgi (köy açılmaz)
		row.add_child(b)
	var medrese := ResearchTree.building(db)
	if medrese != null:
		var m := Button.new()
		m.text = "%s · araştırma ağacı" % medrese.name
		m.tooltip_text = "Hücum, Siper, Akın, Kale muhafızı, Yol bilgisi, Heybe, Erzak, Talimhane tüm birlikleri güçlendirir"
		m.theme_type_variation = &"GhostButton"
		m.focus_mode = Control.FOCUS_NONE
		m.pressed.connect(func() -> void: EventBus.view_requested.emit(TreePage.PAGE_ID))
		m.disabled = embedded
		row.add_child(m)
	return row


## Değer satırı: temel değer, yeşil artış (varsa; ipucunda kaynağı) ve birim.
func _fact_bonus(db: GameDb, grid: GridContainer, icon_id: String, label: String, base: String, bonus: String,
		unit_text: String, tooltip: String) -> void:
	grid.add_child(_icon(db, icon_id, 20))
	var name_label := Label.new()
	name_label.text = label
	name_label.theme_type_variation = &"MutedLabel"
	grid.add_child(name_label)
	var value := HBoxContainer.new()
	value.add_theme_constant_override("separation", 4)
	var base_label := Label.new()
	base_label.text = base
	value.add_child(base_label)
	if not bonus.is_empty():
		var bonus_label := Label.new()
		bonus_label.text = bonus
		bonus_label.theme_type_variation = &"SuccessLabel"
		bonus_label.mouse_filter = Control.MOUSE_FILTER_STOP
		bonus_label.tooltip_text = tooltip
		value.add_child(bonus_label)
	var tail := Label.new()
	tail.text = unit_text
	value.add_child(tail)
	grid.add_child(value)


## Simge başlıklı tek satırlık değer tablosu (rapor tablosunun stilleriyle). `columns`: [simge kimliği, ipucu].
## Değer metin veya [temel, "+artış", ipucu] (artış yeşil).
func _stat_table(db: GameDb, columns: Array, values: Array) -> Control:
	var table := PanelContainer.new()
	table.theme_type_variation = &"ReportTable"
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grid := GridContainer.new()
	grid.columns = columns.size()
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	for column: Array in columns:
		var cell := PanelContainer.new()
		cell.theme_type_variation = &"ReportHeadCell"
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.tooltip_text = column[1]
		var icon := _icon(db, column[0], TABLE_ICON)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.add_child(icon)
		grid.add_child(cell)
	for value in values:
		var cell := PanelContainer.new()
		cell.theme_type_variation = &"ReportCell"
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if value is Array:
			var parts: Array = value
			var line := HBoxContainer.new()
			line.alignment = BoxContainer.ALIGNMENT_CENTER
			line.add_theme_constant_override("separation", 4)
			var base := Label.new()
			base.text = str(parts[0])
			line.add_child(base)
			if not str(parts[1]).is_empty():
				var bonus := Label.new()
				bonus.text = str(parts[1])
				bonus.theme_type_variation = &"SuccessLabel"
				line.add_child(bonus)
			cell.tooltip_text = str(parts[2])
			cell.mouse_filter = Control.MOUSE_FILTER_PASS
			cell.add_child(line)
		else:
			var label := Label.new()
			label.text = str(value)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(label)
		grid.add_child(cell)
	table.add_child(grid)
	return table


func _fact(db: GameDb, grid: GridContainer, icon_id: String, label: String, value: String) -> void:
	grid.add_child(_icon(db, icon_id, 20))
	var name_label := Label.new()
	name_label.text = label
	name_label.theme_type_variation = &"MutedLabel"
	grid.add_child(name_label)
	var value_label := Label.new()
	value_label.text = value
	grid.add_child(value_label)


func _requirement_line(text: String, kind: String, id: String, level_text: String, met: bool) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind.is_empty():
		var label := Label.new()
		label.text = text
		line.add_child(label)
	else:
		line.add_child(_link(text, kind, id))
	if not level_text.is_empty():
		var level := Label.new()
		level.text = level_text
		line.add_child(level)
	var status := Label.new()
	status.text = "✓ karşılandı" if met else "henüz yok"
	status.theme_type_variation = &"SuccessLabel" if met else &"MutedLabel"
	line.add_child(status)
	return line


func _link(text: String, kind: String, id: String) -> LinkButton:
	var link := LinkButton.new()
	link.text = text
	link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	link.focus_mode = Control.FOCUS_NONE
	link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	link.pressed.connect(func() -> void: _open(kind, id))
	return link


func _icon(db: GameDb, icon_id: String, size: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = Icons.texture(db, icon_id, size * 2)
	icon.custom_minimum_size = Vector2(size, size)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _figure(db: GameDb, unit_id: String, width: int) -> TextureRect:
	var path := str(db.visuals.figures.get(unit_id, ""))
	if path.is_empty():
		return null
	var key := "%s@%d" % [unit_id, width]
	if not _figure_cache.has(key):
		_figure_cache[key] = Portraits.load_texture(path, width * 2)
	var tex: Texture2D = _figure_cache[key]
	if tex == null:
		return null
	var rect := TextureRect.new()
	rect.texture = tex
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # büyük PNG küçültülünce pürüzsüz
	rect.custom_minimum_size = Vector2(width, width * tex.get_height() / float(tex.get_width()))
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"EyebrowLabel"
	return label


func _paragraph(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## Grubun adı; oyuncu birlikleri incelenen medeniyetle ("Beylik askerleri" / "Roma askerleri").
func _group_name(group: String) -> String:
	if group == GROUP_PLAYER and GameState.is_running() and _civ != GameState.db.civilizations.default_id:
		return "%s askerleri" % GameState.db.civilizations.names.get(_civ, _civ)
	return GROUP_NAMES[group]
