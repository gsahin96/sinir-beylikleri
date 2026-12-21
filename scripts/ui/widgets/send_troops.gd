class_name SendTroops
extends VBoxContainer
## Harita karesi panelindeki "Birlik gönder" bölümü: köydeki her birlik türü için adet alanı
## ve "Tümü", yol süresi ve taşıma kapasitesi, "Yağmaya gönder" ve "Keşfe gönder".
## Keşif yalnızca keşifçi (scout) birlikleri gönderir (prototipteki gibi).
## Kahraman köydeyse "Kahraman katılsın" seçeneği çıkar (yağmaya; tek başına da gidebilir).
## Başkentteyken başkentteki her hükümdar için "… katılsın (hükümdar)" (yalnızca askerli yağmaya; bkz. Rulers).
## Takviye kipinde (hedef başka bir kendi köy) tek düğme "Takviye gönder"; Göçmen yalnızca takviyeyle gönderilir.
## Destek kipinde (hedef müttefikin köyü) tek düğme "Destek gönder"; kahraman, Göçmen ve Reis gönderilemez.
## Katılma kipinde (hedef takımın ortak saldırı kampı) tek düğme "Kampa gönder"; kahraman ve başkentteki
## hükümdarlar katılabilir, Göçmen katılamaz (bkz. JointAttacks).
## Oyuncu köyüne yağmaya mancınık seçilince "Mancınık hedefi": bir bina ya da Rastgele (bkz. Siege).

var _x: int = 0
var _y: int = 0
var _spins: Dictionary[String, SpinBox] = {}
var _counts: Dictionary[String, Label] = {}
var _rows := VBoxContainer.new()
var _empty := Label.new()
var _info := Label.new()
var _attack := Button.new()
var _scout := Button.new()
var _buttons := HBoxContainer.new()
var _hero := CheckBox.new()
## Hükümdar seçenekleri (kimlik → işaret kutusu); başkentteki hükümdarlar değişince yeniden kurulur.
var _rulers_box := VBoxContainer.new()
var _ruler_checks: Dictionary[String, CheckBox] = {}
var _ruler_key := ""
## Mancınık hedefi (bina kimliği; ilk öğe "" = rastgele).
var _siege_row := HBoxContainer.new()
var _siege_target := OptionButton.new()
var _siege_rival := Label.new()
var _siege_ids: Array[String] = []
## Satırları yeniden kurmak gerekip gerekmediğini anlamak için köydeki birlik türleri.
var _row_key := ""
var _reinforce := false
var _support := false
var _join := false


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "BİRLİK GÖNDER"
	title.theme_type_variation = &"EyebrowLabel"
	add_child(title)
	_rows.add_theme_constant_override("separation", 6)
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rows)
	_hero.focus_mode = Control.FOCUS_NONE
	_hero.theme_type_variation = &"GhostButton"
	_hero.toggled.connect(func(_on: bool) -> void: _update_info())
	add_child(_hero)
	_rulers_box.add_theme_constant_override("separation", 4)
	_rulers_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rulers_box)
	_siege_row.add_theme_constant_override("separation", 8)
	_siege_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var siege_label := Label.new()
	siege_label.text = "Mancınık hedefi"
	siege_label.theme_type_variation = &"MutedLabel"
	_siege_row.add_child(siege_label)
	_siege_target.focus_mode = Control.FOCUS_NONE
	_siege_target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_siege_target.tooltip_text = ("Oyuncu köyünde: saldırıyı kazanırsan sağ kalan mancınıklar bu binayı vurur "
			+ "(Rastgele ya da köyde yoksa rastgele bir binayı). Sur'u koçbaşılar yıkar.")
	_siege_row.add_child(_siege_target)
	_siege_rival.text = "Beyliğin seviyesi"   # beylikte tek hedef (Görkem, 2026-12-21)
	_siege_row.add_child(_siege_rival)
	_siege_row.visible = false
	add_child(_siege_row)
	_empty.theme_type_variation = &"MutedLabel"
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_empty)
	_info.theme_type_variation = &"MutedLabel"
	# Kaydırılır: sayı değişince uzayan "Yol süresi · En yavaş · Taşıma" satırı bölümü genişletip adet kutularını
	# sağa itiyordu; ilk ok tıklamasından sonra ok kayıyor, sonraki tıklamalar kutunun yazısına düşüyordu
	# (Görkem, 2026-12-14).
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_info)
	_buttons.add_theme_constant_override("separation", 8)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_attack.text = "Yağmaya gönder"
	_attack.focus_mode = Control.FOCUS_NONE
	_attack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_attack.pressed.connect(func() -> void: _send(Expedition.TYPE_ATTACK))
	_scout.text = "Keşfe gönder"
	_scout.theme_type_variation = &"GhostButton"
	_scout.focus_mode = Control.FOCUS_NONE
	_scout.pressed.connect(func() -> void: _send(Expedition.TYPE_SCOUT))
	_buttons.add_child(_attack)
	_buttons.add_child(_scout)
	add_child(_buttons)


## Takviye kipi (hedef kendi köyün) veya yağma/keşif kipi.
func set_reinforce(on: bool) -> void:
	_reinforce = on
	_support = false
	_join = false
	_attack.text = "Takviye gönder" if on else "Yağmaya gönder"
	_row_key = "?"   # satırlar yeniden kurulsun (birlik yokken de; boş anahtar "" ile karışmasın)


## Destek kipi (hedef müttefikin köyü).
func set_support(on: bool) -> void:
	_support = on
	_reinforce = false
	_join = false
	_attack.text = "Destek gönder" if on else "Yağmaya gönder"
	_row_key = "?"


## Katılma kipi (hedef takımın ortak saldırı kampı).
func set_join(on: bool) -> void:
	_join = on
	_support = false
	_reinforce = false
	_attack.text = "Kampa gönder (ortak saldırıya katıl)" if on else "Yağmaya gönder"
	_row_key = "?"


func set_target(x: int, y: int) -> void:
	if x != _x or y != _y:
		_x = x
		_y = y
		for spin: SpinBox in _spins.values():
			spin.set_value_no_signal(0)


## Köydeki birlikler değişince satırları günceller (girilen adetler korunur).
func refresh(db: GameDb, s: GameStateData) -> void:
	var available: Array[String] = []
	for unit_id in db.unit_ids:
		if s.troops.get(unit_id, 0) <= 0:
			continue
		if (_support and Support.is_supportable(db, unit_id)) or (_join and JointAttacks.is_joinable(db, unit_id)) \
				or (not _support and not _join and (_reinforce or not db.units[unit_id].settler)):
			available.append(unit_id)
	var key := ",".join(PackedStringArray(available))
	if key != _row_key:
		_row_key = key
		_rebuild_rows(db, s, available)
	for unit_id: String in _spins:
		var home: int = s.troops.get(unit_id, 0)
		_counts[unit_id].text = "%s · köyde %s" % [GameState.db.units[unit_id].name, UiText.number(home)]
		_spins[unit_id].max_value = home
	var hero_home := Hero.is_home(s) and not _support
	_hero.visible = hero_home
	_hero.text = "%s katılsın (kahraman)" % s.hero_name
	if _hero.icon == null:
		_hero.icon = Icons.texture(db, "unit_hero", 52)
		_hero.expand_icon = true
		_hero.add_theme_constant_override("icon_max_width", 26)
	if not hero_home:
		_hero.set_pressed_no_signal(false)
	_refresh_rulers(db, s)
	if _siege_ids.is_empty():
		_siege_target.clear()
		_siege_ids.append("")
		_siege_target.add_item("Rastgele")
		for building_id in Siege.target_ids(db):
			_siege_ids.append(building_id)
			_siege_target.add_item(db.buildings[building_id].name)
	var anything := not available.is_empty() or hero_home
	_empty.visible = available.is_empty()
	var trainer := Training.training_building(db, db.unit_ids[0]) if not db.unit_ids.is_empty() else ""
	_empty.text = "Köyde gönderilecek birlik yok." + (" Birlikleri %s eğitebilirsin." % UiText.with_locative(
			db.buildings[trainer].name) if not trainer.is_empty() else "")
	_buttons.visible = anything
	_info.visible = anything
	var has_scouts := false
	for unit_id in available:
		has_scouts = has_scouts or db.units[unit_id].scout
	_scout.visible = has_scouts and not _reinforce and not _support and not _join
	_update_info()


## Başkentteki hükümdarlar için işaret kutuları (yağma kipinde, başkentten gönderirken).
func _refresh_rulers(db: GameDb, s: GameStateData) -> void:
	var home: Array[String] = Rulers.at_home(s) if not _reinforce and not _support and s.village == s.capital() \
			else ([] as Array[String])
	var key := ",".join(home)
	if key != _ruler_key:
		_ruler_key = key
		for child in _rulers_box.get_children():
			_rulers_box.remove_child(child)
			child.queue_free()
		_ruler_checks.clear()
		for ruler_id in home:
			var check := CheckBox.new()
			check.text = "%s katılsın (hükümdar)" % Rulers.name_of(db, ruler_id)
			check.tooltip_text = ("Yalnızca bu orduda: %s\nOrdusunun hiçbir askeri sağ kalmazsa düşer; Sarayda yeniden "
					+ "yetiştirilir.") % UiText.ruler_army_effects_text(db, ruler_id)
			check.focus_mode = Control.FOCUS_NONE
			check.theme_type_variation = &"GhostButton"
			check.toggled.connect(func(_on: bool) -> void: _update_info())
			_rulers_box.add_child(check)
			_ruler_checks[ruler_id] = check
	_rulers_box.visible = not home.is_empty()


func _selected_rulers() -> Array[String]:
	var result: Array[String] = []
	if not _rulers_box.visible:
		return result
	for ruler_id: String in _ruler_checks:
		if _ruler_checks[ruler_id].button_pressed:
			result.append(ruler_id)
	return result


func release_input_focus() -> void:
	for spin: SpinBox in _spins.values():
		spin.get_line_edit().release_focus()


func _rebuild_rows(db: GameDb, s: GameStateData, available: Array[String]) -> void:
	var previous := {}
	for unit_id: String in _spins:
		previous[unit_id] = _spins[unit_id].value
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_spins.clear()
	_counts.clear()
	for unit_id in available:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := Icons.unit_rect(db, unit_id, 26)
		var count := Label.new()
		count.theme_type_variation = &"MutedLabel"
		count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var spin := SpinBox.new()
		spin.min_value = 0
		NumberInput.setup(spin)
		spin.custom_minimum_size = Vector2(90, 0)
		# Önce üst sınır: SpinBox'ın varsayılanı 100, girilen adet satırlar yeniden kurulunca 100'e kırpılıyordu (Görkem, 2026-12-18).
		spin.max_value = s.troops.get(unit_id, 0)
		spin.value = previous.get(unit_id, 0)
		spin.value_changed.connect(func(_v: float) -> void: _update_info())
		var all := Button.new()
		all.text = "Tümü"
		all.theme_type_variation = &"GhostButton"
		all.focus_mode = Control.FOCUS_NONE
		all.pressed.connect(func() -> void: spin.value = spin.max_value)
		row.add_child(icon)
		row.add_child(count)
		row.add_child(spin)
		row.add_child(all)
		_rows.add_child(row)
		_spins[unit_id] = spin
		_counts[unit_id] = count


## Seçilen birlikler. `apply`: kutulara yazılmış metni önce değere geçir (yalnızca gönderirken; bkz. NumberInput.read).
func _selected(scouts_only: bool, apply: bool = false) -> Dictionary[String, int]:
	var troops: Dictionary[String, int] = {}
	for unit_id: String in _spins:
		var n := NumberInput.read(_spins[unit_id]) if apply else NumberInput.value(_spins[unit_id])
		if n > 0 and (not scouts_only or GameState.db.units[unit_id].scout):
			troops[unit_id] = n
	return troops


## Ordu en yavaş birliğinin hızıyla yürür: "En yavaş: Kılıç Ustası (6 kare/sa)".
func _slowest_text(db: GameDb, troops: Dictionary[String, int], with_hero: bool) -> String:
	var name := ""
	var speed := INF
	for unit_id: String in troops:
		if troops[unit_id] > 0 and db.units[unit_id].speed < speed:
			speed = db.units[unit_id].speed
			name = db.units[unit_id].name
	if with_hero and Hero.speed(db, GameState.data) < speed:
		speed = Hero.speed(db, GameState.data)
		name = GameState.data.hero_name
	return "En yavaş: %s (%s kare/sa)" % [name, UiText.decimal(speed)] if speed < INF else ""


func _update_info() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var troops := _selected(false)
	var with_hero := _hero.visible and _hero.button_pressed
	if troops.is_empty() and not with_hero:
		_info.text = "Göndermek için adet gir."
		_attack.disabled = true
	else:
		_info.text = "Yol süresi %s  ·  %s  ·  Taşıma %s" % [
				UiText.duration(March.army_seconds(db, GameState.data, troops, _x, _y, with_hero,
						_selected_rulers())),
				_slowest_text(db, troops, with_hero),
				UiText.number(March.army_carry(db, GameState.data, troops, with_hero))]
		var rams := Siege.count(db, troops, UnitDef.SIEGE_WALL)
		if rams > 0 and not _reinforce and not _support:
			_info.text += "\n" + _ram_preview(db, rams)
		_attack.disabled = false
	_scout.disabled = _selected(true).is_empty()
	# Mancınık oyuncu köyünde bina, beylikte seviyesini vurur (obada ve vahada hedef yok).
	var site: MapSite = GameState.data.sites.get(MapSite.key_of(_x, _y), null)
	var rival := site != null and site.is_rival()
	var catapults := Siege.count(db, troops, UnitDef.SIEGE_BUILDING)
	_siege_row.visible = not _reinforce and not _support and not _join and catapults > 0 \
			and (rival or Pvp.target_village(GameState.data, _x, _y) != null)
	_siege_target.visible = not rival
	_siege_rival.visible = rival
	if _siege_row.visible and rival:
		var lost := Siege.levels_destroyed(db, catapults, site.level, 1)
		_info.text += "\n" + ("Mancınık: kazanırsan sağ kalanlar beyliğin seviyesini düşürür, %d → %d." % [site.level,
				site.level - lost] if lost > 0 else "Mancınık: beyliği %d → %d indirmek için %d mancınık gerekir." % [
				site.level, site.level - 1, Siege.units_for_level(db, site.level)])


## Koçbaşıların savaştan önce Suru ne kadar yıkacağı (Görkem, 2026-12-18: "önce koçbaşı suru yıksın, sonra sur
## değeri hesaplansın" zaten böyleydi, görünmüyordu). Rakip beylikte sur bilinir; oyuncu köyünde yalnızca kural.
func _ram_preview(db: GameDb, rams: int) -> String:
	var s := GameState.data
	var site: MapSite = s.sites.get(MapSite.key_of(_x, _y), null)
	if site != null and site.is_rival():
		var level := Siege.rival_wall_level(db, s, site, GameClock.now())
		var lost := Siege.levels_destroyed(db, rams, level)
		if level <= 0:
			return "Koçbaşı: hedefin Suru yok, koçbaşılar yalnızca savaşır."
		if lost <= 0:
			return "Koçbaşı: Sur %d'i bir seviye indirmek için %d koçbaşı gerekir; bu kadarı yıkamaz." % [
					level, Siege.units_for_level(db, level)]
		return "Koçbaşı: savaştan önce Sur %d → %d, savaş yıkık surla yapılır." % [level, level - lost]
	return "Koçbaşı: savaştan önce Suru yıkar, savaş yıkık surla yapılır (Sur L'yi bir seviye indirmek %d + %d×L ister)." % [
			db.balance.siege_units_base, db.balance.siege_units_per_level]


func _send(type: String) -> void:
	release_input_focus()
	if _reinforce and type == Expedition.TYPE_ATTACK:
		type = Expedition.TYPE_REINFORCE
	elif _support and type == Expedition.TYPE_ATTACK:
		type = Expedition.TYPE_SUPPORT
	var troops := _selected(type == Expedition.TYPE_SCOUT, true)
	var with_hero := type != Expedition.TYPE_SCOUT and _hero.visible and _hero.button_pressed
	if _join and type == Expedition.TYPE_ATTACK:
		type = Expedition.TYPE_JOIN
	var rulers: Array[String] = _selected_rulers() if type in [Expedition.TYPE_ATTACK, Expedition.TYPE_JOIN] \
			else ([] as Array[String])
	var siege_target := _siege_ids[_siege_target.selected] if _siege_target.visible and _siege_row.visible and _siege_target.selected > 0 \
			and _siege_target.selected < _siege_ids.size() else ""
	if GameState.request_send(type, _x, _y, troops, with_hero, rulers, siege_target):
		for spin: SpinBox in _spins.values():
			spin.set_value_no_signal(0)
		_hero.set_pressed_no_signal(false)
		for check: CheckBox in _ruler_checks.values():
			check.set_pressed_no_signal(false)
		_update_info()
