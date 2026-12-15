extends PanelContainer
## Üstteki kırmızı uyarı şeridi: eşkıya baskın ordusu ve rakip ordusu köye yürürken (yürüyüşün tamamı) görünür; geri sayım, gelenler ve köyün savunması. Çok oyunculuda başka bir oyuncunun
## köylerine yürüyen ordusu da (birlikleri gizli). Birden çok uyarı varsa her biri bir satır.

## Baskın uyarısı önceki yenilemede açık mıydı (borazan yalnızca başlarken çalar).
var _was_warning := false
var _label := Label.new()


func _ready() -> void:
	theme_type_variation = &"DangerBanner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.theme_type_variation = &"BannerLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	hide()
	EventBus.simulation_advanced.connect(_on_tick)
	EventBus.raid_changed.connect(func() -> void: _on_tick(GameClock.now()))
	EventBus.battles_changed.connect(func() -> void: _on_tick(GameClock.now()))


func _on_tick(now: float) -> void:
	if not GameState.is_running():
		return
	var db := GameState.db
	var s := GameState.data
	var lines: PackedStringArray = []
	var many := s.villages.size() > 1
	# Köyünde süren turlu savaş (Battles).
	for b in s.battles:
		if b.defender != s.player.id:
			continue
		var village := s.village_by_id(b.village_id)
		lines.append("%s köyünde savaş!  Tur %d / %d  ·  sıradaki tur %s  ·  gelen destekler katılır" % [
				village.name if village != null else "?", b.done, b.rounds, UiText.duration(maxf(0.0, b.next_at - now))])
	for attack in Pvp.incoming(s):
		if float(attack["end_time"]) <= now:
			continue
		var attacked := s.village_at(int(attack["x"]), int(attack["y"]))
		lines.append("%s ordusu %s köyüne geliyor!  %s  ·  Köydeki savunma: %s" % [
				UiText.with_genitive(str(attack["attacker"])), attack["village_name"],
				UiText.duration(float(attack["end_time"]) - now),
				_defense_text(attacked) if attacked != null else "?"])
	for army in Rivals.armies_against(s):
		var site := Rivals.site_of(s, army)
		var target := s.village_or_capital(army.target_id)
		lines.append("%s ordusu %s!  %s  ·  %s  ·  Köydeki savunma: %s" % [
				UiText.with_genitive(site.name if site != null else "Rakip"),
				"%s köyüne geliyor" % target.name if many else "geliyor",
				UiText.duration(maxf(0.0, army.end_time - now)), UiText.troops_text(db, army.troops),
				_defense_text(target)])
	var warning := Raids.warning_active(db, s, now)
	if warning and not _was_warning:
		EventBus.sound_requested.emit("horn")
	_was_warning = warning
	if warning:
		var march := s.raid_march
		var raid_target := s.village_or_capital(march.target_id)
		lines.append("Eşkıya baskını yaklaşıyor%s!  %s  ·  %s geliyor (oba %s)  ·  Köydeki savunma: %s" % [
				": %s" % raid_target.name if many else "", UiText.duration(maxf(0.0, march.end_time - now)),
				UiText.troops_text(db, march.troops), UiText.coord(march.x, march.y), _defense_text(raid_target)])
	visible = not lines.is_empty()
	_label.text = "\n".join(lines)


static func _defense_text(v: VillageState) -> String:
	var home := 0
	for unit_id: String in v.troops:
		home += v.troops[unit_id]
	return "%d birlik" % home if home > 0 else "birlik yok"
