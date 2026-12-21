extends PanelContainer
## Seçili bina veya alanın ayrıntıları: seviye, açıklama, şimdiki ve sonraki etki/üretim, süre,
## maliyet, yükselt düğmesi. Yetmeyen kaynak kırmızı yazılır; düğme kapalıysa nedeni altında görünür.
## Seçilen bina birlik eğitiyorsa (bir birliğin gereksiniminde geçiyorsa, ör. Kışla) altında
## "Birlik eğit" bölümü çıkar: her birlik için bir TrainingRow.
## Seçilen bina araştırma binasıysa (unit_upgrades, Silahhane) "Birlik güçlendir" bölümü çıkar:
## her oyuncu birliği için bir ResearchRow.
## Harita karesi seçilince: yerin adı, seviyesi, son keşif bilgisi, vaha ilhakı ve "Birlik gönder".
## Vali: governor_plan etkili bina (Merkez Konak) seçilince "Vali ata / Görevden al" bölümü çıkar.
## Vali atandıysa ve yükseltme hemen başlayamıyorsa (kuyruk dolu, kaynak yok…) düğme "Sıraya ekle" olur;
## maliyet ve süre sıradaki hedef seviyeye göre gösterilir.

const KIND_BUILDING := "building"
const KIND_FIELD := "field"
const KIND_TILE := "tile"
const KINDS: Array[String] = [KIND_BUILDING, KIND_FIELD, KIND_TILE]

var _kind: String = ""
var _id: String = ""

var _eyebrow := Label.new()
var _title := Label.new()
## Binanın aşama resmi (medeniyete özgü çizim varsa; visuals.json › params.image).
var _image := TextureRect.new()
var _description := Label.new()
var _details := GridContainer.new()
var _cost_title := Label.new()
var _chips := CostChips.new()
var _reason := Label.new()
var _button := Button.new()
var _governor_box := VBoxContainer.new()
var _governor_text := Label.new()
var _governor_button := Button.new()
var _auto_develop := CheckBox.new()
## Valinin odağı: mod kimliği → düğme; açıklama satırı.
var _focus_box := VBoxContainer.new()
var _focus_buttons: Dictionary[String, Button] = {}
var _focus_text := Label.new()
## _set_upgrade_button'ın kurduğu düğme metni (sıraya ekleme kipinde geçici olarak değişir).
var _button_default_text := ""
var _training_box := VBoxContainer.new()
var _training_rows: Array[TrainingRow] = []
var _research_box := VBoxContainer.new()
var _research_rows: Array[ResearchRow] = []
## Medrese seçiliyken ağacın özeti (null: başka bina).
var _tree_summary: Label = null
var _tile_box := VBoxContainer.new()
var _scroll := ScrollContainer.new()
## Panelin altında ekran kenarına kadar bırakılan boşluk (Body'nin alt kenar payı ve panel iç payı).
const BOTTOM_GAP := 48.0
var _intel_title := Label.new()
var _intel_text := Label.new()
var _intel_chips := CostChips.new()
var _tile_moves := Label.new()
var _send := SendTroops.new()
## Ortak saldırı bölümü (rakip köy, kamp karesi, kamp seçme kipi).
var _joint := JointBox.new()
var _trade := TradeBox.new()
## Pazar seçiliyken: Çarşı'yı açar (Bazaar; eşya ve parşömen alım satımı, altınla).
var _bazaar_button := Button.new()
var _caravan_send := CaravanSendBox.new()
var _ruler_box := RulerBox.new()
var _blessing_box := BlessingBox.new()
## Tabakhane / Aşhane (Workshop) ve Ağıl'daki ürünler ve kesim (Livestock).
var _workshop_box := WorkshopBox.new()
var _slaughter_box := SlaughterBox.new()
## Sur panelindeki "Sonraki baskın" değeri (her adımda güncellenir; yoksa null).
var _raid_value: Label = null
## Rakip panelindeki saldırı durumu (canlı; yoksa null) ve o rakip.
var _rival_attack_value: Label = null
var _rival_site: MapSite = null
## Tabi beylikte isyan durumu (canlı; yoksa null).
var _rival_power_value: Label = null
var _rival_conquest_value: Label = null


func _ready() -> void:
	_build()
	hide()
	EventBus.selection_changed.connect(_show)
	EventBus.state_loaded.connect(func() -> void: _show("", ""))
	EventBus.resources_changed.connect(_refresh_live)
	EventBus.construction_changed.connect(_refresh)
	EventBus.building_level_changed.connect(func(_building_id: String, _level: int) -> void: _refresh())
	EventBus.field_level_changed.connect(func(_index: int, _level: int) -> void: _refresh())
	EventBus.game_speed_changed.connect(func(_speed: int) -> void: _refresh())
	EventBus.troops_changed.connect(_refresh)
	EventBus.training_changed.connect(_refresh)
	EventBus.research_changed.connect(_refresh)
	EventBus.tree_changed.connect(_refresh)
	EventBus.ruler_changed.connect(_refresh)
	EventBus.blessings_changed.connect(_refresh)
	EventBus.governor_changed.connect(_refresh)
	EventBus.adventures_changed.connect(_refresh)
	EventBus.hero_changed.connect(_refresh)
	EventBus.sites_changed.connect(_refresh)
	EventBus.moves_changed.connect(_refresh)
	EventBus.joint_attacks_changed.connect(_refresh)


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Uzun içerik (ör. Konak: vali + birlik eğitimi) ekranın altına taşmasın: panel ekranın altına kadar uzar,
	# fazlası kaydırılır.
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	add_child(_scroll)
	_scroll.add_child(column)
	column.minimum_size_changed.connect(_fit_height)
	get_viewport().size_changed.connect(_fit_height)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyebrow.theme_type_variation = &"EyebrowLabel"
	_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.pressed.connect(func() -> void: EventBus.selection_requested.emit("", ""))
	header.add_child(_eyebrow)
	header.add_child(close)
	column.add_child(header)

	_title.theme_type_variation = &"TitleLabel"
	column.add_child(_title)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.custom_minimum_size = Vector2(0, 150)
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.visible = false
	column.add_child(_image)
	_description.theme_type_variation = &"MutedLabel"
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_description)
	column.add_child(HSeparator.new())

	_details.columns = 2
	_details.add_theme_constant_override("h_separation", 16)
	_details.add_theme_constant_override("v_separation", 6)
	_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_details)

	_cost_title.theme_type_variation = &"EyebrowLabel"
	column.add_child(_cost_title)
	column.add_child(_chips)

	_reason.theme_type_variation = &"DangerLabel"
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_reason)

	_button.focus_mode = Control.FOCUS_NONE
	_button.custom_minimum_size = Vector2(0, 44)
	# Basınca tetiklenir: panel yüksek hızda sık yenilenir ve içerik kayabilir; bırakınca tetiklenen düğme,
	# basma ile bırakma arasında yerinden oynarsa tıklama kayboluyordu ("Sıraya ekle bazen çalışmıyor").
	_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_button.pressed.connect(_on_button_pressed)
	column.add_child(_button)

	# Vali (Merkez Konak).
	_governor_box.add_theme_constant_override("separation", 8)
	_governor_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_governor_box.add_child(HSeparator.new())
	var governor_title := Label.new()
	governor_title.text = "VALİ"
	governor_title.theme_type_variation = &"EyebrowLabel"
	_governor_box.add_child(governor_title)
	_governor_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_governor_text.theme_type_variation = &"MutedLabel"
	_governor_box.add_child(_governor_text)
	_governor_button.focus_mode = Control.FOCUS_NONE
	_governor_button.pressed.connect(func() -> void:
		if Governor.is_appointed(GameState.data):
			GameState.request_dismiss_governor()
		else:
			GameState.request_appoint_governor())
	_governor_box.add_child(_governor_button)
	_auto_develop.text = "Otomatik geliştir: sıram boşken vali köyü kendisi kursun"
	_auto_develop.focus_mode = Control.FOCUS_NONE
	_auto_develop.theme_type_variation = &"GhostButton"
	_auto_develop.toggled.connect(func(on: bool) -> void: GameState.request_set_auto_develop(on))
	_governor_box.add_child(_auto_develop)
	_build_focus_picker()
	_governor_box.add_child(_focus_box)
	column.add_child(_governor_box)

	_training_box.add_theme_constant_override("separation", 8)
	_training_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_training_box)
	_research_box.add_theme_constant_override("separation", 8)
	_research_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_research_box)

	# Harita karesi: keşif bilgisi, yoldaki seferler, birlik gönderme.
	_tile_box.add_theme_constant_override("separation", 8)
	_tile_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intel_title.theme_type_variation = &"EyebrowLabel"
	_intel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tile_moves.theme_type_variation = &"AccentLabel"
	_tile_moves.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tile_box.add_child(_intel_title)
	_tile_box.add_child(_intel_text)
	_tile_box.add_child(_intel_chips)
	_tile_box.add_child(_tile_moves)
	_tile_box.add_child(_joint)
	_tile_box.add_child(HSeparator.new())
	_tile_box.add_child(_send)
	column.add_child(_tile_box)
	_bazaar_button.text = "Çarşı'yı aç: eşya ve parşömen al, sat"
	_bazaar_button.focus_mode = Control.FOCUS_NONE
	_bazaar_button.pressed.connect(func() -> void: EventBus.view_requested.emit(BazaarPage.PAGE_ID))
	column.add_child(_bazaar_button)
	column.add_child(_trade)
	column.add_child(_caravan_send)
	column.add_child(_ruler_box)
	column.add_child(_blessing_box)
	column.add_child(_slaughter_box)
	column.add_child(_workshop_box)


func _show(kind: String, id: String) -> void:
	var changed := kind != _kind or id != _id
	_kind = kind if kind in KINDS else ""
	_id = id if not _kind.is_empty() else ""
	visible = not _kind.is_empty()
	if changed:
		_build_training_rows()
		_build_research_rows()
	_refresh()


func _on_button_pressed() -> void:
	match _kind:
		KIND_BUILDING:
			GameState.request_upgrade_building(_id)
		KIND_FIELD:
			GameState.request_upgrade_field(int(_id))
		KIND_TILE:
			var xy := _tile_xy()
			var own := GameState.data.village_at(xy.x, xy.y)
			if own == GameState.data.village:
				EventBus.view_requested.emit("village")
			elif own != null:
				GameState.request_switch_village(own.id)
			elif GameState.data.site_at(xy.x, xy.y) == null and Adventures.at(GameState.data, xy.x, xy.y) == null:
				GameState.request_send(Expedition.TYPE_SETTLE, xy.x, xy.y, _settler_party(GameState.db, GameState.data))
			elif Adventures.at(GameState.data, xy.x, xy.y) != null:
				var a := Adventures.at(GameState.data, xy.x, xy.y)
				if not _adventure_queue_mode(GameState.data):
					GameState.request_send(Expedition.TYPE_ADVENTURE, xy.x, xy.y, {} as Dictionary[String, int], true)
				elif Adventures.is_queued(GameState.data, a.id):
					GameState.request_unqueue_adventure(a.id)
				else:
					GameState.request_queue_adventure(a.id)
			elif GameState.data.site_at(xy.x, xy.y) != null and GameState.data.site_at(xy.x, xy.y).vassal:
				GameState.request_release_vassal(xy.x, xy.y)
			elif World.check_release(GameState.data, GameState.data.site_at(xy.x, xy.y)) == World.RESULT_OK:
				GameState.request_release_oasis(xy.x, xy.y)
			else:
				GameState.request_annex(xy.x, xy.y)


## Etkin köyde gönderilebilecek tek Göçmen (yoksa boş).
static func _settler_party(db: GameDb, s: GameStateData) -> Dictionary[String, int]:
	for unit_id in Villages.settler_units(db):
		if s.troops.get(unit_id, 0) > 0:
			return {unit_id: 1} as Dictionary[String, int]
	return {} as Dictionary[String, int]


func _tile_xy() -> Vector2i:
	var parts := _id.split(",")
	return Vector2i(int(parts[0]), int(parts[1])) if parts.size() == 2 else Vector2i.ZERO


## Seçilen bina birlik eğitiyorsa her birlik için bir satır kurar (seçim değişince bir kez).
func _build_training_rows() -> void:
	for child in _training_box.get_children():
		_training_box.remove_child(child)
		child.queue_free()
	_training_rows.clear()
	_training_box.visible = false
	if _kind != KIND_BUILDING or not GameState.is_running():
		return
	var unit_ids := Training.units_trained_at(GameState.db, _id, GameState.data.civilization)
	if unit_ids.is_empty():
		return
	_training_box.visible = true
	_training_box.add_child(HSeparator.new())
	var title := Label.new()
	title.text = "BİRLİK EĞİT"
	title.theme_type_variation = &"EyebrowLabel"
	_training_box.add_child(title)
	for unit_id in unit_ids:
		var row := TrainingRow.new()
		row.setup(unit_id, GameState.db.units[unit_id].name)
		_training_box.add_child(row)
		_training_rows.append(row)


## Seçilen bina araştırma binasıysa her oyuncu birliği için bir güçlendirme satırı kurar.
func _build_research_rows() -> void:
	for child in _research_box.get_children():
		_research_box.remove_child(child)
		child.queue_free()
	_research_rows.clear()
	_tree_summary = null
	_research_box.visible = false
	if _kind != KIND_BUILDING or not GameState.is_running():
		return
	var db := GameState.db
	if db.buildings[_id].has_effect("research_tree"):
		_build_tree_box()
		return
	if not db.buildings[_id].has_effect("unit_upgrades"):
		return
	_research_box.visible = true
	_research_box.add_child(HSeparator.new())
	var title := Label.new()
	title.text = "BİRLİK GÜÇLENDİR"
	title.theme_type_variation = &"EyebrowLabel"
	_research_box.add_child(title)
	for unit_id in Civilizations.units(db, GameState.data):
		if not db.units[unit_id].upgradable():
			continue
		var row := ResearchRow.new()
		row.setup(unit_id, db.units[unit_id].name)
		_research_box.add_child(row)
		_research_rows.append(row)


## Medrese seçiliyken: ağacın özeti ve "Araştırma ağacını aç".
func _build_tree_box() -> void:
	_research_box.visible = true
	_research_box.add_child(HSeparator.new())
	var title := Label.new()
	title.text = "ARAŞTIRMA AĞACI"
	title.theme_type_variation = &"EyebrowLabel"
	_research_box.add_child(title)
	_tree_summary = Label.new()
	_tree_summary.theme_type_variation = &"MutedLabel"
	_tree_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_research_box.add_child(_tree_summary)
	var open := Button.new()
	open.text = "Araştırma ağacını aç"
	open.focus_mode = Control.FOCUS_NONE
	open.pressed.connect(func() -> void: EventBus.view_requested.emit(TreePage.PAGE_ID))
	_research_box.add_child(open)


func _refresh_tree_summary(db: GameDb, s: GameStateData) -> void:
	if _tree_summary == null:
		return
	var done := 0
	var total := 0
	for node_id in db.research_tree.node_ids:
		done += ResearchTree.level(s, node_id)
		total += db.research_tree.nodes[node_id].max_level
	var open := 0
	for tier in range(1, db.research_tree.tiers.size() + 1):
		if ResearchTree.is_tier_open(db, s, tier):
			open += 1
	var job := "Şu an: %s → %d" % [db.research_tree.nodes[s.tree_job.node_id].name, s.tree_job.to_level] \
			if s.tree_job != null else "Şu an araştırma yok."
	_tree_summary.text = "Ekonomi, Askerî ve Lojistik dallarında genel gelişmeler; ağaç tüm köylerinde geçerli.\n" \
			+ "Açık kademe %d / %d · araştırılan %d / %d seviye.\n%s" % [open, db.research_tree.tiers.size(), done, total, job]


## Seçim, seviye, hız, ordu veya kuyruk değişince tüm içeriği yeniden yazar.
func _refresh() -> void:
	if _kind.is_empty() or not GameState.is_running():
		return
	_raid_value = null
	_rival_attack_value = null
	_rival_power_value = null
	_rival_conquest_value = null
	_rival_site = null
	for child in _details.get_children():
		child.queue_free()
	_tile_box.visible = _kind == KIND_TILE
	_image.visible = false
	_trade.visible = false
	_bazaar_button.visible = false
	_caravan_send.visible = false
	_ruler_box.visible = false
	_blessing_box.visible = false
	_workshop_box.visible = false
	_slaughter_box.visible = false
	_governor_box.visible = false
	match _kind:
		KIND_BUILDING:
			_fill_building(GameState.db, GameState.data)
		KIND_FIELD:
			_fill_field(GameState.db, GameState.data)
		KIND_TILE:
			_fill_tile(GameState.db, GameState.data)
	for row in _training_rows:
		row.refresh(GameState.db, GameState.data)
	for row in _research_rows:
		row.refresh(GameState.db, GameState.data)
	_refresh_tree_summary(GameState.db, GameState.data)
	_refresh_live()


func _fill_building(db: GameDb, s: GameStateData) -> void:
	var building := db.buildings[_id]
	var level := s.building_level(_id)
	_title.text = db.building_title_for(s.civilization, _id)   # "Kışla (Castra)": özel ad parantezde
	_description.text = building.description
	_show_building_image(db, s, level)
	_eyebrow.text = ("SEVİYE %d / %d" % [level, building.max_level]) if level > 0 else "İNŞA EDİLMEDİ"
	_add_detail("Şu an", "\n".join(UiText.building_effects(db, building, level)))
	var from_level := _from_level(db, s)
	if level < building.max_level:
		_add_detail("Seviye %d" % (level + 1), "\n".join(UiText.building_effects(db, building, level + 1)))
		if from_level < building.max_level:
			_add_build_time(db, s, Construction.building_time_at(db, s, _id, from_level))
	_add_plan_detail(db, s, level, from_level)
	var requirements := UiText.building_requirement_lines(db, s, _id)
	if not requirements.is_empty() and not Construction.requirements_met(db, s, _id):
		# Satır satır: karşılananlar yeşil (✓), eksikler kırmızı (✗).
		var label := Label.new()
		label.text = "Gereksinimler"
		label.theme_type_variation = &"MutedLabel"
		label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var lines := VBoxContainer.new()
		lines.add_theme_constant_override("separation", 2)
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for line in requirements:
			var item := Label.new()
			item.text = line
			item.theme_type_variation = &"SuccessLabel" if line.begins_with("✓") else &"DangerLabel"
			lines.add_child(item)
		_details.add_child(label)
		_details.add_child(lines)
	_set_upgrade_button(level, level < building.max_level, level == 0)
	if building.has_effect("governor_plan"):
		_fill_governor(db, s)
	# Savunma binası (Sur): sıradaki baskın. Takas binası (Pazar): takas bölümü.
	if building.has_effect("defense"):
		_raid_value = _add_detail("Sonraki baskın", _raid_text(s))
		var town := Towns.members(s, s.village)
		if town.size() > 1:
			var wall_village := Towns.wall_village(db, s, s.village)
			_add_detail("Kasaba", "%d bitişik köy tek surla korunur ve birlikte savunur%s" % [town.size(),
					"; %s köyünün %s'u (seviye %d) bu köyü de korur" % [wall_village.name, building.name,
					int(wall_village.building_levels.get(_id, 0))] if wall_village != null else ""])
	if building.has_effect("heal_per_level") and level > 0:
		_add_detail("Nasıl çalışır", "Kazandığın savaşlarda (yağma veya köy savunması) düşen askerlerin bu oranı "
				+ "kendiliğinden iyileşir: seferde orduyla döner, savunmada köyde kalır. Raporda \"İyileşen\" satırında görünür.")
		_add_detail("Şimdiye kadar", "%s asker iyileşti" % UiText.number(int(s.counters.get(Quests.COUNTER_HEALED, 0))))
	if building.has_effect("herd"):
		_add_detail("Sürü", UiText.herd_lines(db, s, building))
		_add_detail("Kurallar", "Koyunlar yıl boyu, öküz ve at kışın tahıl yer; tahıl biterse önce hayvanlar ölür. "
				+ "Saldırıyı kazanan sürünün %%%s'ini götürür (Sığınak hayvan saklamaz)." % UiText.percent(db.livestock.loot_share))
		if db.livestock.slaughter_animal in (building.effects["herd"] as Array):
			_slaughter_box.visible = true
			_slaughter_box.refresh(db, s)
		_bazaar_button.visible = true
		_bazaar_button.text = "Çarşı'da sat (%d hayvanlık partiler)" % db.livestock.sell_batch
		_bazaar_button.disabled = not Livestock.can_sell_anywhere(db, s)
		_bazaar_button.tooltip_text = "" if not _bazaar_button.disabled else UiText.herd_sell_failure(db, Livestock.FAIL_LOCKED)
	if building.has_effect("trade_rate"):
		_bazaar_button.text = "Çarşı'yı aç: eşya ve parşömen al, sat"
		_bazaar_button.visible = true
		_bazaar_button.disabled = not Bazaar.is_open(db, s)
		_bazaar_button.tooltip_text = "" if Bazaar.is_open(db, s) else UiText.bazaar_failure(db, Bazaar.FAIL_CLOSED)
		_trade.visible = true
		_trade.refresh(db)
	if building.has_effect("caravan") and level > 0:
		_caravan_send.refresh(db, s)
	if building.has_effect("ruler") and s.village.capital:
		_ruler_box.visible = true
		_ruler_box.refresh(db, s)
	if building.has_effect("blessings") and level > 0:
		_blessing_box.visible = true
		_blessing_box.refresh(db, s)
	if building.has_effect("crafting") or building.has_effect("cooking"):
		_workshop_box.visible = true
		_workshop_box.refresh(db, s, WorkshopJob.KIND_CRAFT if building.has_effect("crafting") else WorkshopJob.KIND_COOK)
	elif building.has_effect("research_tree") and level > 0 and HeroItems.revive_enabled(db):
		_workshop_box.visible = true   # Medrese: canlandırma parşömeni yazımı (Görkem, 2026-12-16)
		_workshop_box.refresh(db, s, WorkshopJob.KIND_SCRIBE)


## Binanın şu anki aşamasının resmi (inşa edilmediyse ilk aşaması); resim yoksa gizli.
func _show_building_image(db: GameDb, s: GameStateData, level: int) -> void:
	var entity := db.visuals.entity_for(s.civilization, _id)
	var path := str(db.visuals.params_for(entity, maxi(level, 1)).get("image", ""))
	var texture := BuildingImages.texture(path)
	_image.texture = texture
	_image.visible = texture != null
	_image.modulate = Color(1, 1, 1, 1.0 if level > 0 else 0.55)


func _fill_field(db: GameDb, s: GameStateData) -> void:
	var index := int(_id)
	var field_type := Construction.field_type(db, index)
	var resource_name := db.resources[field_type.resource].name
	var level := s.field_levels[index]
	_title.text = field_type.name
	_description.text = "%s üretir. Her seviye saatlik üretimi artırır." % resource_name
	_eyebrow.text = "SEVİYE %d / %d" % [level, db.fields.max_level]
	_add_detail("Şu an", "%s %s" % [resource_name, UiText.rate(Economy.field_production_per_hour(db, s, index))])
	if level < db.fields.max_level:
		_add_detail("Seviye %d" % (level + 1), "%s %s" % [resource_name,
				UiText.rate(Economy.field_production_per_hour(db, s, index, level + 1))])
		var from_level := _from_level(db, s)
		if from_level < db.fields.max_level:
			_add_build_time(db, s, Construction.field_time_at(db, s, from_level))
	_add_plan_detail(db, s, level, _from_level(db, s))
	_set_upgrade_button(level, level < db.fields.max_level, false)


func _fill_tile(db: GameDb, s: GameStateData) -> void:
	var xy := _tile_xy()
	var terrain := World.tile_terrain(db, s, xy.x, xy.y)
	var site := s.site_at(xy.x, xy.y)
	var home := s.village_at(xy.x, xy.y) == s.village
	_eyebrow.text = "%s  ·  %s kare uzakta  ·  %s" % [UiText.coord(xy.x, xy.y),
			String.num(World.village_distance(s, xy.x, xy.y), 1).replace(".", ","), db.world.terrain_names.get(terrain, terrain)]
	_cost_title.visible = false
	_chips.visible = false
	_button.visible = false
	_intel_title.visible = false
	_intel_text.visible = false
	_intel_chips.visible = false
	_send.visible = false
	_joint.hide_box()

	var own := s.village_at(xy.x, xy.y)
	if home:
		_title.text = s.village_name
		_description.text = "Senin köyün. Nüfus %d." % Economy.population(db, s)
		if Pvp.is_protected(s.player, GameClock.now()):
			_add_detail("Koruma", "%s sonra biter" % UiText.duration(s.player.protected_until - GameClock.now()))
		var loyalty := Pvp.loyalty_at(db, s, s.village, GameClock.now())
		if loyalty < db.rivals.loyalty_max:
			_add_detail("Sadakat", "%d / %d (toparlanıyor)" % [floori(loyalty), roundi(db.rivals.loyalty_max)])
		_button.visible = true
		_button.text = "Köye git"
	elif own != null:
		_title.text = own.name
		_description.text = "Senin köyün%s. Şu an %s köyündesin; geçince tüm ekranlar bu köyü gösterir." % [
				" (başkent)" if own.capital else "", s.village_name]
		_add_detail("Nüfus", UiText.number(Economy.village_population(db, own)))   # Görkem 2026-12-21
		_button.visible = true
		_button.text = "Bu köye geç  ·  PageUp / PageDown"
		_send.visible = true
		_send.set_reinforce(true)
		_send.set_target(xy.x, xy.y)
		_send.refresh(db, s)
	elif s.any_village_at(xy.x, xy.y) != null:
		_fill_other_village(db, s, s.any_village_at(xy.x, xy.y))
	elif Adventures.at(s, xy.x, xy.y) != null:
		_fill_adventure(db, s, Adventures.at(s, xy.x, xy.y))
	elif site == null and JointAttacks.camp_at(s, xy.x, xy.y) != null:
		_fill_camp(db, s, JointAttacks.camp_at(s, xy.x, xy.y))
	elif site == null and JointBox.picking and JointAttacks.is_camp_free(db, s, xy.x, xy.y):
		_title.text = "Kamp yeri"
		_description.text = "Ortak saldırının ordularının toplanacağı kare."
		_joint.show_pick(db, s, xy)
	elif site == null:
		_title.text = db.world.terrain_names.get(terrain, "Arazi")
		if Rivers.is_river(s, xy.x, xy.y):
			var penalty := String.num(db.world.river_crossing_penalty, 1).replace(".", ",").trim_suffix(",0")
			if Rivers.is_bridge(s, xy.x, xy.y):
				_title.text = "Köprü"
				_description.text = ("Nehrin üstündeki köprü. Buradan geçen ordular yavaşlamaz; köprüden dolanmak daha "
						+ "kısaysa ordular nehri buradan geçer.")
			else:
				_description.text = ("Akan nehir. Köprüsüz geçen her ordunun yoluna %s kare eklenir; ordular, daha "
						+ "kısaysa en yakın köprüden dolanır. Nehre köy kurulmaz.") % penalty
		elif Villages.is_free_tile(db, s, xy.x, xy.y):
			_description.text = "Boş arazi. Bir Göçmen gönderip buraya yeni köy kurabilirsin."
			_add_detail("Köy hakkı", "%d / %d kullanılıyor" % [Villages.used(db, s), Villages.slots(db, s)])
			var party := _settler_party(db, s)
			if not party.is_empty():
				_add_detail("Yol süresi", UiText.duration(March.army_seconds(db, s, party, xy.x, xy.y)))
			_button.visible = true
			_button.text = "Köy kur (Göçmen gönder)"
		else:
			_description.text = "Bu kareye köy kurulamaz."
	else:
		_title.text = UiText.site_name(db, site)
		if site.is_rival():
			_fill_rival(db, s, site)
		elif site.is_camp():
			var rules := World.rules_for(db, site)
			_description.text = "Eşkıyaların barındığı oba. Yağmalayınca ganimet kazanırsın; savunanları yeniden toplanır."
			_add_detail("Tehlike", "Seviye %d / %d" % [site.level, rules.level_max])
		elif Gold.is_vein(site):
			_description.text = ("Vahşi hayvanların koruduğu nadir altın damarı. Biriken altını yağmalanır; temizleyip "
					+ "kahramanla ilhak edersen hazinene sürekli altın akar.")
			_add_detail("Damar gücü", "Seviye %d" % site.level)
			_add_detail("Katkı", UiText.oasis_gain_text(db, site, s.speed))
		else:
			var rules := World.rules_for(db, site)
			var res_name := db.resources[site.resource].name
			_description.text = "Vahşi hayvanların koruduğu vaha. Temizleyip ilhak edersen %s üretimin artar." % res_name.to_lower()
			_add_detail("Vaha gücü", "Seviye %d / %d" % [site.level, rules.level_max])
			_add_detail("Katkı", UiText.oasis_gain_text(db, site, s.speed))
		if site.annexed:
			var bound := s.any_village_by_id(site.owner_village)
			if World.check_release(s, site) == World.RESULT_OK:
				_add_detail("Durum", "İlhak edildi, %s köyüne bağlı · hak %d / %d" % [s.village_by_id(World.owner_id(s, site)).name,
						World.annexed_count(s), World.annex_slots(db, s)])
				_button.visible = true
				_button.text = "Serbest bırak (hak boşalır)"
			else:
				_add_detail("Durum", "İlhak edildi%s" % (", %s köyüne bağlı" % bound.name if bound != null else ""))
		elif site.vassal:
			_button.visible = true
			_button.text = "Serbest bırak"
		else:
			_fill_intel(db, s, site)
			_send.visible = true
			_send.set_reinforce(false)
			_send.set_target(xy.x, xy.y)
			_send.refresh(db, s)
			# Vaha ilhakı kahramanla (Görkem'in kararı, 2026-12-11): savunanı kalmamış vahaya kahramanı gönder.
			if site.is_oasis() and not site.rival_owner.is_empty():
				var holder: MapSite = s.sites.get(site.rival_owner, null)
				_add_detail("Sahibi", "%s (bekçilerini yenip kahramanını gönderirsen senin olur)" % [
						holder.name if holder != null else "bir beylik"])
			if site.is_oasis():
				var place := "damar" if Gold.is_vein(site) else "vaha"
				_add_detail("İlhak", ("Kahramanı (%s) buraya gönder (tek başına ya da askerlerle): savaştan sonra "
						+ "burada hayvan kalmazsa ve kahraman sağsa %s köyüne ilhak edilir. Hak %d / %d.") % [
						s.hero_name, place, World.annexed_count(s), World.annex_slots(db, s)])
	_add_region_details(s, xy)
	_add_tile_reports(db, s, xy)

	var lines: PackedStringArray = []
	for move in Expeditions.moves_at(s, xy.x, xy.y):
		lines.append("%s yolda: %s kaldı" % [UiText.move_type_name(move.type), UiText.duration(move.end_time - GameClock.now())])
	_tile_moves.visible = not lines.is_empty()
	_tile_moves.text = "\n".join(lines)


## Başka bir oyuncunun köyü (çok oyunculu): herkese açık bilgi (oyuncu, nüfus).
## Bu kareye ait son raporlar (keşif, yağma, savunma; en yenisi üstte, en çok REPORTS_SHOWN): satıra tıklayınca
## Raporlar sayfası o raporla açılır (Görkem, 2026-12-15: "o yerden aldığımız raporlar güncel olarak gözüksün").
const REPORTS_SHOWN := 4


func _add_tile_reports(db: GameDb, s: GameStateData, xy: Vector2i) -> void:
	var found: Array[Dictionary] = []
	for report in s.reports:
		if report.has("x") and int(report["x"]) == xy.x and int(report.get("y", 0)) == xy.y \
				and str(report.get("kind", "")) != Expeditions.REPORT_ADVENTURE:
			found.append(report)
			if found.size() >= REPORTS_SHOWN:
				break
	if found.is_empty():
		return
	_add_detail("Raporlar", "%d rapor (en yenisi üstte)" % found.size())
	for report in found:
		var button := Button.new()
		button.theme_type_variation = &"GhostButton"
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		var good := bool(report.get("win", false))
		button.text = "%s · %s · %s" % [UiText.report_title(db, report).get_slice(":", 0),
				"zafer" if good else ("başarısız" if report.get("kind") != Expeditions.REPORT_DEFENSE else "yenilgi"),
				UiText.ago(float(report["time"]), GameClock.now())]
		button.tooltip_text = UiText.report_title(db, report)
		button.add_theme_color_override("font_color", Color("#2E8B57") if good else Color("#B0302A"))
		var report_id := int(report["id"])
		button.pressed.connect(func() -> void: EventBus.report_requested.emit(report_id))
		_details.add_child(Control.new())   # iki sütunlu tablo: sol hücre boş
		_details.add_child(button)


func _fill_other_village(db: GameDb, s: GameStateData, v: VillageState) -> void:
	var owner := s.owner_of(v)
	_title.text = v.name
	_description.text = "%s adlı oyuncunun %s." % [PlayerColors.display_name(owner),
			"başkenti" if v.capital else "köyü"]
	_add_detail("Oyuncu", PlayerColors.display_name(owner))
	_add_detail("Nüfus", UiText.number(Economy.village_population(db, v)))
	_add_detail("Köy sayısı", str(owner.villages.size()))
	var alliance := Alliances.of(s, owner.id)
	if alliance != null:
		_add_detail("Takım", "%s [%s]" % [alliance.name, alliance.tag])
	if Alliances.are_allied(s, s.player.id, owner.id):
		_add_detail("İlişki", "Takım arkadaşın: saldırı yok; destek birliği gönderebilirsin (orada kalır, köyü savunur, "
				+ "tahılını sen ödersin)")
		var mine := Support.find(v, s.player.id, s.village.id)
		if mine != null:
			_add_detail("Desteğin", UiText.troops_text(db, mine.troops))
		_send.visible = true
		_send.set_support(true)
		_send.set_target(v.x, v.y)
		_send.refresh(db, s)
		return
	var now := GameClock.now()
	if Pvp.is_protected(owner, now):
		_add_detail("Koruma", "%s sonra biter (yalnızca keşif)" % UiText.duration(owner.protected_until - now))
	if v.capital:
		_add_detail("Fetih", "Başkent fethedilemez")
	else:
		for report in s.reports:
			if report.has("conquest") and int(report.get("x", 0)) == v.x and int(report.get("y", 0)) == v.y \
					and str(report.get("site_kind", "")) == Pvp.SITE_KIND_PLAYER:
				_add_detail("Sadakat", "%d son saldırında (sonra saatte toparlanır)" % int(report["conquest"]["after"]))
				break
	_fill_player_intel(db, s, v)
	_joint.show_for_target(db, s, v)
	_send.visible = true
	_send.set_support(false)
	_send.set_target(v.x, v.y)
	_send.refresh(db, s)


## Ortak saldırının kampı (boş arazide): takımınki katılma kipinde, rakibinki saldırı kipinde "Birlik gönder".
func _fill_camp(db: GameDb, s: GameStateData, joint: JointAttack) -> void:
	var member := not joint.hidden and JointAttacks.is_member(s, joint, s.player.id)
	_title.text = "Ortak saldırı kampı" if member else "Rakip kampı"
	_description.text = ("Takımının orduları burada toplanıyor; açan \"Saldır\" deyince hepsi tek ordu olarak "
			+ "hedefe yürür.") if member else "Rakip takımın orduları burada toplanıyor."
	_joint.show_for_camp(db, s, joint)
	_send.visible = true
	if member:
		_send.set_join(true)
	else:
		_send.set_support(false)
	_send.set_target(joint.x, joint.y)
	_send.refresh(db, s)


## Başka oyuncunun köyü: son keşif raporundaki bilgi (birlikler, çalınabilir kaynaklar, savunma binaları).
func _fill_player_intel(db: GameDb, s: GameStateData, v: VillageState) -> void:
	_intel_title.visible = true
	_intel_text.visible = true
	var intel := {}
	for report in s.reports:
		if report.get("kind") == Expeditions.REPORT_SCOUT and str(report.get("site_kind", "")) == Pvp.SITE_KIND_PLAYER \
				and int(report.get("x", 0)) == v.x and int(report.get("y", 0)) == v.y:
			intel = report
			break
	if intel.is_empty():
		_intel_title.text = "SAVUNMA"
		_intel_text.text = "Bilinmiyor. Önce keşifçi gönder."
		_intel_text.theme_type_variation = &"MutedLabel"
		return
	_intel_title.text = "SON KEŞİF  ·  %s" % UiText.upper_tr(UiText.ago(float(intel["time"]), GameClock.now()))
	var troops := _as_troops(intel.get("defenders", {}))
	var lines: PackedStringArray = []
	lines.append("Savunanlar: %s" % UiText.troops_text(db, troops) if Combat.total(troops) > 0 else "Köyde birlik yoktu.")
	var buildings: Dictionary = intel.get("buildings", {})
	for building_id: String in buildings:
		if db.buildings.has(building_id):
			lines.append("%s: seviye %d" % [db.buildings[building_id].name, int(buildings[building_id])])
	if intel.get("hero_defends", false):
		lines.append("Kahraman köyü savunuyor.")
	lines.append("Çalınabilir kaynaklar:")
	_intel_text.text = "\n".join(lines)
	_intel_text.theme_type_variation = &""
	var stash: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		stash[res_id] = int(intel.get("stash", {}).get(res_id, 0))
	stash[Gold.ID] = int(intel.get("stash", {}).get(Gold.ID, 0))
	_intel_chips.visible = true
	_intel_chips.show_cost(db, stash)


## Karenin bölgesi ve tutanı (bölgeyi nüfusu en yüksek taraf tutar; Görkem, 2026-12-16); karede köy ya da beylik
## varsa orada biriken ZP ve günlük kazancı.
func _add_region_details(s: GameStateData, xy: Vector2i) -> void:
	var region := Victory.region_at(s, xy.x, xy.y)
	if region == null:
		return
	var who: Object = s.any_village_at(xy.x, xy.y)
	var site := s.site_at(xy.x, xy.y)
	if who == null and site != null and site.is_rival():
		who = site
	if who != null:
		var vp := (who as VillageState).vp if who is VillageState else (who as MapSite).vp
		var per_day := Victory.member_vp_per_day(s, who)
		_add_detail("Zafer Puanı", "%s biriken · %s%s" % [UiText.number(floori(vp)),
				"günde +%s" % UiText.decimal(per_day) if per_day > 0.0 else "bölgeyi tutmuyor",
				" (tur bitti)" if s.round_over else ""])
	var mine := Victory.side_of_player(s, s.player)
	var holder_text := "kimse (bölgede köy yok)"
	if not region.holder.is_empty():
		var holder_name := Victory.side_name(s, region.holder)
		if region.holder == mine:
			holder_name = "takımın" if mine.begins_with(Victory.SIDE_ALLIANCE) else "sen"
		holder_text = "%s · nüfus %s" % [holder_name, UiText.number(region.population)]
	if region.holder != mine:   # geride kalan oyuncu farkı görsün
		var sides: Dictionary = Victory.tally(GameState.db, s).get(region.id, {})
		if sides.has(mine):   # takımdaysa takımın bölgedeki toplamı (Görkem 2026-12-21: "seninki" yanıltıyordu)
			holder_text += " (%s %s)" % ["takımınınki" if mine.begins_with(Victory.SIDE_ALLIANCE) else "seninki",
					UiText.number(int(sides[mine]["population"]))]
	_add_detail("Bölge", "%s bölgesi · günde %s ZP · tutan: %s" % [region.name, UiText.decimal(region.vp_per_day),
			holder_text])


## Rakip beylik: güç, sur, büyüme, saldırı durumu, tabiiyet; tabi beylikte haraç ve isyan durumu.
func _fill_rival(db: GameDb, s: GameStateData, site: MapSite) -> void:
	if site.vassal:
		_description.text = "Sana tabi bir %s. Haraç öder, saldırmaz. Ordun onunkinden zayıf kalırsa isyan eder." \
				% UiText.rival_kind(db, site.civ)
		_add_detail("Güç", "Seviye %d / %d" % [site.level, db.rivals.max_level])
		_rival_site = site
		_rival_attack_value = _add_detail("Haraç", _rival_attack_text(db, s, site))
		_rival_power_value = _add_detail("İsyan", _rival_loyalty_text(db, s, site))
		_add_detail("Tabiiyet", "%d / %d hak" % [Rivals.vassal_count(s), Rivals.vassal_slots(db, s)])
		return
	_description.text = "Komşu bir %s." % UiText.rival_kind(db, site.civ) + " Zamanla güçlenir; yağmalayınca ganimet kazanırsın, kayıpları yavaş yavaş toparlanır. Savunmasını kırarsan (boş hakkın varsa) sana tabi olur. Ordunda Reis varsa tabi etmek yerine sadakatini düşürür; sadakat 0'a inince köyün olur."
	_add_detail("Medeniyet", "%s (%s birlikleriyle savunur)" % [Civilizations.name_of(db, site.civ),
			Civilizations.name_of(db, site.civ)])
	var root := RivalGrowth.root_of(s, site)
	if root != site:
		_add_detail("Bağlı", "%s (onun köyü)" % root.name)
	else:
		var domain := RivalGrowth.domain(s, site).size() - 1
		var oases := RivalGrowth.oases_of(s, site).size()
		if domain > 0 or oases > 0:
			_add_detail("Toprakları", "%d köy · %d vaha" % [domain, oases])
	_add_detail("Güç", "Seviye %d / %d" % [site.level, db.rivals.max_level])
	var wall_level := Siege.rival_wall_level(db, s, site, GameClock.now())
	var wall := Rivals.defense(db, site, wall_level)
	var wall_text := "+%d savunma, savunma +%%%d" % [roundi(wall.x), roundi((wall.y - 1.0) * 100.0)]
	if wall_level < site.level:
		wall_text += " · koçbaşıyla yıkık: seviye %d / %d, onarılıyor" % [wall_level, site.level]
	_add_detail("Sur", wall_text)
	if site.next_level_at > 0.0 and not site.vassal:
		_add_detail("Güçlenme", "%s sonra seviye %d" % [UiText.duration(maxf(0.0, site.next_level_at - GameClock.now())),
				site.level + 1])
	_rival_site = site
	_rival_attack_value = _add_detail("Saldırı", _rival_attack_text(db, s, site))
	# Akıl (RivalMind): köylerimizi ne zaman keşfetti, bize kin tutuyor mu.
	var now := GameClock.now()
	var last_look := -1.0
	for v in s.villages:
		var intel: Dictionary = site.scouted.get(str(v.id), {})
		if not intel.is_empty():
			last_look = maxf(last_look, float(intel["time"]))
	_add_detail("Keşif", "Köyünü %s keşfetti; savunmanı biliyor" % UiText.ago(last_look, now) if last_look > 0.0
			else "Köyünü henüz keşfetmedi (gözcülerin onunkileri durdurabilir)")
	var grudge := float(site.grudges.get(str(s.player.id), 0.0))
	if grudge > now:
		_add_detail("Kin", "Ona saldırdığın ya da onu keşfettiğin için %s boyunca önce seni hedefler"
				% UiText.duration(grudge - now))
	var slots := Rivals.vassal_slots(db, s)
	_add_detail("Tabiiyet", "%d / %d hak kullanılıyor" % [Rivals.vassal_count(s), slots] if slots > 0
			else "Hakkın yok (%s)" % UiText.vassal_slot_hint(db))
	_rival_conquest_value = _add_detail("Sadakat", _rival_conquest_text(db, s, site))
	_add_detail("Fetih", "Ordunda Reis varsa sadakat düşer, 0'da köyün olur (köy hakkı gerekmez)")


## Rakibin sadakati (canlı; toparlanma dahil).
static func _rival_conquest_text(db: GameDb, s: GameStateData, site: MapSite) -> String:
	var loyalty := Rivals.loyalty_at(db, s, site, GameClock.now())
	var text := "%d / %d" % [ceili(loyalty), roundi(db.rivals.loyalty_max)]
	if loyalty < db.rivals.loyalty_max:
		text += " · saatte +%s toparlanır" % UiText.decimal(db.rivals.loyalty_regen_per_hour * s.speed)
	return text


## Tabi beylikte isyan durumu: sıradaki kontrol ve iki tarafın ordu gücü.
static func _rival_loyalty_text(db: GameDb, s: GameStateData, site: MapSite) -> String:
	var mine := roundi(Rivals.player_power(db, s))
	var theirs := roundi(Rivals.site_power(db, site) * db.rivals.rebellion_power_ratio)
	var verdict := "isyan eder" if Rivals.is_restless(db, s, site) else "sadık kalır"
	return "Kontrol ~%s sonra: ordunun gücü %s, beyliğin %s → %s" % [
			UiText.duration(maxf(0.0, site.rebellion_check_at - GameClock.now())), UiText.number(mine),
			UiText.number(theirs), verdict]


## Rakibin köye saldırı durumu: yolda, sonraki deneme, seviye yetmiyor veya kapalı.
static func _rival_attack_text(db: GameDb, s: GameStateData, site: MapSite) -> String:
	if site.vassal:
		return "Her kaynaktan saatte %s" % UiText.number(roundi(db.rivals.tribute_per_level_hour * site.level * s.speed))
	for army in s.rival_attacks:
		if Rivals.site_of(s, army) == site:
			return "Ordusu köyüne yürüyor: %s kaldı" % UiText.duration(maxf(0.0, army.end_time - GameClock.now()))
	if not s.rival_attacks_enabled:
		return "Rakip saldırıları kapalı"
	if site.level < db.rivals.attack_min_level:
		return "Seviye %d olunca saldırmaya başlar" % db.rivals.attack_min_level
	return "Sıradaki deneme ~%s sonra" % UiText.duration(maxf(0.0, site.next_attack_at - GameClock.now()))


func _fill_intel(db: GameDb, s: GameStateData, site: MapSite) -> void:
	_intel_title.visible = true
	_intel_text.visible = true
	var intel := site.intel_of(s.player.id)
	if intel.is_empty():
		_intel_title.text = "SAVUNMA"
		_intel_text.text = "Bilinmiyor. Önce keşifçi gönder."
		_intel_text.theme_type_variation = &"MutedLabel"
		return
	_intel_title.text = "SON BİLGİ  ·  %s" % UiText.upper_tr(UiText.ago(float(intel["time"]), GameClock.now()))
	var troops := _as_troops(intel["troops"])
	_intel_text.text = "Savunanlar: %s" % UiText.troops_text(db, troops) if Combat.total(troops) > 0 \
			else "Savunmasız görünüyordu."
	_intel_text.theme_type_variation = &""
	var stash: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		stash[res_id] = int(intel["stash"].get(res_id, 0))
	stash[Gold.ID] = int(intel["stash"].get(Gold.ID, 0))
	_intel_chips.visible = true
	_intel_chips.show_cost(db, stash)


## Macera karesi: süre, tahmini tehlike ve kazanç, "Kahramanı gönder".
func _fill_adventure(db: GameDb, s: GameStateData, a: Adventure) -> void:
	var rules := db.hero.adventures
	var d := World.village_distance(s, a.x, a.y)
	_title.text = "Macera"
	_description.text = "Yalnızca kahraman gidebilir. Tehlikelidir; sağ dönerse deneyim ve kaynak kazanır."
	_add_detail("Kaybolma", "%s sonra" % UiText.duration(a.expires_at - GameClock.now()))
	_add_detail("Yol süresi", UiText.duration(March.army_seconds(db, s, {} as Dictionary[String, int],
			a.x, a.y, true)))
	_add_detail("Can kaybı", "%s–%s (kahramanda %s)" % [
			UiText.number(rules.health_base + rules.health_per_distance * d),
			UiText.number(rules.health_base + rules.health_random + rules.health_per_distance * d),
			UiText.number(ceilf(s.hero_health))])
	_add_detail("Kazanç", "+%s deneyim, rastgele bir kaynaktan +%s" % [
			UiText.number(rules.xp_base + rules.xp_per_distance * d),
			UiText.number(rules.reward_base + rules.reward_per_distance * d)])
	_button.visible = true
	_button.text = "%s maceraya gönder" % s.hero_name
	# Kahraman seferde veya ölüyken: sıraya koy (dönünce, yeterince iyileşince kendiliğinden gider).
	if Adventures._targeted(s, a.id):
		_add_detail("Kahraman", "%s bu maceraya gidiyor" % s.hero_name)
		_button.visible = false
	elif _adventure_queue_mode(s):
		var position := Adventures.queue_position(s, a.id)
		_add_detail("Kahraman", "ölü (dirilince gider)" if s.hero_dead else "seferde")
		if position > 0:
			_add_detail("Macera sırası", "%d. sırada" % position)
			_button.text = "Sıradan çıkar"
		else:
			_button.text = "%s dönünce yolla (sıraya ekle)" % s.hero_name
	if not s.adventure_queue.is_empty() and Adventures.queue_position(s, a.id) == 0:
		_add_detail("Sırada", "%d macera" % Adventures.queued(s).size())


## Kahraman şimdi gönderilemiyor (seferde veya ölü): macera düğmesi sıraya koyar.
static func _adventure_queue_mode(s: GameStateData) -> bool:
	return s.hero_dead or Hero.is_away(s)


static func _as_troops(src: Variant) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	if src is Dictionary:
		for k: Variant in src:
			result[str(k)] = int(src[k])
	return result


func _set_upgrade_button(level: int, can_grow: bool, not_built: bool) -> void:
	_cost_title.text = "MALİYET"
	_cost_title.visible = can_grow
	_chips.visible = can_grow
	_button.visible = can_grow
	if not_built:
		_button_default_text = "İnşa et  ·  Space"
	else:
		_button_default_text = "Seviye %d%s yükselt  ·  Space" % [level + 1, UiText.dative_suffix(level + 1)]
	_button.text = _button_default_text


## Valinin odak seçici (AutoBuild.focus): her mod bir düğme, altında seçilenin açıklaması.
func _build_focus_picker() -> void:
	_focus_box.add_theme_constant_override("separation", 4)
	_focus_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "VALİNİN ODAĞI"
	title.theme_type_variation = &"EyebrowLabel"
	_focus_box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus_box.add_child(row)
	if GameData.is_valid():
		var group := ButtonGroup.new()
		for mode: Dictionary in AutoBuild.focus_config(GameData.db).get("modes", []):
			var b := Button.new()
			b.text = str(mode["name"])
			b.tooltip_text = str(mode["description"])
			b.toggle_mode = true
			b.button_group = group
			b.theme_type_variation = &"TabButton"
			b.focus_mode = Control.FOCUS_NONE
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var id := str(mode["id"])
			b.pressed.connect(func() -> void: GameState.request_set_auto_focus(id))
			row.add_child(b)
			_focus_buttons[id] = b
	_focus_text.theme_type_variation = &"MutedLabel"
	_focus_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_focus_box.add_child(_focus_text)


## Vali bölümü (Merkez Konak): atanmadıysa açıklama + "Vali ata", atandıysa sıra bilgisi + "Görevden al".
func _fill_governor(db: GameDb, s: GameStateData) -> void:
	_governor_box.visible = true
	if Governor.is_appointed(s):
		_governor_text.text = ("Vali görevde. Kuyruk doluyken veya kaynak yetmezken yükseltmeler sıraya eklenir; "
				+ "kaynak yettiği an sırayla başlatılır. Her kuyrukta en fazla %d iş.") % Governor.plan_limit(db, s)
		_governor_button.text = "Valiyi görevden al"
		_governor_button.theme_type_variation = &"GhostButton"
		_auto_develop.visible = AutoBuild.allowed(s)
		if not AutoBuild.allowed(s):
			_governor_text.text += " Çevrimiçi oyunda ilk köyünde otomatik geliştirme yok; yeni köylerinde açabilirsin."
		_auto_develop.set_pressed_no_signal(s.village.auto_develop)
		_auto_develop.tooltip_text = ("Senin sıran hep önce gelir. Sıra boşken vali seçtiğin odağa göre kurar; "
				+ "Savunma ve Saldırı'da asker de eğitir, Saldırı'da yakındaki obaları ve vahaları yağmalar.")
		_focus_box.visible = AutoBuild.is_active(s) and not _focus_buttons.is_empty()
		var mode := AutoBuild.focus(db, s)
		for id: String in _focus_buttons:
			_focus_buttons[id].set_pressed_no_signal(id == mode)
		_focus_text.text = str(AutoBuild.focus_rules(db, mode).get("description", ""))
	else:
		_governor_text.text = ("Bir vali ata: sen yokken (ör. uyurken) köyünü senin belirlediğin sırayla "
				+ "geliştirir. Ücretsizdir.")
		_governor_button.text = "Vali ata"
		_governor_button.theme_type_variation = &""
		_auto_develop.visible = false
		_focus_box.visible = false


## Seçilen alan veya bina için valinin sıra işi.
func _plan_item() -> PlanItem:
	return PlanItem.for_field(int(_id)) if _kind == KIND_FIELD else PlanItem.for_building(_id)


## Seçilen hedefin hemen yükseltilmesine engel (Construction.FAIL_*; başlayabiliyorsa RESULT_OK).
func _block_code(db: GameDb, s: GameStateData) -> String:
	return Construction.check_field_upgrade(db, s, int(_id)) if _kind == KIND_FIELD \
			else Construction.check_building_upgrade(db, s, _id)


## Sıraya ekleme kipi: vali atanmış ve yükseltme hemen başlayamıyor (en yüksek seviye hariç).
func _in_plan_mode(db: GameDb, s: GameStateData) -> bool:
	return Governor.is_appointed(s) and _block_code(db, s) not in [
			Construction.RESULT_OK, Construction.FAIL_INVALID, Construction.FAIL_MAX_LEVEL]


## Maliyet ve süre hangi seviyeden hesaplanır: sıraya ekleme kipinde sıra bitince ulaşılacak seviye.
func _from_level(db: GameDb, s: GameStateData) -> int:
	var item := _plan_item()
	if _in_plan_mode(db, s):
		return Governor.projected_level(s, item.slot, item.building_id, item.field_index)
	return s.field_levels[int(_id)] if _kind == KIND_FIELD else s.building_level(_id)


## Bu hedef valinin sırasındaysa kaç kez ve hangi seviyeye kadar.
func _add_plan_detail(db: GameDb, s: GameStateData, level: int, from_level: int) -> void:
	if not Governor.is_appointed(s):
		return
	var item := _plan_item()
	var planned := 0
	for other in s.plan:
		if other.same_target(item.slot, item.building_id, item.field_index):
			planned += 1
	if planned > 0:
		var final_level := Governor.projected_level(s, item.slot, item.building_id, item.field_index)
		_add_detail("Valinin sırasında", "%d iş (→ seviye %d)" % [planned, final_level])


## Her simülasyon adımında ve adet değişince: maliyet, düğme durumu ve neden.
func _refresh_live() -> void:
	if _kind.is_empty() or not visible or not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var reason := ""
	var cost: Dictionary[String, int] = {}
	var population_gain := 0
	match _kind:
		KIND_BUILDING:
			reason = UiText.building_block_reason(db, s, _id)
			var from_level := _from_level(db, s)
			if from_level < db.buildings[_id].max_level:
				cost = Construction.building_cost_at(db, _id, from_level)
				population_gain = db.balance.population_gain(from_level + 1)
		KIND_FIELD:
			var index := int(_id)
			reason = UiText.field_block_reason(db, s, index)
			var from_level := _from_level(db, s)
			if from_level < db.fields.max_level:
				cost = Construction.field_cost_at(db, index, from_level)
				population_gain = db.balance.population_gain(from_level + 1)
				var oxen := Livestock.field_oxen_at(db, index, from_level)   # tarla öküz ister
				for animal: String in oxen:
					cost[animal] = oxen[animal]
		KIND_TILE:
			var xy := _tile_xy()
			var site := s.site_at(xy.x, xy.y)
			var own := s.village_at(xy.x, xy.y)
			if own != null:
				reason = ""
			elif site == null and Adventures.at(s, xy.x, xy.y) == null and _button.visible:
				var party := _settler_party(db, s)
				if party.is_empty():
					reason = "Köyde Göçmen yok. Göçmen, Konak'ı 10 olan köyde eğitilir."
				else:
					var settle := Expeditions.check_send(db, s, Expedition.TYPE_SETTLE, xy.x, xy.y, party)
					reason = "" if settle == Expeditions.RESULT_OK else UiText.send_failure(settle)
			elif Adventures.at(s, xy.x, xy.y) != null and _button.visible and _adventure_queue_mode(s):
				var queue_full := s.adventure_queue.size() >= db.hero.adventures.max_active
				reason = "Macera sırası dolu (en fazla %d)" % db.hero.adventures.max_active \
						if queue_full and not Adventures.is_queued(s, Adventures.at(s, xy.x, xy.y).id) else ""
			elif Adventures.at(s, xy.x, xy.y) != null and _button.visible:
				var send_result := Expeditions.check_send(db, s, Expedition.TYPE_ADVENTURE, xy.x, xy.y,
						{} as Dictionary[String, int], true)
				reason = "" if send_result == Expeditions.RESULT_OK else UiText.send_failure(send_result)
			elif site != null and site.vassal:
				reason = ""   # serbest bırakma her zaman yapılabilir
			elif site != null and _button.visible:
				var result := World.check_annex(db, s, site)
				reason = "" if result == World.RESULT_OK else UiText.annex_failure(db, s, result)
	if not cost.is_empty():
		var available := s.resources.duplicate()
		for animal in db.livestock.ids:
			available[animal] = float(Livestock.count(s, animal))
		_chips.show_cost(db, cost, available, population_gain)
	_button.disabled = not reason.is_empty()
	_button.text = _button_default_text if _kind != KIND_TILE else _button.text
	_reason.theme_type_variation = &"DangerLabel"
	if (_kind == KIND_BUILDING or _kind == KIND_FIELD) and _in_plan_mode(db, s):
		var item := _plan_item()
		var plan_code := Governor.check_add(db, s, item)
		if plan_code == Governor.RESULT_OK:
			_button.disabled = false
			_button.text = "Sıraya ekle → seviye %d  ·  Space" % (Governor.projected_level(
					s, item.slot, item.building_id, item.field_index) + 1)
			reason = "%s. Vali sıraya alır, sırası gelip kaynak yetince başlatır." % UiText.construction_failure(
					_block_code(db, s), item.slot)
			_reason.theme_type_variation = &"MutedLabel"
		else:
			_button.disabled = true
			reason = UiText.plan_failure(db, s, plan_code)
	_reason.text = reason
	_reason.visible = not reason.is_empty()
	for row in _training_rows:
		row.refresh_live(db, s)
	for row in _research_rows:
		row.refresh_live(db, s)
	if _trade.visible:
		_trade.refresh(db)
	if _caravan_send.visible:
		_caravan_send.refresh(db, s)
	if _ruler_box.visible:
		_ruler_box.refresh(db, s)
	if _blessing_box.visible:
		_blessing_box.refresh(db, s)
	if _workshop_box.visible:
		_workshop_box.refresh(db, s, _workshop_box.kind)
	if _slaughter_box.visible:
		_slaughter_box.refresh(db, s)
	if _raid_value != null:
		_raid_value.text = _raid_text(s)
	if _rival_attack_value != null and _rival_site != null:
		_rival_attack_value.text = _rival_attack_text(db, s, _rival_site)
	if _rival_conquest_value != null and _rival_site != null:
		_rival_conquest_value.text = _rival_conquest_text(db, s, _rival_site)
	if _rival_power_value != null and _rival_site != null:
		_rival_power_value.text = _rival_loyalty_text(db, s, _rival_site)
		_rival_power_value.theme_type_variation = &"DangerLabel" if Rivals.is_restless(db, s, _rival_site) else &""


static func _raid_text(s: GameStateData) -> String:
	if not s.raid_enabled:
		return "Baskınlar kapalı"
	if s.raid_march != null:
		return "Yolda: %s sonra varır (oba %s)" % [UiText.duration(maxf(0.0, s.raid_march.end_time - GameClock.now())),
				UiText.coord(s.raid_march.x, s.raid_march.y)]
	return "%s sonra" % UiText.duration(maxf(0.0, s.raid_next - GameClock.now()))


## İnşaat süresi satırı: yeşil (geliştirmelerle kısalmış süre); üstüne gelince normal süre ve kısaltanlar.
func _add_build_time(db: GameDb, s: GameStateData, seconds: float) -> void:
	var value := _add_detail("İnşaat süresi", UiText.duration(seconds))
	value.theme_type_variation = &"SuccessLabel"
	value.tooltip_text = UiText.build_time_tooltip(db, s, seconds)
	value.mouse_filter = Control.MOUSE_FILTER_PASS


func _add_detail(label_text: String, value_text: String) -> Label:
	var label := Label.new()
	label.text = label_text
	label.theme_type_variation = &"MutedLabel"
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var value := Label.new()
	value.text = value_text
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_child(label)
	_details.add_child(value)
	return value


## Kaydırma alanının yüksekliği: içeriğin boyu, ama en fazla panelin üstünden ekranın altına kadar.
func _fit_height() -> void:
	if not is_inside_tree():
		return
	var content := _scroll.get_child(0) as Control
	var available := get_viewport_rect().size.y - _scroll.global_position.y - BOTTOM_GAP
	_scroll.custom_minimum_size.y = clampf(content.get_combined_minimum_size().y, 0.0, maxf(available, 120.0))
