class_name RealmPage
extends PanelContainer
## Beylik sekmesi (9. sekme; Görkem'in isteği, 2026-12-15: "oyunun genel durumu"): beyliğin özeti. Solda köyler,
## ilhak edilen vahalar ve damarlar, tabi beylikler ve haraçları; sağda hazine ve kahraman, Medrese araştırmaları,
## Silahhane donanımı, hükümdarlar. Yalnızca okur. Esc veya × önceki sekmeye döner.

const PAGE_ID := "realm"
const COLUMN_WIDTH := 520
const SCROLL_HEIGHT := 720
## Açıkken en sık yenileme (gerçek saniye).
const REFRESH_SEC := 1.0

var _left := VBoxContainer.new()
var _right := VBoxContainer.new()
var _subtitle := Label.new()
var _last_refresh := 0.0


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(func(view_id: String) -> void:
		visible = view_id == PAGE_ID
		_refresh())
	for sig: Signal in [EventBus.state_loaded, EventBus.sites_changed, EventBus.villages_changed, EventBus.hero_changed,
			EventBus.tree_changed, EventBus.research_changed, EventBus.ruler_changed]:
		sig.connect(_refresh)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if visible and now - _last_refresh >= REFRESH_SEC:
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		EventBus.view_requested.emit("")


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "Beylik"
	title.theme_type_variation = &"TitleLabel"
	_subtitle.theme_type_variation = &"MutedLabel"
	titles.add_child(title)
	titles.add_child(_subtitle)
	header.add_child(titles)
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(func() -> void: EventBus.view_requested.emit(""))
	header.add_child(close)
	column.add_child(header)
	column.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, SCROLL_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 28)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(body)
	for box: VBoxContainer in [_left, _right]:
		box.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
		box.add_theme_constant_override("separation", 6)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(box)


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	_last_refresh = Time.get_ticks_msec() / 1000.0
	var db := GameState.db
	var s := GameState.data
	for box: VBoxContainer in [_left, _right]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_subtitle.text = "%s · %s · %d köy · nüfus %s" % [s.player.name if not s.player.name.is_empty() else s.village_name,
			str(Titles.current(db, s).get("name", "")), s.villages.size(),
			UiText.number(Titles.total_population(db, s))]
	_add_villages(db, s)
	_add_annexed(db, s)
	_add_vassals(db, s)
	_add_treasury(db, s)
	_add_tree(db, s)
	_add_armory(db, s)
	_add_rulers(db, s)


func _section(box: VBoxContainer, title_text: String, count_text: String = "") -> void:
	if box.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 8)
		box.add_child(gap)
	var label := Label.new()
	label.text = title_text + ("  ·  " + count_text if not count_text.is_empty() else "")
	label.theme_type_variation = &"EyebrowLabel"
	box.add_child(label)
	box.add_child(HSeparator.new())


func _row(box: VBoxContainer, left_text: String, right_text: String = "", muted := false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := Label.new()
	a.text = left_text
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.custom_minimum_size = Vector2(COLUMN_WIDTH * 0.45, 0)
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if muted:
		a.theme_type_variation = &"MutedLabel"
	row.add_child(a)
	if not right_text.is_empty():
		var b := Label.new()
		b.text = right_text
		b.theme_type_variation = &"ValueLabel"
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(b)
	box.add_child(row)
	return row


## Satırın adından sonra koordinat düğmesi: haritada o kareyi açar (Görkem, 2026-12-21).
static func _add_coord(row: HBoxContainer, x: int, y: int) -> void:
	var button := _small_button(UiText.coord(x, y), "Haritada göster")
	button.pressed.connect(func() -> void:
		EventBus.view_requested.emit("map")
		EventBus.selection_requested.emit("tile", MapSite.key_of(x, y)))
	row.add_child(button)
	row.move_child(button, 1)


## Sayfa saniyede bir yeniden kurulduğu için düğmeler basınca tetiklenir (bırakınca tetiklenen tıklama kayboluyordu).
static func _small_button(text: String, tip: String) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	button.theme_type_variation = &"GhostButton"
	button.focus_mode = Control.FOCUS_NONE
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	return button


func _empty(box: VBoxContainer, text: String) -> void:
	_row(box, text, "", true)


func _add_villages(db: GameDb, s: GameStateData) -> void:
	_section(_left, "KÖYLER", "%d" % s.villages.size())
	for v in s.villages:
		var row := _row(_left, "%s%s" % [v.name, " (başkent)" if v.capital else ""],
				"nüfus %s" % UiText.number(Economy.village_population(db, v)))
		_add_coord(row, v.x, v.y)


## Bağlam oyuncusunun köylerine bağlı yerler (ilhaklı vaha/damar veya tabi beylik).
static func _own_sites(s: GameStateData, vassals: bool) -> Array[MapSite]:
	var result: Array[MapSite] = []
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		var match_kind := (site.is_rival() and site.vassal) if vassals else site.annexed
		if match_kind and s.village_by_id(World.owner_id(s, site)) != null:
			result.append(site)
	return result


func _add_annexed(db: GameDb, s: GameStateData) -> void:
	var sites := _own_sites(s, false)
	var slots := World.annex_slots(db, s)   # bütün köylerin ortak havuzu
	_section(_left, "İLHAK EDİLEN VAHALAR VE DAMARLAR", "%d / %d hak" % [sites.size(), slots])
	if sites.is_empty():
		_empty(_left, "Henüz yok. Savunanı kalmamış bir vahaya kahramanı gönder (Konak'ın her 3 seviyesi bir hak).")
	for site in sites:
		var owner := s.village_by_id(World.owner_id(s, site))
		var effect := "+%s altın/sa" % UiText.decimal(db.gold.vein_income_per_hour * s.speed) if Gold.is_vein(site) \
				else "%s +%%%s" % [db.resources[site.resource].name if db.resources.has(site.resource) else site.resource,
				UiText.percent(db.world.oases.production_bonus)]
		var row := _row(_left, "%s → %s" % [UiText.site_name(db, site), owner.name], effect)
		_add_coord(row, site.x, site.y)
		var release := _small_button("Serbest bırak", "İlhak hakkı boşalır; hayvanlar yeniden dolma süresi sonra döner")
		var x := site.x
		var y := site.y
		release.pressed.connect(func() -> void: GameState.request_release_oasis(x, y))
		row.add_child(release)


func _add_vassals(db: GameDb, s: GameStateData) -> void:
	var sites := _own_sites(s, true)
	var slots := 0
	for v in s.villages:
		var previous := s.use_village(v)
		slots += Rivals.vassal_slots(db, s)
		s.use_village(previous)
	_section(_left, "TABİ BEYLİKLER", "%d / %d hak" % [sites.size(), slots])
	if sites.is_empty():
		_empty(_left, "Henüz yok. Bir beyliği yenince boş hakkın varsa tabi olur ve haraç öder.")
	var tribute := 0.0
	var gold := 0.0
	for site in sites:
		var owner := s.village_by_id(World.owner_id(s, site))
		var per_hour := db.rivals.tribute_per_level_hour * site.level * s.speed
		tribute += per_hour
		gold += db.gold.rival_tribute_per_level_hour * site.level * s.speed
		_row(_left, "%s · seviye %d → %s" % [site.name, site.level, owner.name],
				"%s her kaynak/sa" % UiText.number(per_hour))
	if not sites.is_empty():
		_row(_left, "Toplam haraç", "%s her kaynak + %s altın/sa" % [UiText.number(tribute), UiText.decimal(gold)])


func _add_treasury(db: GameDb, s: GameStateData) -> void:
	_section(_right, "HAZİNE VE KAHRAMAN")
	_row(_right, db.gold.name, "%s  (+%s/sa)" % [UiText.number(Gold.amount(s)), UiText.decimal(Gold.income_per_hour(db, s))])
	var state := "ölü" if s.hero_dead else ("seferde" if Hero.is_away(s) else "köyde")
	_row(_right, "%s · seviye %d · %s" % [s.hero_name, Hero.level(db, s), state],
			"%d kez öldü" % s.hero_deaths if s.hero_deaths > 0 else "hiç ölmedi")
	if s.hero_deaths > 0:
		_empty(_right, "Sonraki diriltme ×%s pahalı (her ölümde +%%%s, en çok ×%s)." % [
				UiText.decimal(minf(1.0 + db.hero.revive_death_step * s.hero_deaths, db.hero.revive_max_factor)),
				UiText.percent(db.hero.revive_death_step), UiText.decimal(db.hero.revive_max_factor)])
	_row(_right, "Kahraman eşyaları", "%d takılı · %d çantada" % [s.hero_equipped.size(), s.hero_items.size()])


func _add_tree(db: GameDb, s: GameStateData) -> void:
	var done := 0
	for node_id in db.research_tree.node_ids:
		if ResearchTree.level(s, node_id) > 0:
			done += 1
	_section(_right, "ARAŞTIRMALAR (MEDRESE)", "%d / %d" % [done, db.research_tree.node_ids.size()])
	if done == 0:
		_empty(_right, "Henüz araştırma yok. Medrese kurup araştırma ağacından seç.")
	for node_id in db.research_tree.node_ids:
		var level := ResearchTree.level(s, node_id)
		if level <= 0:
			continue
		var node := db.research_tree.nodes[node_id]
		_row(_right, node.name, "%d / %d" % [level, node.max_level])
		_empty(_right, ", ".join(UiText.tree_effect_lines(db, node, level)))


func _add_armory(db: GameDb, s: GameStateData) -> void:
	var rows: Array[Array] = []
	for unit_id: String in s.unit_levels:
		if s.unit_levels[unit_id] > 0 and db.units.has(unit_id):
			rows.append([db.units[unit_id].name, s.unit_levels[unit_id]])
	_section(_right, "SİLAHHANE DONANIMI")
	if rows.is_empty():
		_empty(_right, "Henüz donanım yok.")
	for r in rows:
		_row(_right, str(r[0]), "seviye %d / %d" % [int(r[1]), Research.max_level(db)])


func _add_rulers(db: GameDb, s: GameStateData) -> void:
	_section(_right, "HÜKÜMDARLAR", "%d" % s.rulers.size())
	if s.rulers.is_empty():
		_empty(_right, "Henüz yok (başkentte Saray 5).")
	for ruler_id in s.rulers:
		_row(_right, Rulers.name_of(db, ruler_id))
