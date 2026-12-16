extends PanelContainer
## Sağ kenar paneli, yukarıdan aşağıya:
##   İnşaat (iki kuyruk: geri sayım, ilerleme, iptal; vali atandıysa her kuyruğun altında valinin sırası)
##   · Araştırma (Silahhane varsa; geri sayım, iptal)
##   · Hükümdar (Saray varsa veya hükümdar/eğitim varsa: ad, güçlendirmeler, süren eğitim, iptal)
##   · Eğitim (her eğitim binasının sırası, sıradaki birlik)
##   · Yoldaki seferler (tür, hedef, geri sayım) · Köydeki ordu (adetler, ordu tüketimi)
##   · Üretim (saatlik üretim, tüketim, net tahıl).

## Bölüm başlıklarının simgeleri (visuals.json › icons).
const HEADING_ICONS := {"İNŞAAT": "build", "ARAŞTIRMA": "settings", "EĞİTİM": "tab_army", "YAKLAŞAN ORDULAR": "tab_army",
		"YOLDAKİ SEFERLER": "tab_map", "KÖYDEKİ ORDU": "tab_army", "DESTEK BİRLİKLERİ": "tab_army",
		"TAKIM ARKADAŞLARINDAKİ BİRLİKLERİM": "tab_army", "ÜRETİM (SAATLİK)": "tab_fields", "HÜKÜMDAR": "vp"}
## Köydeki ordu satırlarında birlik simgesinin boyutu (piksel).
const UNIT_ICON_SIZE := 26
const HEADING_ICON_SIZE := 18
const ROW_ICON_SIZE := 18

var _cards: Dictionary[String, QueueCard] = {}
## Valinin sırası, yuva başına: kutu ve sıra başının durum etiketi (her adımda güncellenir).
var _plan_boxes: Dictionary[String, VBoxContainer] = {}
var _plan_head_status: Dictionary[String, Label] = {}
## Otomatik geliştirmede sıra boşken seçilen işin satırı (yuva → etiket).
var _plan_auto_titles: Dictionary[String, Label] = {}
## Oyuncunun sırasındaki her işin durum yazısı: [{item, label}] (adayların gerçek durumu, diğerleri "sırada").
var _plan_item_status: Array[Dictionary] = []
## Karenin sonunda yapılacak bölüm yenilemeleri (_later).
var _queued: Dictionary[StringName, bool] = {}
## Sıra durum yazıları ("kaynak bekleniyor · ~3 dk") saniyede bir yenilenir: her simülasyon adımında valinin tüm
## adaylarını hesaplamak ×200 hızda adım başına ~4 ms tutuyordu.
const PLAN_STATUS_INTERVAL_MS := 1000
var _plan_status_ms := -PLAN_STATUS_INTERVAL_MS
var _research_box := VBoxContainer.new()
var _research_card := QueueCard.new()
var _tree_card := QueueCard.new()
## Bu köyün ibadethanesindeki güçlendirme araştırması (Blessings).
var _blessing_card := QueueCard.new()
var _ruler_box := VBoxContainer.new()
var _ruler_name := Label.new()
var _ruler_effects := Label.new()
var _ruler_portrait := TextureRect.new()
const RULER_PORTRAIT_SIZE := 52
var _ruler_card := QueueCard.new()
var _column := VBoxContainer.new()
## Uzun içerik ekranın altına taşmasın: panel ekranın altına kadar uzar, fazlası kaydırılır.
var _scroll := ScrollContainer.new()
## Kaydırma çubuğunun içeriğe değmemesi için sağ pay (piksel).
const SCROLLBAR_GAP := 14
const BOTTOM_GAP := 24.0
var _training_box := VBoxContainer.new()
var _moves_box := VBoxContainer.new()
## Sefer satırlarının geri sayımları: {move, countdown}
var _move_rows: Array[Dictionary] = []
var _army_box := VBoxContainer.new()
var _production_box := VBoxContainer.new()

## Eğitim satırlarının her adımda güncellenen parçaları: {batch, countdown, bar, next}
var _training_rows: Array[Dictionary] = []
var _production_labels: Dictionary[String, Label] = {}
var _upkeep_label := Label.new()
var _upkeep_value := Label.new()
var _net_label := Label.new()
var _tribute_label := Label.new()
var _tribute_value := Label.new()
var _tribute_row: HBoxContainer = null
var _net_value := Label.new()


func _ready() -> void:
	_column.add_theme_constant_override("separation", 10)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	# Sağda kaydırma çubuğu için pay: sayılar çubuğun altında kalmasın.
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_right", SCROLLBAR_GAP)
	_scroll.add_child(margin)
	margin.add_child(_column)
	_column.minimum_size_changed.connect(_fit_height.call_deferred)
	get_viewport().size_changed.connect(_fit_height.call_deferred)
	item_rect_changed.connect(_fit_height.call_deferred)   # rehber kartı açılıp kapanınca panel kayar

	_column.add_child(_eyebrow("İNŞAAT"))
	for slot in GameStateData.SLOTS:
		var card := QueueCard.new()
		card.setup(slot, "Arazi" if slot == GameStateData.SLOT_FIELD else "Köy")
		card.cancel_pressed.connect(func(card_slot: String) -> void: GameState.request_cancel_construction(card_slot))
		_column.add_child(card)
		_cards[slot] = card
		_column.add_child(_new_plan_box(slot))

	# Araştırma: yalnızca araştırma binası inşa edildiyse (veya süren bir araştırma varsa) görünür.
	_research_box.add_theme_constant_override("separation", 8)
	_research_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_research_box.add_child(HSeparator.new())
	_research_box.add_child(_eyebrow("ARAŞTIRMA"))
	_research_card.setup("research", "Silahhane")
	_research_card.set_texts("Araştırma yok", "Araştırmayı iptal et; kaynakların tamamı iade edilir.")
	_research_card.cancel_pressed.connect(func(_slot: String) -> void: GameState.request_cancel_research())
	_research_box.add_child(_research_card)
	_research_box.add_child(_new_plan_box(Governor.SLOT_RESEARCH))
	_tree_card.setup("tree", "Medrese")
	_tree_card.set_texts("Medrese boş", "Araştırmayı iptal et; kaynakların tamamı iade edilir.")
	_tree_card.cancel_pressed.connect(func(_slot: String) -> void: GameState.request_cancel_tree_research())
	_tree_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_tree_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tree_card.tooltip_text = "Araştırma ağacını aç"
	_tree_card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			EventBus.view_requested.emit(TreePage.PAGE_ID))
	_research_box.add_child(_tree_card)
	_research_box.add_child(_new_plan_box(Governor.SLOT_TREE))
	var temple := Blessings.building(GameData.db) if GameData.is_valid() else null
	_blessing_card.setup("blessing", temple.name if temple != null else "İbadethane")
	_blessing_card.set_texts("İbadethane boş", "Güçlendirme araştırmasını iptal et; kaynakların tamamı iade edilir.")
	_blessing_card.cancel_pressed.connect(func(_slot: String) -> void: GameState.request_cancel_blessing())
	_research_box.add_child(_blessing_card)
	_research_box.add_child(_new_plan_box(Governor.SLOT_BLESSING))
	_column.add_child(_research_box)

	# Hükümdar: başkentte Saray varsa veya hükümdar ya da eğitim varsa görünür.
	_ruler_box.add_theme_constant_override("separation", 6)
	_ruler_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ruler_box.add_child(HSeparator.new())
	_ruler_box.add_child(_eyebrow("HÜKÜMDAR"))
	var ruler_row := HBoxContainer.new()
	ruler_row.add_theme_constant_override("separation", 10)
	ruler_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ruler_box.add_child(ruler_row)
	_ruler_portrait.custom_minimum_size = Vector2(RULER_PORTRAIT_SIZE, RULER_PORTRAIT_SIZE)
	_ruler_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ruler_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ruler_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_ruler_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_ruler_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ruler_row.add_child(_ruler_portrait)
	var ruler_text := VBoxContainer.new()
	ruler_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ruler_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ruler_row.add_child(ruler_text)
	_ruler_name.theme_type_variation = &"ValueLabel"
	_ruler_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ruler_text.add_child(_ruler_name)
	_ruler_effects.theme_type_variation = &"SuccessLabel"
	_ruler_effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ruler_text.add_child(_ruler_effects)
	_ruler_card.setup("ruler", "Saray")
	_ruler_card.set_texts("Saray boş", "Hükümdar eğitimini iptal et; bedelin tamamı başkente iade edilir.")
	_ruler_card.cancel_pressed.connect(func(_slot: String) -> void: GameState.request_cancel_ruler())
	_ruler_box.add_child(_ruler_card)
	_column.add_child(_ruler_box)

	for box: VBoxContainer in [_training_box, _moves_box, _army_box, _production_box]:
		box.add_theme_constant_override("separation", 8)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_column.add_child(HSeparator.new())
		_column.add_child(box)

	EventBus.state_loaded.connect(_refresh)
	# Sinyaller bölümleri aynı karenin sonunda bir kez yeniler: sunucu görüntüsü bir kerede birçok sinyal yayınlar,
	# her biri ayrı ayrı yenileyince aynı bölüm birkaç kez baştan kuruluyordu (her seferinde ~5 ms).
	# Her sinyal tek bağlantıyla yenilenecek bölümlerini sıraya koyar (aynı yönteme farklı bind'larla iki kez bağlanmak
	# Godot'da "zaten bağlı" hatası verir ve ikinci bağlantı düşer).
	var sections := {
		EventBus.construction_changed: [&"_refresh_queue"],
		EventBus.governor_changed: [&"_refresh_plan"],
		# Araştırma, güçlendirme ve eğitim değişince sıradaki işlerin hedef seviyeleri ve durumları da değişir.
		EventBus.tree_changed: [&"_refresh_plan", &"_refresh_research"],
		EventBus.research_changed: [&"_refresh_plan", &"_refresh_research"],
		EventBus.blessings_changed: [&"_refresh_plan", &"_refresh_research"],
		EventBus.training_changed: [&"_refresh_plan", &"_refresh_training"],
		EventBus.ruler_changed: [&"_refresh_ruler"],
		EventBus.troops_changed: [&"_refresh_troops"],
		EventBus.hero_changed: [&"_refresh_army"],
		EventBus.adventures_changed: [&"_refresh_army"],
		EventBus.villages_changed: [&"_refresh_army"],   # çevrimiçi: takım arkadaşlarındaki desteklerim
		EventBus.alliances_changed: [&"_refresh_army"],
		EventBus.moves_changed: [&"_refresh_moves", &"_refresh_ruler"],   # hükümdar sefere çıkınca / dönünce
		EventBus.raid_changed: [&"_refresh_moves"],   # rakip orduları yola çıkınca / varınca
		EventBus.joint_attacks_changed: [&"_refresh_moves", &"_refresh_army"],   # ortak saldırılar
		EventBus.battles_changed: [&"_refresh_moves", &"_refresh_army"],   # turlu savaşlar
		EventBus.sites_changed: [&"_refresh_production"],
	}
	for sig: Signal in sections:
		var methods: Array = sections[sig]
		sig.connect(func() -> void:
			for m: StringName in methods:
				_later(m))
	EventBus.field_level_changed.connect(func(_index: int, _level: int) -> void: _later(&"_refresh_plan"))
	EventBus.building_level_changed.connect(func(_building_id: String, _level: int) -> void:
		_later(&"_refresh_research")
		_later(&"_refresh_ruler")
		_later(&"_refresh_plan"))
	EventBus.simulation_advanced.connect(_on_tick)
	EventBus.resources_changed.connect(_refresh_production)
	if GameState.is_running():
		_refresh()


## Bölüm yenilemesini karenin sonuna erteler; aynı karede aynı bölüm bir kez yenilenir.
func _later(method: StringName) -> void:
	if _queued.has(method):
		return
	_queued[method] = true
	_run_later.call_deferred(method)


func _run_later(method: StringName) -> void:
	_queued.erase(method)
	call(method)


## Kaydırma alanının yüksekliği: içeriğin boyu, ama en fazla panelin üstünden ekranın altına kadar.
func _fit_height() -> void:
	if not is_inside_tree():
		return
	var available := get_viewport_rect().size.y - _scroll.global_position.y - BOTTOM_GAP
	var wanted := clampf(_column.get_combined_minimum_size().y, 0.0, maxf(available, 160.0))
	if not is_equal_approx(_scroll.custom_minimum_size.y, wanted):
		_scroll.custom_minimum_size.y = wanted


func _refresh() -> void:
	if not GameState.is_running():
		return
	if _production_labels.is_empty():
		_build_production()
	_refresh_queue()
	_refresh_research()
	_refresh_ruler()
	_refresh_troops()
	_refresh_moves()
	_refresh_production()


func _refresh_troops() -> void:
	_refresh_training()
	_refresh_army()


func _on_tick(now: float) -> void:
	for slot: String in _cards:
		_cards[slot].update_time(now)
	_research_card.update_time(now)
	_tree_card.update_time(now)
	_blessing_card.update_time(now)
	_ruler_card.update_time(now)
	if Time.get_ticks_msec() - _plan_status_ms >= PLAN_STATUS_INTERVAL_MS:
		_update_plan_status()
	for row in _training_rows:
		var batch: TrainingBatch = row["batch"]
		(row["countdown"] as Label).text = UiText.duration(batch.end_time() - now)
		if row.has("bar"):
			(row["bar"] as ProgressBar).value = batch.next_progress(now)
			(row["next"] as Label).text = "%s · sıradaki birlik %s" % [row["building"],
					UiText.duration(batch.next_delivery_time() - now)]
	for row in _move_rows:
		var move: Expedition = row["move"]
		(row["countdown"] as Label).text = UiText.duration(move.end_time - now)


# --- İnşaat ---

func _refresh_queue() -> void:
	if not GameState.is_running():
		return
	var now := GameClock.now()
	for slot: String in _cards:
		var job := GameState.data.job_in(slot)
		_cards[slot].show_job(job, UiText.job_target_name(GameState.db, job) if job != null else "", now)
	_refresh_plan()


# --- Valinin sırası ---

## Yuvanın sıra listesi için kutu (_refresh_plan doldurur).
func _new_plan_box(slot: String) -> VBoxContainer:
	var plan_box := VBoxContainer.new()
	plan_box.add_theme_constant_override("separation", 4)
	plan_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plan_boxes[slot] = plan_box
	return plan_box


## Her yuvanın altındaki sıra listesini yeniden kurar (sıra, seviye veya kuyruk değişince).
func _refresh_plan() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	_plan_head_status.clear()
	_plan_auto_titles.clear()
	_plan_item_status.clear()
	for slot: String in _plan_boxes:
		var box := _plan_boxes[slot]
		_clear(box)
		var items := Governor.items_in(s, slot)
		var construction := slot == GameStateData.SLOT_FIELD or slot == GameStateData.SLOT_VILLAGE
		# İnşaat dışı sıralar yalnızca içinde iş varken görünür.
		box.visible = Governor.is_appointed(s) and (construction or not items.is_empty())
		if not box.visible:
			continue
		var auto := AutoBuild.is_active(s) and construction
		var header := _muted("Vali sırası %d / %d%s" % [items.size(), Governor.plan_limit(db, s),
				"" if not items.is_empty() else ("  ·  otomatik" if auto else "  ·  boş")])
		header.tooltip_text = "Kuyruk doluyken veya kaynak yetmezken yükseltmeler buraya eklenir."
		header.mouse_filter = Control.MOUSE_FILTER_PASS
		box.add_child(header)
		for i in items.size():
			var item := items[i]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			var title := Label.new()
			title.text = "%d. %s" % [i + 1, UiText.plan_item_title(db, s, item)]
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title.clip_text = true
			var status := _muted("", false)
			status.clip_text = true
			status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			var remove := Button.new()
			remove.text = "×"
			remove.theme_type_variation = &"GhostButton"
			remove.focus_mode = Control.FOCUS_NONE
			remove.tooltip_text = "Sıradan çıkar"
			var index := i
			remove.pressed.connect(func() -> void: GameState.request_remove_plan_item(slot, index))
			row.add_child(title)
			row.add_child(remove)
			box.add_child(row)
			# Durum başlığın altında (uzun "kaynak bekleniyor · ~süre" başlığı sıkıştırmasın).
			status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var status_row := MarginContainer.new()
			status_row.add_theme_constant_override("margin_left", 18)
			status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			status_row.add_child(status)
			box.add_child(status_row)
			_plan_item_status.append({"item": item, "label": status})
		if items.is_empty() and auto:
			# Sıra boş: otomatik geliştirmenin seçtiği iş (her adımda yeniden hesaplanır).
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			var title := _muted("", false)
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title.clip_text = true
			var status := _muted("", false)
			row.add_child(title)
			row.add_child(status)
			box.add_child(row)
			_plan_head_status[slot] = status
			_plan_auto_titles[slot] = title
	_update_plan_status()


## Sıra başlarının durumu: inşaat bitince / kaynak bekleniyor (tahmini süre) / gereksinim / kapasite.
func _update_plan_status() -> void:
	if not GameState.is_running():
		return
	_plan_status_ms = Time.get_ticks_msec()
	var db := GameState.db
	var s := GameState.data
	# Oyuncunun sırası: aday işin gerçek durumu, aynı hedefin sonraki seviyeleri "sırada".
	var candidates := {}
	var memo := {}
	for slot: String in Governor.PLAN_SLOTS:
		for item in Governor.candidates(db, s, slot, memo):
			candidates[item] = true
	for entry: Dictionary in _plan_item_status:
		var label: Label = entry["label"]
		if is_instance_valid(label):
			label.text = UiText.plan_head_status(db, s, entry["item"]) if candidates.has(entry["item"]) else "sırada"
	for slot: String in _plan_head_status:
		var item := Governor.head(db, s, slot, memo)
		var auto_title: Label = _plan_auto_titles.get(slot, null)
		if auto_title != null and is_instance_valid(auto_title):
			var focus_name := str(AutoBuild.focus_rules(db, AutoBuild.focus(db, s)).get("name", ""))
			var prefix := focus_name if not focus_name.is_empty() else "Otomatik"
			auto_title.text = "%s: %s → %d" % [prefix, UiText.plan_item_name(db, item), Governor.target_level(s, item)] \
					if item != null else "%s: yapılacak iş kalmadı" % prefix
		if item == null:
			_plan_head_status[slot].text = ""
			continue
		_plan_head_status[slot].text = UiText.plan_head_status(db, s, item)


# --- Araştırma ---

func _refresh_research() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var building := Research.building(db)
	_research_card.visible = s.research != null or (building != null and s.building_level(building.id) > 0)
	if building != null:
		_research_card.set_texts("%s boş" % building.name, "Araştırmayı iptal et; kaynakların tamamı iade edilir.")
	_research_card.show_research(s.research, db.units[s.research.unit_id].name if s.research != null else "",
			GameClock.now())
	# Medrese ağacı oyuncuya ait: herhangi bir köyde Medrese varsa görünür.
	_tree_card.visible = s.tree_job != null or ResearchTree.building_level(db, s) > 0
	_tree_card.show_tree(s.tree_job, db.research_tree.nodes[s.tree_job.node_id].name if s.tree_job != null else "",
			GameClock.now())
	var temple := Blessings.building(db)
	_blessing_card.visible = s.village.blessing_job != null or (temple != null and s.building_level(temple.id) > 0)
	if temple != null:
		_blessing_card.setup_title(temple.name)
		_blessing_card.set_texts("%s boş" % temple.name, "Güçlendirme araştırmasını iptal et; kaynakların tamamı iade edilir.")
	var job := s.village.blessing_job
	_blessing_card.show_blessing(job, UiText.blessing_name(s.civilization, job.blessing) if job != null else "",
			GameClock.now())
	_research_box.visible = _research_card.visible or _tree_card.visible or _blessing_card.visible


# --- Hükümdar ---

func _refresh_ruler() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var has_ruler := not s.rulers.is_empty()
	var latest: String = s.rulers[s.rulers.size() - 1] if has_ruler else ""
	var palace := Rulers.building(db)
	_ruler_box.visible = has_ruler or s.ruler_job != null or Rulers.palace_level(db, s) > 0
	if not _ruler_box.visible:
		return
	_ruler_portrait.texture = Portraits.texture(db, Portraits.ruler_id(latest), RULER_PORTRAIT_SIZE * 2) if has_ruler else null
	_ruler_portrait.visible = has_ruler
	if has_ruler:
		_ruler_name.text = ", ".join(s.rulers.map(func(id: String) -> String:
			return Rulers.name_of(db, id) + ("" if Rulers.is_home(s, id) else " (seferde)")))
		_ruler_effects.text = UiText.rulers_effects_text(db, s.rulers, "\n")
	else:
		_ruler_name.text = "Henüz hükümdar yok"
		_ruler_effects.text = "%s %d. seviyede yetiştirilir (başkentte)." % [palace.name if palace != null else "Saray",
				Rulers.unlock_level(db)]
	_ruler_effects.theme_type_variation = &"SuccessLabel" if has_ruler else &"MutedLabel"
	_ruler_card.visible = s.ruler_job != null
	if palace != null:
		_ruler_card.set_texts("%s boş" % palace.name, "Hükümdar eğitimini iptal et; bedelin tamamı başkente iade edilir.")
	_ruler_card.show_ruler(s.ruler_job, Rulers.name_of(db, s.ruler_job.ruler_id) if s.ruler_job != null else "",
			palace.name if palace != null else "", GameClock.now())


# --- Eğitim ---

func _refresh_training() -> void:
	if not GameState.is_running():
		return
	_clear(_training_box)
	_training_rows.clear()
	_training_box.add_child(_eyebrow("EĞİTİM"))
	var order := GameState.data.village.auto_train
	if not order.is_empty() and GameState.db.units.has(order):
		var threshold := GameState.data.village.auto_train_threshold
		var order_label := _muted("Köy emri: sürekli %s%s" % [GameState.db.units[order].name,
				" · kaynaklar %%%s üstündeyken" % UiText.percent(threshold) if threshold > 0.0 else ""])
		order_label.tooltip_text = "Eğitim binasının sırası boşaldıkça kaynak yettiği kadar eğitilir."
		order_label.mouse_filter = Control.MOUSE_FILTER_PASS
		_training_box.add_child(order_label)
	var queue := GameState.data.training_queue
	if queue.is_empty():
		_training_box.add_child(_muted("Eğitim kuyruğu boş"))
		return
	var db := GameState.db
	for i in queue.size():
		var batch: TrainingBatch = queue[i]
		var building_name := db.buildings[Training.training_building(db, batch.unit_id)].name
		var card := PanelContainer.new()
		card.theme_type_variation = &"CardPanel"
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 6)
		rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(rows)
		var title := Label.new()
		title.text = "%s × %d" % [db.units[batch.unit_id].name, batch.remaining]
		var countdown := Label.new()
		countdown.theme_type_variation = &"AccentLabel"
		rows.add_child(_row_with(title, countdown))
		var row := {"batch": batch, "countdown": countdown, "building": building_name}
		if Training.is_active(db, GameState.data, batch):
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.max_value = 1.0
			bar.custom_minimum_size = Vector2(0, 8)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rows.add_child(bar)
			var next := _muted("")
			rows.add_child(next)
			row["bar"] = bar
			row["next"] = next
		else:
			rows.add_child(_muted("%s · sırada" % building_name))
		_training_box.add_child(card)
		_training_rows.append(row)
	_on_tick(GameClock.now())


# --- Yoldaki seferler ---

func _refresh_moves() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	_clear(_moves_box)
	_move_rows.clear()
	var armies := Rivals.armies_against(s)
	var incoming := Pvp.incoming(s).filter(func(a: Dictionary) -> bool: return float(a["end_time"]) > GameClock.now())
	var raid := s.raid_march if Raids.warning_active(db, s, GameClock.now()) else null
	_moves_box.visible = not s.moves.is_empty() or not armies.is_empty() or not incoming.is_empty() or raid != null
	_add_battles(db, s)
	if not armies.is_empty() or not incoming.is_empty() or raid != null:
		_moves_box.add_child(_eyebrow("YAKLAŞAN ORDULAR"))
		if raid != null:
			var bandits := Label.new()
			bandits.theme_type_variation = &"DangerLabel"
			bandits.text = "Eşkıyalar %s → %s" % [UiText.coord(raid.x, raid.y), s.village_or_capital(raid.target_id).name]
			bandits.clip_text = true
			bandits.tooltip_text = "%s\nObaya yağma seferi gönderirsen yolda karşılaşırlar." % UiText.troops_text(db,
					raid.troops)
			bandits.mouse_filter = Control.MOUSE_FILTER_PASS
			var raid_eta := Label.new()
			raid_eta.theme_type_variation = &"DangerLabel"
			_moves_box.add_child(_row_with(bandits, raid_eta))
			_move_rows.append({"move": raid, "countdown": raid_eta})
		for attack: Dictionary in incoming:
			var who := Label.new()
			who.theme_type_variation = &"DangerLabel"
			who.text = "%s → %s" % [attack["attacker"], attack["village_name"]]
			who.clip_text = true
			who.tooltip_text = "Başka bir oyuncunun yağma seferi (birlikleri bilinmiyor)"
			who.mouse_filter = Control.MOUSE_FILTER_PASS
			var countdown := Label.new()
			countdown.theme_type_variation = &"DangerLabel"
			var proxy := Expedition.new()   # geri sayım satırı için yalnızca varış anı
			proxy.end_time = float(attack["end_time"])
			_moves_box.add_child(_row_with(who, countdown))
			_move_rows.append({"move": proxy, "countdown": countdown})
		for army in armies:
			var rival := Rivals.site_of(s, army)
			var danger := Label.new()
			danger.theme_type_variation = &"DangerLabel"
			danger.text = "%s → köy" % (rival.name if rival != null else "Rakip")
			danger.clip_text = true
			danger.tooltip_text = UiText.troops_text(db, army.troops)
			danger.mouse_filter = Control.MOUSE_FILTER_PASS
			var eta := Label.new()
			eta.theme_type_variation = &"DangerLabel"
			_moves_box.add_child(_row_with(danger, eta))
			_move_rows.append({"move": army, "countdown": eta})
	# Takımın ortak saldırıları (kamp ve yürüyen ordu).
	var joints := s.joint_attacks.filter(func(j: JointAttack) -> bool:
			return not j.hidden and JointAttacks.is_member(s, j, s.player.id))
	if not joints.is_empty():
		_moves_box.visible = true
		_moves_box.add_child(_eyebrow("ORTAK SALDIRILAR"))
		for joint: JointAttack in joints:
			var target := s.any_village_by_id(joint.target_village)
			var what := Label.new()
			what.theme_type_variation = &"AccentLabel"
			what.text = "%s → %s" % ["Kamp %s" % UiText.coord(joint.x, joint.y) if joint.is_gathering() else "Ordu yürüyor",
					target.name if target != null else "?"]
			what.clip_text = true
			what.tooltip_text = ("Toplanıyor: %d grup, %s. Süre dolunca kamp dağılır." % [joint.groups.size(),
					UiText.troops_text(db, joint.troops())]) if joint.is_gathering() else "Varışa kalan süre"
			what.mouse_filter = Control.MOUSE_FILTER_PASS
			var left := Label.new()
			left.theme_type_variation = &"AccentLabel"
			var proxy := Expedition.new()   # geri sayım satırı için yalnızca bitiş anı
			proxy.end_time = joint.expires_time if joint.is_gathering() else joint.march_end
			var line := _row_with(what, left)
			if joint.is_gathering():
				line.add_child(_support_button("Göster", "Haritada kampı seç", func() -> void:
					EventBus.view_requested.emit("map")
					EventBus.selection_requested.emit("tile", "%d,%d" % [joint.x, joint.y])))
			_moves_box.add_child(line)
			_move_rows.append({"move": proxy, "countdown": left})
	if s.moves.is_empty():
		_on_tick(GameClock.now())
		return
	_moves_box.add_child(_eyebrow("YOLDAKİ SEFERLER"))
	var moves := s.moves.duplicate()
	moves.sort_custom(func(a: Expedition, b: Expedition) -> bool: return a.end_time < b.end_time)
	for move: Expedition in moves:
		var site := s.site_at(move.x, move.y)
		var title := Label.new()
		var place := UiText.site_name(db, site) if move.type != Expedition.TYPE_ADVENTURE else "Macera"
		if site == null and s.any_village_at(move.x, move.y) != null:
			place = s.any_village_at(move.x, move.y).name   # takviye, destek, oyuncu köyü
		elif site == null and (move.type == Expedition.TYPE_JOIN or JointAttacks.camp_at(s, move.x, move.y) != null):
			place = "kamp"   # ortak saldırının kampı
		title.text = "%s %s %s %s" % [UiText.move_type_name(move.type), "←" if move.is_return() else "→",
				place, UiText.coord(move.x, move.y)]
		title.clip_text = true
		title.tooltip_text = UiText.troops_text(db, move.troops) if not move.hero else (
				"%s (kahraman)%s" % [s.hero_name, "" if move.troops.is_empty() else ", " + UiText.troops_text(db, move.troops)])
		if move.type == Expedition.TYPE_CARAVAN:
			title.text = "Kervan → %s · %s" % [place, UiText.number(Combat.total(move.loot))]
			title.tooltip_text = UiText.resources_text(db, move.loot)
		title.mouse_filter = Control.MOUSE_FILTER_PASS
		var countdown := Label.new()
		countdown.theme_type_variation = &"AccentLabel"
		_moves_box.add_child(_row_with(title, countdown))
		_move_rows.append({"move": move, "countdown": countdown})
	_on_tick(GameClock.now())


## Turlu savaşlar (Battles): oyuncunun savunduğu, saldırdığı ya da takım arkadaşının köyündeki. Satır: köy, tur,
## sıradaki tura kalan süre; saldırıyorsa "Geri çekil".
func _add_battles(db: GameDb, s: GameStateData) -> void:
	var mine: Array[Battle] = []
	for b in s.battles:
		if b.defender == s.player.id or not b.group_of(s.player.id).is_empty() \
				or Alliances.are_allied(s, s.player.id, b.defender):
			mine.append(b)
	if mine.is_empty():
		return
	_moves_box.visible = true
	_moves_box.add_child(_eyebrow("SAVAŞLAR"))
	for b in mine:
		var village := s.any_village_by_id(b.village_id)
		var own := b.group_of(s.player.id)
		var defending := b.defender == s.player.id or Alliances.are_allied(s, s.player.id, b.defender)
		var what := Label.new()
		what.theme_type_variation = &"DangerLabel" if defending else &"AccentLabel"
		what.text = "⚔ %s · tur %d / %d" % [village.name if village != null else "?", b.done, b.rounds]
		what.clip_text = true
		what.tooltip_text = UiText.battle_tooltip(db, s, b)
		what.mouse_filter = Control.MOUSE_FILTER_PASS
		var left := Label.new()
		left.theme_type_variation = what.theme_type_variation
		left.tooltip_text = "Sıradaki tura kalan süre"
		left.mouse_filter = Control.MOUSE_FILTER_PASS
		var proxy := Expedition.new()   # geri sayım satırı için yalnızca sıradaki tur
		proxy.end_time = b.next_at
		var line := _row_with(what, left)
		if not own.is_empty():
			var battle_id := b.id
			line.add_child(_support_button("Geri çekil", "Ordunu savaştan çek: kalan askerlerinin %%%s'i daha düşer, ganimet yok" % \
					UiText.percent(db.balance.battle_retreat_loss), func() -> void: GameState.request_retreat_battle(battle_id)))
		_moves_box.add_child(line)
		_move_rows.append({"move": proxy, "countdown": left})


# --- Köydeki ordu ---

## Kahraman satırı: köydeyse can, seferdeyse "seferde", ölüyse "ölü / diriliyor". Kahraman başka köyündeyse null.
func _hero_row(db: GameDb, s: GameStateData) -> Control:
	if s.hero_village != s.village.id:
		return null
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := Icons.unit_rect(db, "hero", UNIT_ICON_SIZE)
	icon.tooltip_text = "Kahraman"
	row.add_child(icon)
	var name_label := Label.new()
	name_label.text = s.hero_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	row.add_child(name_label)
	var state := Label.new()
	state.theme_type_variation = &"MutedLabel"
	if s.hero_dead:
		state.text = "diriliyor" if Hero.is_reviving(s) else "ölü"
		state.theme_type_variation = &"DangerLabel"
	elif not Hero.is_home(s):
		state.text = "seferde"
	if not s.adventure_queue.is_empty():
		state.text += " · sırada %d macera" % Adventures.queued(s).size()
	else:
		state.text = "can %d" % roundi(s.hero_health)
	row.add_child(state)
	return row


func _refresh_army() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	_clear(_army_box)
	_army_box.add_child(_eyebrow("KÖYDEKİ ORDU"))
	# Kahraman bu köye aitse ordunun başında (simgesi, adı ve durumu).
	var hero_row := _hero_row(db, s)
	if hero_row != null:
		_army_box.add_child(hero_row)
	var any := false
	for unit_id in db.unit_ids:
		var count: int = s.troops.get(unit_id, 0)
		if count <= 0:
			continue
		any = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(Icons.unit_rect(db, unit_id, UNIT_ICON_SIZE))
		var unit_name := Label.new()
		unit_name.text = db.units[unit_id].name
		unit_name.clip_text = true
		unit_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(unit_name)
		var value := Label.new()
		value.text = UiText.number(count)
		row.add_child(value)
		_army_box.add_child(row)
	if not any:
		_army_box.add_child(_muted("Köyde birlik yok"))
	# Müttefiklerin bu köydeki destekleri (ev sahibi geri yollayabilir).
	if not s.village.support.is_empty():
		_army_box.add_child(_eyebrow("DESTEK BİRLİKLERİ"))
		for group in s.village.support:
			var owner := s.player_by_id(group.owner)
			var from_village := s.any_village_by_id(group.from_village)
			var who := _muted("%s%s: %s" % [PlayerColors.display_name(owner) if owner != null else "?",
					" (%s)" % from_village.name if from_village != null else "", UiText.troops_text(db, group.troops)])
			who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_army_box.add_child(_row_with(who, _support_button("Geri yolla", "Bu desteği evine yolla",
					GameState.request_send_back_support.bind(s.village.id, group.from_village))))
	# Bu köyden müttefik köylerine gönderilmiş destekler (tahılını bu köy öder; geri çağrılabilir).
	var abroad := Support.abroad(s, s.player.id, s.village.id)
	if not abroad.is_empty():
		_army_box.add_child(_eyebrow("TAKIM ARKADAŞLARINDAKİ BİRLİKLERİM"))
		for pair in abroad:
			var host: VillageState = pair[0]
			var group: SupportGroup = pair[1]
			var where := _muted("→ %s: %s" % [host.name, UiText.troops_text(db, group.troops)])
			where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_army_box.add_child(_row_with(where, _support_button("Geri çağır", "Birlikleri bu köye geri çağır",
					GameState.request_recall_support.bind(host.id, s.village.id))))
	# Bu köyden ortak saldırıya katılan birlikler (kampta ya da yürüyen orduda; tahılını bu köy öder).
	var joined := JointAttacks.groups_of(s, s.player.id, s.village.id)
	if not joined.is_empty():
		_army_box.add_child(_eyebrow("ORTAK SALDIRIDAKİ BİRLİKLERİM"))
		for pair in joined:
			var joint: JointAttack = pair[0]
			var group: JointGroup = pair[1]
			var where := _muted("%s: %s%s" % ["Kamp %s" % UiText.coord(joint.x, joint.y) if joint.is_gathering()
					else "Yürüyen ordu", UiText.troops_text(db, group.troops), " + kahraman" if group.hero else ""])
			where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if joint.is_gathering():
				_army_box.add_child(_row_with(where, _support_button("Geri çağır", "Birliklerini kamptan bu köye geri çağır",
						GameState.request_recall_joint_group.bind(joint.id))))
			else:
				_army_box.add_child(where)
	var upkeep_value := Economy.army_upkeep(db, s)
	if upkeep_value <= 0.0:
		return
	var upkeep := Label.new()
	upkeep.text = UiText.rate(-upkeep_value * s.speed)
	_army_box.add_child(_row_with(_muted("Ordu tüketimi"), upkeep))


func _support_button(text: String, tip: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	button.theme_type_variation = &"GhostButton"
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: action.call())
	return button


# --- Üretim özeti ---

func _build_production() -> void:
	var db := GameState.db
	_production_box.add_child(_eyebrow("ÜRETİM (SAATLİK)"))
	for res_id in db.resource_ids:
		var value := Label.new()
		_production_box.add_child(_row(db.resources[res_id].name, value, db.resources[res_id].color, res_id))
		_production_labels[res_id] = value
	_tribute_label.theme_type_variation = &"MutedLabel"
	_tribute_value.theme_type_variation = &"SuccessLabel"
	_tribute_row = _row_with(_tribute_label, _tribute_value)
	_production_box.add_child(_tribute_row)
	_upkeep_label.theme_type_variation = &"MutedLabel"
	_production_box.add_child(_row_with(_upkeep_label, _upkeep_value))
	_net_label.theme_type_variation = &"MutedLabel"
	_production_box.add_child(_row_with(_net_label, _net_value))


func _refresh_production() -> void:
	if _production_labels.is_empty() or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var production := Economy.production_per_hour(db, s)
	for res_id: String in _production_labels:
		_production_labels[res_id].text = UiText.rate(production[res_id])
	var tribute := Rivals.tribute_per_hour(db, s)
	_tribute_row.visible = tribute > 0.0
	_tribute_label.text = "Haraç · %d tabi rakip" % Rivals.vassal_count(s)
	_tribute_value.text = "%s her kaynak" % UiText.rate(tribute)
	var army := Economy.army_upkeep(db, s)
	var feed := Livestock.feed_per_hour(db, s)
	_upkeep_label.text = "Tüketim (nüfus %d%s%s)" % [Economy.population(db, s),
			", ordu %s" % UiText.decimal(army) if army > 0.0 else "",
			", hayvanlar %s" % UiText.decimal(feed) if feed > 0.0 else ""]
	var upkeep := Economy.upkeep_per_hour(db, s)
	_upkeep_value.text = UiText.rate(-upkeep)
	var upkeep_name := db.resources[db.balance.upkeep_resource].name
	var net: float = production[db.balance.upkeep_resource] - upkeep   # = Economy.net_per_hour (yeniden hesaplanmaz)
	_net_label.text = "Net %s" % upkeep_name.to_lower()
	_net_value.text = UiText.rate(net)
	_net_value.theme_type_variation = &"DangerLabel" if net < 0.0 else &"SuccessLabel"


# --- Yardımcılar ---

func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## Bölüm başlığı; başlığın simgesi varsa (HEADING_ICONS) solunda.
func _eyebrow(text: String) -> Control:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"EyebrowLabel"
	var icon_id: String = HEADING_ICONS.get(text, "")
	if icon_id.is_empty() or Icons.texture(GameData.db, icon_id, HEADING_ICON_SIZE) == null:
		return label
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(Icons.rect(GameData.db, icon_id, HEADING_ICON_SIZE))
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row


func _muted(text: String, wrap: bool = true) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"MutedLabel"
	# Uzun satır paneli genişletmesin (panel ekranın sağına taşıp sayılar kesiliyordu; Görkem, 2026-12-11).
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 1
	return label


func _row(title: String, value: Label, swatch_color: Color, icon_id: String = "") -> HBoxContainer:
	var label := Label.new()
	label.text = title
	var row := _row_with(label, value)
	var icon := Icons.rect(GameData.db, icon_id, ROW_ICON_SIZE, swatch_color)
	row.add_child(icon)
	row.move_child(icon, 0)
	return row


func _row_with(label: Label, value: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true   # uzun ad paneli genişletmesin, sağdaki sayı her zaman görünsün
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(label)
	row.add_child(value)
	return row
