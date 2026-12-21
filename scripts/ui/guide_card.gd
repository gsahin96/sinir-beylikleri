extends PanelContainer
## Rehber kartı (sağ panelin üstünde): sıradaki görev (Quests.current) — başlık, ne yapılacağı, durum;
## "Göster" ilgili ekrana geçip doğru nesneyi seçer, tamamlanınca "Ödülü al". × ile gizlenir
## (GameState.request_set_guide_hidden; Görevler sayfasından yeniden açılır). Tüm görevler bitince görünmez.
## Durumu yalnızca okur.

var _eyebrow := Label.new()
var _title := Label.new()
var _description := Label.new()
var _show := Button.new()
var _claim := Button.new()
var _quest_id := ""
## Sağ okla atlanan görev sayısı (yalnızca görünüm; Görkem 2026-12-15: "görev değiştirmek istersek basabilelim").
var _offset := 0
var _next := Button.new()
var _complete := false
## İlk yenilemeden sonra true: açılışta zaten tamamlanmış görev için çan çalmasın.
var _sound_ready := false


func _ready() -> void:
	theme_type_variation = &"CardPanel"
	_build()
	hide()
	for sig: Signal in [EventBus.state_loaded, EventBus.quests_changed, EventBus.guide_changed, EventBus.troops_changed,
			EventBus.villages_changed, EventBus.title_changed, EventBus.sites_changed, EventBus.reports_changed]:
		sig.connect(_refresh)
	EventBus.building_level_changed.connect(func(_id: String, _level: int) -> void: _refresh())
	EventBus.field_level_changed.connect(func(_index: int, _level: int) -> void: _refresh())
	if GameState.is_running():
		_refresh()


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyebrow.theme_type_variation = &"EyebrowLabel"
	_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Rehberi gizle (Görevler sayfasından yeniden açılır)"
	close.pressed.connect(func() -> void: GameState.request_set_guide_hidden(true))
	_next.text = "›"
	_next.theme_type_variation = &"GhostButton"
	_next.focus_mode = Control.FOCUS_NONE
	_next.tooltip_text = "Sıradaki göreve geç (açık görevler arasında döner)"
	_next.pressed.connect(func() -> void:
		_offset += 1
		_refresh())
	header.add_child(_eyebrow)
	header.add_child(_next)
	header.add_child(close)
	column.add_child(header)
	_title.theme_type_variation = &"ValueLabel"
	column.add_child(_title)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.theme_type_variation = &"MutedLabel"
	_description.custom_minimum_size = Vector2(340, 0)
	column.add_child(_description)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_show.text = "Göster"
	_show.theme_type_variation = &"GhostButton"
	_show.focus_mode = Control.FOCUS_NONE
	_show.pressed.connect(_on_show)
	_claim.focus_mode = Control.FOCUS_NONE
	_claim.theme_type_variation = &"AccentButton"
	_claim.pressed.connect(func() -> void: GameState.request_claim_quest(_quest_id))
	buttons.add_child(_show)
	buttons.add_child(_claim)
	column.add_child(buttons)


func _process(_delta: float) -> void:
	# Koşul tamamlanınca kart hemen "Ödülü al"a dönsün (görevlerin çoğu sinyalle de yenilenir).
	if visible and not _complete and not _quest_id.is_empty() and GameState.is_running():
		var quest := Quests.find(GameState.db, _quest_id)
		if quest != null and Quests.is_complete(GameState.db, GameState.data, quest):
			_refresh()


func _refresh() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	# Açık (alınmamış, koşulu açılmış) görevler; sağ ok aralarında döner.
	var open: Array[QuestDef] = []
	for q in db.quests:
		if not Quests.is_claimed(s, q.id) and Quests.is_available(db, s, q):
			open.append(q)
	var quest: QuestDef = open[_offset % open.size()] if not open.is_empty() else null
	_next.visible = open.size() > 1
	visible = quest != null and not s.guide_hidden
	if quest == null:
		_quest_id = ""
		return
	var was_complete := _complete and _quest_id == quest.id
	_quest_id = quest.id
	_complete = Quests.is_complete(db, s, quest)
	if _complete and not was_complete and _sound_ready:
		EventBus.sound_requested.emit("quest_done")
	_sound_ready = true
	_eyebrow.text = "REHBER  ·  GÖREV %d / %d  ·  %s" % [Quests.number(db, quest), db.quests.size(),
			UiText.upper_tr(str(db.quest_category_names.get(quest.category, "")))]
	_title.text = GameState.civ_text(quest.title)
	_description.text = GameState.civ_text(quest.description)
	_claim.visible = _complete
	_claim.text = "Ödülü al (+%s her kaynak)" % UiText.number(quest.reward_each)
	_show.visible = not _complete


## Görevin koşuluna göre ilgili ekrana geçer ve nesneyi seçer.
func _on_show() -> void:
	var db := GameState.db
	var s := GameState.data
	var quest := Quests.find(db, _quest_id)
	if quest == null:
		return
	var c := quest.condition
	match str(c.get("type", "")):
		"field_level":
			var best := -1
			for i in s.field_levels.size():
				if db.fields.layout[i] == c["field_type"] and (best < 0 or s.field_levels[i] < s.field_levels[best]):
					best = i
			EventBus.view_requested.emit("fields")
			if best >= 0:
				EventBus.selection_requested.emit("field", str(best))
		"building_level":
			EventBus.view_requested.emit("village")
			EventBus.selection_requested.emit("building", c["building"])
		"unit_total":
			EventBus.view_requested.emit("village")
			EventBus.selection_requested.emit("building", Training.training_building(db, c["unit"]))
		"title", "population", "vp":
			EventBus.view_requested.emit("standings")
		"governor":
			_show_building_with_effect(db, "governor_plan")
		"trades":
			_show_building_with_effect(db, "trade_rate")
		"counter":
			match str(c["counter"]):
				"trades":
					_show_building_with_effect(db, "trade_rate")
				"raids_repelled":
					_show_building_with_effect(db, "defense")
				"crafted":   # Tabakhane (Görkem 2026-12-21: haritaya atıyordu)
					_show_building_with_effect(db, "crafting")
				"cooked":   # Aşhane
					_show_building_with_effect(db, "cooking")
				_:
					EventBus.view_requested.emit("map")
		"fields_all":
			var lowest := 0
			for i in s.field_levels.size():
				if s.field_levels[i] < s.field_levels[lowest]:
					lowest = i
			EventBus.view_requested.emit("fields")
			EventBus.selection_requested.emit("field", str(lowest))
		"research_level":
			_show_building_with_effect(db, "unit_upgrades")
		"tree_total":
			_show_building_with_effect(db, "research_tree")
		"blessing_level", "blessing_total":
			_show_building_with_effect(db, "blessings")
		"hero_level", "hero_named", "hero_points":
			EventBus.view_requested.emit(HeroPage.PAGE_ID)
		"adventures":
			EventBus.view_requested.emit("map")
			if not s.adventures.is_empty():
				EventBus.selection_requested.emit("tile", "%d,%d" % [s.adventures[0].x, s.adventures[0].y])
		"flag":
			match str(c["flag"]):
				"traded":
					_show_building_with_effect(db, "trade_rate")
				"raid_repelled":
					_show_building_with_effect(db, "defense")
				"adventure_done":
					# Haritaya geç ve (varsa) ilk maceranın karesini seç; vaha/oba saldırısı macera sayılmaz.
					EventBus.view_requested.emit("map")
					if not s.adventures.is_empty():
						EventBus.selection_requested.emit("tile", "%d,%d" % [s.adventures[0].x, s.adventures[0].y])
				_:
					EventBus.view_requested.emit("map")
		_:
			EventBus.view_requested.emit("map")


## Köy görünümüne geçip `effect` etkisini taşıyan ilk binayı seçer (yoksa köy görünümü).
func _show_building_with_effect(db: GameDb, effect: String) -> void:
	EventBus.view_requested.emit("village")
	var buildings := db.buildings_with_effect(effect)
	if not buildings.is_empty():
		EventBus.selection_requested.emit("building", buildings[0].id)
