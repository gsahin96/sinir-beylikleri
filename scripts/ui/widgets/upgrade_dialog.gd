class_name UpgradeDialog
extends CanvasLayer
## + basma ekranı (Görkem'in isteği, 2026-12-15; kurallar HeroItems.upgrade): ortadaki bölmede eşya ve parşömen
## yuvası. Eşya Kahraman sekmesinde seçilenle gelir; parşömen yuvaya tıklanarak ya da bölmenin altındaki parşömen
## yığınlarından sürüklenerek konur (yuvadan yığınlara geri sürüklenince çıkar). "Geliştir"e basılınca sonuç
## hemen hesaplanır (GameState.request_upgrade_item), sonra canlandırma: bölmenin üst ve alt kapakları kapanır, bir
## süre ortadaki ince çizgi titrer; çizgi kızıl yanarsa eşya yanmıştır, parıltılı beyaz parlarsa yükselmiştir.
## Kapaklar açılınca sonuç görünür. Esc veya "Kapat" kapatır (canlandırma sürerken kapanmaz).

const LAYER := 15
const PANEL_WIDTH := 600
const CHAMBER_SIZE := Vector2(440, 230)
const TILE_SIZE := 118
## Canlandırma süreleri (sn).
const CLOSE_TIME := 0.32
const SUSPENSE_TIME := 1.25
## Sonuç: ince çizgi yanar, üzerinde parıltı sağa sola kayar (Görkem'in tarifi, 2026-12-15).
const REVEAL_TIME := 1.8
const GLINT_PASS := 0.42
const GLINT_SIZE := Vector2(150, 30)
const OPEN_TIME := 0.4
const SEAM_RED := Color(1.0, 0.18, 0.12)
const SEAM_WHITE := Color(1.0, 0.97, 0.9)
const SEAM_IDLE := Color(1.0, 0.72, 0.3)

## Seçilen eşya: index ≥ 0 çantada, değilse slot yuvasında.
var _index := -1
var _slot := ""
## Birleştirme kipi (Görkem, 2026-12-15): birleştirilen eşya (boş = + basma kipi) ve sonucu (başarıdan sonra).
var _merge_item := ""
var _merge_result := ""
## Yuvaya konan parşömenin derecesi (-1 = yok). Tıklamak en yüksek dereceyi koyar, sonra bir alt dereceye geçer.
var _scroll_tier := -1
var _busy := false
var _burned := false

var _chamber := Control.new()
var _item_tile := ItemTile.new()
var _scroll_tile := ItemTile.new()
var _plus_sign := Label.new()
var _burned_label := Label.new()
var _top := _Shutter.new()
var _bottom := _Shutter.new()
var _seam_glow := TextureRect.new()
var _seam_core := ColorRect.new()
var _glint := TextureRect.new()
var _sparks := CPUParticles2D.new()
var _ash := CPUParticles2D.new()
var _title := Label.new()
var _scrolls_label := Label.new()
## Parşömen yığınları (derece başına bir kutu): tıkla ya da sürükle → yuvaya.
var _stacks_row := HBoxContainer.new()
const STACK_SIZE := 64
var _info := RichTextLabel.new()
var _upgrade := Button.new()
var _close := Button.new()
var _suspense: Tween


## Canlandırma sürüyor mu (sürerken Kahraman sekmesi yenilenmez: sonuç önceden görünmesin).
func is_busy() -> bool:
	return _busy


## `index` ≥ 0: çantadaki eşya; değilse `slot` yuvasındaki takılı eşya.
func open(index: int, slot: String, scroll_tier: int = -1) -> void:
	_set_mode("")
	_index = index
	_slot = slot
	_scroll_tier = scroll_tier
	_burned = false
	_burned_label.hide()
	_item_tile.modulate = Color.WHITE
	visible = true
	_refresh()


## Birleştirme kipi: çantadaki aynı eşyadan merge_count tanesi bir üst dereceye (HeroItems.combine); aynı kapaklar ve
## çizgi, yanarsa hepsi gider.
func open_merge(item_id: String) -> void:
	_set_mode(item_id)
	_merge_result = ""
	_burned = false
	_burned_label.hide()
	_item_tile.modulate = Color.WHITE
	visible = true
	_refresh()


func _set_mode(merge_item: String) -> void:
	_merge_item = merge_item
	var merging := not merge_item.is_empty()
	_title.text = "EŞYA BİRLEŞTİRME" if merging else "EŞYA BASMA"
	_plus_sign.text = "→" if merging else "+"
	_upgrade.text = "Birleştir" if merging else "Geliştir"
	_item_tile.set_caption("Eşyalar" if merging else "Eşya")
	_scroll_tile.set_caption("Sonuç" if merging else "Parşömen")
	_scroll_tile.modulate = Color.WHITE


func _ready() -> void:
	layer = LAYER
	visible = false
	_build()
	EventBus.hero_changed.connect(func() -> void:
		if visible and not _busy:
			_refresh())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		if not _busy:
			visible = false


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"CardPanel"
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	_title.text = "EŞYA BASMA"
	_title.theme_type_variation = &"TitleLabel"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_scrolls_label.theme_type_variation = &"MutedLabel"
	_scrolls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scrolls_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scrolls_label.custom_minimum_size = Vector2(PANEL_WIDTH - 40, 0)
	box.add_child(_scrolls_label)

	# Bölme: koyu zemin, eşya ve parşömen yuvası, üstünde kapaklar ve ortadaki çizgi.
	var chamber_holder := CenterContainer.new()
	box.add_child(chamber_holder)
	_stacks_row.add_theme_constant_override("separation", 10)
	_stacks_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_stacks_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chamber.custom_minimum_size = CHAMBER_SIZE
	_chamber.clip_contents = true
	_chamber.mouse_filter = Control.MOUSE_FILTER_PASS
	chamber_holder.add_child(_chamber)
	var floor_rect := ColorRect.new()
	floor_rect.color = Color("#1C140E")
	floor_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chamber.add_child(floor_rect)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chamber.add_child(row)
	_item_tile.setup(TILE_SIZE, "Eşya")
	_item_tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_item_tile)
	_plus_sign.text = "+"
	_plus_sign.add_theme_font_size_override("font_size", 44)
	_plus_sign.add_theme_color_override("font_color", Color("#E9C46A"))
	_plus_sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_plus_sign)
	_scroll_tile.setup(TILE_SIZE, "Parşömen")
	_scroll_tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_scroll_tile.pressed.connect(_toggle_scroll)
	_scroll_tile.click_on_release = true
	_scroll_tile.drag_source = func() -> Dictionary:
		return {"kind": "scroll_out"} if _scroll_tier >= 0 and _merge_item.is_empty() and not _busy else {}
	_scroll_tile.drop_check = func(data: Dictionary) -> bool:
		return data.get("kind") == "scroll" and _merge_item.is_empty() and not _busy and not _burned
	_scroll_tile.drop_action = func(data: Dictionary) -> void:
		_put_scroll(int(data["tier"]))
	row.add_child(_scroll_tile)
	_burned_label.text = "YANDI"
	_burned_label.add_theme_font_size_override("font_size", 40)
	_burned_label.add_theme_color_override("font_color", SEAM_RED)
	_burned_label.add_theme_color_override("font_outline_color", Color("#1C140E"))
	_burned_label.add_theme_constant_override("outline_size", 8)
	_burned_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_burned_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_burned_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_burned_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_burned_label.hide()
	_chamber.add_child(_burned_label)

	for p: CPUParticles2D in [_sparks, _ash]:
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.85
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(CHAMBER_SIZE.x * 0.45, 4)
		p.position = CHAMBER_SIZE / 2.0
		p.texture = _dot_texture()
		_chamber.add_child(p)
	_sparks.amount = 70
	_sparks.lifetime = 1.0
	_sparks.direction = Vector2(0, -1)
	_sparks.spread = 180.0
	_sparks.gravity = Vector2(0, 60)
	_sparks.initial_velocity_min = 60.0
	_sparks.initial_velocity_max = 220.0
	_sparks.scale_amount_min = 0.25
	_sparks.scale_amount_max = 0.7
	_sparks.color_ramp = _ramp(Color(1, 1, 1, 1), Color(1.0, 0.92, 0.6, 0.0))
	_ash.amount = 40
	_ash.lifetime = 1.4
	_ash.direction = Vector2(0, -1)
	_ash.spread = 70.0
	_ash.gravity = Vector2(0, -30)
	_ash.initial_velocity_min = 20.0
	_ash.initial_velocity_max = 70.0
	_ash.scale_amount_min = 0.3
	_ash.scale_amount_max = 0.8
	_ash.color_ramp = _ramp(Color(1.0, 0.35, 0.15, 1.0), Color(0.25, 0.22, 0.2, 0.0))

	for shutter: _Shutter in [_top, _bottom]:
		shutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shutter.size = Vector2(CHAMBER_SIZE.x, CHAMBER_SIZE.y / 2.0)
		_chamber.add_child(shutter)
	_top.seam_at_bottom = true
	_bottom.seam_at_bottom = false
	_place_shutters(0.0)

	# Ortadaki çizgi: yumuşak parıltı (toplamalı) ve ince öz.
	var glow_tex := GradientTexture2D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	glow_tex.gradient = g
	glow_tex.fill_from = Vector2(0.5, 0.0)
	glow_tex.fill_to = Vector2(0.5, 1.0)
	glow_tex.width = 8
	glow_tex.height = 64
	_seam_glow.texture = glow_tex
	_seam_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_seam_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_seam_glow.material = add
	_seam_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seam_glow.size = Vector2(CHAMBER_SIZE.x, 30)
	_seam_glow.position = Vector2(0, CHAMBER_SIZE.y / 2.0 - 15)
	_chamber.add_child(_seam_glow)
	_seam_core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seam_core.size = Vector2(CHAMBER_SIZE.x, 2)
	_seam_core.position = Vector2(0, CHAMBER_SIZE.y / 2.0 - 1.0)
	_chamber.add_child(_seam_core)
	# Çizginin üstünde sağa sola kayan parıltı: yatay elips, ortası beyaz (toplamalı).
	var glint_tex := GradientTexture2D.new()
	var gg := Gradient.new()
	gg.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	gg.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	glint_tex.gradient = gg
	glint_tex.fill = GradientTexture2D.FILL_RADIAL
	glint_tex.fill_from = Vector2(0.5, 0.5)
	glint_tex.fill_to = Vector2(1.0, 0.5)
	glint_tex.width = 128
	glint_tex.height = 32
	_glint.texture = glint_tex
	_glint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glint.stretch_mode = TextureRect.STRETCH_SCALE
	_glint.material = add
	_glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glint.size = GLINT_SIZE
	_glint.position = Vector2(0, CHAMBER_SIZE.y / 2.0 - GLINT_SIZE.y / 2.0)
	_glint.hide()
	_chamber.add_child(_glint)
	_set_seam(SEAM_IDLE, 0.0)
	_chamber.move_child(_sparks, -1)
	_chamber.move_child(_ash, -1)

	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.scroll_active = false
	_info.custom_minimum_size = Vector2(PANEL_WIDTH - 40, 84)   # sabit: sonuçta pencere zıplamasın
	_info.add_theme_color_override("default_color", Color("#3A2A1E"))
	_info.add_theme_font_size_override("normal_font_size", 17)
	_info.add_theme_font_size_override("bold_font_size", 18)
	box.add_child(_stacks_row)
	box.add_child(_info)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	_upgrade.text = "Geliştir"
	_upgrade.theme_type_variation = &"AccentButton"
	_upgrade.custom_minimum_size = Vector2(180, 44)
	_upgrade.focus_mode = Control.FOCUS_NONE
	_upgrade.pressed.connect(_on_upgrade)
	buttons.add_child(_upgrade)
	_close.text = "Kapat"
	_close.theme_type_variation = &"GhostButton"
	_close.custom_minimum_size = Vector2(120, 44)
	_close.focus_mode = Control.FOCUS_NONE
	_close.pressed.connect(func() -> void:
		if not _busy:
			visible = false)
	buttons.add_child(_close)


func _current_item() -> String:
	var s := GameState.data
	if _index >= 0:
		return s.hero_items[_index] if _index < s.hero_items.size() else ""
	return HeroItems.equipped(s, _slot)


## Yığından yuvaya parşömen koyar (tıklama ya da bırakma).
func _put_scroll(tier: int) -> void:
	if _busy or _burned or not _merge_item.is_empty() or HeroItems.scroll_count(GameState.data, tier) <= 0:
		return
	_scroll_tier = tier
	EventBus.sound_requested.emit("select")
	_refresh()


## Parşömen yığınları: sahip olunan her derece için bir kutu (sayısıyla); yuvadaki derece seçili görünür.
func _refresh_stacks(db: GameDb, s: GameStateData) -> void:
	var tiers := HeroItems.scroll_tiers_owned(s) if _merge_item.is_empty() and not _burned else [] as Array[int]
	while _stacks_row.get_child_count() < tiers.size():
		var tile := ItemTile.new()
		tile.setup(STACK_SIZE)
		var k := _stacks_row.get_child_count()
		tile.pressed.connect(func() -> void:
			var owned := HeroItems.scroll_tiers_owned(GameState.data)
			if k < owned.size():
				_put_scroll(owned[k]))
		tile.drag_source = func() -> Dictionary:
			var owned := HeroItems.scroll_tiers_owned(GameState.data)
			return {"kind": "scroll", "tier": owned[k]} if k < owned.size() and not _busy else {}
		tile.drop_check = func(data: Dictionary) -> bool: return data.get("kind") == "scroll_out"
		tile.drop_action = func(_data: Dictionary) -> void:
			_scroll_tier = -1
			_refresh()
		_stacks_row.add_child(tile)
	for k in _stacks_row.get_child_count():
		var tile := _stacks_row.get_child(k) as ItemTile
		tile.visible = k < tiers.size()
		if tile.visible:
			tile.show_scroll(db, tiers[k], HeroItems.scroll_count(s, tiers[k]), tiers[k] == _scroll_tier)
	_stacks_row.visible = not tiers.is_empty()


func _toggle_scroll() -> void:
	if _busy or _burned or not _merge_item.is_empty():
		return
	var owned := HeroItems.scroll_tiers_owned(GameState.data)
	if owned.is_empty():
		EventBus.notification_posted.emit(UiText.item_failure(HeroItems.FAIL_NO_SCROLL), "error")
		return
	# Boş → en yüksek derece → bir alttaki … → en düşük → boş.
	var next := -1
	for i in range(owned.size() - 1, -1, -1):
		if _scroll_tier < 0 or owned[i] < _scroll_tier:
			next = owned[i]
			break
	_scroll_tier = next
	EventBus.sound_requested.emit("select")
	_refresh()


func _refresh() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	if not _merge_item.is_empty():
		_refresh_merge(db, s)
		return
	var item_id := "" if _burned else _current_item()
	if HeroItems.scroll_count(s, _scroll_tier) <= 0:
		_scroll_tier = -1
	_item_tile.show_item(db, item_id, "" if _index >= 0 else _slot, false)
	_scroll_tile.show_item(db, "", "", false)
	if _scroll_tier >= 0:
		_scroll_tile.show_scroll(db, _scroll_tier, HeroItems.scroll_count(s, _scroll_tier), true)
	else:
		_scroll_tile.show_icon(Icons.texture(db, "item_scroll", 96), false)
	var stacks := PackedStringArray()
	for tier in HeroItems.scroll_tiers_owned(s):
		stacks.append("%s × %d" % [db.hero.items.tiers[tier]["name"], HeroItems.scroll_count(s, tier)])
	_scrolls_label.text = ("%s: %s" % [db.hero.items.scroll_name, " · ".join(stacks)] if not stacks.is_empty()
			else "%s yok" % db.hero.items.scroll_name) + (
			"  ·  aşağıdan sürükle ya da tıkla" if not stacks.is_empty() and not _burned else "")
	_refresh_stacks(db, s)
	var lines := PackedStringArray()
	var reason := ""
	if _burned:
		lines.append("[center][color=#%s][b]Eşya yandı.[/b][/color] Parşömen de harcandı.[/center]" % SEAM_RED.darkened(0.2).to_html(false))
		reason = "Eşya yok"
	elif item_id.is_empty():
		lines.append("[center]Eşya yok.[/center]")
		reason = "Eşya yok"
	else:
		var plus := HeroItems.plus_of(item_id)
		var max_plus := db.hero.items.max_plus()
		if plus >= max_plus:
			lines.append("[center]%s en yüksek artıda (+%d).[/center]" % [UiText.item_bbcode(db, item_id), max_plus])
			reason = UiText.item_failure(HeroItems.FAIL_MAX_PLUS)
		else:
			var next := HeroItems.with_plus(item_id, plus + 1)
			var shown_tier := _scroll_tier
			if shown_tier < 0:
				var owned := HeroItems.scroll_tiers_owned(s)
				shown_tier = owned[owned.size() - 1] if not owned.is_empty() else 0
			var chance := HeroItems.upgrade_chance(db, item_id, shown_tier)
			lines.append("[center]%s  →  [b]+%d[/b][/center]" % [UiText.item_bbcode(db, item_id), plus + 1])
			lines.append("[center]%s  →  [color=#2E8B57]%s[/color][/center]" % [UiText.item_effects_text(db, item_id),
					UiText.item_effects_text(db, next)])
			var chance_text := "[center]Başarı olasılığı: [b]%%%s[/b]  ·  " % UiText.percent(chance)
			if chance >= 1.0:
				chance_text += "[color=#2E8B57]güvenli basma: eşya yanmaz[/color][/center]"
			else:
				chance_text += "[color=#B0302A][b]başarısızlıkta eşya yanar![/b][/color][/center]"
			lines.append(chance_text)
			if _index < 0 and Hero.is_away(s):
				reason = UiText.item_failure(HeroItems.FAIL_AWAY)
			elif HeroItems.total_scrolls(s) <= 0:
				reason = UiText.item_failure(HeroItems.FAIL_NO_SCROLL)
			elif _scroll_tier < 0:
				reason = "Önce parşömeni yuvaya koy"
	_info.text = "\n".join(lines)
	_upgrade.disabled = _busy or not reason.is_empty()
	_upgrade.tooltip_text = reason
	_close.disabled = _busy


## Birleştirme kipinin görünümü: soldaki kutuda eşya ve çantadaki sayısı, sağda sonuç (önizleme soluk).
func _refresh_merge(db: GameDb, s: GameStateData) -> void:
	var need := db.hero.items.merge_count
	var count := HeroItems.bag_count(s, _merge_item)
	var target := HeroItems.combine_result(db, s, _merge_item)
	if target.is_empty():
		target = HeroItems.combine_target(db, _merge_item)
	_refresh_stacks(db, s)
	_item_tile.show_item(db, "" if _burned else _merge_item, "", false)
	if not _burned:
		_item_tile.set_badge("×%d" % count)
	var shown := _merge_result if not _merge_result.is_empty() else target
	_scroll_tile.show_item(db, shown, "", false)
	_scroll_tile.modulate = Color.WHITE if not _merge_result.is_empty() else Color(1, 1, 1, 0.45)
	_scrolls_label.text = "Çantada %d / %d %s" % [count, need, UiText.item_short_name(db, _merge_item)]
	var lines := PackedStringArray()
	var reason := ""
	if _burned:
		lines.append("[center][color=#%s][b]Eşyalar yandı.[/b][/color][/center]" % SEAM_RED.darkened(0.2).to_html(false))
		reason = "Eşya yok"
	elif target.is_empty():
		lines.append("[center]Bu eşya birleşmez (en üst nadirlikte).[/center]")
		reason = "Birleşmez"
	else:
		var burn := HeroItems.combine_burn(db, _merge_item)
		lines.append("[center]%d × %s  →  %s[/center]" % [need, UiText.item_bbcode(db, HeroItems.base_id(_merge_item)),
				UiText.item_bbcode(db, target)])
		if HeroItems.plus_of(target) > 0:
			lines.append("[center][color=#8A6A1E]Artısı ne olursa olsun birleşir; en yüksek artı (+%d) kalır.[/color][/center]"
					% HeroItems.plus_of(target))
		lines.append("[center][color=#2E8B57]%s[/color][/center]" % UiText.item_effects_text(db, target))
		lines.append("[center]Yanma olasılığı: [b]%%%s[/b]  ·  [color=#B0302A][b]yanarsa %d eşya da yok olur![/b][/color][/center]" % [
				UiText.percent(burn), need])
		if count < need:
			reason = "Çantada %d tane gerekir" % need
	_info.text = "\n".join(lines)
	_upgrade.disabled = _busy or not reason.is_empty()
	_upgrade.tooltip_text = reason
	_close.disabled = _busy


func _on_merge() -> void:
	var item_id := _merge_item
	_busy = true
	var result := GameState.request_combine_items(item_id)
	if not result.get("ok", false):
		_busy = false
		return
	_upgrade.disabled = true
	_close.disabled = true
	await _play(bool(result["success"]), -2)
	var db := GameState.db
	var need := db.hero.items.merge_count
	if result["success"]:
		_merge_result = str(result["result"])
		EventBus.notification_posted.emit("%d %s birleşti → %s" % [need, UiText.item_short_name(db, item_id),
				UiText.item_name(db, _merge_result)], "success")
	else:
		_burned = true
		EventBus.notification_posted.emit("%d %s yandı" % [need, UiText.item_short_name(db, item_id)], "error")
	_busy = false
	EventBus.hero_changed.emit()
	_refresh()


func _on_upgrade() -> void:
	if _busy:
		return
	if not _merge_item.is_empty():
		_on_merge()
		return
	var before := _current_item()
	_busy = true   # sonuç canlandırma bitmeden görünmesin (Kahraman sekmesi de yenilenmez)
	var used_tier := _scroll_tier
	var result := GameState.request_upgrade_item(_index, _slot, _scroll_tier)
	if not result.get("ok", false):
		_busy = false
		return
	_scroll_tier = -1
	_upgrade.disabled = true
	_close.disabled = true
	await _play(bool(result["success"]), used_tier)
	var db := GameState.db
	if result["success"]:
		EventBus.notification_posted.emit("%s → %s" % [UiText.item_name(db, before),
				UiText.item_short_name(db, str(result["result"]))], "success")
	else:
		_burned = true
		EventBus.notification_posted.emit("%s yandı" % UiText.item_name(db, before), "error")
	_busy = false
	EventBus.hero_changed.emit()
	_refresh()


## Kapaklar kapanır, çizgi titrer, sonuç rengiyle parlar, kapaklar açılır.
func _play(success: bool, used_tier: int) -> void:
	var merging := used_tier < -1   # birleştirme kipi
	if not merging:
		_scroll_tile.show_scroll(GameState.db, used_tier, 0, true)
	EventBus.sound_requested.emit("build_start")
	var close := create_tween()
	close.tween_method(_place_shutters, 0.0, 1.0, CLOSE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await close.finished
	EventBus.sound_requested.emit("click")
	_shake(6.0)
	# Bekleyiş: çizgi sönük kehribar, titrer.
	_suspense = create_tween().set_loops()
	_suspense.tween_method(func(a: float) -> void: _set_seam(SEAM_IDLE, a), 0.15, 0.55, 0.16)
	_suspense.tween_method(func(a: float) -> void: _set_seam(SEAM_IDLE, a), 0.55, 0.12, 0.2)
	await get_tree().create_timer(SUSPENSE_TIME).timeout
	_suspense.kill()
	# Sonuç: kızıl (yandı) veya parıltılı beyaz (yükseldi).
	var color := SEAM_WHITE if success else SEAM_RED
	EventBus.sound_requested.emit("fanfare" if success else "defeat")
	var flash := create_tween()
	flash.tween_method(func(a: float) -> void: _set_seam(color, a), 0.0, 1.4, 0.12)
	flash.tween_method(func(a: float) -> void: _set_seam(color, a), 1.4, 1.0, REVEAL_TIME - 0.12)
	_sweep_glint(color)
	if success:
		_sparks.restart()
	else:
		_shake(8.0)
	await flash.finished
	_glint.hide()
	if not success:
		_item_tile.show_item(GameState.db, "", "", false)
		_item_tile.modulate = Color(0.32, 0.27, 0.24)   # kömürleşmiş yuva
		_burned_label.show()
		_ash.restart()
	elif merging:
		_item_tile.show_item(GameState.db, _merge_item, "", false)
	else:
		_item_tile.show_item(GameState.db, _current_item(), "", false)
	if merging and success:
		_scroll_tile.modulate = Color(2.2, 2.2, 2.0)
		create_tween().tween_property(_scroll_tile, "modulate", Color.WHITE, 0.8)
	elif not merging:
		_scroll_tile.show_icon(Icons.texture(GameState.db, "item_scroll", 96), false)
	var open := create_tween()
	open.tween_method(_place_shutters, 1.0, 0.0, OPEN_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	open.parallel().tween_method(func(a: float) -> void: _set_seam(color, a), 1.0, 0.0, OPEN_TIME)
	await open.finished
	if success and not merging:
		_item_tile.modulate = Color(2.2, 2.2, 2.0)
		create_tween().tween_property(_item_tile, "modulate", Color.WHITE, 0.6)


## Parıltı çizgi boyunca sağa sola kayar (soldan sağa, geri, yeniden), sonunda söner.
func _sweep_glint(color: Color) -> void:
	var right := CHAMBER_SIZE.x - GLINT_SIZE.x
	_glint.modulate = color.lerp(Color.WHITE, 0.45)
	_glint.position.x = 0.0
	_glint.show()
	var sweep := create_tween()
	var passes := maxi(2, floori(REVEAL_TIME / GLINT_PASS))
	for i in passes:
		sweep.tween_property(_glint, "position:x", right if i % 2 == 0 else 0.0, GLINT_PASS) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## 0 = açık (kapaklar bölmenin dışında), 1 = kapalı (ortada birleşir).
func _place_shutters(t: float) -> void:
	var half := CHAMBER_SIZE.y / 2.0
	_top.position = Vector2(0, -half + half * t)
	_bottom.position = Vector2(0, CHAMBER_SIZE.y - half * t)


func _set_seam(color: Color, strength: float) -> void:
	_seam_core.color = Color(color.r, color.g, color.b, clampf(strength, 0.0, 1.0))
	# Hâle hafif ve dar: beyaz hâle doyup çizgiyi ve parıltıyı yutmasın.
	var glow := 0.55 if color.s < 0.2 else 0.85
	_seam_glow.modulate = Color(color.r, color.g, color.b, clampf(strength * glow * 0.6, 0.0, 1.0))
	_seam_glow.scale = Vector2(1.0, 0.35 + 0.3 * clampf(strength, 0.0, 1.4))
	_seam_glow.pivot_offset = Vector2(CHAMBER_SIZE.x / 2.0, 15)


func _shake(amount: float) -> void:
	var base := _chamber.position
	var tween := create_tween()
	for i in 5:
		var k := amount * (1.0 - i / 5.0)
		tween.tween_property(_chamber, "position", base + Vector2(randf_range(-k, k), randf_range(-k, k)), 0.035)
	tween.tween_property(_chamber, "position", base, 0.035)


static func _dot_texture() -> Texture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 16
	tex.height = 16
	return tex


static func _ramp(from: Color, to: Color) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray([from, to])
	return g


## Bölmenin kapağı: demir perçinli koyu tahta; birleşme kenarında demir şerit.
class _Shutter:
	extends Control

	var seam_at_bottom := true

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("#4A3524"))
		var planks := 4
		for i in range(1, planks):
			var y := size.y * i / planks
			draw_line(Vector2(0, y), Vector2(size.x, y), Color("#2E2016"), 2.0)
		# Birleşme kenarı koyu demir (ince çizgi üstünde parlasın); perçinli şerit dış kenarda.
		var seam_h := 9.0
		var seam_y := size.y - seam_h if seam_at_bottom else 0.0
		draw_rect(Rect2(0, seam_y, size.x, seam_h), Color("#23201D"))
		var band_h := 14.0
		var band_y := 0.0 if seam_at_bottom else size.y - band_h
		draw_rect(Rect2(0, band_y, size.x, band_h), Color("#4E545C"))
		var x := 18.0
		while x < size.x:
			draw_circle(Vector2(x, band_y + band_h / 2.0), 2.8, Color("#8C949E"))
			x += 40.0
