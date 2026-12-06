class_name AllianceBox
extends VBoxContainer
## Elçilik panelindeki "İttifak" bölümü (bkz. Alliances): ittifak yokken gelen davetler (Katıl / Reddet) ve kurma
## formu; ittifaktayken üyeler (kurucu ★; kurucu çıkarabilir), davet etme ve bekleyen davetler (kurucu), ayrılma
## (iki tıklamayla). Tek oyunculuda yalnızca bilgi. Durumu yalnızca okur, değişiklikleri GameState.request_* ister.
## Ad/kısaltma alanları kalıcıdır (yazılanlar yenilemede kaybolmaz); geri kalanı ittifak durumu değişince yeniden kurulur.

const LEAVE_CONFIRM_MS := 4000

var _info := Label.new()
var _dynamic := VBoxContainer.new()
var _found_box := VBoxContainer.new()
var _name_edit := LineEdit.new()
var _tag_edit := LineEdit.new()
var _found_button := Button.new()
var _found_reason := Label.new()
var _signature := ""
var _leave_armed_until := 0


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "İTTİFAK"
	title.theme_type_variation = &"EyebrowLabel"
	add_child(title)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.theme_type_variation = &"MutedLabel"
	add_child(_info)
	_dynamic.add_theme_constant_override("separation", 6)
	_dynamic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dynamic)

	_found_box.add_theme_constant_override("separation", 6)
	_found_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var found_title := Label.new()
	found_title.text = "Yeni ittifak kur"
	found_title.theme_type_variation = &"ValueLabel"
	_found_box.add_child(found_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_edit.placeholder_text = "İttifak adı"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tag_edit.placeholder_text = "Kısaltma"
	_tag_edit.custom_minimum_size = Vector2(110, 0)
	_name_edit.text_submitted.connect(func(_t: String) -> void: _found())
	_tag_edit.text_submitted.connect(func(_t: String) -> void: _found())
	row.add_child(_name_edit)
	row.add_child(_tag_edit)
	_found_box.add_child(row)
	_found_reason.theme_type_variation = &"DangerLabel"
	_found_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_found_box.add_child(_found_reason)
	_found_button.text = "İttifak kur"
	_found_button.focus_mode = Control.FOCUS_NONE
	_found_button.pressed.connect(_found)
	_found_box.add_child(_found_button)
	add_child(_found_box)


func _ready() -> void:
	EventBus.alliances_changed.connect(func() -> void: refresh(GameState.db, GameState.data, true))
	EventBus.villages_changed.connect(func() -> void: refresh(GameState.db, GameState.data, true))


## Bölümü durumdan kurar; `force` değilse ittifak durumu değişmediyse dokunmaz.
func refresh(db: GameDb, s: GameStateData, force: bool = false) -> void:
	if not visible or s == null:
		return
	if _name_edit.max_length != db.alliances.name_max_length:
		_name_edit.max_length = db.alliances.name_max_length   # her yenilemede atanmaz (yazılanı bozar)
	if _tag_edit.max_length != db.alliances.tag_max_length:
		_tag_edit.max_length = db.alliances.tag_max_length
	var now := GameClock.now()
	var me := s.player.id
	var alliance_dicts := []
	for entry in s.alliances:
		alliance_dicts.append(entry.to_dict())
	var signature := JSON.stringify([alliance_dicts, Alliances.embassy_level(db, s.player),
			s.player.alliance_cooldown_until > now, s.players.size(), s.is_multiplayer()])
	if signature == _signature and not force:
		return
	_signature = signature
	for child in _dynamic.get_children():
		child.queue_free()
	if not s.is_multiplayer():
		_info.text = "İttifaklar çevrimiçi oyunda kurulur: müttefikler birbirine saldıramaz ve tur sonunda birlikte " \
				+ "kazanır. Tek oyunculuda Elçilik tabiiyet hakkı verir."
		_found_box.visible = false
		return
	var alliance := Alliances.of(s, me)
	if alliance == null:
		_fill_free(db, s, now)
	else:
		_fill_member(db, s, alliance)


func release_input_focus() -> void:
	_name_edit.release_focus()
	_tag_edit.release_focus()


## İttifakı olmayan oyuncu: gelen davetler ve kurma formu.
func _fill_free(db: GameDb, s: GameStateData, now: float) -> void:
	var me := s.player.id
	var text := "Bir ittifakta değilsin. Elçilik %d ile davet edildiğin ittifaka katılabilir, Elçilik %d ile kendi " \
			% [Alliances.join_level(db), Alliances.found_level(db)] + "ittifakını kurabilirsin (en fazla %d üye)." \
			% db.alliances.max_members
	if s.player.alliance_cooldown_until > now:
		text += "\nYeni ittifak için %s beklemelisin." % UiText.duration(s.player.alliance_cooldown_until - now)
	_info.text = text
	var invitations := Alliances.invitations_for(s, me)
	if not invitations.is_empty():
		var heading := Label.new()
		heading.text = "Davetler"
		heading.theme_type_variation = &"ValueLabel"
		_dynamic.add_child(heading)
	for alliance in invitations:
		var row := _row()
		row.add_child(_label("%s [%s] · %d / %d üye" % [alliance.name, alliance.tag, alliance.members.size(),
				db.alliances.max_members], true))
		var check := Alliances.check_accept(db, s, me, alliance.id, now)
		var alliance_id := alliance.id
		var join := _button("Katıl", func() -> void: GameState.request_accept_alliance(alliance_id), false)
		join.disabled = check != Alliances.RESULT_OK
		join.tooltip_text = UiText.alliance_failure(db, check) if join.disabled else ""
		row.add_child(join)
		row.add_child(_button("Reddet", func() -> void: GameState.request_decline_alliance(alliance_id)))
		_dynamic.add_child(row)
		if join.disabled:
			var reason := _label(UiText.alliance_failure(db, check))
			reason.theme_type_variation = &"DangerLabel"
			_dynamic.add_child(reason)
	_found_box.visible = true
	var base := Alliances.check_free(db, s, me, Alliances.found_level(db), now)
	_found_button.disabled = base != Alliances.RESULT_OK
	_found_reason.text = UiText.alliance_failure(db, base) if _found_button.disabled else ""
	_found_reason.visible = _found_button.disabled


## Üye: ittifak, üyeler, (kurucu) davet ve bekleyen davetler, ayrılma.
func _fill_member(db: GameDb, s: GameStateData, alliance: Alliance) -> void:
	_found_box.visible = false
	var me := s.player.id
	var founder := alliance.founder == me
	_info.text = "Müttefiklerin birbirine sefer gönderemez; tur sonunda ittifakın Zafer Puanı toplamı yarışır."
	var title := _label("%s [%s] · %d / %d üye" % [alliance.name, alliance.tag, alliance.members.size(),
			db.alliances.max_members])
	title.theme_type_variation = &"TitleLabel"
	_dynamic.add_child(title)
	for pid in alliance.members:
		var p := s.player_by_id(pid)
		if p == null:
			continue
		var row := _row()
		var population := 0
		for v in p.villages:
			population += Economy.village_population(db, v)
		var name_text := "%s%s%s" % ["★ " if pid == alliance.founder else "", PlayerColors.display_name(p),
				" (sen)" if pid == me else ""]
		row.add_child(_label("%s · %d köy · nüfus %s" % [name_text, p.villages.size(), UiText.number(population)], true))
		if founder and pid != me:
			row.add_child(_button("Çıkar", func() -> void: GameState.request_kick_from_alliance(pid)))
		_dynamic.add_child(row)
	if founder:
		_fill_invites(db, s, alliance)
	var leave := _button("İttifaktan ayrıl", _leave)
	leave.theme_type_variation = &"GhostButton"
	_dynamic.add_child(leave)
	var note := _label("Ayrılırsan %s yeni ittifaka katılamazsın.%s" % [
			UiText.duration(Alliances.cooldown_seconds(db, s)),
			" Kuruculuk en eski üyeye geçer." if founder and alliance.members.size() > 1 else ""])
	note.theme_type_variation = &"MutedLabel"
	_dynamic.add_child(note)


## Kurucu: davet edilebilecek oyuncular ve bekleyen davetler.
func _fill_invites(db: GameDb, s: GameStateData, alliance: Alliance) -> void:
	var candidates: Array[PlayerState] = []
	for p in s.players:
		if p.id not in alliance.members and p.id not in alliance.invites:
			candidates.append(p)
	if not candidates.is_empty() and alliance.invites.size() < db.alliances.max_invites:
		var row := _row()
		var picker := OptionButton.new()
		picker.focus_mode = Control.FOCUS_NONE
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for p in candidates:
			var tag := UiText.alliance_tag(s, p.id)
			picker.add_item((PlayerColors.display_name(p) + " " + tag).strip_edges(), p.id)
		row.add_child(picker)
		row.add_child(_button("Davet et", func() -> void:
				if picker.selected >= 0:
					GameState.request_invite_to_alliance(picker.get_item_id(picker.selected)), false))
		_dynamic.add_child(row)
	for pid in alliance.invites:
		var p := s.player_by_id(pid)
		if p == null:
			continue
		var row := _row()
		var invited := _label("Davet bekliyor: %s" % PlayerColors.display_name(p), true)
		invited.theme_type_variation = &"MutedLabel"
		row.add_child(invited)
		row.add_child(_button("Geri al", func() -> void: GameState.request_cancel_alliance_invite(pid)))
		_dynamic.add_child(row)


func _found() -> void:
	if _found_button.disabled:
		return
	if GameState.request_found_alliance(_name_edit.text, _tag_edit.text):
		_name_edit.text = ""
		_tag_edit.text = ""
		release_input_focus()


## İlk tıklama onay ister, LEAVE_CONFIRM_MS içinde ikinci tıklama ayrılır.
func _leave() -> void:
	var now := Time.get_ticks_msec()
	if now > _leave_armed_until:
		_leave_armed_until = now + LEAVE_CONFIRM_MS
		EventBus.notification_posted.emit("Ayrılmak için düğmeye tekrar bas", "warning")
		return
	_leave_armed_until = 0
	GameState.request_leave_alliance()


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


func _label(text: String, expand: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _button(text: String, action: Callable, ghost: bool = true) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	if ghost:
		button.theme_type_variation = &"GhostButton"
	button.pressed.connect(action)
	return button
