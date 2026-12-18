class_name BazaarPage
extends PanelContainer
## Çarşı sayfası (Görkem'in isteği, 2026-12-15; kurallar Bazaar): solda satılık mallar (tüccarların ve oyuncuların
## ilanları; türe göre süzülür, fiyata göre sıralı; "Satın al" / kendi ilanında "Geri çek"), sağda satış: çanta ve
## parşömen, seçilen malın değeri ve tüccarın en çok vereceği, fiyat kutusu, "Satışa koy"; altında satış defteri.
## Pazar binasının panelinden ve Kahraman sekmesinden açılır. Esc veya × kapatır.

const PAGE_ID := "bazaar"
const ROW_TILE := 56
const BAG_TILE := 58
const BAG_COLUMNS := 6
const LIST_HEIGHT := 600
const FILTER_ALL := ""

var _gold := Label.new()
var _closed := Label.new()
var _body := HBoxContainer.new()
var _filter := OptionButton.new()
var _filter_ids: Array[String] = []
var _rows := VBoxContainer.new()
var _empty := Label.new()
var _bag_tiles: Array[ItemTile] = []
## Satış seçimi: -2 yok, ≥ 0 çanta kutusu (eşyalardan sonra parşömen yığınları).
var _selected := -2
## Seçilen kutudaki mal (seçimde): çanta değişip kutuya başka mal gelince seçim bırakılır (eski fiyatla yanlış malı
## satışa koymasın; 2026-12-18).
var _picked := ""
var _sell_title := RichTextLabel.new()
var _sell_info := Label.new()
var _price := SpinBox.new()
var _sell_button := Button.new()
var _log := VBoxContainer.new()
var _mine_title := Label.new()
## "SÜRÜ SAT" (Livestock): hayvan → {"count": Label, "spin": SpinBox, "button": Button}; seçili köyün sürüsünden.
var _herd_rows: Dictionary[String, Dictionary] = {}
var _herd_title := Label.new()


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(_on_view_changed)
	for sig: Signal in [EventBus.state_loaded, EventBus.bazaar_changed, EventBus.hero_changed,
			EventBus.villages_changed]:
		sig.connect(_refresh)
	EventBus.resources_changed.connect(_refresh_gold)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		EventBus.view_requested.emit("")


func _on_view_changed(view_id: String) -> void:
	visible = view_id == PAGE_ID
	_refresh()


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = GameData.db.bazaar.name if GameData.is_valid() else "Çarşı"
	title.theme_type_variation = &"TitleLabel"
	var subtitle := Label.new()
	subtitle.theme_type_variation = &"MutedLabel"
	if GameData.is_valid():
		subtitle.text = ("Kahraman eşyaları ve parşömenler altınla alınıp satılır. İlan ücretsiz ve süresiz; satıştan "
				+ "%%%s vergi kesilir. Gezgin tüccarlar mal getirir ve ucuz ilanları alır. Köyün sürüsü de partilerle "
				+ "vergisiz satılır.") % UiText.percent(GameData.db.bazaar.tax)
	titles.add_child(title)
	titles.add_child(subtitle)
	header.add_child(titles)
	var gold_chip := PanelContainer.new()
	gold_chip.theme_type_variation = &"ChipPanel"
	gold_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gold_row := HBoxContainer.new()
	gold_row.add_theme_constant_override("separation", 6)
	gold_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if GameData.is_valid():
		gold_row.add_child(Icons.rect(GameData.db, Gold.ID, 24, GameData.db.gold.color))
	_gold.theme_type_variation = &"ValueLabel"
	gold_row.add_child(_gold)
	gold_chip.add_child(gold_row)
	header.add_child(gold_chip)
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
	_closed.theme_type_variation = &"WarningLabel"
	_closed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_closed)

	_body.add_theme_constant_override("separation", 22)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_body)
	# Sol: satılık mallar.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.custom_minimum_size = Vector2(600, 0)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(left)
	var list_head := HBoxContainer.new()
	list_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var list_title := Label.new()
	list_title.text = "SATILIK MALLAR"
	list_title.theme_type_variation = &"EyebrowLabel"
	list_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_head.add_child(list_title)
	_filter.focus_mode = Control.FOCUS_NONE
	_filter.item_selected.connect(func(_i: int) -> void: _refresh())
	list_head.add_child(_filter)
	left.add_child(list_head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(600, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_rows.add_theme_constant_override("separation", 6)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	_empty.theme_type_variation = &"MutedLabel"
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_empty)

	# Sağ: satış.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(right)
	var sell_head := Label.new()
	sell_head.text = "SAT"
	sell_head.theme_type_variation = &"EyebrowLabel"
	right.add_child(sell_head)
	var grid := GridContainer.new()
	grid.columns = BAG_COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(grid)
	if GameData.is_valid():
		for i in GameData.db.hero.items.bag_size:
			var tile := ItemTile.new()
			tile.setup(BAG_TILE)
			tile.pressed.connect(_select.bind(i))
			grid.add_child(tile)
			_bag_tiles.append(tile)
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	right.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	_sell_title.bbcode_enabled = true
	_sell_title.fit_content = true
	_sell_title.scroll_active = false
	_sell_title.add_theme_font_size_override("normal_font_size", 18)
	_sell_title.add_theme_color_override("default_color", Color("#3A2A1E"))
	box.add_child(_sell_title)
	_sell_info.theme_type_variation = &"MutedLabel"
	_sell_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sell_info.custom_minimum_size = Vector2(380, 0)
	box.add_child(_sell_info)
	var price_row := HBoxContainer.new()
	price_row.add_theme_constant_override("separation", 8)
	price_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var price_label := Label.new()
	price_label.text = "Fiyat (altın)"
	price_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price_row.add_child(price_label)
	NumberInput.setup(_price, 5)
	if GameData.is_valid():
		_price.min_value = GameData.db.bazaar.min_price
		_price.max_value = GameData.db.bazaar.max_price
	_price.custom_minimum_size = Vector2(130, 0)
	_price.value_changed.connect(func(_v: float) -> void: _refresh_sell_button())
	price_row.add_child(_price)
	box.add_child(price_row)
	_sell_button.text = "Satışa koy"
	_sell_button.theme_type_variation = &"AccentButton"
	_sell_button.focus_mode = Control.FOCUS_NONE
	_sell_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_sell_button.pressed.connect(_on_sell)
	box.add_child(_sell_button)
	if GameData.is_valid():
		_build_herd(GameData.db, right)
	_mine_title.theme_type_variation = &"EyebrowLabel"
	right.add_child(_mine_title)
	var log_title := Label.new()
	log_title.text = "SATIŞ DEFTERİ"
	log_title.theme_type_variation = &"EyebrowLabel"
	right.add_child(log_title)
	_log.add_theme_constant_override("separation", 2)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_log)
	if GameData.is_valid():
		_build_filter(GameData.db)


func _build_filter(db: GameDb) -> void:
	_filter.add_item("Hepsi")
	_filter_ids.append(FILTER_ALL)
	for slot_id in db.hero.items.slot_ids:
		_filter.add_item(db.hero.items.slot_names[slot_id])
		_filter_ids.append(slot_id)
	_filter.add_item(db.hero.items.scroll_name)
	_filter_ids.append(Bazaar.GOOD_SCROLL)


func _select(index: int) -> void:
	_selected = index
	var db := GameState.db
	var good := _selected_good()
	_picked = good
	if not good.is_empty():
		_price.value = maxi(db.bazaar.min_price, roundi(Bazaar.value(db, good)))
	_refresh()


func _selected_good() -> String:
	var s := GameState.data
	if s == null:
		return ""
	if _selected >= 0 and _selected < s.hero_items.size():
		return s.hero_items[_selected]
	var tiers := HeroItems.scroll_tiers_owned(s)
	var j := _selected - s.hero_items.size()
	if _selected >= 0 and j < tiers.size():
		return Bazaar.scroll_good(tiers[j])
	# Yemekler satılmaz (kutuları çizilir); canlandırma onlardan sonra (Kahraman sayfasıyla aynı sıra).
	var foods := Workshop.foods_owned(GameState.db, s)
	if _selected >= 0 and j == tiers.size() + foods.size() and s.hero_revives > 0:
		return Bazaar.GOOD_REVIVE
	if _selected >= 0 and j == tiers.size() + foods.size() + (1 if s.hero_revives > 0 else 0) and s.hero_resets > 0:
		return Bazaar.GOOD_RESET
	return ""


func _on_sell() -> void:
	var good := _selected_good()
	if good.is_empty():
		return
	var index := _selected if not Bazaar.is_scroll(good) else -1
	if good == Bazaar.GOOD_REVIVE:
		index = Bazaar.REVIVE_INDEX
	elif good == Bazaar.GOOD_RESET:
		index = Bazaar.RESET_INDEX
	if GameState.request_bazaar_list(index, NumberInput.read(_price), maxi(0, Bazaar.scroll_tier_of(good))):
		_selected = -2


## Sürü satışı: her hayvan için köydeki adet, parti sayısı ve "Sat" düğmesi (piyasaya; vergi yok).
func _build_herd(db: GameDb, parent: Control) -> void:
	_herd_title.theme_type_variation = &"EyebrowLabel"
	parent.add_child(_herd_title)
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	var goods: Array[String] = db.livestock.ids.duplicate()
	for id in db.livestock.product_ids:   # süt (satış fiyatı olan ürünler)
		if Livestock.is_sellable(db, id):
			goods.append(id)
	for animal in goods:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(Icons.rect(db, animal, 24, db.livestock.color_of(animal) if Livestock.is_animal(db, animal)
				else db.livestock.product_color(animal)))
		var count := Label.new()
		count.custom_minimum_size = Vector2(150, 0)
		count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(count)
		var spin := SpinBox.new()
		NumberInput.setup(spin, 1)
		spin.min_value = 1
		spin.max_value = 1
		spin.custom_minimum_size = Vector2(110, 0)
		spin.tooltip_text = "Parti sayısı (her parti %d hayvan)" % db.livestock.sell_batch
		row.add_child(spin)
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			GameState.request_sell_animals(animal, NumberInput.read(spin)))
		spin.value_changed.connect(func(_v: float) -> void: _refresh_herd_row(GameState.db, GameState.data, animal))
		row.add_child(button)
		box.add_child(row)
		_herd_rows[animal] = {"count": count, "spin": spin, "button": button}


func _refresh_herd(db: GameDb, s: GameStateData) -> void:
	_herd_title.text = "SÜRÜ SAT · %s" % s.village_name.to_upper()
	for animal: String in _herd_rows:
		_refresh_herd_row(db, s, animal)


func _refresh_herd_row(db: GameDb, s: GameStateData, animal: String) -> void:
	if not GameState.is_running() or not _herd_rows.has(animal):
		return
	var row: Dictionary = _herd_rows[animal]
	var have := Livestock.stock(s, db, animal)
	var batches := floori(have / float(db.livestock.sell_batch))
	var good_name := db.livestock.name_of(animal) if Livestock.is_animal(db, animal) else db.livestock.product_name(animal)
	(row["count"] as Label).text = "%s · köyde %s" % [good_name, UiText.number(have)]
	var spin: SpinBox = row["spin"]
	spin.max_value = maxi(1, batches)
	var n := clampi(int(spin.value), 1, maxi(1, batches))
	var button: Button = row["button"]
	button.text = "%d sat · +%s altın" % [n * db.livestock.sell_batch, UiText.number(Livestock.sale_gold(db, animal, n))]
	var code := Livestock.check_sell(db, s, animal, n)
	button.disabled = code != Livestock.RESULT_OK
	button.tooltip_text = "" if code == Livestock.RESULT_OK else UiText.herd_sell_failure(db, code)


func _refresh_gold() -> void:
	if visible and GameState.is_running():
		_gold.text = UiText.number(Gold.amount(GameState.data))
		_refresh_sell_button()
		_refresh_herd(GameState.db, GameState.data)


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	_gold.text = UiText.number(Gold.amount(s))
	var open := Bazaar.is_open(db, s)
	_closed.visible = not open
	_closed.text = UiText.bazaar_failure(db, Bazaar.FAIL_CLOSED) + ". Satılık mallara bakabilirsin."
	_refresh_listings(db, s, open)
	_refresh_sell(db, s, open)
	_refresh_herd(db, s)
	_refresh_log(db, s)


func _refresh_listings(db: GameDb, s: GameStateData, open: bool) -> void:
	for child in _rows.get_children():
		child.queue_free()
	var filter := _filter_ids[_filter.selected] if _filter.selected >= 0 else FILTER_ALL
	var list: Array[Dictionary] = []
	for listing in s.bazaar_listings:
		var good := str(listing["good"])
		if filter == FILTER_ALL or (filter == Bazaar.GOOD_SCROLL and (Bazaar.is_scroll(good) or good in [Bazaar.GOOD_REVIVE, Bazaar.GOOD_RESET])) \
				or (not Bazaar.is_scroll(good) and str(HeroItems.item(db, good).get("slot", "")) == filter):
			list.append(listing)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["price"]) < int(b["price"]) if int(a["price"]) != int(b["price"]) else int(a["id"]) < int(b["id"]))
	for listing in list:
		_rows.add_child(_listing_row(db, s, listing, open))
	_empty.visible = list.is_empty()
	_empty.text = "Şu an satılık mal yok. Gezgin tüccarlar her %s oyun saatinde gelir." % \
			UiText.decimal(db.bazaar.merchant_interval_hours)


func _listing_row(db: GameDb, s: GameStateData, listing: Dictionary, open: bool) -> Control:
	var good := str(listing["good"])
	var seller := int(listing["seller"])
	var row_panel := PanelContainer.new()
	row_panel.theme_type_variation = &"CardPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_panel.add_child(row)
	var tile := ItemTile.new()
	tile.setup(ROW_TILE)
	row.add_child(tile)
	if good == Bazaar.GOOD_REVIVE:
		tile.show_revive(db, 0, false)
	elif good == Bazaar.GOOD_RESET:
		tile.show_reset(db, 0, false)
	elif Bazaar.is_scroll(good):
		tile.show_scroll(db, Bazaar.scroll_tier_of(good), 0, false)
	else:
		tile.show_item(db, good, "", false)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name := RichTextLabel.new()
	name.bbcode_enabled = true
	name.fit_content = true
	name.scroll_active = false
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	name.add_theme_color_override("default_color", Color("#3A2A1E"))
	name.text = UiText.bazaar_good_bbcode(db, good)
	info.add_child(name)
	var detail := Label.new()
	detail.theme_type_variation = &"MutedLabel"
	detail.add_theme_font_size_override("font_size", 14)
	var who := "Senin ilanın" if seller == s.player.id else ("Gezgin tüccar" if seller == Bazaar.MERCHANT
			else PlayerColors.display_name(s.player_by_id(seller)) if s.player_by_id(seller) != null else "Bilinmeyen")
	var effects := UiText.scroll_odds_text(db, Bazaar.scroll_tier_of(good)) if Bazaar.is_scroll(good) \
			else UiText.item_effects_text(db, good)
	if good == Bazaar.GOOD_REVIVE:
		effects = "kahramanı anında, bedelsiz diriltir"
	elif good == Bazaar.GOOD_RESET:
		effects = "kahramanın puanlarını sıfırlar"
	var left := ""
	if float(listing["expires"]) > 0.0:
		left = " · %s sonra gider" % UiText.duration(maxf(0.0, float(listing["expires"]) - GameClock.now()))
	detail.text = "%s · %s%s" % [effects, who, left]
	info.add_child(detail)
	row.add_child(info)
	var price := HBoxContainer.new()
	price.add_theme_constant_override("separation", 4)
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price.add_child(Icons.rect(db, Gold.ID, 20, db.gold.color))
	var price_label := Label.new()
	price_label.text = UiText.number(int(listing["price"]))
	price_label.theme_type_variation = &"ValueLabel"
	price.add_child(price_label)
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(price)
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(108, 0)
	var listing_id := int(listing["id"])
	if seller == s.player.id:
		button.text = "Geri çek"
		button.theme_type_variation = &"GhostButton"
		button.pressed.connect(func() -> void: GameState.request_bazaar_cancel(listing_id))
	else:
		button.text = "Satın al"
		var reason := ""
		if not open:
			reason = UiText.bazaar_failure(db, Bazaar.FAIL_CLOSED)
		elif not Gold.can_pay(s, int(listing["price"])):
			reason = UiText.bazaar_failure(db, Bazaar.FAIL_GOLD)
		elif not Bazaar.fits(db, s, good):
			reason = UiText.bazaar_failure(db, Bazaar.FAIL_BAG_FULL)
		button.disabled = not reason.is_empty()
		button.tooltip_text = reason
		button.pressed.connect(func() -> void: GameState.request_bazaar_buy(listing_id))
	row.add_child(button)
	return row_panel


func _refresh_sell(db: GameDb, s: GameStateData, open: bool) -> void:
	if _selected >= 0 and _selected_good() != _picked:
		_selected = -2   # kutudaki mal değişti
	var tiers := HeroItems.scroll_tiers_owned(s)
	# Kutular Kahraman sayfasıyla aynı sırada: eşyalar, parşömen yığınları, yemekler, canlandırma (önceden yemekler
	# çizilmiyordu: çanta doluyken boş yer görünüyordu; 2026-12-18).
	var foods := Workshop.foods_owned(db, s)
	for i in _bag_tiles.size():
		var j := i - s.hero_items.size()
		if j >= 0 and j < tiers.size():
			_bag_tiles[i].show_scroll(db, tiers[j], HeroItems.scroll_count(s, tiers[j]), _selected == i)
		elif j >= tiers.size() and j - tiers.size() < foods.size():
			var food: String = foods[j - tiers.size()]
			_bag_tiles[i].show_food(db, food, Workshop.food_count(s, food), false)
		elif j >= 0 and j - tiers.size() == foods.size() and s.hero_revives > 0:
			_bag_tiles[i].show_revive(db, s.hero_revives, _selected == i)
		elif j >= 0 and j - tiers.size() - foods.size() == (1 if s.hero_revives > 0 else 0) and s.hero_resets > 0:
			_bag_tiles[i].show_reset(db, s.hero_resets, _selected == i)
		else:
			_bag_tiles[i].show_item(db, s.hero_items[i] if i < s.hero_items.size() else "", "", _selected == i)
	var good := _selected_good()
	if good.is_empty():
		_selected = -2
		_sell_title.text = "Satmak için çantadan bir eşya ya da parşömen seç."
		_sell_info.text = ""
	else:
		_sell_title.text = UiText.bazaar_good_bbcode(db, good)
		_sell_info.text = ("Değeri ~%s altın. Gezgin tüccarlar en çok %s altına alır (bir süre sonra); daha "
				+ "pahalısını yalnızca oyuncular alabilir.") % [UiText.number(roundi(Bazaar.value(db, good))),
				UiText.number(Bazaar.merchant_limit(db, good))]
	var mine := Bazaar.listings_of(s, s.player.id).size()
	_mine_title.text = "İLANLARIN  %d / %d" % [mine, db.bazaar.max_listings]
	_refresh_sell_button()


func _refresh_sell_button() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var good := _selected_good()
	var price := NumberInput.value(_price)
	var reason := ""
	if not Bazaar.is_open(db, s):
		reason = UiText.bazaar_failure(db, Bazaar.FAIL_CLOSED)
	elif good.is_empty():
		reason = "Önce satılacak malı seç"
	elif Bazaar.listings_of(s, s.player.id).size() >= db.bazaar.max_listings:
		reason = UiText.bazaar_failure(db, Bazaar.FAIL_LIMIT)
	_sell_button.disabled = not reason.is_empty()
	_sell_button.tooltip_text = reason
	_sell_button.text = "Satışa koy · satılınca +%s altın" % UiText.number(Bazaar.income(db, price)) if not good.is_empty() \
			else "Satışa koy"


func _refresh_log(db: GameDb, s: GameStateData) -> void:
	for child in _log.get_children():
		child.queue_free()
	if s.player.bazaar_log.is_empty():
		var none := Label.new()
		none.theme_type_variation = &"MutedLabel"
		none.text = "Henüz satış yok."
		_log.add_child(none)
		return
	for i in mini(6, s.player.bazaar_log.size()):
		var e: Dictionary = s.player.bazaar_log[i]
		var line := Label.new()
		line.add_theme_font_size_override("font_size", 14)
		line.text = "%s → %s · +%s altın" % [UiText.bazaar_good_name(db, str(e["good"])),
				str(e["buyer"]) if not str(e["buyer"]).is_empty() else "gezgin tüccar", UiText.number(int(e["income"]))]
		_log.add_child(line)
