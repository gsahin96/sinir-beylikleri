extends Node
## Ses: olay sesleri, düğme tıklamaları, görünüme göre müzik ve ortam sesi, ses seviyeleri. Oyun durumunu
## değiştirmez; yalnızca EventBus'ı dinler. Dosyalar ve seviyeler data/audio.json (GameData.db.audio).
## Oyuncunun medeniyetine özgü ses ("japon:march") tanımlıysa ortak sesin yerine o çalar.
## Oyuncunun ses ayarları kayıttan ayrı, bilgisayarda: user://settings.cfg [audio].
## Sunucuda ve headless çalışmada hiçbir şey yüklemez.

const SETTINGS_PATH := "user://settings.cfg"
const BUS_NAMES := {"music": "Music", "effects": "Effects", "ambience": "Ambience"}
## Aynı ses bu süreden (sn) sık çalmaz (hızlı oyunda üst üste gelen olaylar, ardışık tıklamalar).
const MIN_REPEAT_SEC := 0.08
const EFFECT_VOICES := 8
const SILENT_DB := -60.0

var enabled := false
## Bir sonraki hata bildirimi sessiz (olay bildirimi, oyuncunun hatası değil; ör. eşkıya yağması).
var skip_error_sound := false
## 0–1 ses seviyeleri (master, music, effects, ambience) ve sessiz.
var volumes: Dictionary[String, float] = {}
var muted := false

var _streams: Dictionary = {}
var _last_played: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _music: Array[AudioStreamPlayer] = []
var _music_index := 0
var _music_path := ""
var _next_track: Dictionary = {}
var _ambience: AudioStreamPlayer
var _ambience_path := ""
var _last_view := ""
var _last_music_view := "village"
## Medeniyet listesinde sıradaki parça (medeniyet → sıra).
var _civ_track: Dictionary = {}
## Vakit sesi (ezan, çan; data/audio.json › calls): kendi çalarında; son bakılan oyun saati (−1 = yeni).
var _call: AudioStreamPlayer
var _call_tween: Tween
## Anasayfanın müziği (audio.json › music.home).
var _home_player := AudioStreamPlayer.new()
## Anasayfa açık mı: o sırada başlayan oyun müziği ve ortam sesi de duraklamış başlar, vakit sesi çalmaz.
var _at_home := false
var _home_tween: Tween
var _last_hour := -1.0
## Hava ve gün sesleri (Görkem, 2026-12-16): yağmur döngüsü ve şimşekten sonra gök gürültüsü (Weather); gün düzeni
## veriden (audio.json › scape): kuşlar gündüz, gece cırcır böcekleri, köpek ve kurt; sabah horoz; gündüz kalabalık,
## kahkaha, balta, demir dövme, hayvanlar. Anasayfada (videonun sesi yerine) yağmur döngüsü ve seyrek gök gürültüsü.
const AMBIENT_STEP := 0.25
const FADE_DB_PER_SEC := 18.0
const HOME_THUNDER_INTERVAL := Vector2(35.0, 90.0)
const HOME_RAIN_DB := -8.0
## Yağışta "dry" seslerin susma eşiği (şiddet).
const DRY_LIMIT := 0.2
var _rain_player := AudioStreamPlayer.new()
## Gün düzeninin döngüleri (döngü kimliği → çalar).
var _loop_players: Dictionary[String, AudioStreamPlayer] = {}
## Gün düzeninde ara sıra çalan seslerin geri sayımı (kimlik → gerçek sn) ve "at" seslerinin son bakılan saati.
var _scape_wait: Dictionary[String, float] = {}
var _scape_hour := -1.0
var _ambience_gain_db := 0.0
var _ambient_clock := 0.0
var _flash_wait := 10.0
var _home_thunder_wait := 20.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--server"):
		return
	var db := GameData.db
	if db == null or not db.is_valid():
		return
	enabled = true
	_make_buses()
	for i in EFFECT_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = BUS_NAMES["effects"]
		add_child(p)
		_voices.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = BUS_NAMES["music"]
		m.volume_db = SILENT_DB
		add_child(m)
		_music.append(m)
		m.finished.connect(func() -> void:
			if m == _music[_music_index]:
				_music_path = ""
				_switch_music(_last_music_view))
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = BUS_NAMES["ambience"]
	_ambience.volume_db = SILENT_DB
	add_child(_ambience)
	_load_settings(db)
	EventBus.sound_requested.connect(play)
	EventBus.notification_posted.connect(func(_text: String, kind: String) -> void:
		if kind == "error" and not skip_error_sound:
			play("error")
		skip_error_sound = false)
	EventBus.selection_changed.connect(_on_selection_changed)
	EventBus.view_changed.connect(_on_view_changed)
	get_tree().node_added.connect(_on_node_added)
	_call = AudioStreamPlayer.new()
	_call.bus = BUS_NAMES["ambience"]
	add_child(_call)
	EventBus.simulation_advanced.connect(func(_now: float) -> void: _check_calls())
	# Anasayfadayken oyunun müziği, ortam ve vakit sesleri durur; dönünce kaldığı yerden (Görkem, 2026-12-15).
	_rain_player.bus = BUS_NAMES["ambience"]
	_rain_player.volume_db = SILENT_DB
	add_child(_rain_player)
	for loop_id in AudioDef.LOOP_IDS:
		if loop_id == "rain":
			continue
		var loop_player := AudioStreamPlayer.new()
		loop_player.bus = BUS_NAMES["ambience"]
		loop_player.volume_db = SILENT_DB
		add_child(loop_player)
		_loop_players[loop_id] = loop_player
	_rng.randomize()
	EventBus.home_requested.connect(_enter_home)
	EventBus.home_closed.connect(_leave_home)
	_home_player.bus = BUS_NAMES["music"]
	add_child(_home_player)
	EventBus.state_loaded.connect(func() -> void:
		_last_hour = -1.0
		_scape_hour = -1.0
		# Başka medeniyetin oyunu açıldıysa onun listesine geçilir.
		var civ_list: Array = GameData.db.audio.civ_music.get(_civ(), [])
		if not civ_list.is_empty() and _music_path not in civ_list and not _music_path.is_empty():
			_music_path = ""
			_switch_music(_last_music_view))


func _process(delta: float) -> void:
	if not enabled:
		return
	_ambient_clock += delta
	if _ambient_clock < AMBIENT_STEP:
		return
	var step := _ambient_clock
	_ambient_clock = 0.0
	if _at_home:
		_fade_loop(_rain_player, "rain", HOME_RAIN_DB, step)
		_silence_scape(step)
		_home_thunder_wait -= step
		if _home_thunder_wait <= 0.0:
			_home_thunder_wait = _rng.randf_range(HOME_THUNDER_INTERVAL.x, HOME_THUNDER_INTERVAL.y)
			play("thunder")
		return
	if not GameState.is_running():
		_fade_loop(_rain_player, "rain", SILENT_DB, step)
		_silence_scape(step)
		return
	var db := GameState.db
	var s := GameState.data
	var weather := Weather.state(db, s)
	var intensity := float(weather["intensity"])
	var rain_db := linear_to_db(intensity) if intensity > 0.01 and not weather["snow"] else SILENT_DB
	_fade_loop(_rain_player, "rain", rain_db, step)
	# Fırtına: şimşek, kısa süre sonra gök gürültüsü.
	if weather["storm"] and intensity > 0.4:
		_flash_wait -= step
		if _flash_wait <= 0.0:
			var p := Weather.params()
			var interval: Array = p["flash_interval"]
			var delay: Array = p["thunder_delay"]
			_flash_wait = _rng.randf_range(float(interval[0]), float(interval[1]))
			Weather.strike()
			get_tree().create_timer(_rng.randf_range(float(delay[0]), float(delay[1]))).timeout.connect(
					func() -> void: play("thunder"))
	_run_scape(db, s, intensity, step)


## Gün düzeni (audio.json › scape): pencerede kuşlar (görünümün ortam sesi), döngüler ve ara sıra çalan sesler;
## pencerenin dışında, yağışta ("dry") ve kapalı mevsimde susarlar.
func _run_scape(db: GameDb, s: GameStateData, intensity: float, step: float) -> void:
	var hour := SkyFx.hour_of_day(s)
	var anchors := {"sunrise": Seasons.day_time(db, s, "sunrise"), "sunset": Seasons.day_time(db, s, "sunset"),
			"clock": 0.0}
	var season := str(Seasons.current(db, s)["id"])
	var loop_gain: Dictionary[String, float] = {}
	var ambience_gain := -1.0   # tanımlı değilse ortam sesi olduğu gibi
	var last := _scape_hour
	_scape_hour = hour
	for id: String in db.audio.scape:
		var e: Dictionary = db.audio.scape[id]
		var on_view := _last_view in (e["views"] as Array) and season not in (e["seasons_off"] as Array)
		var dry_factor := 1.0 - clampf(intensity * 1.5, 0.0, 1.0) if e["dry"] else 1.0
		if e.has("at"):
			if on_view and last >= 0.0 and (not e["dry"] or intensity < DRY_LIMIT):
				var at := fposmod(float(anchors[e["at"][0]]) + float(e["at"][1]), 24.0)
				var moved := fposmod(hour - last, 24.0)
				if moved > 0.0 and moved <= 1.0 and fposmod(at - last, 24.0) <= moved:
					_play_scape(e)
			continue
		var gain := AudioDef.scape_window(hour, anchors, e) if on_view else 0.0
		if e.has("ambience"):
			ambience_gain = maxf(ambience_gain, 0.0) + gain * dry_factor
		elif e.has("loop"):
			loop_gain[e["loop"]] = maxf(loop_gain.get(e["loop"], 0.0), gain * dry_factor)
		elif e.has("interval"):
			var wait: float = _scape_wait.get(id, -1.0)
			if gain <= 0.0 or (e["dry"] and intensity >= DRY_LIMIT):
				_scape_wait[id] = -1.0   # pencereye girince ilk ses bir aralık sonra
				continue
			if wait < 0.0:
				wait = _scape_interval(e, s.speed)
			wait -= step
			if wait <= 0.0:
				_play_scape(e)
				wait = _scape_interval(e, s.speed)
			_scape_wait[id] = wait
	for loop_id: String in _loop_players:
		var g := clampf(loop_gain.get(loop_id, 0.0), 0.0, 1.0)
		_fade_loop(_loop_players[loop_id], loop_id, linear_to_db(g) if g > 0.01 else SILENT_DB, step)
	# Görünümün ortam sesi (kuşlar): gün düzeninin penceresiyle açılıp söner.
	var amb: Dictionary = db.audio.ambience.get(_last_view, {})
	if ambience_gain >= 0.0 and not amb.is_empty() and _ambience.playing and not _ambience_path.is_empty():
		var target := linear_to_db(clampf(ambience_gain, 0.001, 1.0)) if ambience_gain > 0.01 else SILENT_DB
		_ambience_gain_db = move_toward(_ambience_gain_db, target, FADE_DB_PER_SEC * step)
		_ambience.volume_db = maxf(SILENT_DB, float(amb["volume_db"]) + _ambience_gain_db)


## Sıradaki sese kadar gerçek saniye: "every_hours" varsa oyun saatinden (hıza göre), "interval" sınırları içinde;
## yoksa doğrudan "interval".
func _scape_interval(e: Dictionary, speed: float) -> float:
	var bounds: Array = e["interval"]
	if e.has("every_hours"):
		var hours := _rng.randf_range(float(e["every_hours"][0]), float(e["every_hours"][1]))
		return clampf(hours * 3600.0 / maxf(speed, 0.001), float(bounds[0]), float(bounds[1]))
	return _rng.randf_range(float(bounds[0]), float(bounds[1]))


func _play_scape(e: Dictionary) -> void:
	play(str(e["sound"]))
	if e.has("repeat"):
		get_tree().create_timer(_rng.randf_range(float(e["repeat"][0]), float(e["repeat"][1]))).timeout.connect(
				func() -> void: play(str(e["sound"])))


func _silence_scape(step: float) -> void:
	for loop_id: String in _loop_players:
		_fade_loop(_loop_players[loop_id], loop_id, SILENT_DB, step)
	_scape_wait.clear()


## Döngüdeki katmanı hedef sese doğru yumuşakça götürür; sessize inince durur, gerekince bir dosya seçip başlar.
func _fade_loop(player: AudioStreamPlayer, loop_id: String, target_db: float, step: float) -> void:
	var def: Dictionary = GameData.db.audio.loops.get(loop_id, {})
	if def.is_empty() or (def["files"] as Array).is_empty():
		return
	var goal := target_db + float(def["volume_db"]) if target_db > SILENT_DB + 1.0 else SILENT_DB
	if not player.playing:
		if goal <= SILENT_DB + 1.0:
			return
		var files: Array = def["files"]
		var stream := _stream(str(files[_rng.randi() % files.size()]))
		if stream == null:
			return
		stream = stream.duplicate()
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		player.stream = stream
		player.volume_db = SILENT_DB
		player.play()
	player.volume_db = move_toward(player.volume_db, goal, FADE_DB_PER_SEC * step)
	if player.volume_db <= SILENT_DB + 0.5 and goal <= SILENT_DB + 1.0:
		player.stop()


## `sound_id` sesini çalar (data/audio.json › sounds; birden çok dosya varsa biri rastgele). Oyuncunun
## medeniyetine özgü "<civ>:<sound_id>" tanımlıysa o çalar.
func play(sound_id: String) -> void:
	if not enabled:
		return
	play_key(GameData.db.audio.sound_for(_civ(), sound_id))


## Veri anahtarını medeniyete bakmadan çalar (Ayarlar › Sesleri dinle: "japon:march").
func play_key(sound_id: String) -> void:
	if not enabled:
		return
	var def: Dictionary = GameData.db.audio.sounds.get(sound_id, {})
	if def.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(sound_id, -10.0)) < MIN_REPEAT_SEC:
		return
	_last_played[sound_id] = now
	var files: Array = def["files"]
	if files.is_empty():
		return   # ses kapalı
	var stream := _stream(str(files[randi() % files.size()]))
	if stream == null:
		return
	var voice := _free_voice()
	voice.stream = stream
	voice.volume_db = float(def["volume_db"])
	voice.play()


## Oyuncunun medeniyetinin vakit sesi (Görkem, 2026-12-15): oyun saati bir vakti geçince çalar. Tek adımda bir oyun
## saatinden çok ilerlediyse (açılışta geçen süre, zaman atlaması) çalmaz.
func _check_calls() -> void:
	if not GameState.is_running() or _at_home:
		return
	var def: Dictionary = GameData.db.audio.calls.get(_civ(), {})
	var hour := SkyFx.hour_of_day(GameState.data)
	var last := _last_hour
	_last_hour = hour
	if def.is_empty() or last < 0.0:
		return
	var step := fposmod(hour - last, 24.0)
	if step <= 0.0 or step > 1.0:
		return
	for t: Variant in def["times"]:
		var at := float(t) if (t is float or t is int) else Seasons.day_time(GameState.db, GameState.data, str(t))
		if fposmod(at - last, 24.0) <= step and fposmod(at - last, 24.0) > 0.0:
			_play_call(def)
			return


func _play_call(def: Dictionary) -> void:
	var stream := _stream(str(def["file"]))
	if stream == null:
		return
	if _call_tween != null:
		_call_tween.kill()
	_call.stream = stream
	_call.volume_db = float(def["volume_db"])
	_call.play()
	var duck := float(def["duck_db"])
	var length := call_seconds(stream.get_length(), float(def["min_seconds"]), GameState.data.speed)
	# Kısa çalmada giriş ve sönme de kısalır (süreyi aşmasın).
	var fade_in := minf(1.5, length * 0.2)
	var fade_out := minf(3.0, length * 0.35)
	_call_tween = create_tween()
	_call_tween.tween_method(_duck_music, 0.0, duck, fade_in)
	_call_tween.tween_interval(maxf(0.0, length - fade_in - fade_out))
	_call_tween.tween_property(_call, "volume_db", SILENT_DB, fade_out)
	_call_tween.parallel().tween_method(_duck_music, duck, 0.0, fade_out)
	_call_tween.tween_callback(_call.stop)


## Vakit sesinin çalma süresi (Görkem, 2026-12-15): dosyanın uzunluğu ÷ oyun hızı (×1'de tamamı; ses hızlanmaz,
## sönerek kesilir), en az `min_seconds`, dosyadan uzun değil.
static func call_seconds(file_length: float, min_seconds: float, speed: float) -> float:
	if file_length <= 0.0:
		return min_seconds
	return clampf(file_length / maxf(speed, 1.0), minf(min_seconds, file_length), file_length)


## Anasayfa: oyunun müziği, ortam ve vakit sesleri durur, anasayfanın kendi müziği döngüde çalar (Görkem,
## 2026-12-15: "Osmanlı oynadım, anasayfada ezan okunuyor; anasayfanın ayrı müziği olsun").
func _enter_home() -> void:
	_at_home = true
	_set_game_paused(true)
	if _call_tween != null:
		_call_tween.kill()
	_call.stop()
	_duck_music(0.0)
	var path := GameData.db.audio.home_music if GameData.is_valid() else ""
	if path.is_empty() or _home_player.playing:
		return
	var stream := _stream(path)
	if stream == null:
		return
	stream = stream.duplicate()   # paylaşılan kaynağın döngü ayarı değişmesin
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_home_player.stream = stream
	_home_player.volume_db = SILENT_DB
	_home_player.play()
	if _home_tween != null:
		_home_tween.kill()
	_home_tween = create_tween()
	_home_tween.tween_property(_home_player, "volume_db", 0.0, GameData.db.audio.music_fade_sec)


func _leave_home() -> void:
	_at_home = false
	if _home_tween != null:
		_home_tween.kill()
	if _home_player.playing:
		_home_tween = create_tween()
		_home_tween.tween_property(_home_player, "volume_db", SILENT_DB, 1.0)
		_home_tween.tween_callback(_home_player.stop)
	_set_game_paused(false)


func _set_game_paused(paused: bool) -> void:
	for player: AudioStreamPlayer in _music + [_ambience, _call] + _loop_players.values():
		player.stream_paused = paused
	if paused:
		for v in _voices:
			v.stop()


## Müzik çalarlarını `db` kadar kısar (0 = normal).
func _duck_music(db: float) -> void:
	for m in _music:
		if m.playing and m.volume_db > SILENT_DB + 1.0:
			m.volume_db = db


## Ses seviyesi (0–1) değişti; hemen uygulanır ve kaydedilir.
func set_volume(key: String, value: float) -> void:
	volumes[key] = clampf(value, 0.0, 1.0)
	_apply_volumes()
	_save_settings()


func set_muted(value: bool) -> void:
	muted = value
	_apply_volumes()
	_save_settings()


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("no_click_sound"):
		(node as BaseButton).pressed.connect(func() -> void: play("click"))


## Seçim sesi. Binalar sessiz (Görkem, 2026-12-15: "ana müzikle üst üste geliyor"); yalnızca audio.json ›
## building_select'teki inşa edilmiş binalar kendi sesini çalar (Kışla: asker narası, medeniyete göre).
func _on_selection_changed(kind: String, id: String) -> void:
	if kind.is_empty():
		return
	if kind == "tile":
		return   # haritada kare seçimi sessiz (Görkem, 2026-12-15: "haritaya tıkladığımda çıkan sesler çok kötü")
	if kind == "building":
		if GameState.data != null and GameState.data.building_level(id) > 0 \
				and GameData.db.audio.building_select.has(id):
			play(GameData.db.audio.building_select[id])
		return
	play("select")


func _civ() -> String:
	return GameState.data.civilization if GameState.data != null else ""


func _on_view_changed(view_id: String) -> void:
	var views := AudioDef.VIEWS
	if view_id in views:
		if not _last_view.is_empty() and _last_view not in views:
			play("page_close")
		_switch_music(view_id)
		_switch_ambience(view_id)
	elif not view_id.is_empty() and view_id != _last_view:
		play("page_open")
	_last_view = view_id


## Görünümün çalma listesinden sıradaki parçaya yumuşak geçiş (aynı listede kalınırsa parça sürer). Oyuncunun
## medeniyetinin listesi varsa (audio.json › music.civ) o sırayla çalar, görünüme bakmaz; parça bitince sıradaki.
func _switch_music(view: String) -> void:
	_last_music_view = view
	var audio := GameData.db.audio
	if not audio.music_enabled:
		return   # müzik kapalı (audio.json › music.enabled)
	var civ_list: Array = audio.civ_music.get(_civ(), [])
	var list: Array = civ_list if not civ_list.is_empty() else audio.music.get(view, [])
	if list.is_empty():
		return
	if _music_path in list and _music[_music_index].playing:
		return   # aynı parça bu görünümde de çalabilir: kesme
	var i: int
	if not civ_list.is_empty():
		i = int(_civ_track.get(_civ(), 0)) % list.size()
		_civ_track[_civ()] = (i + 1) % list.size()
	else:
		i = _next_track.get(view, randi() % list.size())
		_next_track[view] = (i + 1) % list.size()
	var path := str(list[i])
	var stream := _stream(path)
	_no_loop(stream)
	if stream == null:
		return
	var old := _music[_music_index]
	_music_index = 1 - _music_index
	var player := _music[_music_index]
	player.stream = stream
	player.volume_db = SILENT_DB
	player.play()
	player.stream_paused = _at_home
	_music_path = path
	var fade := maxf(audio.music_fade_sec, 0.01)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(player, "volume_db", 0.0, fade)
	if old.playing:
		tween.tween_property(old, "volume_db", SILENT_DB, fade)
		tween.chain().tween_callback(old.stop)


func _switch_ambience(view: String) -> void:
	var def: Dictionary = GameData.db.audio.ambience.get(view, {})
	if not def.is_empty() and str(def["file"]).is_empty():   # bu görünümde ortam sesi yok: söner
		_ambience_path = ""
		if _ambience.playing:
			var out := create_tween()
			out.tween_property(_ambience, "volume_db", SILENT_DB, 1.0)
			out.tween_callback(_ambience.stop)
		return
	if def.is_empty() or str(def["file"]) == _ambience_path:
		if not def.is_empty():
			create_tween().tween_property(_ambience, "volume_db", float(def["volume_db"]), 1.0)
		return
	var stream := _stream(str(def["file"]))
	if stream == null:
		return
	_ambience_path = str(def["file"])
	var fade := maxf(GameData.db.audio.music_fade_sec, 0.01)
	var tween := create_tween()
	if _ambience.playing:
		tween.tween_property(_ambience, "volume_db", SILENT_DB, fade * 0.5)
	tween.tween_callback(func() -> void:
		_ambience.stream = stream
		_ambience.play()
		_ambience.stream_paused = _at_home)
	tween.tween_property(_ambience, "volume_db", float(def["volume_db"]), fade * 0.5)


## Sırayla çalınsın diye müzik döngüye girmez (biten parça `finished` verir).
static func _no_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = false
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED


func _stream(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path) if ResourceLoader.exists(path) else null
	return _streams[path]


func _free_voice() -> AudioStreamPlayer:
	for v in _voices:
		if not v.playing:
			return v
	return _voices[0]


func _make_buses() -> void:
	for key: String in BUS_NAMES:
		var bus_name: String = BUS_NAMES[key]
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")


func _apply_volumes() -> void:
	AudioServer.set_bus_mute(0, muted)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volumes.get("master", 1.0), 0.0001)))
	for key: String in BUS_NAMES:
		var index := AudioServer.get_bus_index(BUS_NAMES[key])
		if index >= 0:
			AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volumes.get(key, 1.0), 0.0001)))


func _load_settings(db: GameDb) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	for key in AudioDef.VOLUME_KEYS:
		volumes[key] = clampf(float(config.get_value("audio", key, db.audio.volumes[key])), 0.0, 1.0)
	muted = bool(config.get_value("audio", "muted", false))
	_apply_volumes()


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	for key: String in volumes:
		config.set_value("audio", key, volumes[key])
	config.set_value("audio", "muted", muted)
	config.save(SETTINGS_PATH)
