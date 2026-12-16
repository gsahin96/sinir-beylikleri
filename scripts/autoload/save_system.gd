extends Node
## `user://save.json` kaydı: yükleme, otomatik kayıt ve pencere kapanırken kayıt; kayıtlı oyunlar.
## Kayıt biçimi ve sürüm göçü saf `SaveCodec` sınıfındadır.
##
## Yazma güvenli yapılır: önce geçici dosyaya yazılır, sonra asıl dosyanın yerine konur.
## Okunamayan kayıt silinmez, `save.corrupt-<zaman>.json` adıyla kenara alınır.
##
## Kayıtlı oyunlar (Görkem'in isteği, 2026-12-10): şu anki oyun `save.json`; diğerleri `save.old-<zaman>.json`
## ("Yeni oyun" ve oyunlar arası geçiş şu anki oyunu böyle kaldırır). Oynanmayan oyun DONDURULUR: kaldırılırken
## dosyaya `archived_at` (gerçek an) yazılır, geri açılınca aradaki süre kaydın saat kaymasından
## (`GameStateData.clock_offset` → `GameClock.offset`) düşülür; oyun bırakıldığı andan sürer. (`archived_at`'i
## olmayan eski yedeklerde dosyanın değiştirilme anı.) Oyun kapalıyken de zaman durur (Görkem, 2026-12-15: "dün 14.
## günde kapatmıştım, bugün oyun bitmiş"): pencere kapanırken kayda `closed_at` yazılır; açılışta kayıtlı oyunlara
## kaldırılırken dondurma anı o olur, doğrudan yüklenirse aradaki süre düşülür. Anasayfadayken de saat durur
## (GameClock.freeze). 2026-12-16'dan beri yüklenen oyun her zaman kaydın son anından (`last`) sürer: closed_at
## yazılmadan kapanan oyun (editörden durdurma, çökme) da kapalıyken ilerlemez.

const SAVE_FILE := "save.json"
const TEMP_FILE := "save.json.tmp"
const OLD_PREFIX := "save.old-"
const ARCHIVED_AT := "archived_at"
const CLOSED_AT := "closed_at"

## Kayıtların klasörü (testler ayrı bir alt klasör verir; sonda "/").
var root := "user://":
	set(value):
		root = value
		_owned_seed = NO_OWNER

## Bu pencerenin save.json'a son yazdığı oyunun harita tohumu (NO_OWNER: henüz yazmadı ya da kaydı kendisi kaldırdı).
## Aynı anda iki oyun penceresi açıkken (Görkem, 2026-12-13: aynı oyun Kayıtlı Oyunlar'da üç kez görünüyordu) yeni
## pencere açılışta kaydı kaldırıyor, eski pencere otomatik kayıtla aynı oyunu save.json'a yeniden yazıyordu; her
## açılışta bir kopya daha çıkıyordu. Kaydı başka biri kaldırmış ya da başka oyunla değiştirmişse bu pencere artık
## yazmaz (bkz. save_state).
const NO_OWNER := -1
var _owned_seed := NO_OWNER
var _lost_warned := false

var _timer: Timer


## Kaydı okur ve kaydın saat kaymasını GameClock'a kurar (dondurulmuş oyunda bekleme süresi düşülür). Kayıt yoksa
## veya kullanılamıyorsa null döner (yeni oyun kurulmalı; saat kayması 0).
func load_state(db: GameDb) -> GameStateData:
	# Anasayfadan kayıtlı oyun açılırken saat, bırakılan oyunun donduğu anda duruyordu; yüklenen oyun bu ana kadar
	# ilerletiliyor (bırakıldığı günden bugüne) ve tur bitiyordu (Görkem, 2026-12-15: "turun 1. günü yazıyor ama açınca
	# oyun direkt bitiyor"). Yeni oyunun saati kendi kaydından kurulur.
	GameClock.clear_freeze()
	GameClock.offset = 0.0
	var path := root + SAVE_FILE
	if not FileAccess.file_exists(path):
		if not FileAccess.file_exists(root + TEMP_FILE):
			print("[SaveSystem] Kayıt yok, yeni oyun kurulacak.")
			return null
		path = root + TEMP_FILE  # Önceki yazma yarıda kalmış.

	var src := _read(path)
	if src.is_empty():
		push_warning("[SaveSystem] Kayıt okunamadı: %s" % path)
		_set_aside(path)
		return null

	var offset := float(src["clock_offset"]) if _is_number(src.get("clock_offset")) else 0.0
	if _is_number(src.get("last")) and float(src["last"]) > 0.0:
		# Tek oyunculuda kapalıyken zaman durur: oyun kaydın son anından (`last`, oyun saati) sürer. Görkem, 2026-12-16:
		# "15. günde olan bir oyuna tıklayınca yine tur bitti": oyun editörden durdurulunca (ya da çökünce) kapanış
		# bildirimi gelmiyor, `closed_at` yazılmıyordu; açılışta kayıtlı oyunlara kaldırılırken dondurma anı o an
		# sayılıyor, kapalı geçen süre oyuna ekleniyordu. Son kayıt en çok 3 sn eskidir.
		offset = float(src["last"]) - Time.get_unix_time_from_system()
	else:
		for key: String in [ARCHIVED_AT, CLOSED_AT]:
			if _is_number(src.get(key)):
				offset -= maxf(0.0, Time.get_unix_time_from_system() - float(src[key]))
				break
	src.erase(ARCHIVED_AT)
	src.erase(CLOSED_AT)
	GameClock.offset = offset
	var warnings := PackedStringArray()
	var state := SaveCodec.decode(db, src, GameClock.now(), warnings)
	for w in warnings:
		push_warning("[SaveSystem] " + w)
	if state == null:
		GameClock.offset = 0.0
		_set_aside(path)
		return null
	state.clock_offset = offset
	return state


## Durumu diske yazar. Başarılıysa true. `closing`: pencere kapanıyor (kapanış anı yazılır; zaman kapalıyken durur).
func save_state(state: GameStateData, closing: bool = false) -> bool:
	if state == null or GameState.online:   # çevrimiçi durum sunucunundur; yerel kayda yazılmaz
		return false
	if not _may_write(state):
		if not _lost_warned:
			_lost_warned = true
			push_warning("[SaveSystem] Kayıt başka bir oyun penceresince değiştirildi; bu pencere artık kaydetmiyor.")
			EventBus.notification_posted.emit("Oyun başka bir pencerede açılmış: bu pencere artık kaydetmiyor. "
					+ "Kapatıp tek pencerede oyna.", "warning")
		return false
	state.clock_offset = GameClock.saved_offset()
	var file := FileAccess.open(root + TEMP_FILE, FileAccess.WRITE)
	if file == null:
		push_error("[SaveSystem] Kayıt yazılamadı: %s" % error_string(FileAccess.get_open_error()))
		return false
	var encoded := SaveCodec.encode(state)
	if closing:
		encoded[CLOSED_AT] = Time.get_unix_time_from_system()
	file.store_string(JSON.stringify(encoded, "\t", false, true))
	file.close()
	var dir := DirAccess.open(root)
	if dir.file_exists(SAVE_FILE):
		dir.remove(SAVE_FILE)
	var err := dir.rename(TEMP_FILE, SAVE_FILE)
	if err != OK:
		push_error("[SaveSystem] Kayıt dosyası yerine konamadı: %s" % error_string(err))
		return false
	_owned_seed = state.map_seed
	return true


## save.json'a yazılabilir mi: bu pencere daha önce yazdıysa dosya hâlâ yerinde ve aynı oyunun olmalı; yazmadıysa
## dosya ya yok ya da bu oyunun (açılışta yüklenen ya da kayıtlı oyunlardan açılan).
func _may_write(state: GameStateData) -> bool:
	var path := root + SAVE_FILE
	if not FileAccess.file_exists(path):
		return _owned_seed == NO_OWNER
	var on_disk := _read(path)
	if on_disk.is_empty():
		return true   # yarım ya da bozuk dosya: üzerine yazmak onu düzeltir
	var seed := int(on_disk["map_seed"]) if _is_number(on_disk.get("map_seed")) else state.map_seed
	return seed == state.map_seed and (_owned_seed == NO_OWNER or _owned_seed == state.map_seed)


## Şu anki oyunu kayıtlı oyunlara kaldırır: `state` kaydedilir, dosyaya dondurma anı yazılır ve
## `save.old-<zaman>.json` olarak saklanır (save.json kalmaz). Kaydedilecek durum yoksa (null) save.json olduğu gibi
## kaldırılır. Yeni dosyanın adını döndürür ("" = kaldırılacak oyun yok veya hata).
func archive_current(state: GameStateData) -> String:
	if state != null and not save_state(state):
		return ""
	if not FileAccess.file_exists(root + SAVE_FILE):
		return ""
	var src := _read(root + SAVE_FILE)
	if src.is_empty():
		_set_aside(root + SAVE_FILE)
		return ""
	src[ARCHIVED_AT] = float(src[CLOSED_AT]) if _is_number(src.get(CLOSED_AT)) else Time.get_unix_time_from_system()
	src.erase(CLOSED_AT)
	var name := _unique_old_name()
	var file := FileAccess.open(root + name, FileAccess.WRITE)
	if file == null:
		push_error("[SaveSystem] Kayıtlı oyun yazılamadı: %s" % error_string(FileAccess.get_open_error()))
		return ""
	file.store_string(JSON.stringify(src, "\t", false, true))
	file.close()
	DirAccess.open(root).remove(SAVE_FILE)
	_owned_seed = NO_OWNER
	print("[SaveSystem] Oyun kayıtlı oyunlara kaldırıldı: %s%s" % [root, name])
	return name


## Şu anki kaydı saklamadan kaldırır (hiç oynanmamış, kendiliğinden kurulmuş oyun).
func discard_current() -> void:
	var dir := DirAccess.open(root)
	for f in [SAVE_FILE, TEMP_FILE]:
		if dir.file_exists(f):
			dir.remove(f)
	_owned_seed = NO_OWNER


## Kayıtlı bir oyunu şu anki oyun yapar (`file`: user:// içindeki dosya adı). Önce şu anki kaldırılmış olmalı.
func activate(file: String) -> bool:
	if not _is_saved_game(file) or FileAccess.file_exists(root + SAVE_FILE):
		return false
	if DirAccess.open(root).rename(file, SAVE_FILE) != OK:
		return false
	_owned_seed = NO_OWNER
	return true


## Kayıtlı bir oyunu çöp kutusuna taşır (şu anki oyun silinmez).
func delete_saved_game(file: String) -> bool:
	if not _is_saved_game(file):
		return false
	return OS.move_to_trash(ProjectSettings.globalize_path(root + file)) == OK


## Kayıtlı oyunlar: önce şu anki (`save.json`), sonra en son oynanandan eskiye. Her biri:
## {file, current: bool, name (başkentin adı), civ, speed, map_size, mode, villages, day (turun kaçıncı günü),
##  round_over, played (son oynanış, gerçek an), version}. Okunamayan dosya listelenmez.
func list_games() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var dir := DirAccess.open(root)
	if dir == null:
		return result
	if dir.file_exists(SAVE_FILE):
		var current := _summary(root, SAVE_FILE)
		if not current.is_empty():
			current["current"] = true
			current["played"] = Time.get_unix_time_from_system()
			result.append(current)
	var others: Array[Dictionary] = []
	for f in dir.get_files():
		if _is_saved_game(f):
			var entry := _summary(root, f)
			if not entry.is_empty():
				others.append(entry)
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["played"]) > float(b["played"]))
	result.append_array(others)
	return result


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
		if save_state(GameState.data, true):
			print("[SaveSystem] Kapanışta kaydedildi.")


func _set_aside(path: String, tag: String = "corrupt") -> void:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var backup := "save.%s-%s.json" % [tag, stamp]
	var err := DirAccess.open(root).rename(path.get_file(), backup)
	if err == OK:
		push_warning("[SaveSystem] Eski kayıt kenara alındı: %s%s" % [root, backup])


func _unique_old_name() -> String:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var name := "%s%s.json" % [OLD_PREFIX, stamp]
	var n := 2
	while FileAccess.file_exists(root + name):
		name = "%s%s-%d.json" % [OLD_PREFIX, stamp, n]
		n += 1
	return name


static func _is_saved_game(file: String) -> bool:
	return file.begins_with(OLD_PREFIX) and file.ends_with(".json") and file.get_file() == file


## Dosyayı JSON sözlüğü olarak okur; okunamazsa boş sözlük.
static func _read(path: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data


## Listede gösterilecek özet (ham kayıttan; eski biçimler de: v12 öncesi köy adı üst düzeyde, v20 öncesi oyuncu
## alanları üst düzeyde).
static func _summary(dir_path: String, file: String) -> Dictionary:
	var path := dir_path + file
	var d := _read(path)
	if d.is_empty():
		return {}
	var player: Dictionary = d
	if d.get("players") is Array and not d["players"].is_empty() and d["players"][0] is Dictionary:
		player = d["players"][0]
	var name := str(d.get("village_name", ""))
	var villages := 1
	if player.get("villages") is Array and not player["villages"].is_empty():
		villages = player["villages"].size()
		name = str(player["villages"][0].get("name", name)) if player["villages"][0] is Dictionary else name
		for v: Variant in player["villages"]:
			if v is Dictionary and bool(v.get("capital", false)):
				name = str(v.get("name", name))
	var round_info: Dictionary = d.get("round") if d.get("round") is Dictionary else {}
	var played := float(d[ARCHIVED_AT]) if _is_number(d.get(ARCHIVED_AT)) else float(FileAccess.get_modified_time(path))
	return {
		"file": file, "current": false, "name": name if not name.is_empty() else "Adsız köy",
		"civ": str(player.get("civilization", "")), "speed": int(d.get("speed", 0)) if _is_number(d.get("speed")) else 0,
		"map_size": int(d.get("map_size", 15)) if _is_number(d.get("map_size")) else 15,
		"mode": str(d.get("mode", GameStateData.MODE_SINGLE)), "villages": villages,
		"day": floori(float(round_info.get("elapsed_days", 0.0))) + 1 if _is_number(round_info.get("elapsed_days")) else 1,
		"round_over": bool(round_info.get("over", false)), "played": played,
		"version": int(d.get("version", 0)) if _is_number(d.get("version")) else 0,
	}


static func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT
