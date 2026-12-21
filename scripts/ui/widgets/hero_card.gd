class_name HeroCard
extends PanelContainer
## Ordu sayfasının üstündeki kahraman kartı: ad (düzenlenebilir), durum (köyde / seferde / ölü /
## diriltiliyor), seviye ve deneyim çubuğu, can çubuğu, savaş değerleri, puan dağıtma,
## "Baskınlarda köyü savunsun" seçeneği ve ölüyken diriltme (bedel, süre, düğme).

## Soldaki portre (piksel).
const PORTRAIT_SIZE := 84

var _name_edit := LineEdit.new()
var _status := Label.new()
var _level := Label.new()
var _xp_bar := ProgressBar.new()
var _xp_text := Label.new()
var _health_bar := ProgressBar.new()
var _health_text := Label.new()
## Değerler (Görkem'in isteği, 2026-12-08): toplam yazılır; fare üstüne gelince ipucunda puanlardan gelen kısım
## normal, eşyalardan gelenler yeşil "+ 100 Ejder kılıcı bonusu". Altında teçhizatın diğer etkileri (yeşil).
var _stats := HFlowContainer.new()
var _stat_labels: Dictionary[String, RichTooltipLabel] = {}
## Saldırı/savunma değişince değer büyüyüp yerine oturur, artışta yeşil, düşüşte kırmızı (Görkem, 2026-12-18; üst
## çubuktaki üretim artışı gibi). Önceki değerler; oyun yüklenince sıfırlanır (karşılaştırma yok).
var _last_stats: Dictionary[String, int] = {}
var _stat_tweens: Dictionary[String, Tween] = {}
const STAT_GROW := 1.5
const STAT_UP := Color("#2E9E4F")
const STAT_DOWN := Color("#C0392B")
var _gear_line := RichTextLabel.new()
var _free_points := Label.new()
var _point_values: Dictionary[String, Label] = {}
var _point_buttons: Dictionary[String, Button] = {}
var _defends := CheckBox.new()
var _revive_box := VBoxContainer.new()
var _revive_chips := CostChips.new()
var _revive_info := Label.new()
var _revive_button := Button.new()
## Canlandırma parşömeniyle anında diriltme (Görkem, 2026-12-16).
var _scroll_revive_button := Button.new()
## Kahraman portresi (oyuncunun medeniyetine göre; refresh'te seçilir).
var _portrait: TextureRect = null
var _portrait_id := ""


func _init() -> void:
	theme_type_variation = &"CardPanel"
	EventBus.state_loaded.connect(func() -> void: _last_stats.clear())
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 24)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	if GameData.is_valid():
		_portrait = Portraits.rect(GameData.db, Portraits.HERO, PORTRAIT_SIZE)
		_portrait_id = Portraits.HERO
		root.add_child(_portrait)

	# Sol: ad, durum, seviye, can, değerler, seçenek, diriltme.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var eyebrow := Label.new()
	eyebrow.text = "KAHRAMAN"
	eyebrow.theme_type_variation = &"EyebrowLabel"
	eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name_edit.custom_minimum_size = Vector2(180, 0)
	_name_edit.tooltip_text = "Kahramanın adı (Enter ile kaydet)"
	_name_edit.text_submitted.connect(func(text: String) -> void:
		_name_edit.release_focus()
		GameState.request_rename_hero(text))
	_name_edit.focus_exited.connect(func() -> void:
		if GameState.is_running():
			_name_edit.text = GameState.data.hero_name)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(eyebrow)
	header.add_child(_name_edit)
	header.add_child(_status)
	left.add_child(header)

	_level.theme_type_variation = &"ValueLabel"
	left.add_child(_level)
	left.add_child(_bar_row(_xp_bar, _xp_text))
	left.add_child(_bar_row(_health_bar, _health_text))
	_stats.add_theme_constant_override("h_separation", 14)
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key: String in ["attack", "defense", "speed", "carry", "upkeep"]:
		var label := RichTooltipLabel.new()
		# Saldırı ve savunma belirgin çipte (Görkem, 2026-12-15: "daha belirgin olsun"); hız ve tüketim sade.
		if key in ["attack", "defense"]:
			label.theme_type_variation = &"ValueLabel"
			var chip := PanelContainer.new()
			chip.theme_type_variation = &"ChipPanel"
			chip.mouse_filter = Control.MOUSE_FILTER_PASS
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			row.mouse_filter = Control.MOUSE_FILTER_PASS
			row.add_child(Icons.rect(GameData.db, "stat_attack" if key == "attack" else "item_shield", 22))
			row.add_child(label)
			chip.add_child(row)
			_stats.add_child(chip)
		else:
			label.theme_type_variation = &"MutedLabel"
			label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_stats.add_child(label)
		_stat_labels[key] = label
	left.add_child(_stats)
	_gear_line.bbcode_enabled = true
	_gear_line.fit_content = true
	_gear_line.scroll_active = false
	_gear_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gear_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_gear_line)

	_defends.text = "Baskınlarda köyü savunsun"
	_defends.focus_mode = Control.FOCUS_NONE
	_defends.theme_type_variation = &"GhostButton"
	_defends.tooltip_text = "Kapalıyken kahraman baskın sırasında saklanır: savaşmaz, zarar görmez, deneyim kazanmaz."
	_defends.toggled.connect(func(on: bool) -> void: GameState.request_set_hero_defends(on))
	left.add_child(_defends)

	_revive_box.add_theme_constant_override("separation", 6)
	_revive_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var revive_title := Label.new()
	revive_title.text = "DİRİLT"
	revive_title.theme_type_variation = &"EyebrowLabel"
	_revive_box.add_child(revive_title)
	_revive_box.add_child(_revive_chips)
	_revive_info.theme_type_variation = &"MutedLabel"
	_revive_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_revive_box.add_child(_revive_info)
	_revive_button.focus_mode = Control.FOCUS_NONE
	_revive_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_revive_button.pressed.connect(func() -> void: GameState.request_revive_hero())
	_revive_box.add_child(_revive_button)
	_scroll_revive_button.focus_mode = Control.FOCUS_NONE
	_scroll_revive_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_scroll_revive_button.pressed.connect(func() -> void: GameState.request_scroll_revive_hero())
	_revive_box.add_child(_scroll_revive_button)
	left.add_child(_revive_box)

	# Sağ: puanlar.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.custom_minimum_size = Vector2(300, 0)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right)
	var points_title := Label.new()
	points_title.text = "PUANLAR"
	points_title.theme_type_variation = &"EyebrowLabel"
	right.add_child(points_title)
	_free_points.theme_type_variation = &"AccentLabel"
	right.add_child(_free_points)
	for key in HeroDef.POINT_KEYS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var value := Label.new()
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var plus := Button.new()
		plus.text = "+"
		plus.focus_mode = Control.FOCUS_NONE
		plus.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS   # kart sık yenilenir: basınca tetiklensin
		plus.custom_minimum_size = Vector2(36, 0)
		plus.pressed.connect(func() -> void: GameState.request_hero_point(key))
		row.add_child(value)
		row.add_child(plus)
		right.add_child(row)
		_point_values[key] = value
		_point_buttons[key] = plus


func refresh(db: GameDb, s: GameStateData, now: float) -> void:
	var portrait_id := Portraits.hero_id(db, s.civilization)
	if _portrait != null and portrait_id != _portrait_id:
		_portrait_id = portrait_id
		_portrait.texture = Portraits.texture(db, portrait_id, PORTRAIT_SIZE)
	if not _name_edit.has_focus():
		_name_edit.text = s.hero_name
	# max_length'i her yenilemede atamak metni yeniden yazar ve imleci sıfırlar (yazarken ad bozuluyordu).
	if _name_edit.max_length != db.balance.village_name_max_length:
		_name_edit.max_length = db.balance.village_name_max_length
	var status := UiText.hero_status(s, now)
	_status.text = status
	_status.theme_type_variation = &"DangerLabel" if s.hero_dead else &"AccentLabel"

	var level := Hero.level(db, s)
	_level.text = "Seviye %d%s" % [level, " (en yüksek)" if level >= db.hero.max_level else ""]
	var floor_xp := Hero.xp_for_level(db, level)
	var next_xp := Hero.xp_for_level(db, level + 1)
	if level >= db.hero.max_level:
		_xp_bar.value = 1.0
		_xp_text.text = "%s deneyim" % UiText.number(s.hero_xp)
	else:
		_xp_bar.value = clampf((s.hero_xp - floor_xp) / (next_xp - floor_xp), 0.0, 1.0)
		_xp_text.text = "%s / %s deneyim" % [UiText.number(s.hero_xp - floor_xp), UiText.number(next_xp - floor_xp)]
	_health_bar.value = s.hero_health / db.hero.max_health
	_health_text.text = "%s / %s can" % [UiText.number(ceilf(s.hero_health)), UiText.number(db.hero.max_health)]
	_refresh_stats(db, s)
	_defends.set_pressed_no_signal(s.hero_defends)

	var free := Hero.free_points(db, s)
	_free_points.text = "Dağıtılacak puan: %d" % free if free > 0 else "Dağıtılacak puan yok"
	_free_points.theme_type_variation = &"AccentLabel" if free > 0 else &"MutedLabel"
	for key in HeroDef.POINT_KEYS:
		_point_values[key].text = "%s %d  ·  %s" % [db.hero.point_names[key], Hero.points(s, key),
				UiText.hero_point_effect(db, s, key)]
		_point_buttons[key].disabled = free <= 0

	_revive_box.visible = s.hero_dead
	_scroll_revive_button.visible = s.hero_dead and s.hero_revives > 0 and not Hero.is_reviving(s)
	if _scroll_revive_button.visible:
		_scroll_revive_button.text = "Parşömenle dirilt: anında, bedelsiz (çantada %d)" % s.hero_revives
	if s.hero_dead:
		if Hero.is_reviving(s):
			_revive_chips.visible = false
			_revive_button.visible = false
			_revive_info.text = "Diriltiliyor: %s kaldı (bitiş %s)" % [UiText.duration(s.hero_revive_end - now),
					UiText.clock(s.hero_revive_end)]
		else:
			_revive_chips.visible = true
			_revive_button.visible = true
			var cost: Dictionary[String, int] = Hero.revive_cost(db, s).duplicate()
			cost[Gold.ID] = Hero.revive_gold(db, s)
			var available: Dictionary[String, float] = s.resources.duplicate()
			available[Gold.ID] = float(Gold.amount(s))
			_revive_chips.show_cost(db, cost, available)
			var result := Hero.check_revive(db, s)
			_revive_button.disabled = result != Hero.RESULT_OK
			_revive_button.text = "Dirilt (%s)" % UiText.duration(Hero.revive_time(db, s))
			var deaths_text := "%d. ölüm: diriltme ×%s pahalı. " % [s.hero_deaths,
					UiText.decimal(Hero.revive_factor(db, s))] if s.hero_deaths > 1 else ""
			_revive_info.text = deaths_text + ("Seviye ve puanlar korunur. Her ölümde diriltme pahalanır."
					if result == Hero.RESULT_OK else UiText.hero_failure(result))


## Toplam değerler ve ipuçları: puanlardan gelen (taban + güç) normal, her eşyanın katkısı yeşil.
func _refresh_stats(db: GameDb, s: GameStateData) -> void:
	# İpucunda üretim ipucuyla aynı, ipucu zemininde okunur renkler.
	var muted := "5C6370"
	var green := "2E8B57"
	var base_attack := Hero.base_attack(db, s)
	var base_defense := Hero.base_defense(db, s)
	var strength := base_attack - db.hero.attack
	var rows := {
		"attack": ["Saldırı", base_attack, Hero.attack(db, s), "attack_pct", "attack", ""],
		"defense": ["Savunma", base_defense, Hero.defense(db, s), "defense_pct", "defense", ""],
		"speed": ["Hız", db.hero.speed, Hero.speed(db, s), "", "speed", " kare/sa"],
	}
	for key: String in rows:
		var row: Array = rows[key]
		var base: float = row[1]
		var total: float = row[2]
		var label := _stat_labels[key]
		label.text = "%s %s%s" % [row[0], UiText.number(total) if key != "speed" else UiText.decimal(total), row[5]]
		if key != "speed":
			var shown := roundi(total)
			if _last_stats.has(key) and shown != _last_stats[key] and is_visible_in_tree():
				_pulse_stat(key, shown > _last_stats[key])
			_last_stats[key] = shown
		var lines := PackedStringArray()
		lines.append("[b]%s %s%s[/b]" % [row[0], UiText.number(total) if key != "speed" else UiText.decimal(total), row[5]])
		var parts := UiText.number(base) if key != "speed" else UiText.decimal(base)
		for slot: String in db.hero.items.slot_ids:
			var it := HeroItems.item(db, HeroItems.equipped(s, slot))
			if it.is_empty():
				continue
			var fx := HeroItems.effects(db, HeroItems.equipped(s, slot))
			var gain := float(fx.get(row[4], 0.0))
			if not str(row[3]).is_empty():
				gain += base * float(fx.get(row[3], 0.0))
			if gain > 0.04:
				parts += " [color=#%s]+ %s %s bonusu[/color]" % [green, UiText.decimal(gain), UiText.item_short_name(db, HeroItems.equipped(s, slot))]
		lines.append(parts)
		if key != "speed":
			lines.append("[color=#%s]%s = taban %s + güç puanları %s[/color]" % [muted, UiText.number(base),
					UiText.number(base - strength), UiText.number(strength)])
		else:
			lines.append("[color=#%s]Kahramanın kendi hızı %s kare/sa; binek ekler[/color]" % [muted, UiText.decimal(base)])
		label.set_tooltip_bbcode("\n".join(lines))
	_stat_labels["upkeep"].text = "Tüketim %s/sa" % UiText.decimal(db.hero.upkeep * s.speed)
	# Yağma kapasitesi (Görkem, 2026-12-15): taban + seviye + binek.
	var mount_carry := roundi(HeroItems.bonus(db, s, "carry"))
	_stat_labels["carry"].text = "Taşıma %s" % UiText.number(roundi(Hero.carry(db, s) * Combat.speed_carry(s)))
	_stat_labels["carry"].set_tooltip_bbcode("[b]Taşıma %s[/b]\n(%s taban + seviye %d × %d%s) × √oyun hızı %s\n[color=#%s]Yağmada ganimet taşır; Medrese › Heybe ona da uygulanır.[/color]" % [
			UiText.number(roundi(Hero.carry(db, s) * Combat.speed_carry(s))), UiText.number(db.hero.carry), Hero.level(db, s), db.hero.carry_per_level,
			" [color=#%s]+ %s binek ve çanta[/color]" % [green, UiText.number(mount_carry)] if mount_carry > 0 else "",
			UiText.decimal(Combat.speed_carry(s)), muted])
	var extras := PackedStringArray()
	if HeroItems.bonus(db, s, "adventure_damage") > 0.0:
		extras.append("macerada can kaybı −%%%s" % UiText.percent(HeroItems.bonus(db, s, "adventure_damage")))
	if HeroItems.bonus(db, s, "regen") > 0.0:
		extras.append("iyileşme +%%%s" % UiText.percent(HeroItems.bonus(db, s, "regen")))
	if HeroItems.bonus(db, s, "army_carry_pct") > 0.0:   # çanta (Görkem, 2026-12-16)
		extras.append("ordunun taşıması +%%%s" % UiText.percent(HeroItems.bonus(db, s, "army_carry_pct")))
	if HeroItems.bonus(db, s, "army_speed_pct") > 0.0:   # ayakkabı
		extras.append("ordunun hızı +%%%s" % UiText.percent(HeroItems.bonus(db, s, "army_speed_pct")))
	# Satır hep görünür (Görkem, 2026-12-16: eşya takıp çıkarırken menü kayıyordu; satır belirip kaybolunca kart uzayıp
	# kısalıyordu).
	_gear_line.text = "[color=#%s]Teçhizat: %s[/color]" % [green, ", ".join(extras)] if not extras.is_empty() \
			else "[color=#%s]Teçhizat: ek etki yok[/color]" % muted


## Değer büyüyüp yerine oturur; renk bir süre kalır.
func _pulse_stat(key: String, up: bool) -> void:
	var label := _stat_labels[key]
	if _stat_tweens.has(key) and _stat_tweens[key] != null:
		_stat_tweens[key].kill()
	label.pivot_offset = label.size / 2.0
	label.add_theme_color_override("font_color", STAT_UP if up else STAT_DOWN)
	label.scale = Vector2.ONE
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2.ONE * STAT_GROW, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(1.2)
	tween.tween_callback(func() -> void: label.remove_theme_color_override("font_color"))
	_stat_tweens[key] = tween


func release_input_focus() -> void:
	_name_edit.release_focus()


static func _bar_row(bar: ProgressBar, text: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.custom_minimum_size = Vector2(0, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.theme_type_variation = &"MutedLabel"
	text.custom_minimum_size = Vector2(150, 0)
	row.add_child(bar)
	row.add_child(text)
	return row
