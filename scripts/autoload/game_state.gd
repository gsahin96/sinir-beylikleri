extends Node
## Tek oyun durumu nesnesi ve komutlar.
## Arayüz durumu yalnızca okur (`GameState.data`); değişiklikleri buradaki `request_*`
## komutlarıyla ister. Kuralların kendisi `scripts/core/` altındaki saf sınıflardadır;
## bu düğüm onları çağırır ve sonuçları EventBus sinyallerine çevirir.

## Çevrimdışı dönüşte "sen yokken" özeti için en az bu kadar süre geçmiş olmalı (saniye).
const AWAY_SUMMARY_MIN_SEC := 60.0

var data: GameStateData = null

## Çevrimiçi kip (çok oyunculu adım 3; docs/TASARIM_COK_OYUNCULU.md §3): durum sunucudan gelir (görüntü), komutlar
## sunucuya gider; arada yerel tahmin (aynı Simulation ve Commands). Yerel kayda yazılmaz.
var online := false
## Son açılışın "Sen yokken" özeti (AwaySummary.build; boşsa yok). Pencere geç kurulursa buradan okur.
var away_summary: Dictionary = {}
var _net: NetClient = null
var _hello: Dictionary = {}
## Sunucunun hata mesajı geldi (ardından gelen kapanış ikinci kez bildirilmesin).
var _net_error_shown := false
## Oyun öncesi lobideyken son lobi durumu (boş = lobide değil; bkz. ServerLobby.view).
var lobby_state: Dictionary = {}
var _last_view: Dictionary = {}
var _cmd_seq := 0
## Gönderilen komutlar: kimlik → {"cmd", "local_ok"} (sunucu reddederse bildirmek için).
var _pending: Dictionary = {}
## Bağlanırken sunucu bu kadar saniye cevap vermezse vazgeçilir (takılmış sunucuda ekran "Bağlanılıyor…"da kalıyordu).
const CONNECT_TIMEOUT_SEC := 25.0
## Oyundayken sunucudan bu kadar saniye haber gelmezse (görüntü en geç 5 sn'de bir gelir) uyarılır.
const SILENCE_WARNING_SEC := 30.0
var _connect_attempt := 0
var _awaiting_reply := false
var _last_message_ms := 0
var _silence_warned := false

var db: GameDb:
	get:
		return GameData.db


func _ready() -> void:
	# Durum her yüklendiğinde (yeni oyun, kayıt, çevrimiçi görüntü, köy geçişi) bina adları oyuncunun medeniyetine
	# göre (görünüm ve paneller bu sinyali sonra dinler).
	EventBus.state_loaded.connect(_apply_display_civ)
	var watchdog := Timer.new()
	watchdog.wait_time = 5.0
	watchdog.timeout.connect(_check_server_silence)
	add_child(watchdog)
	watchdog.start()


## Oyundayken sunucu sustuysa (takıldıysa) bir kez uyarır; yeniden haber gelince uyarı sıfırlanır.
func _check_server_silence() -> void:
	if not online or _net == null or _silence_warned:
		return
	if Time.get_ticks_msec() - _last_message_ms > SILENCE_WARNING_SEC * 1000.0:
		_silence_warned = true
		EventBus.notification_posted.emit("Sunucudan %d saniyedir haber yok; sunucu takılmış olabilir. Sunucuyu açan kişi "
				% int(SILENCE_WARNING_SEC) + "sunucu penceresini kapatıp yeniden başlatmalı.", "error")


func _apply_display_civ() -> void:
	if data != null and db != null:
		db.set_display_civ(data.civilization)


## Görev ve yardım metinleri oyuncunun medeniyetinin adlarıyla (Civilizations.text).
func civ_text(source: String) -> String:
	return Civilizations.text(db, data.civilization, source) if data != null else source


func is_running() -> bool:
	return data != null


## Oyunu başlatır: kayıt varsa onu kullanır ve çevrimdışı geçen süreyi işler, yoksa yeni oyun kurar.
## `options` yalnızca yeni oyunda: {"speed": int, "size": int, "civ": String} (kurulum ekranı; yoksa varsayılanlar).
func boot(loaded: GameStateData, now: float, options: Dictionary = {}) -> void:
	if loaded == null:
		data = GameStateData.create_new(db, now, randi(), GameStateData.MODE_SINGLE, int(options.get("speed", 0)),
				int(options.get("size", 0)), str(options.get("civ", "")))
		_apply_display_civ()
		print("[GameState] Yeni oyun: %s (hız ×%d)" % [data.village_name, data.speed])
		EventBus.state_loaded.emit()
		if not options.get("quiet", false):
			EventBus.notification_posted.emit("Yeni oyun başladı: %s" % data.village_name, "info")
		return

	data = loaded
	if Pause.is_paused(data):
		now = data.paused_at   # durdurulmuş oyun kapalıyken de durur: çevrimdışı ilerleme yok
	_apply_display_civ()   # çevrimdışı ilerlemenin bildirimleri de doğru adlarla
	data.use_village(data.village_or_capital(data.active_village))   # komutların ve görünümlerin köyü
	var away := now - data.last
	var before := AwaySummary.snapshot(db, data)
	var events := Simulation.advance(db, data, now)
	var built := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_CONSTRUCTION_FINISHED).size()
	var trained := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_UNIT_TRAINED).size()
	print("[GameState] Kayıt yüklendi: %s, %s çevrimdışı, %d inşaat tamamlandı, %d birlik eğitildi" % [
			data.village_name, UiText.duration(maxf(away, 0.0)), built, trained])
	EventBus.state_loaded.emit()
	away_summary = {}
	if away >= AWAY_SUMMARY_MIN_SEC:
		# Vali olanları pencerede anlatır (AwaySummaryWindow); hiçbir şey olmadıysa yalnızca kısa bildirim.
		var summary := AwaySummary.build(db, data, before, events, away)
		if AwaySummary.is_empty(summary):
			EventBus.notification_posted.emit("Hoş geldin! Sen yokken %s geçti." % UiText.duration(away), "info")
		else:
			away_summary = summary
			EventBus.away_summary_ready.emit(summary)


## Yeni oyun kurar (mevcut durumu siler).
func new_game(now: float, options: Dictionary = {}) -> void:
	boot(null, now, options)


# --- Çevrimiçi kip ---

## Sunucuya bağlanır ve girer (bu adla hesap yoksa ilk girişte açılır; davet kodu yok). Sonuç EventBus.net_status ile
## gelir. `civ`: yeni hesapta oyuncunun medeniyeti; girişte yok sayılır.
## `team`: takımlı dünyada katılınacak takımın sırası (−1 = sunucu boş olan ilk takımı seçer; yalnızca ilk girişte).
func connect_online(url: String, player_name: String, password: String, civ: String = "", team: int = -1) -> void:
	if _net == null:
		_net = NetClient.new()
		_net.name = "Net"
		add_child(_net)
		_net.connected.connect(func() -> void: _net.send(_hello))
		_net.message_received.connect(_on_net_message)
		_net.closed.connect(_on_net_closed)
	_hello = {"t": "hello", "protocol": ServerCore.PROTOCOL, "data": db.fingerprint,
			"save_version": SaveCodec.CURRENT_VERSION, "name": player_name, "password": password,
			"civ": civ, "team": team}
	EventBus.net_status.emit("connecting", "")
	if _net.open(url) != OK:
		EventBus.net_status.emit("error", "connect_failed")
		return
	_connect_attempt += 1
	_awaiting_reply = true
	var attempt := _connect_attempt
	get_tree().create_timer(CONNECT_TIMEOUT_SEC).timeout.connect(func() -> void:
		if attempt == _connect_attempt and _awaiting_reply:
			_awaiting_reply = false
			_net_error_shown = true
			_net.close()
			EventBus.net_status.emit("error", "no_response"))


## Lobi komutu (ServerLobby.apply; "start" kurucunun oyunu başlatması).
func lobby_command(cmd: String, args: Dictionary = {}) -> void:
	if _net != null:
		_net.send({"t": "lobby_cmd", "cmd": cmd, "args": args})


## Çevrimiçiden çıkar ve tek oyunculu kayda döner.
func leave_online() -> void:
	lobby_state = {}
	if _net != null:
		_net.close()
	online = false
	_last_view = {}
	_pending.clear()
	var loaded := SaveSystem.load_state(db)   # kaydın saat kaymasını da kurar
	boot(loaded, GameClock.now())


func _on_net_message(msg: Dictionary) -> void:
	_awaiting_reply = false
	_last_message_ms = Time.get_ticks_msec()
	_silence_warned = false
	match str(msg.get("t", "")):
		"welcome":
			lobby_state = {}   # lobiden oyuna
			# Anasayfanın dondurduğu tek oyunculu saat atılır: anasayfa kapanırken (unfreeze) saat o ana kuruluyor,
			# istemci sunucudan geride kalıyordu (Görkem, 2026-12-21: eşkıyalar ve kahraman yürümüyor).
			GameClock.clear_freeze()
			GameClock.offset = float(msg.get("server_time", 0.0)) - Time.get_unix_time_from_system()
		"view":
			if msg.get("state") is Dictionary:
				_apply_view(msg["state"], float(msg.get("server_time", 0.0)))
		"result":
			var sent: Dictionary = _pending.get(int(msg.get("id", 0)), {})
			_pending.erase(int(msg.get("id", 0)))
			var result: Dictionary = msg.get("result", {}) if msg.get("result") is Dictionary else {}
			if str(sent.get("cmd", "")) in [ServerCore.CMD_PAUSE, ServerCore.CMD_RESUME] and not result.get("ok", false) \
					and str(result.get("code", "")) == Pause.FAIL_NOT_HOST:
				EventBus.notification_posted.emit("Oyunu yalnızca kurucu durdurup devam ettirebilir", "warning")
			if not result.get("ok", false) and sent.get("local_ok", false):
				EventBus.notification_posted.emit("Sunucu bu işlemi kabul etmedi (%s); durum düzeltildi." % str(
						result.get("code", "?")), "warning")
		"error":
			_net_error_shown = true
			EventBus.net_status.emit("error", str(msg.get("code", "")))
		"lobby":
			var first := lobby_state.is_empty()
			lobby_state = msg
			EventBus.lobby_changed.emit(msg)
			if first:
				EventBus.net_status.emit("lobby", "")
		"lobby_error":
			EventBus.notification_posted.emit(UiText.lobby_error(str(msg.get("code", ""))), "error")


func _on_net_closed(_code: int, reason: String) -> void:
	_awaiting_reply = false
	var was_lobby := not lobby_state.is_empty()
	lobby_state = {}
	if was_lobby and not online:
		EventBus.net_status.emit("closed", reason)
		_net_error_shown = false
		return
	if online:
		EventBus.notification_posted.emit("Sunucuyla bağlantı koptu", "error")
		EventBus.net_status.emit("closed", reason)
	elif not _net_error_shown:
		# Giriş tamamlanmadan kapandı (sunucu reddetti ama hata mesajı gelmedi): ekran "Bağlanılıyor…"da kalmasın.
		EventBus.net_status.emit("error", "closed_early")
	_net_error_shown = false


## Sunucudan gelen görüntüyü durum olarak kurar: ilkinde tüm arayüz yeniden kurulur, sonrakilerde yalnızca
## değişen bölümlerin sinyalleri yayınlanır (görünümler gereksiz yere yeniden kurulmasın).
func _apply_view(view: Dictionary, server_time: float = 0.0) -> void:
	var warnings := PackedStringArray()
	var fresh := SaveCodec.decode(db, view, GameClock.now(), warnings)
	if fresh == null:
		return
	var was_paused := Pause.is_paused(data)
	fresh.remote = true   # yerel tahmin: oyuncular arası savaşı sunucu çözer
	var old := data
	if old != null and old.map_seed == fresh.map_seed and old.rivers == fresh.rivers:
		# Aynı dünya: nehirli yol ve arazi önbellekleri yeni durumda da geçerli (her görüntüde sıfırdan
		# hesaplanıyordu; valinin yağma hedefleri ve harita sancakları yolları yeniden buluyordu).
		fresh.route_cache = old.route_cache
		fresh.terrain_cache = old.terrain_cache
		fresh.terrain_cache_seed = old.terrain_cache_seed
	var old_view := _last_view
	if old != null and not old_view.is_empty() and not was_paused:
		# Yerel tahmin sunucunun anına yetiştirilir: kendi olaylarının (inşaat bitti, eğitim, araştırma…) bildirimleri
		# yalnızca tahminden gelir; görüntü tahmin o anı geçmeden gelince olay hiç duyurulmuyordu (2026-12-18).
		for event in Simulation.advance(db, old, fresh.last):
			_handle_event(event)
	data = fresh
	data.use_village(data.village_or_capital(data.active_village))
	_last_view = view
	if server_time > 0.0 and not Pause.is_paused(data):
		if was_paused or old_view.is_empty():
			# Devam etti: dünyanın saati durduğu andan sürer (sunucunun saat kayması değişti).
			GameClock.offset = server_time - Time.get_unix_time_from_system()
	if not online or old_view.is_empty():
		online = true
		EventBus.net_status.emit("online", "")
		EventBus.state_loaded.emit()
		return
	if was_paused != Pause.is_paused(data):
		EventBus.pause_changed.emit(Pause.is_paused(data))
		EventBus.notification_posted.emit("Oyun durduruldu" if Pause.is_paused(data) else "Oyun devam ediyor",
				"warning" if Pause.is_paused(data) else "info")
	_emit_view_changes(old, old_view, view)
	Economy.begin_memo()
	EventBus.resources_changed.emit()
	Economy.end_memo()


func _emit_view_changes(old: GameStateData, old_view: Dictionary, view: Dictionary) -> void:
	var own_old: Dictionary = old_view["players"][0]
	var own_new: Dictionary = view["players"][0]
	_notify_new_player_reports(own_old.get("reports", []), own_new.get("reports", []))
	if own_old.get("villages", []).size() != own_new.get("villages", []).size():
		# Köy kazanıldı/kaybedildi: arayüz yeniden kurulur; aynı görüntüdeki öteki duyurular da sürer (önceden burada
		# dönülüyor, gelen saldırı uyarıları ve takım raporları kayboluyordu).
		EventBus.villages_changed.emit()
		EventBus.state_loaded.emit()
	# Seviye değişiklikleri (görünümler modeli günceller) ve köy bölümleri (kaynaklar hariç; onlar sürekli değişir).
	for v in data.villages:
		var ov: VillageState = null
		for candidate in old.villages:
			if candidate.id == v.id:
				ov = candidate
		if ov == null:
			continue
		for building_id: String in v.building_levels:
			if v.building_levels[building_id] != ov.building_levels.get(building_id, 0):
				EventBus.building_level_changed.emit(building_id, v.building_levels[building_id])
		if v == data.village:
			for i in v.field_levels.size():
				if i < ov.field_levels.size() and v.field_levels[i] != ov.field_levels[i]:
					EventBus.field_level_changed.emit(i, v.field_levels[i])
	if _changed(_without_resources(own_old.get("villages", [])), _without_resources(own_new.get("villages", []))):
		EventBus.construction_changed.emit()
		EventBus.troops_changed.emit()
		EventBus.training_changed.emit()
		EventBus.governor_changed.emit()
		# Güçlendirmeler köy bölümünde (araştırma ve ağaç gibi ayrı anahtarı yok): sinyal gitmeyince sağ paneldeki
		# ibadethane kartı biten araştırmada takılı kalıyordu (arkadaş denemesi, 2026-12-13).
		EventBus.blessings_changed.emit()
		EventBus.village_renamed.emit()
	var by_key := {"moves": EventBus.moves_changed, "reports": EventBus.reports_changed, "hero": EventBus.hero_changed,
			"adventures": EventBus.adventures_changed, "research": EventBus.research_changed,
			"unit_levels": EventBus.research_changed, "quests_claimed": EventBus.quests_changed,
			"flags": EventBus.quests_changed, "raid": EventBus.raid_changed, "title_rank": EventBus.title_changed,
			"guide": EventBus.guide_changed, "tree": EventBus.tree_changed, "ruler": EventBus.ruler_changed}
	for key: String in by_key:
		if _changed(own_old.get(key), own_new.get(key)):
			(by_key[key] as Signal).emit()
	if _changed(_site_signature(old_view.get("sites", {})), _site_signature(view.get("sites", {}))):
		EventBus.sites_changed.emit()
	if _changed(old_view.get("rival_attacks"), view.get("rival_attacks")):
		EventBus.raid_changed.emit()
	if _changed(old_view.get("bazaar"), view.get("bazaar")) or _changed(own_old.get("bazaar_log"), own_new.get("bazaar_log")):
		_notify_bazaar_sales(own_old.get("bazaar_log", []), own_new.get("bazaar_log", []))
		_notify_merchants(old_view.get("bazaar", {}).get("listings", []), view.get("bazaar", {}).get("listings", []))
		EventBus.bazaar_changed.emit()
		EventBus.resources_changed.emit()   # hazine
	if _changed(old_view.get("team_reports", []), view.get("team_reports", [])):
		_notify_team_reports(old_view.get("team_reports", []), view.get("team_reports", []))
		EventBus.reports_changed.emit()
	if _changed(old_view.get("battles", []), view.get("battles", [])):
		_notify_battle_changes(old_view.get("battles", []), view.get("battles", []))
		EventBus.battles_changed.emit()
		EventBus.troops_changed.emit()
	if _changed(old_view.get("joint_attacks", []), view.get("joint_attacks", [])):
		_notify_joint_changes(old_view.get("joint_attacks", []), view.get("joint_attacks", []))
		EventBus.joint_attacks_changed.emit()
		EventBus.sites_changed.emit()   # haritada kamplar
	if _changed(old_view.get("incoming", []), view.get("incoming", [])):
		_notify_new_incoming(old_view.get("incoming", []), view.get("incoming", []))
		EventBus.raid_changed.emit()
	if _changed(_others_signature(old_view["players"].slice(1)), _others_signature(view["players"].slice(1))):
		EventBus.villages_changed.emit()
	if _changed(old_view.get("alliances", []), view.get("alliances", [])):
		_notify_alliance_changes(old)
		EventBus.alliances_changed.emit()
		EventBus.villages_changed.emit()   # harita: müttefik rengi ve kısaltmalar
	if int(old_view.get("speed", 0)) != int(view.get("speed", 0)):
		EventBus.game_speed_changed.emit(int(view.get("speed", 0)))
	var was_over: bool = old_view.get("round", {}).get("over", false)
	if data.round_over and not was_over:
		EventBus.round_ended.emit()


## Görüntüde turlu savaşlar: savaş açıldı ya da birine yeni ordu katıldı (çevrimiçinde bu olaylar yalnızca sunucuda
## üretilir; önceden istemcide hiç duyurulmuyordu, 2026-12-18). Metinler _handle_expedition'daki "battle_*" ile aynı.
func _notify_battle_changes(old_list: Array, new_list: Array) -> void:
	var old_groups := {}
	for entry: Variant in old_list:
		var owners: Array = []
		for g: Variant in (entry as Dictionary).get("groups", []):
			owners.append(int((g as Dictionary)["owner"]))
		old_groups[int((entry as Dictionary)["id"])] = owners
	var me := data.player.id
	for entry: Variant in new_list:
		var bd: Dictionary = entry
		var target := data.any_village_by_id(int(bd["village"]))
		var where := target.name if target != null else ""
		var mine_defending := int(bd["defender"]) == me
		var added: Array = []
		var before: Array = old_groups.get(int(bd["id"]), [])
		for g: Variant in bd.get("groups", []):
			var owner := int((g as Dictionary)["owner"])
			if owner in before:
				before.erase(owner)
			else:
				added.append(owner)
		if added.is_empty():
			continue
		var is_new := not old_groups.has(int(bd["id"]))
		if mine_defending:
			if is_new:
				EventBus.notification_posted.emit("Köyün kuşatıldı: %s köyünde savaş başladı (%d tur)" % [where,
						int(bd["rounds"])], "error")
				EventBus.sound_requested.emit("war_drums")
			else:
				EventBus.notification_posted.emit("%s köyündeki savaşa yeni bir düşman ordusu katıldı" % where, "error")
		elif me in added:
			if is_new:
				EventBus.notification_posted.emit("Savaş başladı: %s (%d tur)" % [where, int(bd["rounds"])], "warning")
				EventBus.sound_requested.emit("war_drums")
			else:
				EventBus.notification_posted.emit("Ordun %s savaşına katıldı" % where, "warning")


## Görüntüde çarşıya yeni gezgin tüccar malları geldi (istemcide tüccarlar hiç gelmez; sunucunun görüntüsünden).
func _notify_merchants(old_listings: Array, new_listings: Array) -> void:
	var known := {}
	for entry: Variant in old_listings:
		known[int((entry as Dictionary).get("id", 0))] = true
	var count := 0
	for entry: Variant in new_listings:
		var listing: Dictionary = entry
		if int(listing.get("seller", -1)) == Bazaar.MERCHANT and not known.has(int(listing.get("id", 0))):
			count += 1
	if count > 0:
		EventBus.notification_posted.emit("Gezgin tüccarlar çarşıya geldi: %d yeni mal" % count, "info")


## Görüntüde ortak saldırılar: takım arkadaşı yeni bir ortak saldırı açtı ya da yürüttü.
func _notify_joint_changes(old_list: Array, new_list: Array) -> void:
	var old_states := {}
	for entry: Variant in old_list:
		old_states[int((entry as Dictionary)["id"])] = str((entry as Dictionary)["state"])
	for entry: Variant in new_list:
		var jd: Dictionary = entry
		var owner_id := int(jd["owner"])
		if owner_id == data.player.id or bool(jd.get("hidden", false)):
			continue
		var owner := data.player_by_id(owner_id)
		var owner_name := PlayerColors.display_name(owner) if owner != null else "Takım arkadaşın"
		var target := data.any_village_by_id(int(jd["target"]))
		var target_name := target.name if target != null else "?"
		var id := int(jd["id"])
		if not old_states.has(id):
			EventBus.notification_posted.emit("%s ortak saldırı açtı: %s. Kamp %s" % [owner_name, target_name,
					UiText.coord(int(jd["x"]), int(jd["y"]))], "info")
		elif old_states[id] != str(jd["state"]) and str(jd["state"]) == JointAttack.STATE_MARCHING:
			EventBus.notification_posted.emit("Ortak ordu %s köyüne yürüyor!" % target_name, "info")


## Görüntüde takım değişikliği: takımına yeni bir oyuncu katıldı.
func _notify_alliance_changes(old: GameStateData) -> void:
	var me := data.player.id
	var before := Alliances.of(old, me)
	var now_in := Alliances.of(data, me)
	if before != null and now_in != null and before.id == now_in.id:
		for pid in now_in.members:
			if pid not in before.members:
				var p := data.player_by_id(pid)
				EventBus.notification_posted.emit("%s takımına katıldı" % PlayerColors.display_name(p), "success")


## Köylerinden birine yeni yürüyen başka oyuncu saldırısı: uyarı bildirimi.
func _notify_new_incoming(old_list: Array, new_list: Array) -> void:
	var known := {}
	for entry: Variant in old_list:
		if entry is Dictionary:
			known[int(entry.get("id", 0))] = true
	for entry: Variant in new_list:
		if entry is Dictionary and not known.has(int(entry.get("id", 0))):
			EventBus.notification_posted.emit("%s ordusu %s köyüne yürüyor! Varış: %s" % [
					UiText.with_genitive(str(entry.get("attacker", ""))), entry.get("village_name", ""),
					UiText.duration(float(entry.get("end_time", 0.0)) - GameClock.now())], "error")
			EventBus.sound_requested.emit("war_drums")


## Sunucudan gelen yeni oyuncu savaşı raporları (yerelde tahmin edilmez): bildirim.
func _notify_new_player_reports(old_reports: Array, new_reports: Array) -> void:
	var known := {}
	for entry: Variant in old_reports:
		if entry is Dictionary:
			known[int(entry.get("id", 0))] = true
	for entry: Variant in new_reports:
		if not entry is Dictionary or known.has(int(entry.get("id", 0))):
			continue
		if entry.get("support_copy", false):
			_notify_support_report(entry)
		elif entry.get("ally_copy", false):
			_notify_ally_report(entry)
		elif str(entry.get("site_kind", "")) in [Pvp.SITE_KIND_PLAYER, JointAttacks.SITE_KIND_CAMP]:
			_notify_player_report(entry)   # kamp savaşları da yalnızca sunucuda çözülür


## Takım arkadaşının köyüne başka bir oyuncunun saldırısı (Takım raporlarına yeni savunma raporu): bildirim.
func _notify_team_reports(old_reports: Array, new_reports: Array) -> void:
	var known := {}
	for entry: Variant in old_reports:
		if entry is Dictionary:
			known[int(entry.get("id", 0))] = true
	for entry: Variant in new_reports:
		if entry is Dictionary and not known.has(int(entry.get("id", 0))) \
				and str(entry.get("kind", "")) == Expeditions.REPORT_DEFENSE \
				and str(entry.get("site_kind", "")) == Pvp.SITE_KIND_PLAYER and not entry.get("scout", false):
			var copy: Dictionary = (entry as Dictionary).duplicate()
			copy["host_name"] = entry.get("team_owner_name", "")
			_notify_ally_report(copy)


## Müttefikin köyüne başka bir oyuncunun saldırısı (rapor kopyası sunucudan gelir).
func _notify_ally_report(report: Dictionary) -> void:
	var conquered := str(report.get("conquest", {}).get("result", "")) == "conquered"
	var outcome := "fethetti" if conquered else ("püskürtüldü" if report.get("win", false) else "yağmaladı")
	EventBus.notification_posted.emit("Takım arkadaşın %s: %s, %s köyüne saldırdı (%s)" % [report.get("host_name", ""),
			report.get("site_name", ""), report.get("village_name", ""), outcome],
			"info" if report.get("win", false) else "warning")
	EventBus.reports_changed.emit()


## Destek birliklerinin katıldığı savunmanın raporu (kopyası sunucudan gelir).
func _notify_support_report(report: Dictionary) -> void:
	var lost := 0
	for entry: Variant in report.get("support", []):
		if entry is Dictionary and int(entry.get("owner", 0)) == data.player.id:
			for count: Variant in (entry.get("losses", {}) as Dictionary).values():
				lost += int(count)
	if not report.get("win", false):
		Sound.skip_error_sound = true   # yenilgi sessiz (Görkem, 2026-12-16)
	EventBus.notification_posted.emit("Desteğin %s köyünü %s (%s asker düştü)" % [report.get("village_name", ""),
			"savundu" if report.get("win", false) else "savunamadı", UiText.number(lost)],
			"success" if report.get("win", false) else "error")
	EventBus.reports_changed.emit()


## Oyuncu köyüne keşif/yağma raporu veya oyuncu saldırısına karşı savunma raporu bildirimi.
func _notify_player_report(report: Dictionary) -> void:
	_notify_hero(report)
	var loot := UiText.number(Combat.total(report.get("loot", {})))
	var conquest: Dictionary = report.get("conquest", {})
	if str(conquest.get("result", "")) == "conquered":
		if report.get("kind") == Expeditions.REPORT_DEFENSE:
			EventBus.defense_fought.emit(false)
			Sound.skip_error_sound = true   # yenilgi sessiz (Görkem, 2026-12-16)
			EventBus.notification_posted.emit("%s köyünü %s fethetti!" % [report.get("village_name", ""),
					report.get("site_name", "")], "error")
		else:
			EventBus.notification_posted.emit("Fetih! %s artık senin köyün" % report.get("village_name", ""), "success")
		return
	if not conquest.is_empty() and str(conquest.get("result", "")) != "no_conqueror" \
			and report.get("kind") == Expeditions.REPORT_ATTACK and report.get("win", false):
		EventBus.notification_posted.emit("Zafer! %s: sadakat %d → %d" % [UiText.report_site_name(db, report),
				int(conquest["before"]), int(conquest["after"])],
				"warning" if conquest["result"] == "no_slot" else "success")
		return
	match str(report.get("kind", "")):
		Expeditions.REPORT_SCOUT:
			EventBus.notification_posted.emit("Keşif raporu geldi: %s" % UiText.report_site_name(db, report), "info")
			EventBus.sound_requested.emit("scout")
		Expeditions.REPORT_ATTACK:
			if report.get("win", false):
				EventBus.notification_posted.emit("Zafer! %s yağmalandı: +%s kaynak%s" % [
						UiText.report_site_name(db, report), loot, UiText.healed_suffix(report)], "success")
			elif report.get("retreated", false):
				EventBus.notification_posted.emit("Ordun %s savaşından çekildi" % UiText.report_site_name(db, report),
						"warning")
			else:
				Sound.skip_error_sound = true   # yenilgi sessiz (Görkem, 2026-12-16)
				EventBus.notification_posted.emit("Yenilgi: %s savunmayı tuttu" % UiText.report_site_name(db, report),
						"error")
		Expeditions.REPORT_DEFENSE:
			var attacker := str(report.get("site_name", ""))
			if report.get("scout", false):
				# Keşif: köy yağmalanmadı (önceden "köyünü yağmaladı: −0 kaynak" yazıyordu; 2026-12-18).
				if report.get("win", false):
					EventBus.notification_posted.emit("%s gözcüleri püskürtüldü (%s)" % [UiText.with_genitive(attacker),
							report.get("village_name", "")], "success")
				else:
					EventBus.notification_posted.emit("%s gözcüleri %s köyünü keşfetti: savunmanı biliyorlar" % [
							UiText.with_genitive(attacker), report.get("village_name", "")], "warning")
				return
			if report.get("retreated", false):
				EventBus.defense_fought.emit(true)
				EventBus.notification_posted.emit("%s ordusu %s köyünden çekildi" % [UiText.with_genitive(attacker),
						report.get("village_name", "")], "success")
				return
			EventBus.defense_fought.emit(bool(report.get("win", false)))
			if report.get("win", false):
				EventBus.notification_posted.emit("%s saldırısı püskürtüldü! (%s)%s" % [UiText.with_genitive(attacker),
						report.get("village_name", ""), UiText.healed_suffix(report)], "success")
			else:
				Sound.skip_error_sound = true   # yenilgi sessiz (Görkem, 2026-12-16)
				EventBus.notification_posted.emit("%s %s köyünü yağmaladı: −%s kaynak" % [attacker,
						report.get("village_name", ""), loot], "error")


static func _changed(a: Variant, b: Variant) -> bool:
	return JSON.stringify(a, "", true) != JSON.stringify(b, "", true)


## Köy kayıtları, sürekli değişen kaynaklar ve açlık sayacı çıkarılmış olarak.
static func _without_resources(villages: Variant) -> Array:
	var result: Array = []
	if villages is Array:
		for entry: Variant in villages:
			if entry is Dictionary:
				var v: Dictionary = (entry as Dictionary).duplicate()
				v.erase("resources")
				v.erase("starvation")
				result.append(v)
	return result


## Diğer oyuncuların haritayı ve listeleri etkileyen bilgileri: köylerin yeri, adı, başkenti, oradaki desteklerim;
## oyuncunun adı, medeniyeti, koruması. Bina/arazi seviyeleri, unvan ve kahraman deneyimi hariç: yapay zekâlar
## sürekli bina yükseltirken her görüntüde harita ve bölge boyaması baştan kuruluyordu (~40 ms takılma).
static func _others_signature(players: Array) -> Array:
	var result: Array = []
	for entry: Variant in players:
		if not entry is Dictionary:
			continue
		var p: Dictionary = entry
		var villages: Array = []
		for v: Variant in p.get("villages", []):
			if v is Dictionary:
				villages.append([v.get("id"), v.get("name"), v.get("x"), v.get("y"), v.get("capital"),
						v.get("support", [])])
		result.append([p.get("id"), p.get("name"), p.get("civilization"), p.get("protected_until"), villages])
	return result


## Haritayı etkileyen yer bilgileri (ganimet ve toparlanma gibi sürekli değişenler hariç).
static func _site_signature(sites: Variant) -> Dictionary:
	var result := {}
	if sites is Dictionary:
		for k: Variant in sites:
			var sd: Dictionary = sites[k] if sites[k] is Dictionary else {}
			result[str(k)] = [sd.get("kind"), sd.get("level"), sd.get("annexed"), sd.get("vassal"), sd.get("owner"),
					sd.get("name")]
	return result


## Simülasyonu `now` anına ilerletir (GameClock düzenli çağırır).
## Son bilinen mevsim (değişince bildirim; -1 = oyun yeni yüklendi, bildirimsiz).
var _season_index := -1


func advance(now: float) -> void:
	if data == null:
		return
	var events := Simulation.advance(db, data, now)
	for event in events:
		_handle_event(event)
	_check_season()
	# Arayüz yalnızca okur: net üretim ve kapasite köy başına bir kez hesaplanır (üst çubuk, sağ panel, sayfalar
	# her adımda ayrı ayrı hesaplıyordu).
	Economy.begin_memo()
	EventBus.simulation_advanced.emit(now)
	EventBus.resources_changed.emit()
	Economy.end_memo()


## Mevsim değişince bildirim (etkileriyle) ve sinyal.
func _check_season() -> void:
	var season_index := Seasons.index(db, data)
	if season_index == _season_index:
		return
	var first := _season_index < 0
	_season_index = season_index
	var season := Seasons.current(db, data)
	EventBus.season_changed.emit(str(season["id"]))
	if not first:
		EventBus.notification_posted.emit("%s geldi%s" % [season["name"], UiText.season_effects_suffix(db, season)],
				"info")


# --- Komutlar ---
# Her komut önce durumu şimdiye ilerletir (olaylar işlenir), sonra Commands.execute ile yerel oyuncunun
# bağlamında çalışır; burada yalnızca sonucun sinyalleri ve Türkçe bildirimleri üretilir. Çevrimiçi kipte
# (çok oyunculu adım 3) aynı komut sunucuya gönderilecek.

## Komutu yerel oyuncu adına çalıştırır. Tek oyunculuda yönetici komutlarına izin var (oyunun sahibi oyuncudur).
## Çevrimiçide komut yerel durumda da uygulanır (anında tepki; yönetici komutları yok) ve sunucuya gönderilir
## (etkin köyle birlikte); sunucunun görüntüsü yerel tahmini düzeltir.
func _command(command: String, args: Dictionary = {}) -> Dictionary:
	if data == null:
		return {"ok": false, "code": Commands.FAIL_UNKNOWN_PLAYER}
	if Pause.is_paused(data) and not Pause.allows(command) and command not in Commands.ADMIN:
		_notify_paused()
		return {"ok": false, "code": Pause.FAIL_PAUSED}
	var now := GameClock.now()
	advance(now)
	if not online:
		return Commands.execute(db, data, data.player.id, command, args, now, true)
	var send_args := args.duplicate()
	if not send_args.has("village"):
		send_args["village"] = data.village.id
	var local := Commands.execute(db, data, data.player.id, command, send_args, now, false)
	_cmd_seq += 1
	_pending[_cmd_seq] = {"cmd": command, "local_ok": local["ok"]}
	_net.send({"t": "cmd", "id": _cmd_seq, "cmd": command, "args": send_args})
	return local


# --- Oyunu durdurma (Pause) ---

var _paused_notice_ms := -100000


func is_paused() -> bool:
	return Pause.is_paused(data)


## Bu oyuncu oyunu durdurup devam ettirebilir mi (tek oyunculuda hep, çevrimiçide yalnızca kurucu).
func can_control_pause() -> bool:
	return data != null and (not online or Pause.can_control(data, data.player.id))


## Oyunu durdurur. Çevrimiçide sunucuya sorulur (yalnızca kurucu); sonuç görüntüyle gelir.
func request_pause() -> void:
	if data == null or Pause.is_paused(data):
		return
	if online:
		_send_pause_command(ServerCore.CMD_PAUSE)
		return
	advance(GameClock.now())
	Pause.pause(data, GameClock.now())
	SaveSystem.save_state(data)
	EventBus.pause_changed.emit(true)
	EventBus.notification_posted.emit("Oyun durduruldu", "warning")


## Oyunu devam ettirir: saat durduğu andan sürer.
func request_resume() -> void:
	if data == null or not Pause.is_paused(data):
		return
	if online:
		_send_pause_command(ServerCore.CMD_RESUME)
		return
	GameClock.offset = Pause.resume(data, Time.get_unix_time_from_system(), GameClock.offset)
	SaveSystem.save_state(data)
	EventBus.pause_changed.emit(false)
	EventBus.notification_posted.emit("Oyun devam ediyor", "info")


func _send_pause_command(command: String) -> void:
	if not can_control_pause():
		EventBus.notification_posted.emit("Oyunu yalnızca kurucu durdurup devam ettirebilir", "warning")
		return
	_cmd_seq += 1
	_pending[_cmd_seq] = {"cmd": command, "local_ok": false}
	_net.send({"t": "cmd", "id": _cmd_seq, "cmd": command, "args": {}})


## Durdurulmuşken komut denendi: kısa uyarı (art arda tıklamada bir kez).
func _notify_paused() -> void:
	if Time.get_ticks_msec() - _paused_notice_ms < 2000:
		return
	_paused_notice_ms = Time.get_ticks_msec()
	EventBus.notification_posted.emit("Oyun durduruldu: devam ettirilince işlem yapılabilir", "warning")


## Alanı yükseltir; hemen başlayamıyorsa ve vali atandıysa sıraya ekler.
func request_upgrade_field(index: int) -> bool:
	return _construction_result(_command("upgrade_field", {"index": index}))


## Binayı yükseltir; hemen başlayamıyorsa ve vali atandıysa sıraya ekler.
func request_upgrade_building(building_id: String) -> bool:
	return _construction_result(_command("upgrade_building", {"building_id": building_id}))


## Kahramanın bir puanını dağıtır (HeroDef.POINT_*).
func request_hero_point(key: String) -> bool:
	if not _command("hero_point", {"key": key})["ok"]:
		return false
	EventBus.hero_changed.emit()
	EventBus.resources_changed.emit()
	return true


## Ölmüş kahramanı diriltmeye başlar (bedelli, süreli).
func request_revive_hero() -> bool:
	var result := _command("revive_hero")
	if not result["ok"]:
		if data != null:
			EventBus.notification_posted.emit(UiText.hero_failure(result["code"]), "error")
		return false
	EventBus.hero_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%s diriltiliyor" % data.hero_name, "info")
	return true


## Canlandırma parşömeniyle anında diriltme (Görkem, 2026-12-16).
func request_scroll_revive_hero() -> bool:
	var result := _command("scroll_revive_hero")
	if not result["ok"]:
		if data != null:
			EventBus.notification_posted.emit(UiText.hero_failure(result["code"]), "error")
		return false
	EventBus.hero_changed.emit()
	EventBus.notification_posted.emit("%s canlandırma parşömeniyle dirildi" % data.hero_name, "success")
	return true


## Sıfırlama parşömeniyle kahramanın puanlarını geri alır (Görkem, 2026-12-18).
func request_scroll_reset_hero() -> bool:
	var result := _command("scroll_reset_hero")
	if not result["ok"]:
		if data != null:
			EventBus.notification_posted.emit(UiText.hero_failure(result["code"]), "error")
		return false
	EventBus.hero_changed.emit()
	EventBus.notification_posted.emit("%s'in puanları sıfırlandı; yeniden dağıtabilirsin" % data.hero_name, "success")
	return true


## Medrese'de canlandırma (ya da `target` Workshop.SCRIBE_RESET ise sıfırlama) parşömeni yazımı (Workshop.start_scribe).
func request_scribe_revive(target: String = Workshop.SCRIBE_TARGET) -> bool:
	var result := _command("scribe_reset" if target == Workshop.SCRIBE_RESET else "scribe_revive")
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.workshop_failure(db, str(result.get("code", ""))), "error")
		return false
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Medrese yazıyor: %s" % Workshop.scribe_name(db, target), "info")
	EventBus.sound_requested.emit("confirm")
	return true


## Kahraman baskınlarda köyü savunsun mu.
func request_set_hero_defends(enabled: bool) -> void:
	if not _command("set_hero_defends", {"enabled": enabled})["ok"]:
		return
	EventBus.hero_changed.emit()
	EventBus.notification_posted.emit("%s baskınlarda %s" % [data.hero_name,
			"köyü savunacak" if enabled else "saklanacak"], "info")


## Kahramanın adını değiştirir (boşluklar kırpılır, köy adıyla aynı uzunluk sınırı).
func request_rename_hero(new_name: String) -> bool:
	if not _command("rename_hero", {"name": new_name})["ok"]:
		return false
	EventBus.hero_changed.emit()
	return true


## Maceraya kahraman dönünce gitmek üzere sıraya koyar.
func request_queue_adventure(adventure_id: int) -> bool:
	var result := _command("queue_adventure", {"adventure_id": adventure_id})
	if not result["ok"]:
		EventBus.notification_posted.emit("Macera sırası dolu" if result["code"] == Adventures.FAIL_QUEUE_FULL
				else "Bu macera sıraya konamaz", "error")
		return false
	EventBus.adventures_changed.emit()
	EventBus.notification_posted.emit("Macera sıraya kondu (%d.): %s dönünce yola çıkacak" % [result["position"],
			data.hero_name], "info")
	EventBus.sound_requested.emit("confirm")
	return true


func request_unqueue_adventure(adventure_id: int) -> bool:
	if not _command("unqueue_adventure", {"adventure_id": adventure_id})["ok"]:
		return false
	EventBus.adventures_changed.emit()
	return true


## Çantadaki eşyayı kahramana takar (yuvadaki eşya çantaya geçer).
func request_equip_item(index: int) -> bool:
	var item_id: String = data.hero_items[index] if data != null and index >= 0 and index < data.hero_items.size() else ""
	var result := _command("equip_item", {"index": index})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.item_failure(result["code"]), "error")
		return false
	EventBus.hero_changed.emit()
	EventBus.notification_posted.emit("%s takıldı" % UiText.item_name(db, item_id), "info")
	EventBus.sound_requested.emit("confirm")
	return true


func request_unequip_item(slot: String) -> bool:
	var result := _command("unequip_item", {"slot": slot})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.item_failure(result["code"]), "error")
		return false
	EventBus.hero_changed.emit()
	return true


## Çantadaki aynı eşyadan üçünü birleştirir (yanabilir); bildirimi ve hero_changed'i birleştirme ekranı verir.
func request_combine_items(item_id: String) -> Dictionary:
	var result := _command("combine_items", {"item_id": item_id})
	if not result["ok"]:
		EventBus.notification_posted.emit("Birleştirilemez: çantada yeterli eşya yok", "error")
	return result


## Turlu savaştan ordunu çeker (kalan askerlerin bir kısmı daha düşer, ganimet yok).
func request_retreat_battle(battle_id: int) -> bool:
	var result := _command("retreat_battle", {"battle_id": battle_id})
	if not result["ok"]:
		EventBus.notification_posted.emit("Bu savaştan çekilemezsin", "error")
		return false
	for sig: Signal in [EventBus.battles_changed, EventBus.moves_changed, EventBus.reports_changed,
			EventBus.troops_changed]:
		sig.emit()
	EventBus.notification_posted.emit("Ordun savaştan çekildi, eve dönüyor", "warning")
	return true


## Çarşıda ilana koyar (`index` ≥ 0 çantadaki eşya, değilse `scroll_tier` dereceli bir parşömen).
func request_bazaar_list(index: int, price: int, scroll_tier: int = 0) -> bool:
	var good := Bazaar.GOOD_REVIVE if index == Bazaar.REVIVE_INDEX else Bazaar.GOOD_RESET if index == Bazaar.RESET_INDEX \
			else Bazaar.scroll_good(scroll_tier) if index < 0 \
			else (data.hero_items[index] if data != null and index < data.hero_items.size() else "")
	var result := _command("bazaar_list", {"index": index, "price": price, "scroll_tier": scroll_tier})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.bazaar_failure(db, str(result.get("code", ""))), "error")
		return false
	EventBus.bazaar_changed.emit()
	EventBus.hero_changed.emit()
	EventBus.notification_posted.emit("%s çarşıda %s altına satışta" % [UiText.bazaar_good_name(db, good),
			UiText.number(price)], "info")
	EventBus.sound_requested.emit("confirm")
	return true


func request_bazaar_cancel(listing_id: int) -> bool:
	var result := _command("bazaar_cancel", {"listing_id": listing_id})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.bazaar_failure(db, str(result.get("code", ""))), "error")
		return false
	EventBus.bazaar_changed.emit()
	EventBus.hero_changed.emit()
	return true


func request_bazaar_buy(listing_id: int) -> bool:
	var result := _command("bazaar_buy", {"listing_id": listing_id})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.bazaar_failure(db, str(result.get("code", ""))), "error")
		return false
	EventBus.bazaar_changed.emit()
	EventBus.hero_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%s alındı: −%s altın" % [UiText.bazaar_good_name(db, str(result["good"])),
			UiText.number(int(result["price"]))], "success")
	EventBus.sound_requested.emit("coins")
	return true


## Seçili köyde `count` koyun keser: deri ve et (Livestock.slaughter).
func request_slaughter(count: int) -> bool:
	var result := _command("slaughter", {"count": count})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.slaughter_failure(db, str(result.get("code", ""))), "error")
		return false
	EventBus.resources_changed.emit()
	var gained: Dictionary = result.get("gained", {})
	var parts := PackedStringArray()
	for id: String in gained:
		parts.append("+%d %s" % [int(gained[id]), db.livestock.product_name(id).to_lower()])
	var lost: Dictionary = result.get("lost", {})
	EventBus.notification_posted.emit("%d %s kesildi: %s%s" % [count, db.livestock.name_of(db.livestock.slaughter_animal).to_lower(),
			", ".join(parts), " (kapasite doldu, bir kısmı kayboldu)" if not lost.is_empty() else ""],
			"warning" if not lost.is_empty() else "success")
	return true


## Tabakhane'de `slot` yuvasının `tier` dereceli eşyasını yaptırır (Workshop).
func request_craft(slot: String, tier: int) -> bool:
	var result := _command("craft_item", {"slot": slot, "tier": tier})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.workshop_failure(db, str(result.get("code", ""))), "error")
		return false
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Tabakhane işe başladı: %s" % UiText.item_name(db, Workshop.craft_item(db, slot,
			tier)), "info")
	EventBus.sound_requested.emit("confirm")
	return true


## Aşhane'de yemek pişirtir (Workshop).
func request_cook(food: String) -> bool:
	var result := _command("cook_food", {"food": food})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.workshop_failure(db, str(result.get("code", ""))), "error")
		return false
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Aşhane pişiriyor: %s" % str(db.livestock.foods[food]["name"]), "info")
	EventBus.sound_requested.emit("confirm")
	return true


func request_cancel_workshop(kind: String) -> bool:
	if not _command("cancel_workshop", {"kind": kind})["ok"]:
		return false
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("İş iptal edildi, bedel iade edildi", "info")
	return true


## Bitmiş ama çanta dolu olduğu için bekleyen işi çantaya alır.
func request_collect_workshop(kind: String) -> bool:
	var result := _command("collect_workshop", {"kind": kind})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.workshop_failure(db, str(result.get("code", ""))), "error")
		return false
	EventBus.hero_changed.emit()
	EventBus.resources_changed.emit()
	return true


## Kahraman çantadaki bir yemeği yer (Workshop.eat).
func request_eat(food: String) -> bool:
	var result := _command("eat_food", {"food": food})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.workshop_failure(db, str(result.get("code", ""))), "error")
		return false
	EventBus.hero_changed.emit()
	EventBus.notification_posted.emit("%s yedi: +%d can" % [data.hero_name, roundi(float(result.get("healed", 0.0)))],
			"success")
	return true


## Seçili köyün sürüsünden `batches` parti hayvanı Çarşı'da satar (Livestock.sell; altın hazineye).
func request_sell_animals(animal: String, batches: int) -> bool:
	var result := _command("sell_animals", {"animal": animal, "batches": batches})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.herd_sell_failure(db, str(result.get("code", ""))), "error")
		return false
	EventBus.resources_changed.emit()
	EventBus.bazaar_changed.emit()
	var good_name := db.livestock.name_of(animal) if Livestock.is_animal(db, animal) else db.livestock.product_name(animal)
	EventBus.notification_posted.emit("%d %s satıldı: +%s altın" % [batches * db.livestock.sell_batch,
			good_name.to_lower(), UiText.number(int(result.get("gold", 0)))], "success")
	EventBus.sound_requested.emit("coins")
	return true


## Bir parşömenle eşyayı basar (`index` ≥ 0 çantadaki, değilse `slot` yuvasındaki). Sonucu döndürür
## (HeroItems.upgrade + "ok"); bildirimi, sesi ve hero_changed'i geliştirme ekranı canlandırmanın sonunda verir.
func request_upgrade_item(index: int, slot: String, scroll_tier: int = 0) -> Dictionary:
	var result := _command("upgrade_item", {"index": index, "slot": slot, "scroll_tier": scroll_tier})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.item_failure(str(result.get("code", ""))), "error")
	return result


## Çantadaki eşyayı bozdurur (altın hazineye).
func request_sell_item(index: int) -> bool:
	var result := _command("sell_item", {"index": index})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.item_failure(result["code"]), "error")
		return false
	EventBus.hero_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%s bozduruldu: +%s altın" % [UiText.item_name(db, result["item"]),
			UiText.number(HeroItems.sell_value(db, result["item"]))], "success")
	EventBus.sound_requested.emit("trade")
	return true


## Vali ata (ücretsiz).
func request_appoint_governor() -> bool:
	if not _command("appoint_governor")["ok"]:
		return false
	EventBus.governor_changed.emit()
	EventBus.notification_posted.emit("Vali atandı. Kuyruk doluyken veya kaynak yetmezken yükseltmeler sıraya eklenir.", "success")
	EventBus.sound_requested.emit("confirm")
	return true


## Valiyi görevden al; sırası silinir.
func request_dismiss_governor() -> bool:
	if not _command("dismiss_governor")["ok"]:
		return false
	EventBus.governor_changed.emit()
	EventBus.notification_posted.emit("Vali görevden alındı, sırası temizlendi", "info")
	return true


## Kervan gönderen köyün kendine ayırdığı depo oranı (yüzde; caravan.reserve_options'tan).
func request_set_supply_reserve(percent: int) -> void:
	if not _command("set_supply_reserve", {"percent": percent})["ok"]:
		return
	EventBus.governor_changed.emit()
	EventBus.notification_posted.emit("Kervanlar bu köyün deposunun %%%d'sini köyde bırakacak" % percent, "info")


## Köy emri: bu birimi sürekli üret ("" kapatır; etkin köyde).
## Etkin köyün Pazar'ından kendi başka köyüne elle kervan (Caravans.send).
func request_send_caravan(target_id: int, amounts: Dictionary) -> bool:
	var result := _command("send_caravan", {"target": target_id, "amounts": amounts})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.caravan_failure(str(result["code"])), "error")
		return false
	EventBus.resources_changed.emit()
	EventBus.moves_changed.emit()
	var target := data.village_by_id(target_id)
	EventBus.notification_posted.emit("Kervan yola çıktı → %s" % (target.name if target != null else ""), "info")
	EventBus.sound_requested.emit("march")
	return true


func request_set_auto_train_threshold(ratio: float) -> void:
	if _command("set_auto_train_threshold", {"percent": roundi(ratio * 100.0)})["ok"]:
		EventBus.training_changed.emit()


func request_set_auto_train(unit_id: String) -> void:
	if not _command("set_auto_train", {"unit_id": unit_id})["ok"]:
		return
	advance(GameClock.now())   # emir hemen sipariş verebilsin
	EventBus.training_changed.emit()
	EventBus.troops_changed.emit()
	EventBus.notification_posted.emit("Köy emri: %s" % ("yalnız %s üret (kaynak yettikçe)" % db.units[unit_id].name
			if not unit_id.is_empty() else "sürekli üretim kapatıldı"), "info")


## Bu köyden diğer köylere otomatik hammadde gönderimini açar/kapatır (Pazar; bkz. Caravans).
func request_set_auto_supply(enabled: bool) -> void:
	if not _command("set_auto_supply", {"enabled": enabled})["ok"]:
		return
	advance(GameClock.now())   # açılınca ilk denetim hemen
	EventBus.moves_changed.emit()
	EventBus.governor_changed.emit()
	EventBus.notification_posted.emit("Otomatik hammadde %s" % ("açıldı: kaynak bekleyen köylere kervan yollanır"
			if enabled else "kapatıldı"), "info")


## Otomatik geliştirmeyi açar/kapatır (etkin köyde; vali atanmış olmalı).
func request_set_auto_develop(enabled: bool) -> void:
	if not _command("set_auto_develop", {"enabled": enabled})["ok"]:
		return
	advance(GameClock.now())   # açılınca vali hemen iş seçsin
	EventBus.governor_changed.emit()
	EventBus.notification_posted.emit("Otomatik geliştirme %s" % ("açıldı: sıra boşken vali köyü kendisi kurar"
			if enabled else "kapatıldı"), "info")


## Valinin odağını değiştirir (etkin köyde).
func request_set_auto_focus(mode: String) -> void:
	if not _command("set_auto_focus", {"mode": mode})["ok"]:
		return
	advance(GameClock.now())
	EventBus.governor_changed.emit()
	EventBus.training_changed.emit()
	EventBus.notification_posted.emit("Valinin odağı: %s" % AutoBuild.focus_rules(db, mode).get("name", mode), "info")


## Yuvanın sırasındaki `index`. işi çıkarır.
func request_remove_plan_item(slot: String, index: int) -> bool:
	if not _command("remove_plan_item", {"slot": slot, "index": index})["ok"]:
		return false
	EventBus.governor_changed.emit()
	return true


func request_train(unit_id: String, count: int) -> bool:
	var result := _command("train", {"unit_id": unit_id, "count": count})
	if not result["ok"]:
		if data != null and db.units.has(unit_id):
			EventBus.notification_posted.emit(UiText.training_failure(db, data, unit_id, result["code"]), "error")
		return false
	EventBus.training_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%d %s eğitim sırasına alındı" % [count, db.units[unit_id].name], "info")
	EventBus.sound_requested.emit("confirm")
	return true


## Birliğin donanımını bir seviye yükseltmek için araştırma başlatır (Silahhane).
func request_research(unit_id: String) -> bool:
	var result := _command("research", {"unit_id": unit_id})
	if _plan_queued(result):
		return true
	if not result["ok"]:
		if result.has("plan_code"):
			EventBus.notification_posted.emit(UiText.plan_failure(db, data, result["plan_code"]), "error")
		elif data != null and db.units.has(unit_id):
			EventBus.notification_posted.emit(UiText.research_failure(db, data, unit_id, result["code"]), "error")
		return false
	EventBus.research_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%s donanımı araştırılıyor (seviye %d)" % [
			db.units[unit_id].name, result["to_level"]], "info")
	EventBus.sound_requested.emit("confirm")
	return true


## Etkin köyün ibadethanesinde bir güçlendirmeyi bir seviye yükseltmek için araştırma başlatır (Blessings).
func request_research_blessing(blessing: String) -> bool:
	var result := _command("research_blessing", {"blessing": blessing})
	if _plan_queued(result):
		return true
	if not result["ok"]:
		if result.has("plan_code"):
			EventBus.notification_posted.emit(UiText.plan_failure(db, data, result["plan_code"]), "error")
		elif data != null:
			EventBus.notification_posted.emit(UiText.blessing_failure(db, data, blessing, result["code"]), "error")
		return false
	EventBus.blessings_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%s araştırılıyor (seviye %d)" % [UiText.blessing_name(data.civilization, blessing),
			result["to_level"]], "info")
	EventBus.sound_requested.emit("confirm")
	return true


func request_cancel_blessing() -> bool:
	if not _command("cancel_blessing")["ok"]:
		return false
	EventBus.blessings_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Güçlendirme araştırması iptal edildi, kaynaklar iade edildi", "info")
	return true


## Medrese araştırma ağacında bir düğümü bir seviye yükseltmek için araştırma başlatır (bedel etkin köyden).
func request_tree_research(node_id: String) -> bool:
	var result := _command("research_tree", {"node_id": node_id})
	if _plan_queued(result):
		return true
	if not result["ok"]:
		if result.has("plan_code"):
			EventBus.notification_posted.emit(UiText.plan_failure(db, data, result["plan_code"]), "error")
		elif data != null and db.research_tree.nodes.has(node_id):
			EventBus.notification_posted.emit(UiText.tree_failure(db, data, node_id, result["code"]), "error")
		return false
	EventBus.tree_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Medresede %s araştırılıyor (seviye %d)" % [
			db.research_tree.nodes[node_id].name, result["to_level"]], "info")
	EventBus.sound_requested.emit("confirm")
	return true


## Sarayda hükümdar eğitimi başlatır (bedel başkentten).
func request_train_ruler(ruler_id: String) -> bool:
	var result := _command("train_ruler", {"ruler_id": ruler_id})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.ruler_failure(db, data, result["code"]), "error")
		return false
	EventBus.ruler_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit(civ_text("Sarayda %s yetiştiriliyor" % Rulers.name_of(db, ruler_id)), "info")
	EventBus.sound_requested.emit("confirm")
	return true


func request_cancel_ruler() -> bool:
	if not _command("cancel_ruler")["ok"]:
		return false
	EventBus.ruler_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Hükümdar eğitimi iptal edildi, kaynaklar başkente iade edildi", "info")
	return true


func request_cancel_tree_research() -> bool:
	if not _command("cancel_tree_research")["ok"]:
		return false
	EventBus.tree_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Medrese araştırması iptal edildi, kaynaklar iade edildi", "info")
	return true


func request_cancel_research() -> bool:
	if not _command("cancel_research")["ok"]:
		return false
	EventBus.research_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Araştırma iptal edildi, kaynaklar iade edildi", "info")
	return true


## Sefer gönderir. `type`: Expedition.TYPE_*. `with_hero`: kahraman da katılır.
func request_send(type: String, x: int, y: int, troops: Dictionary[String, int], with_hero: bool = false,
		rulers: Array[String] = [], siege_target: String = "") -> bool:
	var was_protected := data != null and Pvp.is_protected(data.player, GameClock.now())
	var result := _command("send", {"type": type, "x": x, "y": y, "troops": troops, "with_hero": with_hero,
			"rulers": rulers, "siege_target": siege_target})
	if not result["ok"]:
		if data != null:
			EventBus.notification_posted.emit(UiText.send_failure(result["code"]), "error")
		return false
	EventBus.moves_changed.emit()
	EventBus.troops_changed.emit()
	if with_hero:
		EventBus.hero_changed.emit()
	if not rulers.is_empty():
		EventBus.ruler_changed.emit()
	EventBus.notification_posted.emit("Gözcüler yola çıktı" if result["move_type"] == Expedition.TYPE_SCOUT
			else "Birlikler yola çıktı", "info")
	EventBus.sound_requested.emit("march")
	if was_protected and not Pvp.is_protected(data.player, GameClock.now()):
		EventBus.protection_changed.emit()
		EventBus.notification_posted.emit("Başka bir oyuncuya saldırdın: başlangıç koruman bitti", "warning")
	return true


# --- Takım arkadaşlarına destek (yalnızca çevrimiçi) ---

## Müttefik köyündeki desteği geri çağırır (`from_village_id`: desteğin çıktığı kendi köyün).
func request_recall_support(host_village_id: int, from_village_id: int) -> bool:
	var result := _command("recall_support", {"host_village": host_village_id, "village": from_village_id})
	if not result["ok"]:
		EventBus.notification_posted.emit("Geri çağrılacak destek yok", "error")
		return false
	EventBus.moves_changed.emit()
	EventBus.troops_changed.emit()
	EventBus.notification_posted.emit("Destek birlikleri geri çağrıldı", "info")
	return true


# --- Ortak saldırı (JointAttacks) ---

## Hedef köye ortak saldırı açar; kamp (camp_x, camp_y) karesinde kurulur.
func request_open_joint_attack(target_x: int, target_y: int, camp_x: int, camp_y: int) -> bool:
	var result := _command("open_joint_attack", {"target_x": target_x, "target_y": target_y, "camp_x": camp_x,
			"camp_y": camp_y})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.joint_failure(result["code"]), "error")
		return false
	EventBus.joint_attacks_changed.emit()
	EventBus.notification_posted.emit("Ortak saldırı açıldı: takım arkadaşların kampa birlik yollayabilir", "info")
	return true


## Kamptaki ordu hedefe yürür (yalnızca açan).
func request_launch_joint_attack(joint_id: int) -> bool:
	var result := _command("launch_joint_attack", {"joint_id": joint_id})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.joint_failure(result["code"]), "error")
		return false
	EventBus.joint_attacks_changed.emit()
	EventBus.moves_changed.emit()
	EventBus.notification_posted.emit("Ortak ordu hedefe yürüyor!", "info")
	EventBus.sound_requested.emit("war_drums")
	return true


## Ortak saldırıyı iptal eder (yalnızca açan; herkes evine döner).
func request_cancel_joint_attack(joint_id: int) -> bool:
	var result := _command("cancel_joint_attack", {"joint_id": joint_id})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.joint_failure(result["code"]), "error")
		return false
	EventBus.joint_attacks_changed.emit()
	EventBus.moves_changed.emit()
	EventBus.notification_posted.emit("Ortak saldırı iptal edildi; birlikler evine dönüyor", "info")
	return true


## Kendi birliklerini kamptan geri çağırır.
func request_recall_joint_group(joint_id: int) -> bool:
	var result := _command("recall_joint_group", {"joint_id": joint_id})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.joint_failure(result["code"]), "error")
		return false
	EventBus.joint_attacks_changed.emit()
	EventBus.moves_changed.emit()
	EventBus.notification_posted.emit("Birliklerin kamptan evine dönüyor", "info")
	return true


## Kendi köyündeki (`host_village_id`) bir müttefik desteğini evine yollar.
func request_send_back_support(host_village_id: int, from_village_id: int) -> bool:
	var result := _command("send_back_support", {"from_village": from_village_id, "village": host_village_id})
	if not result["ok"]:
		EventBus.notification_posted.emit("Geri yollanacak destek yok", "error")
		return false
	EventBus.troops_changed.emit()
	EventBus.notification_posted.emit("Destek birlikleri evine yollandı", "info")
	return true




func request_annex(x: int, y: int) -> bool:
	var result := _command("annex", {"x": x, "y": y})
	if not result["ok"]:
		if data != null:
			EventBus.notification_posted.emit(UiText.annex_failure(db, data, result["code"]), "error")
		return false
	var site := data.site_at(x, y)
	EventBus.sites_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%s ilhak edildi: %s" % [UiText.site_name(db, site),
			UiText.oasis_gain_text(db, site, data.speed)], "success")
	return true


func request_set_raids_enabled(enabled: bool) -> void:
	if not _command("set_raids_enabled", {"enabled": enabled})["ok"]:
		return
	EventBus.raid_changed.emit()
	EventBus.notification_posted.emit("Eşkıya baskınları %s" % ("açıldı" if enabled else "kapatıldı"), "info")


## Etkin köyü değiştirir: komutlar ve görünümler bu köye geçer (tüm arayüz yeniden kurulur).
func request_switch_village(village_id: int) -> void:
	if not _command("switch_village", {"village_id": village_id})["ok"]:
		return
	EventBus.active_village_changed.emit()
	EventBus.state_loaded.emit()


## Etkin köyden bir sonraki / önceki köye geçer (köy sırasıyla, döngüsel).
func request_cycle_village(step: int) -> void:
	if data == null or data.villages.size() < 2:
		return
	var index := data.villages.find(data.village)
	request_switch_village(data.villages[posmod(index + step, data.villages.size())].id)


## İlhaklı vahayı ya da damarı serbest bırakır (Görkem, 2026-12-21; harita karesi ve Beylik sekmesi).
func request_release_oasis(x: int, y: int) -> void:
	var site := data.site_at(x, y) if data != null else null
	var result := _command("release_oasis", {"x": x, "y": y})
	if not result["ok"]:
		EventBus.notification_posted.emit(UiText.annex_failure(db, data, result["code"]), "error")
		return
	EventBus.sites_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%s serbest bırakıldı; ilhak hakkın boşaldı" % UiText.site_name(db, site), "info")


func request_release_vassal(x: int, y: int) -> void:
	var result := _command("release_vassal", {"x": x, "y": y})
	if not result["ok"]:
		return
	EventBus.sites_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.raid_changed.emit()
	EventBus.notification_posted.emit("%s serbest bırakıldı; yeniden rakibin" % result["name"], "info")


func request_set_rival_attacks_enabled(enabled: bool) -> void:
	if not _command("set_rival_attacks_enabled", {"enabled": enabled})["ok"]:
		return
	EventBus.raid_changed.emit()
	EventBus.sites_changed.emit()
	EventBus.notification_posted.emit("Rakip saldırıları %s" % ("açıldı" if enabled else "kapatıldı (yoldaki ordular geri çekildi)"), "info")


## "Nasıl oynanır" görüldü (bir daha kendiliğinden açılmaz).
func request_mark_help_seen() -> void:
	_command("mark_help_seen")


## Rehber kartını gizler/gösterir (arayüz tercihi; kayda yazılır).
func request_set_guide_hidden(hidden: bool) -> void:
	if _command("set_guide_hidden", {"hidden": hidden})["ok"]:
		EventBus.guide_changed.emit()


func request_trade(give: String, get_res: String, amount: int) -> bool:
	var result := _command("trade", {"give": give, "get": get_res, "amount": amount})
	if not result["ok"]:
		if data != null:
			EventBus.notification_posted.emit(UiText.trade_failure(db, result["code"], give), "error")
		return false
	EventBus.resources_changed.emit()
	var lost: float = result["lost"]
	EventBus.notification_posted.emit("%s %s → %s %s%s" % [UiText.number(amount), db.resources[give].name,
			UiText.number(result["received"]), db.resources[get_res].name,
			" (bir kısmı depoya sığmadı)" if lost > 0.0 else ""], "success")
	EventBus.sound_requested.emit("coins")
	return true


func request_claim_quest(quest_id: String) -> bool:
	if data != null:
		advance(GameClock.now())   # önceki miktar ödülden hemen önceki an olsun (fark yalnızca ödül)
	var before: Dictionary = data.resources.duplicate() if data != null else {}
	var result := _command("claim_quest", {"quest_id": quest_id})
	if not result["ok"]:
		return false
	var gained := {}
	for res_id: String in before:
		gained[res_id] = maxf(0.0, float(data.resources[res_id]) - float(before[res_id]))
	EventBus.resources_gained.emit(gained)
	EventBus.quests_changed.emit()
	EventBus.resources_changed.emit()
	var lost: float = result["lost"]
	EventBus.notification_posted.emit("Ödül alındı: her kaynaktan +%d%s" % [Quests.find(db, quest_id).reward_each,
			" (bir kısmı depoya sığmadı)" if lost > 0.0 else ""], "success")
	EventBus.sound_requested.emit("coins")
	return true


## Köyün adını değiştirir (boşluklar kırpılır, en fazla village_name_max_length karakter).
func request_rename(new_name: String) -> bool:
	if not _command("rename_village", {"name": new_name})["ok"]:
		return false
	EventBus.village_renamed.emit()
	EventBus.resources_changed.emit()
	return true


## Yeni oyun: eski kayıt kenara alınır (silinmez), yeni köy kurulur. (Yerel oyuna özgü; komut değil.)
## Yeni tek oyunculu oyun; `options` kurulum ekranından ({"speed", "size", "mode"}).
func request_new_game(options: Dictionary = {}) -> void:
	if online:
		EventBus.notification_posted.emit("Çevrimiçi oyunda yeni oyun başlatılamaz", "warning")
		return
	_put_away_current()
	GameClock.offset = 0.0
	new_game(GameClock.now(), options)
	data.player_started = true
	SaveSystem.save_state(data)


## Arkadaki kendiliğinden kurulmuş boş oyun, oyuncunun seçtikleriyle aynıysa yeniden kurulmadan onun oyunu olur
## (TitleScreen "BAŞLA"): artık kendi kurduğu oyun sayılır (bkz. is_fresh_state).
func mark_player_started() -> void:
	if not is_running() or online:
		return
	data.player_started = true
	SaveSystem.save_state(data)


## Henüz oynanmamış (ilk açılışta kendiliğinden kurulmuş) tek oyunculu oyun.
func is_fresh() -> bool:
	return is_running() and not online and is_fresh_state(data)


## Hiç oynanmamış: tek köy, yalnızca başlangıç Konak'ı, süren inşaat, eğitim ve sefer yok. Geçen süreye bakılmaz
## (açılışta arkada bekleyen boş oyun zamanla "oynanmış" sayılıp kayıtlı oyunlara kaldırılmasın). Oyuncunun "Yeni
## oyun"la kendi kurduğu oyun (`player_started`) hiç oynanmamış olsa da sayılmaz: kapatıp açınca Kayıtlı Oyunlar'da
## durur (Görkem, 2026-12-13: kurduğu oyun listede görünmüyordu).
func is_fresh_state(s: GameStateData) -> bool:
	return not s.player_started and Titles.total_population(db, s) <= 1 and s.villages.size() == 1 and s.queue.is_empty() \
			and s.training_queue.is_empty() and s.moves.is_empty() and Combat.total(s.troops) == 0


## Şu anki oyunu siler (kayıtlı oyunlar listesindeki "Sil"): çöp kutusuna taşınır, yerine oynanmamış boş oyun.
func request_delete_current() -> bool:
	if online or not is_running():
		return false
	var name := SaveSystem.archive_current(data)
	if name.is_empty() or not SaveSystem.delete_saved_game(name):
		EventBus.notification_posted.emit("Oyun silinemedi", "error")
		return false
	GameClock.offset = 0.0
	new_game(GameClock.now(), {"quiet": true})
	SaveSystem.save_state(data)
	EventBus.notification_posted.emit("Oyun çöp kutusuna taşındı", "info")
	return true


## Şu anki oyunu kayıtlı oyunlara kaldırır (dondurulur); hiç oynanmadıysa saklamadan siler.
func _put_away_current() -> void:
	if not is_running():
		return
	if is_fresh():
		SaveSystem.discard_current()
		return
	advance(GameClock.now())
	SaveSystem.archive_current(data)


## Kayıtlı bir oyuna geçer (`file`: SaveSystem.list_games › file). Şu anki oyun kayıtlı oyunlara kaldırılır; seçilen
## bırakıldığı andan sürer. Başarılıysa true.
func request_open_saved_game(file: String) -> bool:
	if online:
		EventBus.notification_posted.emit("Çevrimiçi oyundayken kayıtlı oyun açılamaz", "warning")
		return false
	_put_away_current()
	if not SaveSystem.activate(file):
		EventBus.notification_posted.emit("Kayıtlı oyun açılamadı", "error")
		boot(SaveSystem.load_state(db), GameClock.now())   # bir önceki oyun yerinde değilse yeni oyun kurulur
		return false
	var loaded := SaveSystem.load_state(db)
	if loaded == null:
		EventBus.notification_posted.emit("Kayıtlı oyun okunamadı (bozuk kayıt kenara alındı)", "error")
	boot(loaded, GameClock.now())
	SaveSystem.save_state(data)
	EventBus.notification_posted.emit("Kayıtlı oyun açıldı: %s" % data.capital().name, "success")
	return true


## Kayıtlı bir oyunu çöp kutusuna taşır (şu anki oyun silinmez).
func request_delete_saved_game(file: String) -> bool:
	if not SaveSystem.delete_saved_game(file):
		EventBus.notification_posted.emit("Kayıtlı oyun silinemedi", "error")
		return false
	EventBus.notification_posted.emit("Kayıtlı oyun çöp kutusuna taşındı", "info")
	return true


func request_mark_reports_read() -> void:
	if _command("mark_reports_read")["ok"]:
		EventBus.reports_changed.emit()


func request_cancel_construction(slot: String) -> bool:
	if not _command("cancel_construction", {"slot": slot})["ok"]:
		return false
	EventBus.construction_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("İnşaat iptal edildi, kaynaklar iade edildi", "info")
	return true


## Test aracı (balance.test_tools): tüm hammaddeleri depo kapasitesine kadar doldurur.
func request_fill_resources() -> bool:
	var result := _command("fill_resources")
	if not result["ok"]:
		return false
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Test: hammaddeler dolduruldu (+%s)" % UiText.number(result["added"]), "info")
	advance(GameClock.now())  # Vali sırası kaynak bekliyorsa hemen başlasın.
	return true


func request_set_speed(speed: int) -> bool:
	if not _command("set_speed", {"speed": speed})["ok"]:
		return false
	EventBus.game_speed_changed.emit(speed)
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Oyun hızı ×%d" % speed, "info")
	return true


# --- İç işler ---

## Yükseltme komutunun sonucu: başladıysa inşaat sinyalleri; valinin sırasına eklendiyse bildirim (ve kuyruk boş,
## kaynak yetiyorsa vali hemen başlatsın diye ilerletme); olmadıysa hata bildirimi.
## Komut işi valinin sırasına eklediyse bildirir (araştırma, donanım, güçlendirme, eğitim) ve true döner.
func _plan_queued(result: Dictionary) -> bool:
	if data == null or not result.get("ok", false) or not result.get("queued", false):
		return false
	var item: PlanItem = result["item"]
	EventBus.governor_changed.emit()
	EventBus.notification_posted.emit("Sıraya eklendi: %s" % UiText.plan_item_title(db, data, item,
			int(result["target_level"])), "info")
	EventBus.sound_requested.emit("confirm")
	advance(GameClock.now())
	return true


func _construction_result(result: Dictionary) -> bool:
	if data == null:
		return false
	if result["ok"] and not result["queued"]:
		EventBus.construction_changed.emit()
		EventBus.resources_changed.emit()
		EventBus.sound_requested.emit("build_start")
		return true
	if result["ok"]:
		var item: PlanItem = result["item"]
		EventBus.governor_changed.emit()
		EventBus.notification_posted.emit("Sıraya eklendi: %s → %d" % [UiText.plan_item_name(db, item),
				result["target_level"]], "info")
		EventBus.sound_requested.emit("confirm")
		advance(GameClock.now())
		return true
	if result.has("plan_code"):
		EventBus.notification_posted.emit(UiText.plan_failure(db, data, result["plan_code"]), "error")
	elif result.has("slot"):
		EventBus.notification_posted.emit(UiText.construction_failure(result["code"], result["slot"]), "error")
	return false


## Çevrimiçi: satış defterine yeni giren satışlar (başka bir oyuncu veya tüccar aldı) bildirilir.
func _notify_bazaar_sales(old_log: Array, new_log: Array) -> void:
	var newest := float((old_log[0] as Dictionary).get("time", 0.0)) if not old_log.is_empty() else -INF
	for entry: Variant in new_log:
		var e: Dictionary = entry
		if float(e.get("time", 0.0)) <= newest:
			break
		EventBus.notification_posted.emit("Çarşıda %s satıldı: +%s altın" % [UiText.bazaar_good_name(db,
				str(e.get("good", ""))), UiText.number(int(e.get("income", 0)))], "success")


func _handle_event(event: Dictionary) -> void:
	# Çok oyunculu: başka oyuncuların olayları (yerel tahminde de üretilir) gösterilmez.
	if event.has("player") and data != null and int(event["player"]) != data.player.id:
		return
	match event["type"]:
		Simulation.EVENT_CONSTRUCTION_FINISHED:
			var job: ConstructionJob = event["job"]
			if job.is_field():
				EventBus.field_level_changed.emit(job.field_index, job.to_level)
			else:
				EventBus.building_level_changed.emit(job.building_id, job.to_level)
			EventBus.construction_changed.emit()
			EventBus.notification_posted.emit("%s seviye %d tamamlandı" % [
					UiText.job_target_name(db, job), job.to_level], "success")
			EventBus.sound_requested.emit("build_done")
		Simulation.EVENT_UNIT_TRAINED:
			EventBus.troops_changed.emit()
		Simulation.EVENT_TRAINING_FINISHED:
			var batch: TrainingBatch = event["batch"]
			EventBus.training_changed.emit()
			EventBus.notification_posted.emit("%d %s eğitimi tamamlandı" % [
					batch.count, db.units[batch.unit_id].name], "success")
			EventBus.sound_requested.emit("unit_trained")
		Simulation.EVENT_EXPEDITION:
			_handle_expedition(event["result"])
		Simulation.EVENT_RAID:
			var report: Dictionary = event["report"]
			if report.is_empty():   # askerli oba yok: baskın ertelendi
				EventBus.raid_changed.emit()
				return
			EventBus.troops_changed.emit()
			EventBus.resources_changed.emit()
			EventBus.reports_changed.emit()
			EventBus.raid_changed.emit()
			_notify_hero(report)
			EventBus.defense_fought.emit(bool(report["win"]))
			if report["win"]:
				EventBus.notification_posted.emit("Eşkıya baskını püskürtüldü!%s" % UiText.healed_suffix(report), "success")
			else:
				Sound.skip_error_sound = true   # sessiz (Görkem, 2026-12-16: yağma sesi kötüydü)
				EventBus.notification_posted.emit("Eşkıyalar köyü yağmaladı: −%s kaynak" % UiText.number(
						Combat.total(report["loot"])), "error")
		Simulation.EVENT_RAID_MARCH:
			var march_result: Dictionary = event["result"]
			EventBus.raid_changed.emit()
			if march_result["kind"] != "intercepted":
				return   # ordu yola çıktı: uyarı şeridi borazanı çalar, sancak yürür
			var clash: Dictionary = march_result["report"]
			EventBus.troops_changed.emit()
			EventBus.reports_changed.emit()
			EventBus.moves_changed.emit()
			_notify_hero(clash)
			if march_result["over"]:
				EventBus.notification_posted.emit("Eşkıyalar yolda yok edildi, baskın köye ulaşmayacak!%s" %
						UiText.healed_suffix(clash), "success")
			else:
				Sound.skip_error_sound = true   # yenilgi sessiz (Görkem, 2026-12-16)
				EventBus.notification_posted.emit("Ordun yolda eşkıyalara yenildi; kalanlar köye yürüyor", "error")
		Simulation.EVENT_RESEARCH_FINISHED:
			var job: ResearchJob = event["job"]
			EventBus.research_changed.emit()
			EventBus.notification_posted.emit("%s donanımı seviye %d oldu" % [
					db.units[job.unit_id].name, job.to_level], "success")
			EventBus.sound_requested.emit("build_done")
		Simulation.EVENT_BLESSING_FINISHED:
			var blessing_job: BlessingJob = event["job"]
			EventBus.blessings_changed.emit()
			EventBus.resources_changed.emit()
			var temple := Blessings.building(db)
			EventBus.notification_posted.emit("%s: %s seviye %d oldu" % [temple.name if temple != null else "İbadethane",
					UiText.blessing_name(data.civilization, blessing_job.blessing), blessing_job.to_level], "success")
			EventBus.sound_requested.emit("build_done")
		Simulation.EVENT_TREE_FINISHED:
			var tree_job: TreeJob = event["job"]
			EventBus.tree_changed.emit()
			EventBus.resources_changed.emit()
			EventBus.notification_posted.emit("Medrese: %s seviye %d oldu" % [
					db.research_tree.nodes[tree_job.node_id].name, tree_job.to_level], "success")
			EventBus.sound_requested.emit("build_done")
		Simulation.EVENT_RULER:
			var ruler_job: RulerJob = event["job"]
			EventBus.ruler_changed.emit()
			var ruler_name := Rulers.name_of(db, ruler_job.ruler_id)
			EventBus.notification_posted.emit("Yeni hükümdar: %s! Güçlendirmeleri tüm ordularında geçerli" % ruler_name,
					"success")
			EventBus.sound_requested.emit("fanfare")
		Simulation.EVENT_ADVENTURE:
			var result: Dictionary = event["result"]
			EventBus.adventures_changed.emit()
			if result["kind"] == "dispatched":
				var sent: Adventure = result["adventure"]
				EventBus.moves_changed.emit()
				EventBus.hero_changed.emit()
				EventBus.notification_posted.emit("%s sıradaki maceraya yola çıktı: %s" % [data.hero_name,
						UiText.coord(sent.x, sent.y)], "info")
				EventBus.sound_requested.emit("march")
			if result["kind"] == "spawned":
				var a: Adventure = result["adventure"]
				EventBus.notification_posted.emit("Yeni macera: %s" % UiText.coord(a.x, a.y), "info")
		Simulation.EVENT_TITLE:
			var title: Dictionary = db.titles.titles[int(event["rank"])]
			EventBus.title_changed.emit()
			EventBus.troops_changed.emit()   # kilitli birim satırları yenilensin
			EventBus.notification_posted.emit("Yeni unvan: %s! Köy hakkın %d oldu" % [title["name"],
					int(title["village_slots"])], "success")
			EventBus.sound_requested.emit("fanfare")
		Simulation.EVENT_ROUND_END:
			EventBus.raid_changed.emit()   # baskınlar ve rakip saldırıları sona erdi (şerit, harita)
			EventBus.sites_changed.emit()
			EventBus.round_ended.emit()   # tur sonu penceresi açılır
			var winner := Victory.winner_row(data)
			if Victory.player_won(data):
				EventBus.notification_posted.emit("Tur bitti: %s! %s ZP" % ["takımın kazandı"
						if winner["kind"] == Victory.HOLDER_ALLIANCE else "kazandın", UiText.number(
						floori(float(winner["vp"])))], "success")
				EventBus.sound_requested.emit("fanfare")
			elif not winner.is_empty():
				EventBus.notification_posted.emit("Tur bitti: %s kazandı" % str(winner["name"]), "warning")
		Simulation.EVENT_VASSAL:
			var vassal_result: Dictionary = event["result"]
			var vassal: MapSite = vassal_result["site"]
			EventBus.sites_changed.emit()
			if vassal_result["kind"] == "unrest":
				EventBus.notification_posted.emit("%s huzursuz: ordun zayıf kalırsa isyan edecek" % vassal.name, "warning")
			else:
				EventBus.resources_changed.emit()
				EventBus.reports_changed.emit()
				EventBus.raid_changed.emit()
				EventBus.notification_posted.emit("%s isyan etti! Haraç kesildi, yeniden rakibin" % vassal.name, "error")
		Simulation.EVENT_RIVAL_ATTACK:
			var result: Dictionary = event["result"]
			var attacker: MapSite = result["site"]
			var attacker_name: String = attacker.name if attacker != null else "Rakip"
			EventBus.raid_changed.emit()
			EventBus.sites_changed.emit()
			if result["kind"] == RivalMind.KIND_SCOUTED:
				EventBus.reports_changed.emit()
				if result["success"]:
					EventBus.notification_posted.emit("%s gözcüleri köyünü keşfetti: savunmanı biliyorlar" %
							UiText.with_genitive(attacker_name), "warning")
				else:
					EventBus.notification_posted.emit("%s gözcüleri püskürtüldü" % UiText.with_genitive(attacker_name),
							"success")
			elif result["kind"] == "launched":
				EventBus.notification_posted.emit("%s ordusu köyüne yürüyor! (%s)" % [UiText.with_genitive(attacker_name),
						UiText.duration(result["army"].end_time - GameClock.now())], "error")
				EventBus.sound_requested.emit("war_drums")
			else:
				var report: Dictionary = result["report"]
				EventBus.troops_changed.emit()
				EventBus.resources_changed.emit()
				EventBus.reports_changed.emit()
				_notify_hero(report)
				EventBus.defense_fought.emit(bool(report["win"]))
				var center: Dictionary = report.get("conquest", {})
				if str(center.get("result", "")) == "conquered":
					# Beylik bölge merkezindeki köyü aldı (RivalGrowth): köy listesi ve harita yeniden kurulur (2026-12-18).
					Sound.skip_error_sound = true   # yenilgi sessiz (Görkem, 2026-12-16)
					EventBus.notification_posted.emit("%s köyünü %s aldı!" % [report.get("village_name", "Bir"),
							attacker_name], "error")
					EventBus.villages_changed.emit()
					EventBus.state_loaded.emit()
				elif report["win"]:
					EventBus.notification_posted.emit("%s saldırısı püskürtüldü!%s" % [attacker_name,
							UiText.healed_suffix(report)], "success")
				else:
					Sound.skip_error_sound = true   # yenilgi sessiz (Görkem, 2026-12-16)
					EventBus.notification_posted.emit("%s köyü yağmaladı: −%s kaynak" % [attacker_name,
							UiText.number(Combat.total(report["loot"]))], "error")
		Simulation.EVENT_RIVAL:
			var rival: MapSite = event["site"]
			EventBus.sites_changed.emit()
			if event.has("text"):
				EventBus.notification_posted.emit(str(event["text"]), "warning")
			else:
				EventBus.notification_posted.emit("%s güçlendi: seviye %d" % [rival.name, int(event["level"])], "warning")
		Simulation.EVENT_BATTLE:
			EventBus.battles_changed.emit()
			EventBus.troops_changed.emit()
		Simulation.EVENT_BAZAAR:
			var result: Dictionary = event["result"]
			EventBus.bazaar_changed.emit()
			if result["kind"] == "sold":
				EventBus.resources_changed.emit()
				EventBus.notification_posted.emit("Çarşıda %s satıldı: +%s altın" % [UiText.bazaar_good_name(db,
						str(result["good"])), UiText.number(int(result["income"]))], "success")
				EventBus.sound_requested.emit("coins")
			elif result["kind"] == "arrived" and Bazaar.is_open(db, data):
				EventBus.notification_posted.emit("Gezgin tüccarlar çarşıya geldi: %d yeni mal" % int(result["count"]),
						"info")
		Simulation.EVENT_HERO_REVIVED:
			EventBus.hero_changed.emit()
			EventBus.resources_changed.emit()
			EventBus.notification_posted.emit("%s dirildi ve köye döndü" % data.hero_name, "success")
		Simulation.EVENT_GOVERNOR:
			var result: Dictionary = event["result"]
			EventBus.governor_changed.emit()
			if result["kind"] == "started" and result.has("item"):
				# Araştırma, donanım, güçlendirme veya eğitim (valinin sırasından).
				var started: PlanItem = result["item"]
				match started.slot:
					Governor.SLOT_TREE:
						EventBus.tree_changed.emit()
					Governor.SLOT_RESEARCH:
						EventBus.research_changed.emit()
					Governor.SLOT_BLESSING:
						EventBus.blessings_changed.emit()
				EventBus.resources_changed.emit()
				EventBus.notification_posted.emit("Vali başlattı: %s" % UiText.plan_item_title(db, data, started,
						int(result.get("level", 0))), "info")
			elif result["kind"] == "started":
				var job: ConstructionJob = result["job"]
				EventBus.construction_changed.emit()
				if not result.get("auto", false):   # otomatik geliştirme sessiz çalışır (sağ panelde görünür)
					EventBus.notification_posted.emit("Vali başlattı: %s → %d" % [UiText.job_target_name(db, job),
							job.to_level], "info")
			else:
				EventBus.notification_posted.emit("Vali sıradan çıkardı: %s (yapılamıyor)" % UiText.plan_item_name(
						db, result["item"]), "warning")
		Simulation.EVENT_AUTO_TRAIN:
			EventBus.training_changed.emit()
			EventBus.resources_changed.emit()
		Simulation.EVENT_AUTO_RAID:
			var raid_site: MapSite = event["site"]
			EventBus.moves_changed.emit()
			EventBus.troops_changed.emit()
			EventBus.notification_posted.emit("Vali yağmaya gönderdi: %s %s" % [UiText.site_name(db, raid_site),
					UiText.coord(raid_site.x, raid_site.y)], "info")
		Simulation.EVENT_CARAVAN:
			EventBus.moves_changed.emit()
			EventBus.resources_changed.emit()
		Simulation.EVENT_DESERTION:
			EventBus.troops_changed.emit()
			EventBus.notification_posted.emit("Açlık! Bir %s köyü terk etti." % db.units[event["unit_id"]].name, "error")
		Simulation.EVENT_WORKSHOP:
			EventBus.hero_changed.emit()
			EventBus.resources_changed.emit()
			for r: Dictionary in event["results"]:
				var what := UiText.item_name(db, str(r["target"])) if r["kind"] == WorkshopJob.KIND_CRAFT \
						else str(db.livestock.foods.get(str(r["target"]), {}).get("name", r["target"]))
				var place := "Tabakhane" if r["kind"] == WorkshopJob.KIND_CRAFT else "Aşhane"
				if r["kind"] == WorkshopJob.KIND_SCRIBE:
					what = db.hero.items.revive_name
					place = "Medrese"
				if r["delivered"]:
					EventBus.notification_posted.emit("%s hazır: %s çantada" % [place, what], "success")
				else:
					EventBus.notification_posted.emit("%s hazır: %s, ama çanta dolu. Yer açıp panelden al." % [place,
							what], "warning")
		Simulation.EVENT_HERD_STARVED:
			EventBus.resources_changed.emit()
			var dead := PackedStringArray()
			var animals: Dictionary = event["animals"]
			for animal: String in animals:
				dead.append("%d %s" % [int(animals[animal]), db.livestock.name_of(animal).to_lower()])
			var where := data.village_by_id(int(event.get("village", 0)))
			EventBus.notification_posted.emit("Açlık! %s%s öldü: tahıl bitti, kışın hayvanlar tahıl yer." % [
					"%s köyünde " % where.name if where != null else "", ", ".join(dead)], "error")


## Raporda kahraman varsa: seviye atladıysa veya öldüyse bildirim.
func _notify_hero(report: Dictionary) -> void:
	_notify_rulers(report)
	var hero: Dictionary = report.get("hero", {})
	if hero.is_empty():
		return
	EventBus.hero_changed.emit()
	if hero.get("died", false):
		Sound.skip_error_sound = true   # yenilgi sessiz (Görkem, 2026-12-16)
		EventBus.notification_posted.emit("%s öldü. Ordu sayfasından diriltebilirsin." % data.hero_name, "error")
	elif int(hero.get("levels", 0)) > 0:
		EventBus.notification_posted.emit("%s seviye %d oldu (+%d puan)" % [data.hero_name, int(hero["level"]),
				int(hero["levels"]) * db.hero.points_per_level], "success")
		EventBus.sound_requested.emit("fanfare")


## Savaşa katılan hükümdarlar: düşen varsa bildirim (Sarayda yeniden yetiştirilir).
func _notify_rulers(report: Dictionary) -> void:
	var rulers: Dictionary = report.get("rulers", {}) if report.get("rulers") is Dictionary else {}
	if rulers.is_empty():
		return
	EventBus.ruler_changed.emit()
	for ruler_id: Variant in rulers.get("fallen", []):
		Sound.skip_error_sound = true   # yenilgi sessiz (Görkem, 2026-12-16)
		EventBus.notification_posted.emit("%s savaşta düştü. Sarayda yeniden yetiştirebilirsin." % Rulers.name_of(
				db, str(ruler_id)), "error")


func _handle_expedition(result: Dictionary) -> void:
	var move: Expedition = result["move"]
	EventBus.moves_changed.emit()
	match result["kind"]:
		"battle_started", "battle_joined", "battle_started_enemy", "battle_joined_enemy":
			EventBus.battles_changed.emit()
			EventBus.troops_changed.emit()
			var b := Battles.find(data, int(result["battle_id"]))
			var where := data.any_village_by_id(b.village_id).name if b != null and data.any_village_by_id(b.village_id) != null else ""
			match result["kind"]:
				"battle_started":
					EventBus.notification_posted.emit("Savaş başladı: %s (%d tur)" % [where, b.rounds if b != null else 0], "warning")
					EventBus.sound_requested.emit("war_drums")
				"battle_joined":
					EventBus.notification_posted.emit("Ordun %s savaşına katıldı" % where, "warning")
				"battle_started_enemy":
					EventBus.notification_posted.emit("Köyün kuşatıldı: %s köyünde savaş başladı (%d tur)" % [where,
							b.rounds if b != null else 0], "error")
					EventBus.sound_requested.emit("war_drums")
				"battle_joined_enemy":
					EventBus.notification_posted.emit("%s köyündeki savaşa yeni bir düşman ordusu katıldı" % where, "error")
		"returned":
			EventBus.troops_changed.emit()
			if move.hero:
				EventBus.hero_changed.emit()
			EventBus.resources_changed.emit()
			var total := Combat.total(move.loot)
			if total > 0:
				var lost: float = result["lost"]
				EventBus.notification_posted.emit("Birlikler %s ganimetle döndü%s" % [UiText.number(total),
						" (depo taştı)" if lost > 0.0 else ""], "success")
			else:
				EventBus.notification_posted.emit("Birlikler köye döndü", "info")
		"bounced":
			if move.type == Expedition.TYPE_SUPPORT:
				EventBus.notification_posted.emit("Hedef artık takım arkadaşın değil; destek birlikleri dönüyor", "warning")
			else:
				EventBus.notification_posted.emit("Hedefte savaşacak kimse yok, birlikler dönüyor", "info")
		"caravan_arrived":
			EventBus.resources_changed.emit()
			EventBus.governor_changed.emit()
		"supported":
			var host_village: VillageState = result["village"]
			EventBus.troops_changed.emit()
			EventBus.notification_posted.emit("Destek birlikleri %s köyüne ulaştı" % host_village.name, "success")
		"founded":
			var founded: VillageState = result["village"]
			EventBus.villages_changed.emit()
			EventBus.troops_changed.emit()
			EventBus.sites_changed.emit()
			EventBus.notification_posted.emit("Yeni köy kuruldu: %s %s" % [founded.name, UiText.coord(founded.x, founded.y)],
					"success")
		"conquered":
			var conquered: VillageState = result["village"]
			EventBus.villages_changed.emit()
			EventBus.sites_changed.emit()
			EventBus.raid_changed.emit()
			EventBus.notification_posted.emit("Fetih! %s artık senin köyün %s" % [conquered.name,
					UiText.coord(conquered.x, conquered.y)], "success")
		"defended":
			EventBus.troops_changed.emit()
			EventBus.resources_changed.emit()
			EventBus.reports_changed.emit()
			_notify_player_report(result["report"])
		"village_lost":
			EventBus.villages_changed.emit()
			EventBus.state_loaded.emit()
		"reinforced":
			var target: VillageState = result["village"]
			EventBus.troops_changed.emit()
			if move.hero:
				EventBus.hero_changed.emit()
			EventBus.notification_posted.emit("Takviye %s köyüne ulaştı" % target.name, "success")
		"report":
			var report: Dictionary = result["report"]
			var name := UiText.report_site_name(db, report)
			EventBus.sites_changed.emit()
			EventBus.reports_changed.emit()
			EventBus.troops_changed.emit()
			_notify_hero(report)
			if report["kind"] == Expeditions.REPORT_ADVENTURE:
				EventBus.adventures_changed.emit()
				if report["win"]:
					var purse := int(report["loot"].get(Gold.ID, 0))
					EventBus.notification_posted.emit("Macera tamamlandı: +%s kaynak, +%s deneyim%s" % [
							UiText.number(Combat.total(report["loot"]) - purse), UiText.number(report["hero"]["xp"]),
							", +%s altın kesesi" % UiText.number(purse) if purse > 0 else ""], "success")
				if report.has("item"):
					EventBus.hero_changed.emit()
					EventBus.notification_posted.emit(UiText.item_found_text(db, report["item"]),
							"success" if report["item"]["kept"] else "warning")
				if report.has("scroll"):
					EventBus.hero_changed.emit()
					EventBus.notification_posted.emit(UiText.scroll_found_text(db, report["scroll"]),
							"success" if UiText.scroll_report(report["scroll"])["kept"] else "warning")
				if report.has("revive"):
					EventBus.hero_changed.emit()
					EventBus.notification_posted.emit(UiText.revive_found_text(db, report["revive"]),
							"success" if bool(report["revive"].get("kept", false)) else "warning")
				if report.has("reset"):
					EventBus.hero_changed.emit()
					EventBus.notification_posted.emit(UiText.revive_found_text(db, report["reset"], db.hero.items.reset_name),
							"success" if bool(report["reset"].get("kept", false)) else "warning")
			elif report["kind"] == Expeditions.REPORT_SCOUT:
				EventBus.notification_posted.emit("Keşif raporu geldi: %s" % name, "info")
				EventBus.sound_requested.emit("scout")
			elif report["win"] and report.has("conquest") and report["conquest"].get("result", "") != "conquered":
				EventBus.notification_posted.emit("Zafer! %s: sadakat %d → %d%s" % [name, int(report["conquest"]["before"]),
						int(report["conquest"]["after"]), UiText.healed_suffix(report)],
						"warning" if report["conquest"]["result"] == "no_slot" else "success")
			elif report["win"] and report.has("conquest"):
				pass  # fetih bildirimi "conquered" olayında
			elif report["win"] and report.get("vassal", "") == "vassal":
				EventBus.resources_changed.emit()
				EventBus.raid_changed.emit()
				EventBus.notification_posted.emit("Zafer! %s tabi oldu, haraç ödeyecek%s" % [name,
						UiText.healed_suffix(report)], "success")
			elif report["win"]:
				var no_slot := " (tabi etmek için hak yok: Konak'ı yükselt)" if report.get("vassal", "") == "no_slot" else ""
				EventBus.notification_posted.emit("Zafer! %s yağmalandı%s%s" % [name, UiText.healed_suffix(report), no_slot],
						"success")
			elif report.get("retreated", false):
				EventBus.notification_posted.emit("Ordun %s savaşından çekildi" % name, "warning")
			else:
				Sound.skip_error_sound = true   # yenilgi sessiz (Görkem, 2026-12-16)
				EventBus.notification_posted.emit("Yenilgi: %s savunmayı tuttu" % name, "error")
