class_name WorkshopBox
extends VBoxContainer
## Tabakhane ("ZANAAT"), Aşhane ("MUTFAK") ve Medrese ("YAZIM": canlandırma parşömeni) panelindeki bölüm (bkz. Workshop): süren iş (ilerleme, İptal; bitmiş ama
## çanta dolu ise "Çantaya al"), tarifler (bedel çipleri, süre, düğme ya da neden). Durumu yalnızca okur,
## GameState.request_* ister. Yapı imza değişince yeniden kurulur; düğmeler, çipler ve ilerleme her yenilemede.

var kind := WorkshopJob.KIND_CRAFT
var _title := Label.new()
var _info := Label.new()
var _dynamic := VBoxContainer.new()
var _progress: ProgressBar = null
var _progress_label: Label = null
var _rows: Array[Dictionary] = []   # {slot?, tier?, food?, button, reason, chips}
var _signature := ""


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(HSeparator.new())
	_title.theme_type_variation = &"EyebrowLabel"
	add_child(_title)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.theme_type_variation = &"MutedLabel"
	add_child(_info)
	_dynamic.add_theme_constant_override("separation", 8)
	_dynamic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dynamic)


func refresh(db: GameDb, s: GameStateData, p_kind: String) -> void:
	kind = p_kind
	var job := Workshop.job_of(s, kind)
	var signature := "%d|%s|%d|%s|%s|%d" % [s.village.id, kind, Workshop.level(db, s, kind),
			job.target if job != null else "", str(job.done) if job != null else "", int(s.speed)]
	if signature != _signature:
		_signature = signature
		_rebuild(db, s)
	_refresh_live(db, s)


func _available(db: GameDb, s: GameStateData) -> Dictionary[String, float]:
	var available := s.resources.duplicate()
	available[Gold.ID] = s.gold
	for id in db.livestock.product_ids:
		available[id] = float(Livestock.product(s, id))
	return available


func _rebuild(db: GameDb, s: GameStateData) -> void:
	for child in _dynamic.get_children():
		_dynamic.remove_child(child)
		child.queue_free()
	_rows.clear()
	_progress = null
	_progress_label = null
	var crafting := kind == WorkshopJob.KIND_CRAFT
	var scribing := kind == WorkshopJob.KIND_SCRIBE
	_title.text = "YAZIM" if scribing else ("ZANAAT" if crafting else "MUTFAK")
	_info.text = ("Ağıl'da kesilen koyunların derisinden kahramana zırh, miğfer, kalkan, çanta ve ayakkabı yapılır; eşya çantaya gelir. "
			+ "Aynı anda tek iş, iptalde bedel iade edilir. Köyde deri: %d.") % Livestock.product(s, "deri") if crafting \
			else ("Etten yemek pişer; yemek çantaya gelir, kahraman yiyince canı iyileşir (Kahraman sayfasında \"Ye\"). "
			+ "Aynı anda tek iş. Köyde et: %d.") % Livestock.product(s, "et")
	if scribing:
		_info.text = ("Müderrisler parşömen yazar: %s kahraman ölünce anında ve bedelsiz diriltir, %s kahramanın "
				+ "puanlarını sıfırlar; her biri çantada tek yer tutar. Aynı anda tek iş, iptalde bedel iade edilir. "
				+ "Çantada: %d / %d.") % [db.hero.items.revive_name, db.hero.items.reset_name, s.hero_revives, s.hero_resets]
	var job := Workshop.job_of(s, kind)
	if job != null:
		_progress_label = Label.new()
		_progress_label.theme_type_variation = &"ValueLabel"
		_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_dynamic.add_child(_progress_label)
		_progress = ProgressBar.new()
		_progress.show_percentage = false
		_progress.custom_minimum_size = Vector2(0, 10)
		_dynamic.add_child(_progress)
		var action := Button.new()
		action.focus_mode = Control.FOCUS_NONE
		action.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		var k := kind
		if job.done:
			action.text = "Çantaya al"
			action.pressed.connect(func() -> void: GameState.request_collect_workshop(k))
		else:
			action.text = "İptal (bedel iade edilir)"
			action.theme_type_variation = &"GhostButton"
			action.pressed.connect(func() -> void: GameState.request_cancel_workshop(k))
		_dynamic.add_child(action)
	if scribing:
		for target: String in [Workshop.SCRIBE_TARGET, Workshop.SCRIBE_RESET]:
			if not Workshop.scribe_enabled(db, target):
				continue
			_dynamic.add_child(HSeparator.new())
			var head := Label.new()
			head.text = "%s · %s %d" % [Workshop.scribe_name(db, target), Workshop.building(db, kind).name,
					Workshop.scribe_level(db, target)]
			head.theme_type_variation = &"ValueLabel" if Workshop.level(db, s, kind) >= Workshop.scribe_level(db, target) \
					else &"MutedLabel"
			_dynamic.add_child(head)
			if Workshop.level(db, s, kind) >= Workshop.scribe_level(db, target):
				var chips := CostChips.new()
				chips.show_cost(db, Workshop.scribe_cost(db, target), _available(db, s))
				_dynamic.add_child(chips)
				_add_row(db, "", "", {"scribe": target, "chips": chips})
	elif crafting:
		for tier in Workshop.tier_count(db):
			_dynamic.add_child(HSeparator.new())
			var need := Workshop.tier_level(db, tier)
			var head := Label.new()
			head.text = "%s · %s %d" % [str(db.hero.items.tiers[tier]["name"]), Workshop.building(db, kind).name, need]
			head.theme_type_variation = &"ValueLabel" if Workshop.level(db, s, kind) >= need else &"MutedLabel"
			_dynamic.add_child(head)
			if Workshop.level(db, s, kind) < need:
				continue
			var chips := CostChips.new()
			chips.show_cost(db, Workshop.craft_cost(db, tier), _available(db, s))
			_dynamic.add_child(chips)
			for slot in db.livestock.craft_slots:
				_add_row(db, Workshop.craft_item(db, slot, tier), "%s · %s" % [UiText.item_name(db,
						Workshop.craft_item(db, slot, tier)), UiText.item_effects_text(db, Workshop.craft_item(db, slot,
						tier))], {"slot": slot, "tier": tier, "chips": chips})
	else:
		for food_id in db.livestock.food_ids:
			_dynamic.add_child(HSeparator.new())
			var f: Dictionary = db.livestock.foods[food_id]
			var head := Label.new()
			head.text = "%s · +%d can · %s %d" % [str(f["name"]), roundi(float(f["heal"])), Workshop.building(db, kind).name,
					int(f["level"])]
			head.theme_type_variation = &"ValueLabel" if Workshop.level(db, s, kind) >= int(f["level"]) else &"MutedLabel"
			_dynamic.add_child(head)
			if Workshop.level(db, s, kind) < int(f["level"]):
				continue
			var chips := CostChips.new()
			chips.show_cost(db, Workshop.cook_cost(db, food_id), _available(db, s))
			_dynamic.add_child(chips)
			_add_row(db, "", "", {"food": food_id, "chips": chips})


func _add_row(_db: GameDb, _target: String, text: String, data: Dictionary) -> void:
	if not text.is_empty():
		var label := Label.new()
		label.text = text
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_dynamic.add_child(label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS   # panel sık yenilenir: basınca tetiklensin
	if data.has("scribe"):
		var target: String = data["scribe"]
		button.pressed.connect(func() -> void: GameState.request_scribe_revive(target))
	elif data.has("food"):
		var food: String = data["food"]
		button.pressed.connect(func() -> void: GameState.request_cook(food))
	else:
		var slot: String = data["slot"]
		var tier: int = data["tier"]
		button.pressed.connect(func() -> void: GameState.request_craft(slot, tier))
	row.add_child(button)
	var reason := Label.new()
	reason.theme_type_variation = &"MutedLabel"
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(reason)
	_dynamic.add_child(row)
	data["button"] = button
	data["reason"] = reason
	_rows.append(data)


func _refresh_live(db: GameDb, s: GameStateData) -> void:
	var job := Workshop.job_of(s, kind)
	if job != null and _progress != null:
		var now := GameClock.now()
		_progress.value = job.progress(now) * 100.0
		var what := UiText.item_name(db, job.target) if kind == WorkshopJob.KIND_CRAFT \
				else str(db.livestock.foods.get(job.target, {}).get("name", job.target))
		var verb := "Yapılıyor" if kind == WorkshopJob.KIND_CRAFT else "Pişiyor"
		if kind == WorkshopJob.KIND_SCRIBE:
			what = Workshop.scribe_name(db, job.target)
			verb = "Yazılıyor"
		_progress_label.text = ("Hazır: %s · çanta dolu, yer açınca al" % what) if job.done \
				else "%s: %s · %s kaldı" % [verb, what, UiText.duration(maxf(0.0, job.end_time - now))]
	var available := _available(db, s)
	for row in _rows:
		var code: String
		var duration: float
		if row.has("scribe"):
			code = Workshop.check_scribe(db, s, str(row["scribe"]))
			duration = Workshop.scribe_time(db, s, str(row["scribe"]))
			(row["chips"] as CostChips).show_cost(db, Workshop.scribe_cost(db, str(row["scribe"])), available)
		elif row.has("food"):
			code = Workshop.check_cook(db, s, str(row["food"]))
			duration = Workshop.cook_time(db, s, str(row["food"]))
			(row["chips"] as CostChips).show_cost(db, Workshop.cook_cost(db, str(row["food"])), available)
		else:
			code = Workshop.check_craft(db, s, str(row["slot"]), int(row["tier"]))
			duration = Workshop.craft_time(db, s, int(row["tier"]))
			(row["chips"] as CostChips).show_cost(db, Workshop.craft_cost(db, int(row["tier"])), available)
		var button: Button = row["button"]
		button.disabled = code != Workshop.RESULT_OK
		button.text = "%s · %s" % ["Yaz" if row.has("scribe") else ("Pişir" if row.has("food") else "Yap"),
				UiText.duration(duration)]
		(row["reason"] as Label).text = "" if code == Workshop.RESULT_OK else UiText.workshop_failure(db, code)
