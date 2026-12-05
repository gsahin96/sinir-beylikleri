extends Node
## `user://save.json` kaydı: yükleme, otomatik kayıt ve pencere kapanırken kayıt.
## Kayıt biçimi ve sürüm göçü saf `SaveCodec` sınıfındadır.
##
## Yazma güvenli yapılır: önce geçici dosyaya yazılır, sonra asıl dosyanın yerine konur.
## Okunamayan kayıt silinmez, `save.corrupt-<zaman>.json` adıyla kenara alınır.

const SAVE_PATH := "user://save.json"
const TEMP_PATH := "user://save.json.tmp"

var _timer: Timer


## Kaydı okur. Kayıt yoksa veya kullanılamıyorsa null döner (yeni oyun kurulmalı).
func load_state(db: GameDb, now: float) -> GameStateData:
	var path := SAVE_PATH
	if not FileAccess.file_exists(path):
		if not FileAccess.file_exists(TEMP_PATH):
			print("[SaveSystem] Kayıt yok, yeni oyun kurulacak.")
			return null
		path = TEMP_PATH  # Önceki yazma yarıda kalmış.

	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("[SaveSystem] Kayıt okunamadı (satır %d: %s)." % [json.get_error_line() + 1, json.get_error_message()])
		_set_aside(path)
		return null

	var warnings := PackedStringArray()
	var state := SaveCodec.decode(db, json.data, now, warnings)
	for w in warnings:
		push_warning("[SaveSystem] " + w)
	if state == null:
		_set_aside(path)
	return state


## Durumu diske yazar. Başarılıysa true.
func save_state(state: GameStateData) -> bool:
	if state == null or GameState.online:   # çevrimiçi durum sunucunundur; yerel kayda yazılmaz
		return false
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("[SaveSystem] Kayıt yazılamadı: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(SaveCodec.encode(state), "\t", false, true))
	file.close()
	var dir := DirAccess.open("user://")
	if dir.file_exists(SAVE_PATH.get_file()):
		dir.remove(SAVE_PATH.get_file())
	var err := dir.rename(TEMP_PATH.get_file(), SAVE_PATH.get_file())
	if err != OK:
		push_error("[SaveSystem] Kayıt dosyası yerine konamadı: %s" % error_string(err))
		return false
	return true


## Kaydı siler (yeni oyun için). Önce yedeğini alır.
func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		_set_aside(SAVE_PATH, "old")


func start_autosave(interval_sec: float) -> void:
	if _timer == null:
		_timer = Timer.new()
		_timer.name = "AutosaveTimer"
		_timer.timeout.connect(_autosave)
		add_child(_timer)
	_timer.wait_time = interval_sec
	_timer.start()


func _autosave() -> void:
	save_state(GameState.data)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and GameState.is_running():
		GameState.advance(GameClock.now())
		if save_state(GameState.data):
			print("[SaveSystem] Kapanışta kaydedildi.")


func _set_aside(path: String, tag: String = "corrupt") -> void:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var backup := "save.%s-%s.json" % [tag, stamp]
	var err := DirAccess.open("user://").rename(path.get_file(), backup)
	if err == OK:
		push_warning("[SaveSystem] Eski kayıt kenara alındı: user://%s" % backup)
