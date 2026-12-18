class_name HeroPage
extends PanelContainer
## Kahraman sekmesi (docs/TASARIM_ENVANTER.md §3): üstte kahraman kartı (HeroCard: ad, seviye, can, puanlar,
## diriltme, baskın savunması), solunda kahramanın takılı eşyalarıyla büyük tam boy çizimi (HeroFigure), altında teçhizat (beş yuva) ve çanta; seçilen eşyanın ayrıntısı (etki, takılı
## eşyayla karşılaştırma) ve "Tak" / "Çıkar" / "Bozdur". Esc veya × kapatır.

const PAGE_ID := "hero"
const SLOT_SIZE := 84
const BAG_SIZE_PX := 64
const BAG_COLUMNS := 6
## Teçhizat yuvaları bu kadar sütunda dizilir.
const SLOT_COLUMNS := 4
## Tam boy çizimin yüksekliği: kahraman kartı ve teçhizat satırının toplamı kadar (solda uzun sütun).
const FIGURE_HEIGHT := 620
## Binek kutusundaki resmin yüksekliği.
const MOUNT_IMAGE_HEIGHT := 120
## Seçili eşyanın ayrıntı sütununun genişliği (sabit: sayfa eşya takıp çıkarırken kaymasın).
const SIDE_WIDTH := 520.0

var _card := HeroCard.new()
var _figure := HeroFigure.new()
var _mount := MountPicture.new()
var _slots: Dictionary[String, ItemTile] = {}
var _bag_grid := GridContainer.new()
var _bag_tiles: Array[ItemTile] = []
var _bag_title := Label.new()
var _bazaar := Button.new()
var _note := Label.new()
## Seçim: {"where": "slot" | "bag", "slot": yuva, "index": çanta sırası}; boşsa {}.
var _selected := {}

var _detail_title := Label.new()
var _detail_tier := Label.new()
var _detail_effects := Label.new()
var _detail_compare := Label.new()
var _equip := Button.new()
var _unequip := Button.new()
var _sell := Button.new()
var _scroll := ScrollContainer.new()
## Kaydırma alanının pencerenin altından uzaklığı (piksel; sayfanın alt kenarı ve bildirimler).
const SCROLL_BOTTOM_MARGIN := 40.0
var _upgrade := Button.new()
## El ile birleştirme (Görkem, 2026-12-15): aynı eşyadan üç tane → bir üst nadirlik (yanabilir).
var _merge := Button.new()
## Seçili yemeği yer (Workshop.eat).
var _eat := Button.new()
var _reset := Button.new()
var _upgrade_dialog := UpgradeDialog.new()


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(_on_view_changed)
	EventBus.state_loaded.connect(_refresh)
	EventBus.hero_changed.connect(_refresh)
	EventBus.moves_changed.connect(_refresh)
	EventBus.resources_changed.connect(_refresh)
	EventBus.game_speed_changed.connect(func(_speed: int) -> void: _refresh())
	# Can iyileşmesi, diriltme geri sayımı sürekli değişir.
	EventBus.simulation_advanced.connect(func(now: float) -> void:
		if visible and GameState.is_running():
			_card.refresh(GameState.db, GameState.data, now))


## Kaydırma alanı pencerenin altına kadar (sayfanın üstü ve kenar payı düşülür).
func _fit_scroll() -> void:
	if not is_inside_tree() or not visible:
		return
	var bottom := get_viewport().get_visible_rect().size.y - SCROLL_BOTTOM_MARGIN
	_scroll.custom_minimum_size = Vector2(0, maxf(300.0, bottom - _scroll.global_position.y))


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
	title.text = "Kahraman"
	title.theme_type_variation = &"TitleLabel"
	var subtitle := Label.new()
	subtitle.theme_type_variation = &"MutedLabel"
	subtitle.text = "Kahramanın değerleri, puanları ve teçhizatı. Eşyalar maceralardan bulunur."
	titles.add_child(title)
	titles.add_child(subtitle)
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(func() -> void: EventBus.view_requested.emit(""))
	header.add_child(titles)
	header.add_child(close)
	column.add_child(header)
	column.add_child(HSeparator.new())
	# Solda kahramanın tam boy çizimi, sağda kart ve teçhizat.
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Kaydırılır (Görkem, 2026-12-15: "kahraman menüsü aşağıda, kaydı göremiyorum"): yükseklik pencereye göre.
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = false
	_scroll.custom_minimum_size = Vector2(0, 640)
	column.add_child(_scroll)
	_scroll.add_child(body)
	get_viewport().size_changed.connect(_fit_scroll)
	_figure.setup(FIGURE_HEIGHT)
	_figure.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(_figure)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(right)
	right.add_child(_card)

	var lower := HBoxContainer.new()
	lower.add_theme_constant_override("separation", 24)
	lower.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(lower)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lower.add_child(left)
	var gear_title := Label.new()
	gear_title.text = "TEÇHİZAT"
	gear_title.theme_type_variation = &"EyebrowLabel"
	left.add_child(gear_title)
	# Yedi yuva (2026-12-16'dan beri çanta ve ayakkabı da): iki sıra, çanta ızgarasından geniş olmasın.
	var slots_row := GridContainer.new()
	slots_row.columns = SLOT_COLUMNS
	slots_row.add_theme_constant_override("h_separation", 10)
	slots_row.add_theme_constant_override("v_separation", 10)
	slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(slots_row)
	if GameData.is_valid():
		var rules := GameData.db.hero.items
		for slot_id in rules.slot_ids:
			var tile := ItemTile.new()
			tile.setup(SLOT_SIZE, rules.slot_names[slot_id])
			tile.pressed.connect(_select.bind({"where": "slot", "slot": slot_id}))
			tile.drag_source = _drag_from_slot.bind(slot_id)
			tile.drop_check = _can_drop_on_slot.bind(slot_id)
			tile.drop_action = _drop_on_slot.bind(slot_id)
			slots_row.add_child(tile)
			_slots[slot_id] = tile
	left.add_child(HSeparator.new())
	_bag_title.theme_type_variation = &"EyebrowLabel"
	var bag_row := HBoxContainer.new()
	bag_row.add_theme_constant_override("separation", 8)
	bag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(bag_row)
	_bag_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_row.add_child(_bag_title)
	# Parşömenler 2026-12-15'ten beri çantada (derece başına yığın), ayrı sayaç yok.
	_bazaar.text = "Çarşı"
	_bazaar.theme_type_variation = &"GhostButton"
	_bazaar.focus_mode = Control.FOCUS_NONE
	_bazaar.tooltip_text = "Eşya ve parşömenleri altınla al, sat"
	_bazaar.pressed.connect(func() -> void: EventBus.view_requested.emit(BazaarPage.PAGE_ID))
	bag_row.add_child(_bazaar)
	_bag_grid.columns = BAG_COLUMNS
	_bag_grid.add_theme_constant_override("h_separation", 8)
	_bag_grid.add_theme_constant_override("v_separation", 8)
	_bag_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(_bag_grid)
	if GameData.is_valid():
		for i in GameData.db.hero.items.bag_size:
			var tile := ItemTile.new()
			tile.setup(BAG_SIZE_PX)
			tile.pressed.connect(_select.bind({"where": "bag", "index": i}))
			tile.drag_source = _drag_from_bag.bind(i)
			tile.drop_check = _can_drop_on_bag.bind(i)
			tile.drop_action = _drop_on_bag.bind(i)
			_bag_grid.add_child(tile)
			_bag_tiles.append(tile)
	_note.theme_type_variation = &"MutedLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(480, 0)
	left.add_child(_note)

	# Sağda seçili eşyanın ayrıntısı, altında bineğin resmi (binek yoksa gizli).
	# Sabit genişlik (Görkem, 2026-12-16: eşya takıp çıkarırken menü kayıyordu): sayfanın genişliği seçili eşyanın
	# adına ve düğmelerine göre değişiyordu; başlık sarar, düğmeler alt satıra geçer.
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	side.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lower.add_child(side)
	var detail := PanelContainer.new()
	detail.theme_type_variation = &"CardPanel"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	side.add_child(detail)
	_mount.setup(MOUNT_IMAGE_HEIGHT)
	side.add_child(_mount)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(box)
	_detail_title.theme_type_variation = &"TitleLabel"
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_title)
	_detail_tier.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_tier)
	_detail_effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_effects)
	_detail_compare.theme_type_variation = &"MutedLabel"
	_detail_compare.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_compare)
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 8)
	buttons.add_theme_constant_override("v_separation", 8)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(buttons)
	for b: Button in [_eat, _reset, _equip, _unequip, _upgrade, _merge, _sell]:
		b.focus_mode = Control.FOCUS_NONE
		# Basınca tetiklenir: sayfa kaynaklar her değiştiğinde yenilenir; basma ile bırakma arasında yenilenince
		# tıklama kayboluyordu (Görkem, 2026-12-11: "Tak'a birkaç kez basmak gerekiyor").
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		buttons.add_child(b)
	_equip.text = "Tak"
	_eat.text = "Ye"
	_eat.theme_type_variation = &"AccentButton"
	_eat.pressed.connect(func() -> void:
		if _selected.get("where") == "food":
			var food := str(_selected["food"])
			GameState.request_eat(food)
			if Workshop.food_count(GameState.data, food) <= 0:
				_selected = {}
			_refresh())
	_reset.text = "Puanları sıfırla"
	_reset.theme_type_variation = &"AccentButton"
	_reset.pressed.connect(func() -> void:
		GameState.request_scroll_reset_hero()
		if GameState.data != null and GameState.data.hero_resets <= 0:
			_selected = {}
		_refresh())
	_upgrade.text = "Geliştir (+)"
	_upgrade.pressed.connect(_open_upgrade)
	_merge.text = "Birleştir"
	_merge.pressed.connect(func() -> void:
		var item_id := _selected_item(GameState.data)
		if not item_id.is_empty():
			_upgrade_dialog.open_merge(item_id))
	add_child(_upgrade_dialog)
	_unequip.text = "Çıkar"
	_sell.theme_type_variation = &"GhostButton"
	_equip.pressed.connect(func() -> void:
		var slot := _slot_of_selection()
		if _selected.get("where") == "bag" and GameState.request_equip_item(int(_selected["index"])):
			_selected = {"where": "slot", "slot": slot})
	_unequip.pressed.connect(func() -> void:
		if _selected.get("where") == "slot" and GameState.request_unequip_item(str(_selected["slot"])):
			_selected = {})
	_sell.pressed.connect(func() -> void:
		if _selected.get("where") == "bag" and GameState.request_sell_item(int(_selected["index"])):
			_selected = {})


# --- Sürükle-bırak (Görkem, 2026-12-15): eşyayı yuvaya sürükleyip tak, yuvadan çantaya sürükleyip çıkar; parşömen
# yığınını bir eşyanın üstüne bırakınca + basma ekranı o eşya ve o dereceyle açılır. ---

func _drag_from_bag(index: int) -> Dictionary:
	if not GameState.is_running() or _upgrade_dialog.visible:
		return {}
	var s := GameState.data
	if index < s.hero_items.size():
		_select({"where": "bag", "index": index})
		return {"kind": "item", "from": "bag", "index": index, "item": s.hero_items[index]}
	var tiers := HeroItems.scroll_tiers_owned(s)
	var j := index - s.hero_items.size()
	if j < tiers.size():
		return {"kind": "scroll", "tier": tiers[j]}
	return {}


func _drag_from_slot(slot_id: String) -> Dictionary:
	if not GameState.is_running() or _upgrade_dialog.visible:
		return {}
	var item_id := HeroItems.equipped(GameState.data, slot_id)
	if item_id.is_empty():
		return {}
	_select({"where": "slot", "slot": slot_id})
	return {"kind": "item", "from": "slot", "slot": slot_id, "item": item_id}


func _can_drop_on_slot(data: Dictionary, slot_id: String) -> bool:
	var db := GameState.db
	match str(data.get("kind", "")):
		"item":
			return data.get("from") == "bag" and str(HeroItems.item(db, str(data["item"])).get("slot", "")) == slot_id
		"scroll":
			return not HeroItems.equipped(GameState.data, slot_id).is_empty() and db.hero.items.max_plus() > 0
	return false


func _drop_on_slot(data: Dictionary, slot_id: String) -> void:
	if str(data.get("kind")) == "scroll":
		_selected = {"where": "slot", "slot": slot_id}
		_upgrade_dialog.open(-1, slot_id, int(data["tier"]))
	elif GameState.request_equip_item(int(data["index"])):
		_selected = {"where": "slot", "slot": slot_id}
	_refresh()


func _can_drop_on_bag(data: Dictionary, index: int) -> bool:
	match str(data.get("kind", "")):
		"item":
			return data.get("from") == "slot"
		"scroll":
			return index < GameState.data.hero_items.size() and GameState.db.hero.items.max_plus() > 0
	return false


func _drop_on_bag(data: Dictionary, index: int) -> void:
	if str(data.get("kind")) == "scroll":
		_selected = {"where": "bag", "index": index}
		_upgrade_dialog.open(index, "", int(data["tier"]))
	elif GameState.request_unequip_item(str(data["slot"])):
		_selected = {}
	_refresh()


## + basma ekranını seçili eşyayla açar.
func _open_upgrade() -> void:
	if _selected.get("where") == "bag":
		_upgrade_dialog.open(int(_selected["index"]), "")
	elif _selected.get("where") == "slot":
		_upgrade_dialog.open(-1, str(_selected["slot"]))


func _on_view_changed(view_id: String) -> void:
	visible = view_id == PAGE_ID
	if visible:
		get_tree().process_frame.connect(_fit_scroll, CONNECT_ONE_SHOT)
	if not visible:
		_card.release_input_focus()
	_refresh()


func _select(selection: Dictionary) -> void:
	# Çantada eşyalardan sonraki kutular parşömen yığınları (derece sırasıyla).
	if selection.get("where") == "bag" and GameState.is_running():
		var s := GameState.data
		var j := int(selection["index"]) - s.hero_items.size()
		var tiers := HeroItems.scroll_tiers_owned(s)
		var foods := Workshop.foods_owned(GameState.db, s)
		if j >= 0:
			if j < tiers.size():
				selection = {"where": "scroll", "tier": tiers[j]}
			elif j - tiers.size() < foods.size():
				selection = {"where": "food", "food": foods[j - tiers.size()]}
			elif j - tiers.size() == foods.size() and s.hero_revives > 0:
				selection = {"where": "revive"}
			elif j - tiers.size() - foods.size() == (1 if s.hero_revives > 0 else 0) and s.hero_resets > 0:
				selection = {"where": "reset"}
			else:
				selection = {}
	_selected = selection
	_refresh()


## Seçimin işaret ettiği eşya ("" = boş).
func _selected_item(s: GameStateData) -> String:
	match str(_selected.get("where", "")):
		"slot":
			return HeroItems.equipped(s, str(_selected["slot"]))
		"bag":
			var i := int(_selected["index"])
			return s.hero_items[i] if i < s.hero_items.size() else ""
	return ""


func _slot_of_selection() -> String:
	var it := HeroItems.item(GameState.db, _selected_item(GameState.data))
	return str(it.get("slot", ""))


func _refresh() -> void:
	if not visible or not GameState.is_running() or _upgrade_dialog.is_busy():
		return
	var db := GameState.db
	var s := GameState.data
	_card.refresh(db, s, GameClock.now())
	_figure.refresh(db, s)
	_mount.refresh(db, s)
	for slot_id: String in _slots:
		_slots[slot_id].show_item(db, HeroItems.equipped(s, slot_id), slot_id,
				_selected.get("where") == "slot" and _selected.get("slot") == slot_id)
	var scroll_tiers := HeroItems.scroll_tiers_owned(s)
	var foods := Workshop.foods_owned(db, s)
	for i in _bag_tiles.size():
		var j := i - s.hero_items.size()
		if j >= 0 and j < scroll_tiers.size():
			_bag_tiles[i].show_scroll(db, scroll_tiers[j], HeroItems.scroll_count(s, scroll_tiers[j]),
					_selected.get("where") == "scroll" and int(_selected.get("tier", -1)) == scroll_tiers[j])
		elif j >= scroll_tiers.size() and j - scroll_tiers.size() < foods.size():
			var food: String = foods[j - scroll_tiers.size()]
			_bag_tiles[i].show_food(db, food, Workshop.food_count(s, food),
					_selected.get("where") == "food" and str(_selected.get("food", "")) == food)
		elif j >= 0 and j - scroll_tiers.size() == foods.size() and s.hero_revives > 0:
			_bag_tiles[i].show_revive(db, s.hero_revives, _selected.get("where") == "revive")
		elif j >= 0 and j - scroll_tiers.size() - foods.size() == (1 if s.hero_revives > 0 else 0) and s.hero_resets > 0:
			_bag_tiles[i].show_reset(db, s.hero_resets, _selected.get("where") == "reset")
		else:
			_bag_tiles[i].show_item(db, s.hero_items[i] if i < s.hero_items.size() else "", "",
					_selected.get("where") == "bag" and int(_selected.get("index", -1)) == i)
	_bag_title.text = "ÇANTA  %d / %d" % [HeroItems.bag_used(s), db.hero.items.bag_size]
	var away := Hero.is_away(s)
	_note.text = ("Kahraman seferde: eşyalar dönünce değiştirilebilir. " if away else "") \
			+ ("Sağ dönülen her macerada %%%s olasılıkla eşya, %%%s olasılıkla parşömen bulunur; uzak maceralarda daha iyi eşya. " \
			+ "Çanta doluyken bulunan eşya kaybolur. Parşömenle eşya basılır (Geliştir, en çok +%d).") \
			% [UiText.percent(db.hero.items.find_chance), UiText.percent(db.hero.items.scroll_chance),
			db.hero.items.max_plus()]
	_refresh_detail(db, s, away)


func _refresh_detail(db: GameDb, s: GameStateData, away: bool) -> void:
	var item_id := _selected_item(s)
	var it := HeroItems.item(db, item_id)
	var where := str(_selected.get("where", ""))
	# Düğmeler yalnızca durum değişince gizlenir/gösterilir (her yenilemede gizleyip göstermek tıklamayı bozuyordu).
	_set_shown(_equip, not it.is_empty() and where == "bag")
	_set_shown(_unequip, not it.is_empty() and where == "slot")
	_set_shown(_sell, not it.is_empty() and where == "bag")
	_set_shown(_upgrade, not it.is_empty() and db.hero.items.max_plus() > 0)
	var target := HeroItems.combine_target(db, item_id) if not it.is_empty() else ""
	_set_shown(_merge, where == "bag" and not target.is_empty())
	if not target.is_empty():
		var need := db.hero.items.merge_count
		var have := HeroItems.bag_count(s, item_id)
		_merge.disabled = have < need
		_merge.text = "Birleştir (%d / %d)" % [have, need]
		_merge.tooltip_text = ("%d %s → %s · yanma %%%s" % [need, UiText.item_short_name(db, item_id),
				UiText.item_name(db, HeroItems.combine_result(db, s, item_id)),
				UiText.percent(HeroItems.combine_burn(db, item_id))]) if have >= need \
				else "Çantada %d tane gerekir" % need
	if not it.is_empty():
		var at_max := HeroItems.plus_of(item_id) >= db.hero.items.max_plus()
		_upgrade.disabled = at_max
		_upgrade.tooltip_text = UiText.item_failure(HeroItems.FAIL_MAX_PLUS) if at_max else \
				"Parşömenle bas: +%d → +%d, başarı %%%s" % [HeroItems.plus_of(item_id), HeroItems.plus_of(item_id) + 1,
				UiText.percent(HeroItems.upgrade_chance(db, item_id))]
	_set_shown(_eat, where == "food")
	_set_shown(_reset, where == "reset")
	if where == "scroll":
		_show_scroll_detail(db, s, int(_selected["tier"]))
		return
	if where == "food":
		_show_food_detail(db, s, str(_selected["food"]))
		return
	if where == "revive":
		_show_revive_detail(db, s)
		return
	if where == "reset":
		_show_reset_detail(db, s)
		return
	if it.is_empty():
		_detail_title.text = "Eşya seç"
		_detail_title.remove_theme_color_override("font_color")
		_detail_title.remove_theme_constant_override("outline_size")
		_detail_tier.text = ""
		_detail_effects.text = "Teçhizattaki veya çantadaki bir eşyaya tıkla."
		if _selected.get("where") == "slot":
			_detail_effects.text = "%s yuvası boş. Çantadan bir eşya tak." % db.hero.items.slot_names[str(_selected["slot"])]
		_detail_compare.text = ""
		return
	var tier: Dictionary = db.hero.items.tiers[int(it["tier"])]
	# Ad nadirlik renginde (Genel beyaz, Sıradan yeşil, Nadir mavi, Seçkin mor); koyu kenarlıkla beyaz da okunur.
	_detail_title.text = UiText.item_short_name(db, item_id)
	_detail_title.add_theme_color_override("font_color", tier["color"])
	_detail_title.add_theme_constant_override("outline_size", 6)
	_detail_title.add_theme_color_override("font_outline_color", Color("#2A1B12"))
	_detail_tier.text = "Nadirlik: %s  ·  %s" % [tier["name"], db.hero.items.slot_names[str(it["slot"])]]
	_detail_tier.remove_theme_color_override("font_color")
	var merge := db.hero.items.merge_count
	if merge > 1 and int(it["tier"]) < db.hero.items.tiers.size() - 1:
		var next_id := db.hero.items.items_for(str(it["slot"]), int(it["tier"]) + 1)
		if not next_id.is_empty():
			_detail_tier.text += "  ·  %d / %d → %s" % [HeroItems.bag_count(s, item_id), merge,
					UiText.item_name(db, next_id[0])]
	_detail_effects.text = UiText.item_effects_text(db, item_id)
	if _selected.get("where") == "slot":
		_detail_compare.text = "Takılı."
		_unequip.disabled = away or HeroItems.bag_full(db, s)
		_unequip.tooltip_text = UiText.item_failure(HeroItems.FAIL_AWAY) if away else (
				UiText.item_failure(HeroItems.FAIL_BAG_FULL) if HeroItems.bag_full(db, s) else "Çantaya koy")
		return
	var current := HeroItems.equipped(s, str(it["slot"]))
	_detail_compare.text = "Takılı: %s · %s" % [UiText.item_name(db, current), UiText.item_effects_text(db, current)] \
			if not current.is_empty() else "Bu yuva boş."
	_equip.text = "Tak (değiştir)" if not current.is_empty() else "Tak"
	_equip.disabled = away
	_equip.tooltip_text = UiText.item_failure(HeroItems.FAIL_AWAY) if away else ""
	_sell.text = "Bozdur (+%s altın)" % UiText.number(HeroItems.sell_value(db, item_id))


## Seçili yemek yığını: ad, adet, can; "Ye" düğmesi (Workshop.eat).
func _show_food_detail(db: GameDb, s: GameStateData, food_id: String) -> void:
	var f: Dictionary = db.livestock.foods.get(food_id, {})
	_detail_title.text = str(f.get("name", food_id))
	_detail_title.add_theme_color_override("font_color", Color("#C8783C"))
	_detail_title.add_theme_constant_override("outline_size", 6)
	_detail_title.add_theme_color_override("font_outline_color", Color("#2A1B12"))
	_detail_tier.text = "Yemek  ·  Adet: %d" % Workshop.food_count(s, food_id)
	_detail_effects.text = "Kahraman yiyince +%d can (en çok %d). Şu an %d / %d." % [roundi(float(f.get("heal", 0))),
			roundi(db.hero.max_health), roundi(s.hero_health), roundi(db.hero.max_health)]
	_detail_compare.text = "Aşhane'de etten pişer; macerada, yolda ya da köyde yenebilir."
	var code := Workshop.check_eat(db, s, food_id)
	_eat.disabled = code != Workshop.RESULT_OK
	_eat.tooltip_text = "" if code == Workshop.RESULT_OK else UiText.workshop_failure(db, code)


## Seçili canlandırma parşömeni yığını (Görkem, 2026-12-16): ad, adet, kullanım.
func _show_revive_detail(db: GameDb, s: GameStateData) -> void:
	_detail_title.text = db.hero.items.revive_name
	_detail_title.add_theme_color_override("font_color", Color("#D4A017"))
	_detail_title.add_theme_constant_override("outline_size", 6)
	_detail_title.add_theme_color_override("font_outline_color", Color("#2A1B12"))
	_detail_tier.text = "Parşömen  ·  Adet: %d" % s.hero_revives
	_detail_effects.text = "Kahraman ölünce kahraman kartındaki \"Parşömenle dirilt\" ile anında, bedelsiz ve tam canla dirilir."
	_detail_compare.text = "Maceralardan nadiren çıkar, Çarşı'da alınıp satılır, Medrese %d'de yazılır." % Workshop.scribe_level(db)


## Seçili sıfırlama parşömeni yığını (Görkem, 2026-12-18): ad, adet, "Puanları sıfırla".
func _show_reset_detail(db: GameDb, s: GameStateData) -> void:
	_detail_title.text = db.hero.items.reset_name
	_detail_title.add_theme_color_override("font_color", Color("#178A8A"))
	_detail_title.add_theme_constant_override("outline_size", 6)
	_detail_title.add_theme_color_override("font_outline_color", Color("#2A1B12"))
	_detail_tier.text = "Parşömen  ·  Adet: %d" % s.hero_resets
	_detail_effects.text = "Dağıtılmış %d puanın hepsi geri gelir, yeniden dağıtırsın. Seviye ve deneyim aynı kalır." \
			% Hero.spent_points(s)
	_detail_compare.text = "Maceralardan nadiren çıkar, Çarşı'da alınıp satılır, Medrese %d'de yazılır." % \
			Workshop.scribe_level(db, Workshop.SCRIBE_RESET)
	var code := Hero.check_scroll_reset(db, s)
	_reset.disabled = code != Hero.RESULT_OK
	_reset.tooltip_text = "" if code == Hero.RESULT_OK else UiText.hero_failure(code)


## Seçili parşömen yığını: adı derece renginde, adet, başarı olasılıkları.
func _show_scroll_detail(db: GameDb, s: GameStateData, tier: int) -> void:
	var t: Dictionary = db.hero.items.tiers[clampi(tier, 0, db.hero.items.tiers.size() - 1)]
	_detail_title.text = db.hero.items.scroll_name
	_detail_title.add_theme_color_override("font_color", t["color"])
	_detail_title.add_theme_constant_override("outline_size", 6)
	_detail_title.add_theme_color_override("font_outline_color", Color("#2A1B12"))
	_detail_tier.text = "Nadirlik: %s  ·  Adet: %d" % [t["name"], HeroItems.scroll_count(s, tier)]
	_detail_effects.text = "Başarı: " + UiText.scroll_odds_text(db, tier)
	_detail_compare.text = "Bir eşya seçip Geliştir (+) ile kullan; Çarşı'da satılabilir. Üst derece parşömenin başarısı daha yüksek."


static func _set_shown(control: Control, shown: bool) -> void:
	if control.visible != shown:
		control.visible = shown
