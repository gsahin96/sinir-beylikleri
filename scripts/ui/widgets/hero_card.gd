class_name HeroCard
extends PanelContainer
## Ordu sayfasının üstündeki kahraman kartı: ad (düzenlenebilir), durum (köyde / seferde / ölü /
## diriltiliyor), seviye ve deneyim çubuğu, can çubuğu, savaş değerleri, puan dağıtma,
## "Baskınlarda köyü savunsun" seçeneği ve ölüyken diriltme (bedel, süre, düğme).

## Soldaki portre (piksel).
const PORTRAIT_SIZE := 136

var _name_edit := LineEdit.new()
var _status := Label.new()
var _level := Label.new()
var _xp_bar := ProgressBar.new()
var _xp_text := Label.new()
var _health_bar := ProgressBar.new()
var _health_text := Label.new()
## Değerler: temel + puanlar, takılı eşyaların katkısı yeşil (Görkem'in isteği, 2026-12-07).
var _stats := RichTextLabel.new()
var _free_points := Label.new()
var _point_values: Dictionary[String, Label] = {}
var _point_buttons: Dictionary[String, Button] = {}
var _defends := CheckBox.new()
var _revive_box := VBoxContainer.new()
var _revive_chips := CostChips.new()
var _revive_info := Label.new()
var _revive_button := Button.new()


func _init() -> void:
	theme_type_variation = &"CardPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 24)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	if GameData.is_valid():
		root.add_child(Portraits.rect(GameData.db, Portraits.HERO, PORTRAIT_SIZE))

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
	_stats.bbcode_enabled = true
	_stats.fit_content = true
	_stats.scroll_active = false
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_stats)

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
	_revive_button.pressed.connect(func() -> void: GameState.request_revive_hero())
	_revive_box.add_child(_revive_button)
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
		plus.custom_minimum_size = Vector2(36, 0)
		plus.pressed.connect(func() -> void: GameState.request_hero_point(key))
		row.add_child(value)
		row.add_child(plus)
		right.add_child(row)
		_point_values[key] = value
		_point_buttons[key] = plus


func refresh(db: GameDb, s: GameStateData, now: float) -> void:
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
	var muted := get_theme_color("font_color", &"MutedLabel").to_html(false)
	var green := get_theme_color("font_color", &"SuccessLabel").to_html(false)
	var gear := func(v: float) -> String:
		return " [color=#%s]+%s[/color]" % [green, UiText.decimal(v)] if v > 0.04 else ""
	var base_attack := Hero.base_attack(db, s)
	var base_defense := Hero.base_defense(db, s)
	var text := "[color=#%s]Saldırı %s%s  ·  Savunma %s%s  ·  Hız %s%s kare/sa  ·  Tüketim %s/sa[/color]" % [muted,
			UiText.number(base_attack), gear.call(Hero.attack(db, s) - base_attack),
			UiText.number(base_defense), gear.call(Hero.defense(db, s) - base_defense),
			UiText.decimal(db.hero.speed), gear.call(Hero.speed(db, s) - db.hero.speed),
			UiText.decimal(db.hero.upkeep * s.speed)]
	var extras := PackedStringArray()
	if HeroItems.bonus(db, s, "adventure_damage") > 0.0:
		extras.append("macerada can kaybı −%%%s" % UiText.percent(HeroItems.bonus(db, s, "adventure_damage")))
	if HeroItems.bonus(db, s, "regen") > 0.0:
		extras.append("iyileşme +%%%s" % UiText.percent(HeroItems.bonus(db, s, "regen")))
	if not extras.is_empty():
		text += "\n[color=#%s]Teçhizat: %s[/color]" % [green, ", ".join(extras)]
	_stats.text = text
	_defends.set_pressed_no_signal(s.hero_defends)

	var free := Hero.free_points(db, s)
	_free_points.text = "Dağıtılacak puan: %d" % free if free > 0 else "Dağıtılacak puan yok"
	_free_points.theme_type_variation = &"AccentLabel" if free > 0 else &"MutedLabel"
	for key in HeroDef.POINT_KEYS:
		_point_values[key].text = "%s %d  ·  %s" % [db.hero.point_names[key], Hero.points(s, key),
				UiText.hero_point_effect(db, s, key)]
		_point_buttons[key].disabled = free <= 0

	_revive_box.visible = s.hero_dead
	if s.hero_dead:
		if Hero.is_reviving(s):
			_revive_chips.visible = false
			_revive_button.visible = false
			_revive_info.text = "Diriltiliyor: %s kaldı (bitiş %s)" % [UiText.duration(s.hero_revive_end - now),
					UiText.clock(s.hero_revive_end)]
		else:
			_revive_chips.visible = true
			_revive_button.visible = true
			_revive_chips.show_cost(db, Hero.revive_cost(db, s), s.resources)
			var result := Hero.check_revive(db, s)
			_revive_button.disabled = result != Hero.RESULT_OK
			_revive_button.text = "Dirilt (%s)" % UiText.duration(Hero.revive_time(db, s))
			_revive_info.text = "Seviye ve puanlar korunur." if result == Hero.RESULT_OK else UiText.hero_failure(result)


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
