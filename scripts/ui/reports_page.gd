class_name ReportsPage
extends PanelContainer
## Raporlar sekmesi (yalnızca arayüz): solda rapor listesi (yeniler üstte, okunmamışlar "●"),
## sağda seçili raporun ayrıntısı. Sayfa açılınca raporlar okundu sayılır; açılış anındaki
## "yeni" işaretleri sayfa açık kaldıkça görünür. Üstte kategoriler (Görkem'in isteği, 2026-12-07): Tümü, Keşif,
## Kahraman (maceralar ve kahramanın katıldığı savaşlar), Saldırı (yağma), Savunma (baskın, saldırı, isyan); her
## sekmede rapor sayısı ve yenilerin sayısı. Esc veya × önceki sekmeye döner.

const PAGE_ID := "reports"
const LIST_WIDTH := 400.0
## [kimlik, ad]; kimliğe göre raporlar `categories_of` ile ayrılır.
const CATEGORIES: Array = [["all", "Tümü"], ["scout", "Keşif"], ["hero", "Kahraman"], ["attack", "Saldırı"],
		["defense", "Savunma"], ["team", "Takım"]]
## Takım arkadaşlarının raporları (TeamReports; çevrimiçi, takımdaysan; Görkem 2026-12-15).
const TEAM := "team"

var _category := "all"
var _category_buttons: Dictionary[String, Button] = {}

var _selected_id: int = -1
## Açılışta seçilecek rapor (report_requested; -1 = en yenisi).
var _focus_id: int = -1
## Sayfa açıldığında okunmamış olan raporların kimlikleri.
var _fresh: Dictionary[int, bool] = {}
var _list := VBoxContainer.new()
var _detail := VBoxContainer.new()
var _empty := Label.new()
var _body := HBoxContainer.new()


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(_on_view_changed)
	EventBus.reports_changed.connect(_refresh)
	EventBus.state_loaded.connect(_refresh)
	EventBus.report_requested.connect(func(report_id: int) -> void:
		_focus_id = report_id
		EventBus.view_requested.emit(PAGE_ID))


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
	title.text = "Raporlar"
	title.theme_type_variation = &"TitleLabel"
	var subtitle := Label.new()
	subtitle.text = "Keşif, yağma, savunma ve macera raporları. Yeniler üstte."
	subtitle.theme_type_variation = &"MutedLabel"
	titles.add_child(title)
	titles.add_child(subtitle)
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
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var group := ButtonGroup.new()
	for entry: Array in CATEGORIES:
		var b := Button.new()
		b.theme_type_variation = &"TabButton"
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		var id: String = entry[0]
		b.pressed.connect(func() -> void:
			_category = id
			_selected_id = -1
			_refresh())
		tabs.add_child(b)
		_category_buttons[id] = b
	column.add_child(tabs)
	column.add_child(HSeparator.new())

	_empty.theme_type_variation = &"MutedLabel"
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.text = "Henüz rapor yok. Keşifçi gönderdiğinde ya da yağmaya çıktığında raporlar burada birikir."
	column.add_child(_empty)

	_body.add_theme_constant_override("separation", 16)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.add_theme_constant_override("separation", 4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_body.add_child(scroll)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail.add_theme_constant_override("separation", 10)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(_detail)
	_body.add_child(detail_scroll)
	column.add_child(_body)


func _on_view_changed(view_id: String) -> void:
	var was_visible := visible
	visible = view_id == PAGE_ID
	if visible and not was_visible and GameState.is_running():
		_fresh.clear()
		for report in GameState.data.reports:
			if not report.get("read", false):
				_fresh[int(report["id"])] = true
		_selected_id = int(GameState.data.reports[0]["id"]) if not GameState.data.reports.is_empty() else -1
		if _focus_id >= 0:
			_selected_id = _focus_id
			_focus_id = -1
		GameState.request_mark_reports_read()
	_refresh()


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	var db := GameState.db
	_refresh_tabs(GameState.data.reports)
	var team := _category == TEAM
	if team and not TeamReports.has_team(GameState.data):
		_category = "all"
		team = false
	var reports: Array[Dictionary] = []
	for report in (TeamReports.for_player(GameState.data) if team else GameState.data.reports):
		if team or _category == "all" or _category in categories_of(report):
			reports.append(report)
	_empty.visible = reports.is_empty()
	_empty.text = "Takım arkadaşlarının henüz saldırı ya da savunma raporu yok." if team else (
			"Henüz rapor yok. Keşifçi gönderdiğinde ya da yağmaya çıktığında raporlar burada birikir." \
			if GameState.data.reports.is_empty() else "Bu kategoride rapor yok.")
	_body.visible = not reports.is_empty()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var selected: Dictionary = {}
	for report in reports:
		var id := int(report["id"])
		if id == _selected_id:
			selected = report
		var button := Button.new()
		button.theme_type_variation = &"TabButton"
		button.toggle_mode = true
		button.button_pressed = id == _selected_id
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.text = "%s%s%s  ·  %s  ·  %s" % ["● " if _fresh.has(id) else "",
				"%s · " % report["team_owner_name"] if report.has("team_owner_name") else "", _outcome(report),
				UiText.report_title(db, report), UiText.clock(float(report["time"]))]
		button.tooltip_text = UiText.report_title(db, report)
		# Kazanılan yeşil, kaybedilen kırmızı (Görkem, 2026-12-18); seçiliyken düğmenin kendi rengi.
		var tint := get_theme_color("font_color", &"SuccessLabel" if _good(report) else &"DangerLabel")
		for color_name: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
			button.add_theme_color_override(color_name, tint)
		button.pressed.connect(func() -> void:
			_selected_id = id
			_refresh())
		_list.add_child(button)
	if selected.is_empty() and not reports.is_empty():
		selected = reports[0]
		_selected_id = int(selected["id"])
	_show_detail(db, selected)


## Raporun kategorileri (bir rapor birden çoğunda olabilir: kahramanın katıldığı yağma hem Kahraman hem Saldırı).
static func categories_of(report: Dictionary) -> Array[String]:
	var result: Array[String] = []
	match str(report.get("kind", "")):
		Expeditions.REPORT_SCOUT:
			result.append("scout")
		Expeditions.REPORT_ADVENTURE:
			result.append("hero")
		Expeditions.REPORT_ATTACK:
			result.append("attack")
		Expeditions.REPORT_DEFENSE, Expeditions.REPORT_REBELLION:
			# Köye gelen gözcüler Keşif'te (Görkem, 2026-12-18).
			result.append("scout" if report.get("scout", false) else "defense")
	var hero: Dictionary = report.get("hero", {}) if report.get("hero") is Dictionary else {}
	if not hero.is_empty() and "hero" not in result:
		result.append("hero")
	return result


## Kategori düğmeleri: ad, rapor sayısı ve (varsa) yeni rapor sayısı.
func _refresh_tabs(all_reports: Array[Dictionary]) -> void:
	for entry: Array in CATEGORIES:
		var id: String = entry[0]
		var total := 0
		var fresh := 0
		if id == TEAM:
			var shown := TeamReports.has_team(GameState.data)
			_category_buttons[id].visible = shown
			_category_buttons[id].text = "%s  %d" % [entry[1], TeamReports.for_player(GameState.data).size() if shown else 0]
			_category_buttons[id].set_pressed_no_signal(id == _category)
			continue
		for report in all_reports:
			if id == "all" or id in categories_of(report):
				total += 1
				if _fresh.has(int(report["id"])):
					fresh += 1
		var b := _category_buttons[id]
		b.text = "%s  %d%s" % [entry[1], total, "  ●%d" % fresh if fresh > 0 else ""]
		b.set_pressed_no_signal(id == _category)


func _show_detail(db: GameDb, report: Dictionary) -> void:
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	if report.is_empty():
		return
	var kind := str(report.get("kind", ""))
	var subject := ReportSide.new()
	if report.has("team_owner_name"):
		subject.add_info_text("Takım arkadaşı", "%s raporu" % UiText.with_genitive(str(report["team_owner_name"])), &"AccentLabel")
	subject.add_info_text("Konu", UiText.report_title(db, report), &"ValueLabel")
	subject.add_info_text("Gönderildi", "%s  ·  %s" % [UiText.date_time(float(report["time"])),
			UiText.ago(float(report["time"]), GameClock.now())], &"MutedLabel")
	subject.add_info_text("Sonuç", _outcome(report), &"SuccessLabel" if _good(report) else &"DangerLabel")
	_detail.add_child(subject)
	_add_rounds(db, report)

	match kind:
		Expeditions.REPORT_REBELLION:
			_add_note("İsyan etti: haraç kesildi, yeniden rakibin. Tekrar tabi etmek için savunmasını kır.", &"DangerLabel")
		Expeditions.REPORT_ADVENTURE:
			var hero_side := _own_side(db, report, ReportSide.ROLE_ATTACKER, "Kahraman", {}, {}, {})
			_add_loot(db, hero_side, "Ödül", report.get("loot", {}), 0)
			if report.has("item"):
				hero_side.add_info_text("Eşya", UiText.item_found_text(db, report["item"]),
						&"SuccessLabel" if report["item"]["kept"] else &"WarningLabel")
			if report.has("scroll"):
				hero_side.add_info_text("Parşömen", UiText.scroll_found_text(db, report["scroll"]),
						&"SuccessLabel" if UiText.scroll_report(report["scroll"])["kept"] else &"WarningLabel")
			if report.has("revive"):
				hero_side.add_info_text("Parşömen", UiText.revive_found_text(db, report["revive"]),
						&"SuccessLabel" if bool(report["revive"].get("kept", false)) else &"WarningLabel")
			if report.has("reset"):
				hero_side.add_info_text("Parşömen", UiText.revive_found_text(db, report["reset"], db.hero.items.reset_name),
						&"SuccessLabel" if bool(report["reset"].get("kept", false)) else &"WarningLabel")
			_detail.add_child(hero_side)
		Expeditions.REPORT_SCOUT:
			var scout := _own_side(db, report, ReportSide.ROLE_ATTACKER, "Saldıran", report.get("sent", {}),
					report.get("lost", {}), {})
			if not report.get("win", true):
				scout.add_info_text("Keşif", "Başarısız: hedefin gözcüleri daha güçlüydü, gözcülerin düştü. (Gözleme gücü %s, "
						% UiText.number(int(report.get("attack", 0))) + "hedefinki %s)" % UiText.number(int(report.get("defense", 0))),
						&"WarningLabel")
			elif int(report.get("defense", 0)) > 0:
				scout.add_info_text("Gözcüler", "Hedefin gözcülerini aştın (gözleme gücü %s, hedefinki %s)." % [
						UiText.number(int(report.get("attack", 0))), UiText.number(int(report.get("defense", 0)))],
						&"SuccessLabel")
			_add_loot(db, scout, "Kaynaklar", report.get("stash", {}), 0)
			if report.has("hidden"):
				scout.add_info_text("Sığınakta", "Her kaynaktan %s gizleniyor" % UiText.number(int(report["hidden"])),
						&"MutedLabel")
			var walls: Dictionary = report.get("buildings", {})
			for building_id: Variant in walls:
				if db.buildings.has(str(building_id)):
					scout.add_info_text(db.buildings[str(building_id)].name, "Seviye %d" % int(walls[building_id]))
			if report.has("hero_defends"):
				scout.add_info_text("Kahraman", "Köyü savunuyor" if report["hero_defends"] else "Savunmaya katılmıyor",
						&"MutedLabel")
			_detail.add_child(scout)
			_detail.add_child(_site_side(db, report, report.get("defenders", {}), report.get("defender_losses", {})))
		Expeditions.REPORT_DEFENSE:
			var attacker := ReportSide.new()
			var attacker_name := str(report.get("site_name", ""))
			var npc_attacker := attacker_name.is_empty()
			var title := "Eşkıyalar" if npc_attacker else attacker_name
			var tile := ""
			if str(report.get("site_kind", "")) == MapSite.KIND_CAMP:
				title = "Eşkıyalar  ·  oba %s" % UiText.coord(int(report.get("x", 0)), int(report.get("y", 0)))
			if report.has("x") and report.has("y"):
				tile = MapSite.key_of(int(report["x"]), int(report["y"]))
			if not str(report.get("attacker_village_name", "")).is_empty():
				title += "  ·  köyü: %s" % report["attacker_village_name"]
			attacker.set_header(ReportSide.ROLE_ATTACKER, "Saldıran", title, tile)
			var raid_sent: Dictionary = report.get("sent", {})
			var raid_lost: Dictionary = report.get("lost", {})
			attacker.set_troops(db, _columns(db, raid_sent, npc_attacker, false), raid_sent, raid_lost)
			_add_loot(db, attacker, "Çalınan", report.get("loot", {}), _capacity(db, raid_sent, raid_lost, report),
					capacity_breakdown(db, raid_sent, raid_lost, report))
			_detail.add_child(attacker)
			if not report.get("camp_defense", false):
				_add_joint_sides(db, report, -1)
			# Destek kopyasında savunan köy müttefikin (başlık onun adıyla).
			var host_title := "%s  ·  köyü: %s" % [report.get("host_name", ""), report.get("village_name", "")] \
					if report.get("support_copy", false) or report.get("ally_copy", false) else ""
			var home := _own_side(db, report, ReportSide.ROLE_DEFENDER, "Savunan", report.get("defenders", {}),
					report.get("defender_losses", {}), report.get("healed", {}), host_title)
			for line: Array in UiText.siege_lines(db, report):
				home.add_info_text(str(line[0]), str(line[1]), &"DangerLabel" if line[2] else &"MutedLabel")
			var loyalty_note := UiText.conquest_note(report)
			if not loyalty_note.is_empty():
				home.add_info_text("Sadakat", loyalty_note,
						&"DangerLabel" if str(report["conquest"].get("result", "")) == "conquered" else &"WarningLabel")
			var copy: bool = report.get("support_copy", false) or report.get("ally_copy", false)
			if not copy:
				_add_points(home, report)
			_detail.add_child(home)
			for entry: Variant in report.get("town", []):
				if entry is Dictionary:
					_detail.add_child(_town_side(db, report, entry))
			for entry: Variant in report.get("support", []):
				if entry is Dictionary:
					var support_side := _support_side(db, entry)
					if copy and int(entry.get("owner", 0)) == GameState.data.player.id:
						_add_points(support_side, report)   # kopyadaki puan bakan oyuncunun desteğinin
					_detail.add_child(support_side)
			_add_power(report)
		_:
			var team := report.has("team_owner_name")
			var sent: Dictionary = report.get("sent", {})
			var lost: Dictionary = report.get("lost", {})
			var own := _own_side(db, report, ReportSide.ROLE_ATTACKER, "Saldıran", sent, lost, report.get("healed", {}))
			_add_loot(db, own, "Ganimet", report.get("loot", {}), _capacity(db, sent, lost, report),
					capacity_breakdown(db, sent, lost, report))
			for line: Array in UiText.siege_lines(db, report):
				own.add_info_text(str(line[0]), str(line[1]), &"SuccessLabel" if line[2] else &"WarningLabel")
			var conquest_note := UiText.conquest_note(report)
			if not conquest_note.is_empty():
				var result := str(report["conquest"].get("result", ""))
				own.add_info_text("Fetih", conquest_note, &"SuccessLabel" if result == "conquered"
						else (&"WarningLabel" if result in ["no_slot", "no_conqueror"] else &""))
			match str(report.get("annex", "")):
				"":
					pass
				"annexed":
					own.add_info_text("İlhak", "Vaha %s köyüne ilhak edildi." % _owner_name(report) if team
							else "Vaha köyüne ilhak edildi: üretimin arttı.", &"SuccessLabel")
				_:
					own.add_info_text("İlhak", "İlhak edilemedi." if team
							else UiText.annex_failure(db, GameState.data, str(report["annex"])), &"WarningLabel")
			match str(report.get("vassal", "")):
				"vassal":
					own.add_info_text("Tabiiyet", ("Tabi oldu, haracı %s alacak." % _owner_name(report))
							if team else "Sana tabi oldu: haraç ödeyecek, saldırmayacak.", &"SuccessLabel")
				"no_slot":
					own.add_info_text("Tabiiyet", "Tabi etmek için boş hak yoktu." if team
							else "Tabi etmek için boş hakkın yoktu (%s)." % UiText.vassal_slot_hint(db), &"WarningLabel")
			_add_points(own, report)
			_detail.add_child(own)
			if str(report.get("site_kind", "")) != JointAttacks.SITE_KIND_CAMP:
				_add_joint_sides(db, report, int(report.get("team_owner", GameState.data.player.id)))
			_detail.add_child(_site_side(db, report, report.get("defenders", {}), report.get("defender_losses", {})))
			_add_power(report)


## Raporun sahibinin adı: Takım sekmesinde takım arkadaşı, değilse bakan oyuncu.
static func _owner_name(report: Dictionary) -> String:
	return str(report["team_owner_name"]) if report.has("team_owner_name") else Pvp.display_name(GameState.data.player)


## Oyuncunun kendi tarafı: başlık "Ad · köyü: X", birlik tablosu (kahraman katıldıysa kahraman sütunu) ve
## kahraman satırı.
func _own_side(db: GameDb, report: Dictionary, role: String, badge: String, troops: Dictionary,
		losses: Dictionary, healed: Dictionary, title_override: String = "") -> ReportSide:
	var side := ReportSide.new()
	var title := _owner_name(report)
	var village_name := str(report.get("own_village_name", report.get("village_name", "")))
	if not village_name.is_empty():
		title += "  ·  köyü: %s" % village_name
	if not title_override.is_empty():
		title = title_override
	side.set_header(role, badge, title)
	var hero: Dictionary = report.get("hero", {})
	var columns: Array[String] = [ReportSide.HERO_COLUMN]   # kahraman tek başına (macera)
	if not troops.is_empty() or hero.is_empty():
		columns = _columns(db, troops, false, not hero.is_empty())
	side.set_troops(db, columns, troops, losses, healed, hero)
	var hero_line := UiText.hero_report_line(report)
	if not hero_line.is_empty():
		side.add_info_text("Kahraman", hero_line, &"DangerLabel" if hero.get("died", false) else &"SuccessLabel")
	var ruler_line := UiText.rulers_report_line(db, report)
	if not ruler_line.is_empty():
		var fell: bool = report.get("rulers") is Dictionary and not (report["rulers"].get("fallen", []) as Array).is_empty()
		side.add_info_text("Hükümdar", ruler_line, &"DangerLabel" if fell else &"SuccessLabel")
	return side


## Kasabanın (bitişik köyler) savunmaya katılan başka bir köyü: "Kasaba" etiketi, köyün adı, birlikleri ve kayıpları.
func _town_side(db: GameDb, report: Dictionary, entry: Dictionary) -> ReportSide:
	var side := ReportSide.new()
	var copy: bool = report.get("support_copy", false) or report.get("ally_copy", false)
	var owner := str(report.get("host_name", "")) if copy else _owner_name(report)
	side.set_header(ReportSide.ROLE_DEFENDER, "Kasaba", "%s  ·  köyü: %s" % [owner, entry.get("village_name", "")])
	var troops: Dictionary = entry.get("troops", {})
	side.set_troops(db, _columns(db, troops, false, false), troops, entry.get("losses", {}), entry.get("healed", {}))
	return side


## Ortak saldırının grupları ("joint"): her oyuncu ayrı "Ortak" tarafı (birlikler, kayıplar, ganimet payı);
## `skip_owner` oyuncunun grubu atlanır (kendi tarafı zaten gösterildi; -1 = hiçbiri).
func _add_joint_sides(db: GameDb, report: Dictionary, skip_owner: int) -> void:
	var joint: Dictionary = report.get("joint", {})
	for entry: Variant in joint.get("groups", []):
		if not entry is Dictionary or int((entry as Dictionary).get("owner", 0)) == skip_owner:
			continue
		var side := ReportSide.new()
		side.set_header(ReportSide.ROLE_ATTACKER, "Ortak", str(entry.get("owner_name", "")))
		var troops: Dictionary = entry.get("troops", {})
		side.set_troops(db, _columns(db, troops, false, false), troops, entry.get("losses", {}))
		var loot: Dictionary = entry.get("loot", {})
		var loot_total := 0
		for res_id: Variant in loot:
			loot_total += int(loot[res_id])
		if loot_total > 0:
			side.add_info_text("Ganimet payı", UiText.number(loot_total), &"SuccessLabel")
		if entry.get("hero", false):
			side.add_info_text("Kahraman", "Orduya katıldı", &"MutedLabel")
		_detail.add_child(side)


## Savunmaya katılan bir müttefik desteği: "Destek" etiketi, sahibi ve çıktığı köy, birlikleri ve kayıpları.
func _support_side(db: GameDb, entry: Dictionary) -> ReportSide:
	var side := ReportSide.new()
	var title := str(entry.get("owner_name", ""))
	var from := GameState.data.any_village_by_id(int(entry.get("from_village", 0)))
	if from != null:
		title += "  ·  köyü: %s" % from.name
	side.set_header(ReportSide.ROLE_DEFENDER, "Destek", title)
	var troops: Dictionary = entry.get("troops", {})
	side.set_troops(db, _columns(db, troops, false, false), troops, entry.get("losses", {}), entry.get("healed", {}))
	return side


## Hedef tarafı (oba, vaha, beylik veya başka oyuncunun köyü).
func _site_side(db: GameDb, report: Dictionary, troops: Dictionary, losses: Dictionary) -> ReportSide:
	var side := ReportSide.new()
	var site_kind := str(report.get("site_kind", ""))
	side.set_header(ReportSide.ROLE_DEFENDER, "Savunan", "%s  %s" % [UiText.report_site_name(db, report),
			UiText.coord(int(report.get("x", 0)), int(report.get("y", 0)))],
			MapSite.key_of(int(report.get("x", 0)), int(report.get("y", 0))) if report.has("x") else "")
	var npc := site_kind in [MapSite.KIND_CAMP, MapSite.KIND_OASIS]
	side.set_troops(db, _columns(db, troops, npc, false), troops, losses)
	return side


## Tablo sütunları: NPC tarafında yalnızca bulunan NPC birlikleri; oyuncu birlikleriyle savaşan tarafta tüm
## oyuncu birlikleri (sıfırlar dahil, veri sırasıyla); `with_hero` ise sonda kahraman.
## Birliklerin medeniyeti (ilk sıfırdan büyük oyuncu biriminin); hiç yoksa bakan oyuncununki.
static func _troops_civ(db: GameDb, troops: Dictionary) -> String:
	for id: String in troops:
		if int(troops[id]) > 0 and db.units.has(id) and db.units[id].trainable:
			return db.units[id].civ
	return GameState.data.civilization if GameState.is_running() else ""


static func _columns(db: GameDb, troops: Dictionary, npc: bool, with_hero: bool) -> Array[String]:
	var columns: Array[String] = []
	for id in db.npc_unit_ids:
		if int(troops.get(id, 0)) > 0:
			npc = true
	if npc:
		for id in db.npc_unit_ids:
			if int(troops.get(id, 0)) > 0:
				columns.append(id)
	else:
		columns.append_array(db.units_of(_troops_civ(db, troops)))
	if with_hero:
		columns.append(ReportSide.HERO_COLUMN)
	return columns


## Sağ kalanların ve kahramanın taşıma kapasitesi (iyileşenler ganimet taşımaz; saldıranın taşıma çarpanıyla: Medrese,
## medeniyet, çanta, oyun hızının karekökü). Kahramanınki 2026-12-21'den beri (Görkem: "taşıma kapasitesi 983, taşıdıkları 2.417").
static func _capacity(db: GameDb, troops: Dictionary, losses: Dictionary, report: Dictionary) -> int:
	var total := int(report.get("hero_carry", 0))
	for id: Variant in troops:
		if db.units.has(str(id)):
			total += maxi(0, int(troops[id]) - int(losses.get(id, 0))) * db.units[str(id)].carry
	return floori(total * float(report.get("carry_factor", 1.0)) + 0.0001)


## Kapasitenin kırılımı (üstüne gelince; Görkem 2026-12-21): birlik türleri, kahraman, taban, artışlar (Medrese,
## medeniyet, çanta), oyun hızı ve toplam. Çarpanın kaynakları kayıtlı değilse (eski rapor, ortak saldırı) tek çarpan.
static func capacity_breakdown(db: GameDb, troops: Dictionary, losses: Dictionary, report: Dictionary) -> String:
	var lines := PackedStringArray(["Taşınan / taşıma kapasitesi"])
	var base := 0
	for id: Variant in troops:
		var n := maxi(0, int(troops[id]) - int(losses.get(id, 0)))
		if n > 0 and db.units.has(str(id)) and db.units[str(id)].carry > 0:
			var unit := db.units[str(id)]
			lines.append("%s %s × %s = %s" % [UiText.number(n), unit.name, UiText.number(unit.carry),
					UiText.number(n * unit.carry)])
			base += n * unit.carry
	var hero := int(report.get("hero_carry", 0))
	if hero > 0:
		lines.append("Kahraman %s" % UiText.number(hero))
		base += hero
	lines.append("Taban %s" % UiText.number(base))
	var factor := float(report.get("carry_factor", 1.0))
	if report.get("carry_parts") is Array:
		var parts: Array[Dictionary] = []
		var bonus := 1.0
		for part: Variant in report["carry_parts"]:
			parts.append(part as Dictionary)
			bonus += float((part as Dictionary)["value"])
		if not parts.is_empty():
			lines.append("Artış: " + UiText.value_sources(db, GameState.data, parts))
		if factor / bonus > 1.001:
			lines.append("× %s (oyun hızının karekökü)" % UiText.decimal(factor / bonus))
	elif absf(factor - 1.0) > 0.0001:
		lines.append("× %s (artışlar ve oyun hızı)" % UiText.decimal(factor))
	lines.append("Kapasite %s" % UiText.number(floori(base * factor + 0.0001)))
	return "\n".join(lines)


## Kaynak satırı: kaynak çipleri ve toplam (kapasite verilirse "toplam / kapasite"; `breakdown` üstüne gelince).
## Hepsi sıfırsa yazmaz.
func _add_loot(db: GameDb, side: ReportSide, label: String, amounts: Dictionary, capacity: int,
		breakdown: String = "") -> void:
	var total := 0
	var clean: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		clean[res_id] = int(amounts.get(res_id, 0))
		total += clean[res_id]
	if int(amounts.get(Gold.ID, 0)) > 0:   # altın (hazineye; taşıma kapasitesinden yer)
		clean[Gold.ID] = int(amounts[Gold.ID])
		total += clean[Gold.ID]
	var herd := 0   # sürülen hayvanlar (Livestock): taşıma kapasitesi harcamaz, toplama girmez
	for animal in db.livestock.ids:
		if int(amounts.get(animal, 0)) > 0:
			clean[animal] = int(amounts[animal])
			herd += clean[animal]
	if total <= 0 and herd <= 0:
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var chips := CostChips.new()
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(chips)
	chips.show_cost(db, clean)
	var sum := Label.new()
	sum.theme_type_variation = &"MutedLabel"
	sum.text = "%s / %s" % [UiText.number(total), UiText.number(capacity)] if capacity > 0 else UiText.number(total)
	if capacity > 0:
		sum.tooltip_text = breakdown if not breakdown.is_empty() else "Taşınan / sağ kalanların taşıma kapasitesi"
		sum.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(sum)
	side.add_info(label, row)


func _add_points(side: ReportSide, report: Dictionary) -> void:
	var points: Dictionary = report.get("points", {})
	var parts: PackedStringArray = []
	for key: String in points:
		if float(points[key]) > 0.0:
			parts.append("+%s %s puanı" % [UiText.decimal(float(points[key])), "saldırı" if key == "attack" else "savunma"])
	if not parts.is_empty():
		side.add_info_text("Puan", "  ·  ".join(parts), &"SuccessLabel")


## Savaşın gücü: "Saldırı gücü X  ·  Savunma gücü Y". Dökümü varsa ("power"; BattlePower) her birinin üstüne gelince
## kalem kalem dökümü ipucu olarak açılır (PowerLabel; Görkem, 2026-12-14: üretimin ipucu gibi); eski raporlarda düz
## satır.
func _add_power(report: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var detail: Dictionary = report.get("power") if report.get("power") is Dictionary else {}
	for side_key: String in ["attack", "defense"]:
		if side_key == "defense":
			var dot := Label.new()
			dot.text = "·"
			dot.theme_type_variation = &"MutedLabel"
			row.add_child(dot)
		var side: Dictionary = detail.get(side_key, {})
		if side.is_empty():
			var plain := Label.new()
			plain.theme_type_variation = &"MutedLabel"
			plain.text = "%s gücü %s" % ["Saldırı" if side_key == "attack" else "Savunma",
					UiText.number(float(report.get(side_key, 0)))]
			row.add_child(plain)
			continue
		var power := PowerLabel.new()
		power.theme_type_variation = &"AccentLabel"
		power.setup(side, side_key == "attack")
		row.add_child(power)
	if not detail.is_empty():
		var hint := Label.new()
		hint.theme_type_variation = &"MutedLabel"
		hint.text = "  (ayrıntı için üstüne gel)"
		row.add_child(hint)
	_detail.add_child(row)


## Turlu savaşın özeti (Battles): her tur güçler, kazanan, kayıplar; çekilme ve sonradan katılanlar.
func _add_rounds(db: GameDb, report: Dictionary) -> void:
	var rounds: Array = report.get("rounds", [])
	if rounds.is_empty():
		return
	var side := ReportSide.new()
	var s := GameState.data
	var played := rounds.size()
	var planned := int(report.get("battle_rounds", played))
	side.add_info_text("Turlu savaş", "%d tur oynandı%s" % [played, " (%d planlıydı)" % planned if planned > played else ""],
			&"ValueLabel")
	for entry: Variant in rounds:
		var r: Dictionary = entry
		var attacker_lost := {}
		for owner: Variant in (r.get("attacker_losses", {}) as Dictionary):
			attacker_lost = Combat.plus(Combat._as_troops(attacker_lost), Combat._as_troops(r["attacker_losses"][owner]))
		var text := "saldırı %s / savunma %s · %s kazandı · saldıran −%s · savunan −%s" % [
				UiText.number(int(r["attack"])), UiText.number(int(r["defense"])),
				"saldıran" if bool(r["attacker_won"]) else "savunan",
				UiText.number(Combat.total(Combat._as_troops(attacker_lost))),
				UiText.number(Combat.total(Combat._as_troops(r.get("defender_losses", {}))))]
		for owner_id: Variant in r.get("retreated", []):
			var owner := s.player_by_id(int(owner_id)) if s != null else null
			text += " · %s çekildi" % (Pvp.display_name(owner) if owner != null else "bir saldıran")
		side.add_info_text("Tur %d" % int(r["round"]), text, &"")
	if report.get("retreated", false) and report.get("kind") == Expeditions.REPORT_ATTACK:
		side.add_info_text("Geri çekilme", "Ordun savaştan çekildi: %s daha düştü, ganimet yok." %
				UiText.troops_text(db, report.get("retreat_lost", {})), &"WarningLabel")
	elif report.get("retreated", false):
		side.add_info_text("Geri çekilme", "Saldıranlar savaştan çekildi.", &"SuccessLabel")
	_detail.add_child(side)


func _add_note(text: String, variation: StringName) -> void:
	var note := Label.new()
	note.text = text
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.theme_type_variation = variation
	_detail.add_child(note)


## Oyuncu açısından olumlu sonuç mu (yeşil/kırmızı).
static func _good(report: Dictionary) -> bool:
	if report.get("kind") == Expeditions.REPORT_REBELLION:
		return false
	if report.get("kind") == Expeditions.REPORT_DEFENSE:
		var c: Dictionary = report.get("conquest", {})
		return report.get("win", false) and str(c.get("result", "")) != "conquered"
	return report.get("win", false)


static func _outcome(report: Dictionary) -> String:
	if report.get("kind") == Expeditions.REPORT_REBELLION:
		return "İsyan"
	if report.get("kind") == Expeditions.REPORT_SCOUT or report.get("scout", false):
		return "Keşif"
	if report.get("kind") == Expeditions.REPORT_DEFENSE:
		return "Savunma" if report.get("win", false) else "Baskın"
	if report.get("kind") == Expeditions.REPORT_ADVENTURE:
		return "Macera" if report.get("win", false) else "Kahraman düştü"
	return "Zafer" if report.get("win", false) else "Yenilgi"
