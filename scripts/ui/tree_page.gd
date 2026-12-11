class_name TreePage
extends PanelContainer
## Medrese araştırma ağacı sayfası (docs/TASARIM_MEDRESE.md §5). Üç sütun (dallar), her sütunda kademeler yukarıdan
## aşağıya; düğümler kart (ad, seviye n / en fazla, ilerleme çubuğu, kısa etki), gereksinim bağları kartlar
## arasında çizgi (karşılandıysa yeşil). Kademesi açılmamış veya gereksinimi eksik düğüm soluk. Karta tıklayınca
## altta ayrıntı: açıklama, şimdiki ve sonraki etki, gereksinimler, bedel, süre, "Araştır" veya neden kapalı;
## süren araştırmada ilerleme ve iptal. Medrese panelindeki "Araştırma ağacını aç" düğmesiyle açılır; Esc/× kapatır.

const PAGE_ID := "tree"
## Ağaç alanının yüksekliği (kaydırılır) ve kart ölçüsü (piksel).
const TREE_HEIGHT := 500
const CARD_SIZE := Vector2(150, 92)
const LINK_WIDTH := 3.0
const CARD_GAP := 10

var _subtitle := Label.new()
var _columns := LinkedColumns.new()
var _cards: Dictionary[String, TreeNodeCard] = {}
var _tier_labels: Array[Label] = []
var _selected := ""

# Ayrıntı alanı
var _detail_title := Label.new()
var _detail_level := Label.new()
var _detail_desc := Label.new()
var _detail_effects := Label.new()
var _detail_requires := RichTextLabel.new()
var _detail_cost := CostChips.new()
var _detail_time := Label.new()
var _detail_reason := Label.new()
var _research := Button.new()
var _job_box := VBoxContainer.new()
var _job_label := Label.new()
var _job_bar := ProgressBar.new()
var _job_cancel := Button.new()


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(_on_view_changed)
	EventBus.state_loaded.connect(_refresh)
	EventBus.tree_changed.connect(_refresh)
	EventBus.governor_changed.connect(_refresh)
	EventBus.resources_changed.connect(_refresh)
	EventBus.building_level_changed.connect(func(_building_id: String, _level: int) -> void: _refresh())
	EventBus.active_village_changed.connect(_refresh)
	EventBus.game_speed_changed.connect(func(_speed: int) -> void: _refresh())
	EventBus.simulation_advanced.connect(func(now: float) -> void:
		if visible and GameState.is_running():
			_update_job(now))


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
	title.text = "Medrese · Araştırma ağacı"
	title.theme_type_variation = &"TitleLabel"
	_subtitle.theme_type_variation = &"MutedLabel"
	titles.add_child(title)
	titles.add_child(_subtitle)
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

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, TREE_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_columns.add_theme_constant_override("separation", 18)
	_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_columns.line_width = LINK_WIDTH
	_columns.lane_offset = CARD_SIZE.x + CARD_GAP / 2.0
	scroll.add_child(_columns)
	scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _columns.queue_redraw())
	column.add_child(scroll)
	column.add_child(HSeparator.new())
	column.add_child(_build_detail())


func _build_detail() -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(0, 170)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 4)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_title.theme_type_variation = &"TitleLabel"
	_detail_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_level.theme_type_variation = &"AccentLabel"
	top.add_child(_detail_title)
	top.add_child(_detail_level)
	left.add_child(top)
	_detail_desc.theme_type_variation = &"MutedLabel"
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_detail_desc)
	_detail_effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_detail_effects)
	_detail_requires.bbcode_enabled = true
	_detail_requires.fit_content = true
	_detail_requires.scroll_active = false
	_detail_requires.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_requires.add_theme_color_override("default_color", get_theme_color("font_color", "Label"))
	left.add_child(_detail_requires)
	box.add_child(left)

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(340, 0)
	right.add_theme_constant_override("separation", 6)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cost_title := Label.new()
	cost_title.text = "BEDEL (BU KÖYDEN)"
	cost_title.theme_type_variation = &"EyebrowLabel"
	right.add_child(cost_title)
	right.add_child(_detail_cost)
	_detail_time.theme_type_variation = &"MutedLabel"
	right.add_child(_detail_time)
	_detail_reason.theme_type_variation = &"DangerLabel"
	_detail_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_detail_reason)
	_research.focus_mode = Control.FOCUS_NONE
	_research.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_research.pressed.connect(func() -> void:
		if not _selected.is_empty():
			GameState.request_tree_research(_selected))
	right.add_child(_research)

	_job_box.add_theme_constant_override("separation", 4)
	_job_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var job_top := HBoxContainer.new()
	job_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_job_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_job_label.theme_type_variation = &"AccentLabel"
	_job_cancel.text = "İptal"
	_job_cancel.theme_type_variation = &"GhostButton"
	_job_cancel.focus_mode = Control.FOCUS_NONE
	_job_cancel.tooltip_text = "Araştırmayı iptal et; kaynakların tamamı iade edilir."
	_job_cancel.pressed.connect(func() -> void: GameState.request_cancel_tree_research())
	job_top.add_child(_job_label)
	job_top.add_child(_job_cancel)
	_job_box.add_child(job_top)
	_job_bar.show_percentage = false
	_job_bar.max_value = 1.0
	_job_bar.custom_minimum_size = Vector2(0, 8)
	_job_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_job_box.add_child(_job_bar)
	right.add_child(_job_box)
	box.add_child(right)
	return box


## Dallar ve düğüm kartları (veriden; ilk açılışta bir kez).
func _build_tree(db: GameDb) -> void:
	var tree := db.research_tree
	for branch_id in tree.branch_ids:
		var branch := VBoxContainer.new()
		branch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		branch.add_theme_constant_override("separation", 6)
		branch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_label := Label.new()
		name_label.text = UiText.upper_tr(tree.branch_names[branch_id])
		name_label.theme_type_variation = &"EyebrowLabel"
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		branch.add_child(name_label)
		for tier in range(1, tree.tiers.size() + 1):
			var nodes: Array[TreeNodeDef] = []
			for node in tree.nodes_in_branch(branch_id):
				if node.tier == tier:
					nodes.append(node)
			if nodes.is_empty():
				continue
			# Kademe etiketi opak çipte: arkasından geçen bağ çizgileri yazının üstüne binmez.
			var chip := PanelContainer.new()
			chip.theme_type_variation = &"ChipPanel"
			chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tier_label := Label.new()
			tier_label.theme_type_variation = &"MutedLabel"
			tier_label.set_meta("tier", tier)
			_tier_labels.append(tier_label)
			chip.add_child(tier_label)
			branch.add_child(chip)
			# Kartlar sola yaslı: iki kart arasındaki boşluk (şerit) çizgilere kalır.
			var grid := HFlowContainer.new()
			grid.alignment = FlowContainer.ALIGNMENT_BEGIN
			grid.add_theme_constant_override("h_separation", CARD_GAP)
			grid.add_theme_constant_override("v_separation", 12)
			grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for node in nodes:
				var card := TreeNodeCard.new()
				card.setup(node.id, CARD_SIZE)
				card.pressed.connect(_select)
				grid.add_child(card)
				_cards[node.id] = card
			branch.add_child(grid)
			# Kademeler arasında çizgilere yer kalsın.
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 14)
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			branch.add_child(gap)
		_columns.add_child(branch)
	_columns.links.clear()
	for node_id in tree.node_ids:
		for req_id: String in tree.nodes[node_id].requires:
			_columns.links.append([_cards[req_id], _cards[node_id], req_id, node_id])


func _on_view_changed(view_id: String) -> void:
	visible = view_id == PAGE_ID
	_refresh()


func _select(node_id: String) -> void:
	_selected = node_id
	_refresh()


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	if _cards.is_empty():
		_build_tree(db)
	if _selected.is_empty() or not db.research_tree.nodes.has(_selected):
		_selected = s.tree_job.node_id if s.tree_job != null else db.research_tree.node_ids[0]
	var b := ResearchTree.building(db)
	var level := ResearchTree.building_level(db, s)
	var building_name := b.name if b != null else "Medrese"
	_subtitle.text = ("%s seviye %d (köylerindeki en yüksek) · araştırma süresi −%%%s · ağaç tüm köylerinde geçerli" % [
			building_name, level, UiText.percent(1.0 - ResearchTree.time_factor(db, s))]) if level > 0 \
			else "Henüz %s yok: araştırma ağacı %s inşa edilince açılır." % [building_name, building_name]
	for label in _tier_labels:
		var tier: int = label.get_meta("tier")
		var open := ResearchTree.is_tier_open(db, s, tier)
		label.text = "Kademe %d%s" % [tier, "" if open else " · %s %d gerekir" % [building_name,
				ResearchTree.tier_level(db, tier)]]
		label.theme_type_variation = &"MutedLabel" if open else &"WarningLabel"
	for node_id: String in _cards:
		var node := db.research_tree.nodes[node_id]
		var node_level := ResearchTree.level(s, node_id)
		var effect := UiText.tree_effect_lines(db, node, maxi(node_level, 1))
		_cards[node_id].refresh(node.name, node_level, node.max_level, effect[0] if not effect.is_empty() else "",
				ResearchTree.is_unlocked(db, s, node_id) or node_level > 0,
				s.tree_job != null and s.tree_job.node_id == node_id, node_id == _selected)
	_columns.met.clear()
	for link: Array in _columns.links:
		var req_id: String = link[2]
		var node_id: String = link[3]
		_columns.met.append(ResearchTree.level(s, req_id) >= db.research_tree.nodes[node_id].requires[req_id])
	_columns.queue_redraw()
	_refresh_detail(db, s)
	_update_job(GameClock.now())


func _refresh_detail(db: GameDb, s: GameStateData) -> void:
	var node := db.research_tree.nodes[_selected]
	var level := ResearchTree.level(s, _selected)
	_detail_title.text = node.name
	_detail_level.text = "Seviye %d / %d · %s, kademe %d" % [level, node.max_level,
			db.research_tree.branch_names[node.branch], node.tier]
	_detail_desc.text = node.description
	var now_text := ", ".join(UiText.tree_effect_lines(db, node, level)) if level > 0 else "yok"
	var effects := "Şimdi: %s" % now_text
	if level < node.max_level:
		effects += "\nSonraki seviyede: %s" % ", ".join(UiText.tree_effect_lines(db, node, level + 1))
	effects += "\nEn yüksek seviyede: %s" % ", ".join(UiText.tree_effect_lines(db, node, node.max_level))
	_detail_effects.text = effects
	var parts := PackedStringArray()
	var tier_needed := ResearchTree.tier_level(db, node.tier)
	var building := ResearchTree.building(db)
	if building != null:
		parts.append(_req_text("%s %d" % [building.name, tier_needed], ResearchTree.building_level(db, s) >= tier_needed))
	for req_id: String in node.requires:
		parts.append(_req_text("%s %d" % [db.research_tree.nodes[req_id].name, node.requires[req_id]],
				ResearchTree.level(s, req_id) >= node.requires[req_id]))
	_detail_requires.text = "Gereksinimler: " + "  ".join(parts)

	var maxed := level >= node.max_level
	_detail_cost.visible = not maxed
	_detail_time.visible = not maxed
	if not maxed:
		var available: Dictionary[String, float] = {}
		for res_id in db.resource_ids:
			available[res_id] = s.resources[res_id]
		_detail_cost.show_cost(db, ResearchTree.cost(db, s, _selected), available)
		_detail_time.text = "Süre %s" % UiText.duration(ResearchTree.time(db, s, _selected))
	var code := ResearchTree.check(db, s, _selected)
	var running := s.tree_job != null and s.tree_job.node_id == _selected
	# Başlayamıyorsa (meşgul, kademe, gereksinim, kaynak) ve vali atandıysa seviye seviye sıraya eklenir.
	var queued_level := Governor.projected_level(s, Governor.SLOT_TREE, "", -1, -1, _selected)
	var can_queue := Governor.is_appointed(s) and code != ResearchTree.RESULT_OK and queued_level < node.max_level \
			and code not in [ResearchTree.FAIL_INVALID, ResearchTree.FAIL_MAX_LEVEL]
	if code == ResearchTree.RESULT_OK:
		_research.text = "Araştır → seviye %d" % (level + 1)
	elif can_queue:
		_research.text = "Sıraya ekle → seviye %d" % (queued_level + 1)
	else:
		_research.text = "Araştır → seviye %d" % (level + 1) if not maxed else "En yüksek seviyede"
	_research.disabled = code != ResearchTree.RESULT_OK and not can_queue
	_research.visible = not running or can_queue
	var reason := "" if code == ResearchTree.RESULT_OK or maxed or running else UiText.tree_failure(db, s, _selected, code)
	var in_plan := queued_level - level - (1 if running else 0)
	if in_plan > 0:
		reason = ("%s · " % reason if not reason.is_empty() else "") + "valinin sırasında %d seviye" % in_plan
	_detail_reason.text = reason


func _req_text(text: String, ok: bool) -> String:
	return "[color=%s]%s %s[/color]" % ["#3f8f4e" if ok else "#c0392b", "✓" if ok else "✗", text]


## Süren araştırmanın satırı (her simülasyon adımında).
func _update_job(now: float) -> void:
	var s := GameState.data
	var job := s.tree_job if s != null else null
	_job_box.visible = job != null
	if job == null:
		return
	_job_label.text = "Araştırılıyor: %s → %d · %s" % [GameState.db.research_tree.nodes[job.node_id].name,
			job.to_level, UiText.duration(job.end_time - now)]
	_job_bar.value = job.progress(now)


## Dal sütunları; arkalarına gereksinim bağlarını çizer (kartlar çizgilerin üstünde kalır). Bağ, gereken kartın
## altından kartlar arasındaki dikey şeride (sütunun ilk kartının sağındaki boşluk) iner, şeritte hedef satırın
## hemen üstüne kadar gider, oradan hedef kartın üstüne bağlanır; böylece aradaki kartların arkasından geçmez.
class LinkedColumns extends HBoxContainer:
	## Her bağ: [gereken kart, düğüm kartı, gereken kimlik, düğüm kimliği]; `met` aynı sırayla karşılandı mı.
	var links: Array[Array] = []
	var met: Array[bool] = []
	var line_width := 3.0
	## Şeridin kartların dizildiği kabın sol kenarına uzaklığı (kart genişliği + boşluğun yarısı).
	var lane_offset := 155.0

	func _draw() -> void:
		var inverse := get_global_transform().affine_inverse()
		# Karşılanmamışlar önce: karşılananlar (yeşil) üstte kalsın.
		for pass_met: bool in [false, true]:
			for i in links.size():
				var ok: bool = met[i] if i < met.size() else false
				if ok != pass_met:
					continue
				var from: Control = links[i][0]
				var to: Control = links[i][1]
				if not is_instance_valid(from) or not is_instance_valid(to):
					continue
				var a := inverse * (from.global_position + Vector2(from.size.x / 2.0, from.size.y))
				var b := inverse * (to.global_position + Vector2(to.size.x / 2.0, 0.0))
				var lane := (inverse * (from.get_parent() as Control).global_position).x + lane_offset
				var color := Color(0.25, 0.56, 0.31, 0.95) if ok else Color(0.5, 0.5, 0.55, 0.7)
				var points := PackedVector2Array([a, Vector2(a.x, a.y + 5.0), Vector2(lane, a.y + 5.0),
						Vector2(lane, b.y - 3.0), Vector2(b.x, b.y - 3.0), b])
				draw_polyline(points, color, line_width, true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN or what == NOTIFICATION_RESIZED:
			queue_redraw.call_deferred()
