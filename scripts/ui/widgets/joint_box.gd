class_name JointBox
extends VBoxContainer
## Harita karesi panelindeki "ORTAK SALDIRI" bölümü (docs/TASARIM_ORTAK_SALDIRI.md):
##   Rakip oyuncunun köyü: "Ortak saldırı aç" (oyunun önerdiği kampla) ve "Kampı haritadan seç".
##   Kamp seçme kipinde boş kare: "Kampı burada kur" / "Vazgeç".
##   Kamp karesi: takımın kampı (açan, hedef, durum, kamptakiler, yürüyüş süresi; "Saldır!", "İptal et",
##   "Birliklerimi geri çağır") ya da rakibin kampı (yalnızca açan; saldırılabilir).
## Katılma seferi panelin "Birlik gönder" bölümünden (SendTroops.set_join).

## Kamp seçme kipi: rakip köyde "Kampı haritadan seç" deyince açılır (hedefin karesi pick_target).
static var picking := false
static var pick_target := Vector2i.ZERO

var _title := Label.new()
var _text := Label.new()
var _buttons := HFlowContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.theme_type_variation = &"EyebrowLabel"
	add_child(_title)
	_text.theme_type_variation = &"MutedLabel"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)
	_buttons.add_theme_constant_override("h_separation", 8)
	_buttons.add_theme_constant_override("v_separation", 6)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons)
	visible = false


## Rakip oyuncunun köyü (`v`): ortak saldırı açma seçenekleri. Takımı yoksa gizli.
func show_for_target(db: GameDb, s: GameStateData, v: VillageState) -> void:
	_clear()
	visible = JointAttacks.has_team(s)
	if not visible:
		return
	_title.text = "ORTAK SALDIRI"
	var mine := JointAttacks.opened_by(s, s.player.id)
	if mine != null:
		var target := s.any_village_by_id(mine.target_village)
		_text.text = "Açık bir ortak saldırın var (hedef: %s). Aynı anda tek ortak saldırı açabilirsin." % (
				target.name if target != null else "?")
		if mine.is_gathering():
			_add_button("Kampa git", false, _select_tile.bind(mine.x, mine.y))
		return
	var camp := JointAttacks.suggest_camp(db, s, v.x, v.y)
	var code := JointAttacks.check_open(db, s, v.x, v.y, camp.x, camp.y)
	if camp == Vector2i(v.x, v.y):
		_text.text = "Bu köyün çevresinde kamp kurulacak boş kare yok."
		return
	if code != JointAttacks.RESULT_OK:
		_text.text = UiText.joint_failure(code)
		return
	_text.text = ("Takım arkadaşlarınla ordularınızı haritadaki bir kampta toplayıp bu köye tek ordu olarak saldırın. "
			+ "Önerilen kamp %s, hedefe %s kare. Kamp rakiplere görünür, saldırılabilir; \"Saldır\" demezsen %s oyun "
			+ "saati sonra dağılır.") % [UiText.coord(camp.x, camp.y),
			UiText.decimal(World.distance_between(camp.x, camp.y, v.x, v.y)), UiText.decimal(db.teams.joint_camp_hours)]
	_add_button("Ortak saldırı aç  ·  kamp %s" % UiText.coord(camp.x, camp.y), true, _open.bind(v.x, v.y, camp.x, camp.y))
	_add_button("Kampı haritadan seç", false, func() -> void:
		picking = true
		pick_target = Vector2i(v.x, v.y)
		_select_tile(camp.x, camp.y))


## Kamp seçme kipinde boş kare (`xy`). Kip kapalıysa (ya da hedef yoksa) false.
func show_pick(db: GameDb, s: GameStateData, xy: Vector2i) -> bool:
	_clear()
	if not picking:
		visible = false
		return false
	var target := Pvp.target_village(s, pick_target.x, pick_target.y)
	if target == null:
		picking = false
		visible = false
		return false
	visible = true
	_title.text = "KAMP YERİ SEÇ"
	var code := JointAttacks.check_open(db, s, target.x, target.y, xy.x, xy.y)
	var lines: PackedStringArray = ["Hedef: %s %s. Bu kare hedefe %s kare." % [target.name,
			UiText.coord(target.x, target.y), UiText.decimal(World.distance_between(xy.x, xy.y, target.x, target.y))]]
	if code == JointAttacks.RESULT_OK:
		lines.append("Haritada başka boş bir kareye tıklayarak da seçebilirsin.")
		_add_button("Kampı burada kur", true, _open.bind(target.x, target.y, xy.x, xy.y))
	else:
		lines.append(UiText.joint_failure(code))
	_add_button("Vazgeç", false, func() -> void:
		picking = false
		_select_tile(target.x, target.y))
	_text.text = "\n".join(lines)
	return true


## Kamp karesi: takımın kampı (ayrıntılar ve düğmeler) ya da rakibin kampı.
func show_for_camp(db: GameDb, s: GameStateData, joint: JointAttack) -> void:
	_clear()
	visible = true
	var opener := s.player_by_id(joint.owner)
	var opener_name := PlayerColors.display_name(opener) if opener != null else "?"
	if joint.hidden or not JointAttacks.is_member(s, joint, s.player.id):
		_title.text = "RAKİP KAMPI"
		_text.text = ("%s ve takımının ortak saldırı kampı: ordular burada toplanıyor, hedefleri bilinmiyor. Yağma "
				+ "yollayıp kampı dağıtabilir ya da keşfedebilirsin (kampta Sur ve köy bonusu yok).") % opener_name
		return
	_title.text = "ORTAK SALDIRI"
	var now := GameClock.now()
	var target := s.any_village_by_id(joint.target_village)
	var lines: PackedStringArray = []
	lines.append("Açan: %s" % opener_name)
	if target != null:
		lines.append("Hedef: %s · %s %s" % [target.name, PlayerColors.display_name(s.owner_of(target)),
				UiText.coord(target.x, target.y)])
	lines.append("Durum: toplanıyor, \"Saldır\" denmezse %s sonra dağılır" % UiText.duration(joint.expires_time - now))
	if joint.groups.is_empty():
		lines.append("Kampta henüz asker yok.")
	else:
		lines.append("Kamptakiler:")
		for group in joint.groups:
			var owner := s.player_by_id(group.owner)
			var extras: PackedStringArray = []
			if group.hero:
				extras.append("kahraman")
			for ruler_id in group.rulers:
				extras.append(Rulers.name_of(db, ruler_id))
			lines.append("  %s: %s%s" % [PlayerColors.display_name(owner) if owner != null else "?",
					UiText.troops_text(db, group.troops), (" + " + ", ".join(extras)) if not extras.is_empty() else ""])
		lines.append("Kamptan hedefe yürüyüş: %s (en yavaş grupla)" % UiText.duration(JointAttacks.march_time(db, s, joint)))
	var coming: Dictionary[String, int] = {}
	for move in s.moves:
		if move.type == Expedition.TYPE_JOIN and move.target_id == joint.id:
			coming = Combat.plus(coming, move.troops)
	if not coming.is_empty():
		lines.append("Kampa yürüyen birliklerin: %s" % UiText.troops_text(db, coming))
	_text.text = "\n".join(lines)
	if joint.owner == s.player.id:
		var launch := _add_button("Saldır!  ·  ordu hedefe yürür", true,
				func() -> void: GameState.request_launch_joint_attack(joint.id))
		launch.disabled = Combat.total(joint.troops()) <= 0
		launch.tooltip_text = "Kamptaki herkes tek ordu olarak yürür; kampa henüz varmamış birlikler evine döner."
		_add_button("İptal et", false, func() -> void: GameState.request_cancel_joint_attack(joint.id))
	if joint.groups.any(func(g: JointGroup) -> bool: return g.owner == s.player.id):
		_add_button("Birliklerimi geri çağır", false, func() -> void: GameState.request_recall_joint_group(joint.id))


func hide_box() -> void:
	_clear()
	visible = false


func _open(target_x: int, target_y: int, camp_x: int, camp_y: int) -> void:
	if GameState.request_open_joint_attack(target_x, target_y, camp_x, camp_y):
		picking = false
		_select_tile(camp_x, camp_y)


static func _select_tile(x: int, y: int) -> void:
	EventBus.selection_requested.emit("tile", "%d,%d" % [x, y])


func _add_button(text: String, accent: bool, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"AccentButton" if accent else &"GhostButton"
	button.focus_mode = Control.FOCUS_NONE
	# Basınca tetiklenir: panel sık yenilenir (bkz. SelectionPanel).
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.pressed.connect(func() -> void: action.call())
	_buttons.add_child(button)
	return button


func _clear() -> void:
	for child in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()
	_title.text = ""
	_text.text = ""
