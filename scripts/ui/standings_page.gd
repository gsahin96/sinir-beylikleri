extends PanelContainer
## İstatistikler sayfası (7. sekme; üst çubuktaki unvan/ZP düğmesiyle de açılır; tur bitince sonuç): turun kalan
## süresi veya sonucu, alt sekmeler:
##   Oyuncular   — oyuncular + rakip beylikler; ZP / nüfus / saldırı / savunma sıralaması, unvan, köy sayısı, bölge
##   Köyler      — dünyadaki en kalabalık köyler (oyuncu köyleri ve beylik merkezleri)
##   Kahramanlar — oyuncuların kahramanları: seviye ve deneyim
##   Unvanlar    — unvan tablosu ve sıradakine ilerleme
##   Genel       — dünya özeti (oyuncu, köy, nüfus, beylikler, harita, tur)
## Yalnızca okur. Diğer oyuncuların bilgisi sunucu görüntüsündeki herkese açık kısımdan (ViewBuilder.public_player).

const PAGE_ID := "standings"
const CATEGORY_NAMES := {"vp": "ZP", "population": "Nüfus", "attack": "Saldırı", "defense": "Savunma"}
## Özet satırında kategori adı bulunma ekiyle.
const CATEGORY_LOCATIVE := {"vp": "ZP'de", "population": "nüfusta", "attack": "saldırıda", "defense": "savunmada"}
const SECTIONS: Array = [["players", "Oyuncular"], ["alliances", "Takımlar"], ["villages", "Köyler"],
		["heroes", "Kahramanlar"],
		["titles", "Unvanlar"], ["general", "Genel"]]
## Köyler listesinde en fazla satır.
const VILLAGE_ROWS := 40
## Kaydırılan alanın yüksekliği (piksel).
const SCROLL_HEIGHT := 700
## Açıkken en sık yenileme (gerçek saniye).
const REFRESH_SEC := 1.0
const HERO_PORTRAIT_SIZE := 36

var _status := Label.new()
var _result := Label.new()
var _section := "players"
var _section_buttons: Dictionary[String, Button] = {}
var _sort_key := "vp"
var _content := VBoxContainer.new()
var _next_refresh := 0.0


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(func(view_id: String) -> void:
		visible = view_id == PAGE_ID
		_refresh())
	EventBus.state_loaded.connect(_refresh)
	EventBus.round_ended.connect(_refresh)
	EventBus.title_changed.connect(_refresh)
	EventBus.villages_changed.connect(_refresh)
	EventBus.alliances_changed.connect(_refresh)
	EventBus.simulation_advanced.connect(func(now: float) -> void:
		if visible and now >= _next_refresh:
			_refresh())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		EventBus.view_requested.emit("")


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "İstatistikler"
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.pressed.connect(func() -> void: EventBus.view_requested.emit(""))
	header.add_child(title)
	header.add_child(close)
	column.add_child(header)
	_status.theme_type_variation = &"MutedLabel"
	column.add_child(_status)
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.visible = false
	column.add_child(_result)
	var sections := HBoxContainer.new()
	sections.add_theme_constant_override("separation", 8)
	for entry: Array in SECTIONS:
		var key: String = entry[0]
		var button := Button.new()
		button.text = entry[1]
		button.toggle_mode = true
		button.theme_type_variation = &"TabButton"
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void:
			_section = key
			_refresh())
		sections.add_child(button)
		_section_buttons[key] = button
	column.add_child(sections)
	column.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, SCROLL_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_theme_constant_override("separation", 12)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(_content)
	column.add_child(scroll)


func _refresh() -> void:
	if not visible or not GameState.is_running():
		return
	_next_refresh = GameClock.now() + REFRESH_SEC
	var db := GameState.db
	var s := GameState.data
	for key in _section_buttons:
		_section_buttons[key].set_pressed_no_signal(key == _section)
	if s.round_over:
		_status.text = "Tur bitti (%s oyun günü)." % UiText.number(roundi(db.victory.round_days))
		_result.visible = true
		var won := Victory.player_won(s)
		var winner := Victory.winner_row(s)
		if won:
			_result.text = "Kazandınız! En çok Zafer Puanı takımınızın (%s)." % winner["name"] \
					if winner["kind"] == Victory.HOLDER_ALLIANCE else "Kazandın! En çok Zafer Puanı senin."
		else:
			_result.text = "Turu %s kazandı." % str(winner["name"]) if not winner.is_empty() else "Tur bitti."
		_result.theme_type_variation = &"SuccessLabel" if won else &"WarningLabel"
	else:
		_result.visible = false
		_status.text = "Tur: %s kaldı (%s / %s oyun günü)" % [UiText.duration(
				Victory.days_left(db, s) * Victory.SECONDS_PER_DAY / maxf(s.speed, 0.001)),
				UiText.number(floori(s.round_elapsed_days)), UiText.number(roundi(db.victory.round_days))]
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	match _section:
		"players":
			_fill_players(db, s)
		"alliances":
			_fill_alliances(db, s)
		"villages":
			_fill_villages(db, s)
		"heroes":
			_fill_heroes(db, s)
		"titles":
			_fill_titles(db, s)
		_:
			_fill_general(db, s)


# --- Oyuncular ---

func _fill_players(db: GameDb, s: GameStateData) -> void:
	var rows: Array[Dictionary] = s.round_result.duplicate() if s.round_over else Victory.standings(db, s)
	Victory.sort_standings(rows, _sort_key)
	_content.add_child(_sort_buttons())
	var places: PackedStringArray = []
	for key in Victory.RANK_KEYS:
		places.append("%s %d." % [CATEGORY_LOCATIVE[key], Victory.player_rank(rows, key, s.player.id)])
	_content.add_child(_label("Yerin: %s" % ", ".join(places), &""))

	var grid := _grid(10)
	for heading: String in ["", "Oyuncu / rakip", "Unvan", "Köy", "Nüfus", "ZP", "Günde", "Saldırı", "Savunma", "Bölge"]:
		_cell(grid, heading, &"EyebrowLabel")
	for i in rows.size():
		var row: Dictionary = rows[i]
		var mine := Victory.is_own_row(s, row)
		var variation := &"AccentLabel" if mine else &""
		var player := s.player_by_id(int(row.get("player_id", 0))) if row.get("kind") == Victory.HOLDER_PLAYER else null
		_cell(grid, "%d." % (i + 1), variation)
		var tag := UiText.alliance_tag(s, player.id) if player != null else ""
		var shown := ("%s %s" % [row["name"], tag]).strip_edges()
		_cell(grid, "Sen · %s" % shown if mine else shown, variation)
		_cell(grid, db.title_name_for(player.civilization, player.title_rank) if player != null \
				else UiText.rival_kind(db, str(row.get("civ", "")), true),
				variation)
		_cell(grid, str(int(row.get("villages", player.villages.size() if player != null else 1))), variation)
		_cell(grid, UiText.number(int(row.get("population", 0))), variation)
		_cell(grid, UiText.number(floori(float(row.get("vp", 0.0)))), variation)
		_cell(grid, "+%s" % UiText.decimal(float(row.get("vp_per_day", 0.0))), variation)
		_cell(grid, UiText.number(floori(float(row.get("attack", 0.0)))), variation)
		_cell(grid, UiText.number(floori(float(row.get("defense", 0.0)))), variation)
		_cell(grid, str(int(row.get("regions", 0))), variation)
	_content.add_child(grid)
	_content.add_child(HSeparator.new())
	var rules := _label(("Harita, rakiplerin (%s) çevresinde bölgelere ayrılır. Bölgeyi, bölgedeki köylerinin nüfusu " \
			+ "en yüksek olan tutar (beylikler de yarışır; takımda üyelerin nüfusu toplanır) ve her gün ZP kazanır. ZP " \
			+ "bölgedeki köylerde nüfusa göre paylaşılıp birikir. Bir köyü Reis ile fethedersen birikmiş ZP'siyle birlikte " \
			+ "senin olur; Mancınık bir köyün Konak'ını 0'a indirirse (başkentte inmez) ZP'si silinir. Tabi rakip ZP'sini " \
			+ "kendine biriktirmeye devam eder. Tur bitince en çok ZP'si olan " \
			+ "kazanır. Saldırı ve savunma puanı savaşta öldürülen düşmanlardan gelir; rakiplerin nüfusu, fethedilince " \
			+ "dönüşecekleri köyün nüfusudur.") % Civilizations.rival_kinds_text(db), &"MutedLabel")
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(rules)


# --- Takımlar ---

## Takım sıralaması: her takım tek satır (üyelerin toplamları), takımsız oyuncular ve beylikler kendi satırlarıyla.
## Tur sonunda kazanan bu sıralamada ZP'de birinci olan takımdır.
func _fill_alliances(db: GameDb, s: GameStateData) -> void:
	if not s.is_multiplayer():
		_content.add_child(_label("Takımlar çevrimiçi oyunda, oyun kurulurken seçilir (ör. 2'ye 2). Takım arkadaşları tur sonunda birlikte kazanır.",
				&"MutedLabel"))
		return
	var rows: Array[Dictionary] = s.round_teams.duplicate() if s.round_over and not s.round_teams.is_empty() \
			else Victory.team_standings(db, s)
	Victory.sort_standings(rows, _sort_key)
	_content.add_child(_sort_buttons())
	var places: PackedStringArray = []
	for key in Victory.RANK_KEYS:
		places.append("%s %d." % [CATEGORY_LOCATIVE[key], Victory.team_rank(s, rows, key)])
	var own_alliance := Alliances.of(s, s.player.id)
	_content.add_child(_label("%s: %s" % ["Takımının yeri" if own_alliance != null else "Yerin", ", ".join(places)], &""))
	var grid := _grid(9)
	for heading: String in ["", "Takım / oyuncu / rakip", "Üyeler", "Nüfus", "ZP", "Günde", "Saldırı", "Savunma", "Bölge"]:
		_cell(grid, heading, &"EyebrowLabel")
	for i in rows.size():
		var row: Dictionary = rows[i]
		var mine := Victory.is_own_team(s, row)
		var variation := &"AccentLabel" if mine else &""
		var members := ""
		if row["kind"] == Victory.HOLDER_ALLIANCE:
			var names := PackedStringArray()
			for member: Variant in row.get("members", []):
				var p := s.player_by_id(int(member))
				names.append("Sen" if p == s.player else (Pvp.display_name(p) if p != null else "?"))
			members = ", ".join(names)
		elif row["kind"] == Victory.HOLDER_PLAYER:
			members = "takımsız"
		else:
			members = UiText.rival_kind(db, str(row.get("civ", "")))
		_cell(grid, "%d." % (i + 1), variation)
		_cell(grid, str(row["name"]), variation)
		_cell(grid, members, variation)
		_cell(grid, UiText.number(int(row.get("population", 0))), variation)
		_cell(grid, UiText.number(floori(float(row.get("vp", 0.0)))), variation)
		_cell(grid, "+%s" % UiText.decimal(float(row.get("vp_per_day", 0.0))), variation)
		_cell(grid, UiText.number(floori(float(row.get("attack", 0.0)))), variation)
		_cell(grid, UiText.number(floori(float(row.get("defense", 0.0)))), variation)
		_cell(grid, str(int(row.get("regions", 0))), variation)
	_content.add_child(grid)
	_content.add_child(HSeparator.new())
	var rules := _label("Tur sonunda her takımın üyelerinin Zafer Puanı toplamı yarışır ve en çok ZP'si olan (takım, "
			+ "takımsız oyuncu veya rakip) kazanır; kazanan takımın tüm üyeleri kazanmış olur. Takım arkadaşları "
			+ "birbirine saldıramaz, birbirinin köyüne destek birliği gönderebilir.", &"MutedLabel")
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(rules)


# --- Köyler ---

## Tüm oyuncu köyleri ve beylik merkezleri, nüfusa göre (ilk VILLAGE_ROWS).
func _fill_villages(db: GameDb, s: GameStateData) -> void:
	var rows: Array[Dictionary] = []
	for p in s.players:
		for v in p.villages:
			rows.append({"name": v.name, "owner": Pvp.display_name(p), "mine": p == s.player,
					"population": Economy.village_population(db, v), "x": v.x, "y": v.y,
					"kind": "Başkent" if v.capital else "Köy"})
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival():
			rows.append({"name": site.name, "owner": "Tabi" if site.vassal else "Bağımsız", "mine": false,
					"population": Rivals.template_population(db, site.level), "x": site.x, "y": site.y,
					"kind": "%s · Sv %d" % [UiText.rival_kind(db, site.civ, true), site.level]})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["population"]) > int(b["population"]))
	_content.add_child(_label("Dünyadaki en kalabalık köyler (%d köy ve rakip)." % rows.size(), &"MutedLabel"))
	var grid := _grid(6)
	for heading: String in ["", "Köy", "Sahibi", "Tür", "Nüfus", "Konum"]:
		_cell(grid, heading, &"EyebrowLabel")
	for i in mini(rows.size(), VILLAGE_ROWS):
		var row: Dictionary = rows[i]
		var variation := &"AccentLabel" if row["mine"] else &""
		_cell(grid, "%d." % (i + 1), variation)
		_cell(grid, str(row["name"]), variation)
		_cell(grid, "Sen" if row["mine"] else str(row["owner"]), variation)
		_cell(grid, str(row["kind"]), variation)
		_cell(grid, UiText.number(int(row["population"])), variation)
		_cell(grid, UiText.coord(int(row["x"]), int(row["y"])), variation)
	_content.add_child(grid)


# --- Kahramanlar ---

func _fill_heroes(db: GameDb, s: GameStateData) -> void:
	var players := s.players.duplicate()
	players.sort_custom(func(a: PlayerState, b: PlayerState) -> bool: return a.hero_xp > b.hero_xp)
	_content.add_child(_label("Oyuncuların kahramanları, deneyime göre. Kahraman öldürdüğü düşmanlardan ve "
			+ "maceralardan deneyim kazanır.", &"MutedLabel"))
	var grid := _grid(6)
	for heading: String in ["", "", "Kahraman", "Oyuncu", "Seviye", "Deneyim"]:
		_cell(grid, heading, &"EyebrowLabel")
	for i in players.size():
		var p: PlayerState = players[i]
		var mine := p == s.player
		var variation := &"AccentLabel" if mine else &""
		_cell(grid, "%d." % (i + 1), variation)
		grid.add_child(Portraits.rect(db, Portraits.hero_id(db, p.civilization), HERO_PORTRAIT_SIZE))
		_cell(grid, p.hero_name if not p.hero_name.is_empty() else db.hero.name, variation)
		_cell(grid, "Sen" if mine else Pvp.display_name(p), variation)
		_cell(grid, str(Hero.level_for_xp(db, p.hero_xp)), variation)
		_cell(grid, UiText.number(floori(p.hero_xp)), variation)
	_content.add_child(grid)


# --- Unvanlar ---

## Unvan tablosu: unvan, şartlar, köy hakkı, açtıkları; alınanlar yeşil, şu anki vurgulu.
func _fill_titles(db: GameDb, s: GameStateData) -> void:
	var population := Titles.total_population(db, s)
	var regions := Titles.regions_held(s)
	var next := Titles.next(db, s)
	var progress := Label.new()
	progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if next.is_empty():
		progress.text = "En yüksek unvandasın: %s." % Titles.current(db, s)["name"]
	else:
		var need: PackedStringArray = ["nüfus %s / %s" % [UiText.number(population), UiText.number(int(next["min_population"]))]]
		if int(next["min_regions"]) > 0:
			need.append("bölge %d / %d" % [regions, int(next["min_regions"])])
		progress.text = "Unvanın %s. Sıradaki %s: %s." % [Titles.current(db, s)["name"], next["name"], ", ".join(need)]
	_content.add_child(progress)
	var grid := _grid(4)
	for heading: String in ["Unvan", "Şart", "Köy hakkı", "Açtıkları"]:
		_cell(grid, heading, &"EyebrowLabel")
	for rank in db.titles.titles.size():
		var title: Dictionary = db.titles.titles[rank]
		var variation := &"AccentLabel" if rank == s.title_rank else (&"SuccessLabel" if rank < s.title_rank else &"")
		var needs: PackedStringArray = []
		if int(title["min_population"]) > 0:
			needs.append("nüfus %s" % UiText.number(int(title["min_population"])))
		if int(title["min_regions"]) > 0:
			needs.append("%d bölge" % int(title["min_regions"]))
		var unlocks: PackedStringArray = []
		for unit_id in Civilizations.units(db, GameState.data):
			if db.units[unit_id].requires_title == title["id"]:
				unlocks.append(db.units[unit_id].name)
		for building_id in db.building_ids:
			if db.buildings[building_id].requires_title == title["id"]:
				unlocks.append(db.buildings[building_id].name)
		_cell(grid, ("✓ " if rank <= s.title_rank else "") + str(title["name"]), variation)
		_cell(grid, ", ".join(needs) if not needs.is_empty() else "başlangıç", variation)
		_cell(grid, str(int(title["village_slots"])), variation)
		_cell(grid, ", ".join(unlocks) if not unlocks.is_empty() else "—", variation)
	_content.add_child(grid)
	if s.players.size() > 1:
		_content.add_child(HSeparator.new())
		var others := _grid(2)
		_cell(others, "Oyuncu", &"EyebrowLabel")
		_cell(others, "Unvan", &"EyebrowLabel")
		for p in s.players:
			var variation := &"AccentLabel" if p == s.player else &""
			_cell(others, "Sen" if p == s.player else Pvp.display_name(p), variation)
			_cell(others, db.title_name_for(p.civilization, p.title_rank), variation)
		_content.add_child(others)


# --- Genel ---

func _fill_general(db: GameDb, s: GameStateData) -> void:
	var villages := 0
	var population := 0
	var biggest := ""
	var biggest_pop := -1
	for p in s.players:
		for v in p.villages:
			villages += 1
			var pop := Economy.village_population(db, v)
			population += pop
			if pop > biggest_pop:
				biggest_pop = pop
				biggest = "%s (%s, %s)" % [v.name, Pvp.display_name(p), UiText.number(pop)]
	var rivals := 0
	var vassals := 0
	var camps := 0
	var oases := 0
	var annexed := 0
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival():
			rivals += 1
			vassals += 1 if site.vassal else 0
		elif site.is_camp():
			camps += 1
		elif site.is_oasis():
			oases += 1
			annexed += 1 if site.annexed else 0
	var held := 0
	for region in s.regions:
		if Victory.holder(s, region) is VillageState:
			held += 1
	var attack := 0.0
	var defense := 0.0
	for p in s.players:
		attack += p.attack_points
		defense += p.defense_points
	var size := 2 * World.radius(db, s) + 1
	var lines: Array = [
		["Dünya", "Çok oyunculu" if s.is_multiplayer() else "Tek oyunculu"],
		["Harita", "%d × %d kare" % [size, size]],
		["Oyun hızı", "×%d" % s.speed],
		["Tur", "%s / %s oyun günü" % [UiText.number(floori(s.round_elapsed_days)), UiText.number(roundi(db.victory.round_days))]],
		["Oyuncu", str(s.players.size())],
		["Oyuncu köyü", str(villages)],
		["Toplam nüfus", UiText.number(population)],
		["Oyuncu başına nüfus", UiText.number(roundi(float(population) / maxi(1, s.players.size())))],
		["En kalabalık köy", biggest if not biggest.is_empty() else "—"],
		["Rakip (%s)" % Civilizations.rival_kinds_text(db, "ve"), "%d (%d tabi)" % [rivals, vassals]],
		["Bölge", "%d (oyuncuların elinde %d)" % [s.regions.size(), held]],
		["Eşkıya obası", str(camps)],
		["Vaha", "%d (%d ilhaklı)" % [oases, annexed]],
		["Toplam saldırı / savunma puanı", "%s / %s" % [UiText.number(floori(attack)), UiText.number(floori(defense))]],
	]
	var grid := _grid(2)
	for line: Array in lines:
		_cell(grid, str(line[0]), &"MutedLabel")
		_cell(grid, str(line[1]), &"")
	_content.add_child(grid)


# --- Yardımcılar ---

## "Sırala: ZP / Nüfus / Saldırı / Savunma" düğmeleri (seçilen _sort_key).
func _sort_buttons() -> HBoxContainer:
	var categories := HBoxContainer.new()
	categories.add_theme_constant_override("separation", 8)
	var sort_label := Label.new()
	sort_label.text = "Sırala:"
	sort_label.theme_type_variation = &"MutedLabel"
	categories.add_child(sort_label)
	for key in Victory.RANK_KEYS:
		var button := Button.new()
		button.text = CATEGORY_NAMES[key]
		button.toggle_mode = true
		button.button_pressed = key == _sort_key
		button.theme_type_variation = &"TabButton"
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void:
			_sort_key = key
			_refresh())
		categories.add_child(button)
	return categories


static func _title_of(db: GameDb, rank: int) -> String:
	return str(db.titles.titles[clampi(rank, 0, db.titles.titles.size() - 1)]["name"])


func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 8)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return grid


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	return label


func _cell(grid: GridContainer, text: String, variation: StringName) -> void:
	var label := _label(text, variation)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(label)
