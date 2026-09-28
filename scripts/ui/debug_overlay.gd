extends Label
## GEÇİCİ hata ayıklama ekranı (Faz 1 / Adım 3). Canlı durumu metin olarak gösterir ve
## tuşlarla komut göndermeyi sağlar. Adım 5'te gerçek arayüz gelince kaldırılacak.
##
## Tuşlar: Q Ormanlık(1. alan) · W Merkez Konak · E Depo · R Kışla
##         Z arazi inşaatını iptal · X köy inşaatını iptal · S oyun hızını değiştir
## (Space seçili binayı yükseltir, Esc seçimi kaldırır; bunlar köy görünümünde işlenir.)

const MAX_NOTIFICATIONS := 6

var _notifications: PackedStringArray = []
var _selected_building: String = ""


func _ready() -> void:
	EventBus.resources_changed.connect(_refresh)
	EventBus.state_loaded.connect(_refresh)
	EventBus.notification_posted.connect(_on_notification)
	EventBus.selection_changed.connect(_on_selection_changed)
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_Q:
			GameState.request_upgrade_field(0)
		KEY_W:
			GameState.request_upgrade_building("konak")
		KEY_E:
			GameState.request_upgrade_building("depo")
		KEY_R:
			GameState.request_upgrade_building("kisla")
		KEY_Z:
			GameState.request_cancel_construction(GameStateData.SLOT_FIELD)
		KEY_X:
			GameState.request_cancel_construction(GameStateData.SLOT_VILLAGE)
		KEY_S:
			var options := GameState.db.balance.speed_options
			var next := options[(options.find(GameState.data.speed) + 1) % options.size()]
			GameState.request_set_speed(next)
		_:
			return
	_refresh()


func _on_selection_changed(kind: String, id: String) -> void:
	_selected_building = id if kind == "building" else ""
	_refresh()


func _on_notification(text: String, kind: String) -> void:
	print("[Bildirim/%s] %s" % [kind, text])
	_notifications.insert(0, "%s  %s" % [Time.get_time_string_from_system(), text])
	if _notifications.size() > MAX_NOTIFICATIONS:
		_notifications.resize(MAX_NOTIFICATIONS)
	_refresh()


func _refresh() -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var now := GameClock.now()
	var net := Economy.net_per_hour(db, s)
	var lines: PackedStringArray = []

	lines.append("%s   ·   hız ×%d   ·   nüfus %d   ·   tüketim %s/sa" % [
			s.village_name, s.speed, Economy.population(db, s), UiText.number(Economy.upkeep_per_hour(db, s))])
	lines.append("")
	for res_id in db.resource_ids:
		lines.append("%-8s %6s / %-6s  %+d/sa" % [db.resources[res_id].name, UiText.number(s.resources[res_id]),
				UiText.number(Economy.capacity(db, s, res_id)), int(net[res_id])])

	lines.append("")
	lines.append("Binalar: " + ", ".join(PackedStringArray(db.building_ids.map(
			func(id: String) -> String: return "%s %d" % [db.buildings[id].name, s.building_level(id)]))))
	lines.append("Alanlar: " + " ".join(PackedStringArray(s.field_levels.map(
			func(l: int) -> String: return str(l)))))

	lines.append("")
	for slot in GameStateData.SLOTS:
		var job := s.job_in(slot)
		var title := "Arazi kuyruğu" if slot == GameStateData.SLOT_FIELD else "Köy kuyruğu"
		if job == null:
			lines.append("%s: boş" % title)
		else:
			lines.append("%s: %s → %d   kalan %s   (%%%d)" % [title, UiText.job_target_name(db, job), job.to_level,
					UiText.duration(job.end_time - now), int(job.progress(now) * 100)])

	lines.append("")
	lines.append_array(_selection_lines(db, s))
	lines.append("")
	lines.append("Fare: sürükle kaydır · tekerlek yakınlaştır · tıkla seç · Space seçiliyi yükselt · Esc seçimi kaldır")
	lines.append("Q Ormanlık · W Konak · E Depo · R Kışla · Z/X iptal (arazi/köy) · S hız")
	lines.append("")
	lines.append("\n".join(_notifications))
	text = "\n".join(lines)


func _selection_lines(db: GameDb, s: GameStateData) -> PackedStringArray:
	var lines: PackedStringArray = []
	if _selected_building.is_empty():
		lines.append("Seçili bina yok (bir binaya veya boş arsaya tıkla)")
		return lines
	var b := db.buildings[_selected_building]
	var level := s.building_level(_selected_building)
	lines.append("SEÇİLİ: %s · seviye %d / %d" % [b.name, level, b.max_level])
	if level >= b.max_level:
		lines.append("  En yüksek seviyede.")
		return lines
	lines.append("  Maliyet: %s" % UiText.cost(db, Construction.building_cost(db, s, _selected_building)))
	lines.append("  Süre: %s" % UiText.duration(Construction.building_time(db, s, _selected_building)))
	var result := Construction.check_building_upgrade(db, s, _selected_building)
	if result == Construction.RESULT_OK:
		lines.append("  Yükseltilebilir (Space)")
	elif result == Construction.FAIL_REQUIREMENTS:
		var parts: PackedStringArray = []
		var unmet := Construction.unmet_requirements(db, s, _selected_building)
		for req_id: String in unmet:
			parts.append("%s %d" % [db.buildings[req_id].name, unmet[req_id]])
		lines.append("  Gerekli: %s" % ", ".join(parts))
	else:
		lines.append("  %s" % UiText.construction_failure(result, GameStateData.SLOT_VILLAGE))
	return lines
