extends TestCase
## Kayıtlı oyunlar (SaveSystem): kaldırma, dondurma, listeleme. Gerçek kayda dokunmamak için ayrı bir alt
## klasörde çalışır (SaveSystem.root); her test klasörü temizler, saat kaymasını ve kökü geri koyar.

const TEST_ROOT := "user://test_saved_games/"


func _begin() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_ROOT)
	_clear()
	SaveSystem.root = TEST_ROOT
	GameClock.offset = 0.0


func _end() -> void:
	_clear()
	SaveSystem.root = "user://"
	GameClock.offset = 0.0


func _clear() -> void:
	var dir := DirAccess.open(TEST_ROOT)
	if dir == null:
		return
	for f in dir.get_files():
		dir.remove(f)


func _rewrite(file: String, key: String, value: Variant) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_ROOT + file))
	d[key] = value
	var out := FileAccess.open(TEST_ROOT + file, FileAccess.WRITE)
	out.store_string(JSON.stringify(d))
	out.close()


func test_archive_freezes_and_resumes() -> void:
	_begin()
	var db := real_db()
	var s := new_state(Time.get_unix_time_from_system() - 1000.0)   # son anı 1000 sn önce
	s.village.name = "Dondurulmuş"
	check(SaveSystem.save_state(s))
	var name := SaveSystem.archive_current(null)
	check(name.begins_with(SaveSystem.OLD_PREFIX), "kayıtlı oyunlara kaldırıldı")
	check(not FileAccess.file_exists(TEST_ROOT + SaveSystem.SAVE_FILE), "şu anki kayıt kalmadı")
	# 1000 sn önce bırakılmış gibi.
	_rewrite(name, SaveSystem.ARCHIVED_AT, Time.get_unix_time_from_system() - 1000.0)
	check(SaveSystem.activate(name))
	var loaded := SaveSystem.load_state(db)
	check(loaded != null)
	check_eq(loaded.village.name, "Dondurulmuş")
	check_approx(GameClock.offset, -1000.0, 5.0, "bekleme süresi saat kaymasından düşüldü")
	check_approx(loaded.clock_offset, GameClock.offset, 0.001)
	# Kaydedip yeniden açınca kayma korunur (dondurma anı artık yok).
	check(SaveSystem.save_state(loaded))
	var again := SaveSystem.load_state(db)
	check_approx(GameClock.offset, -1000.0, 5.0, "kayma kayıtta saklanır")
	check(again != null)
	_end()


## Görkem (2026-12-15): "kayıtlı oyunlarda turun 1. günü yazıyor ama açınca oyun direkt bitiyor": anasayfadayken
## (saat donukken) açılan kayıtlı oyun, bırakılan oyunun donmuş saatine göre ilerletiliyordu.
func test_saved_game_opened_from_home_keeps_its_day() -> void:
	_begin()
	var db := real_db()
	var real := Time.get_unix_time_from_system()
	var old := new_state(real - 86400.0)   # dün kaldırılmış, ×25'te tur ilk günde
	old.speed = 25
	old.round_over = false
	old.village.name = "Dünkü"
	check(SaveSystem.save_state(old))
	var name := SaveSystem.archive_current(null)
	_rewrite(name, SaveSystem.ARCHIVED_AT, real - 86400.0)
	# Şu anki oyun anasayfada donmuş (saati bugün).
	GameClock.offset = 0.0
	GameClock._frozen_at = real
	check(SaveSystem.activate(name))
	var loaded := SaveSystem.load_state(db)
	check(loaded != null)
	check(not GameClock.is_frozen(), "yüklenince donma kalkar")
	check_approx(GameClock.now(), real - 86400.0, 5.0, "saat oyunun bırakıldığı andan sürer")
	check(not loaded.round_over, "tur bitmedi")
	check(loaded.round_elapsed_days < 0.01, "turun günü değişmedi: %s" % loaded.round_elapsed_days)
	_end()


## Görkem (2026-12-15): "dün 14. günde kapatmıştım, bugün oyun bitmiş" — kapalıyken zaman durur.
func test_closed_game_does_not_age_while_closed() -> void:
	_begin()
	var db := real_db()
	var s := new_state(Time.get_unix_time_from_system() - 5000.0)
	check(SaveSystem.save_state(s, true))
	# 5000 sn önce kapatılmış gibi; açılışta kayıtlı oyunlara kaldırılınca dondurma anı kapanış anı olur.
	_rewrite(SaveSystem.SAVE_FILE, SaveSystem.CLOSED_AT, Time.get_unix_time_from_system() - 5000.0)
	var name := SaveSystem.archive_current(null)
	check(SaveSystem.activate(name))
	var loaded := SaveSystem.load_state(db)
	check(loaded != null)
	check_approx(GameClock.offset, -5000.0, 5.0, "kapalı geçen süre işlenmez")
	_end()


func test_closed_save_loaded_directly_skips_closed_time() -> void:
	_begin()
	var db := real_db()
	check(SaveSystem.save_state(new_state(Time.get_unix_time_from_system() - 300.0), true))
	_rewrite(SaveSystem.SAVE_FILE, SaveSystem.CLOSED_AT, Time.get_unix_time_from_system() - 300.0)
	check(SaveSystem.load_state(db) != null)
	check_approx(GameClock.offset, -300.0, 5.0)
	_end()


## Görkem (2026-12-16): "15. günde olan bir oyuna tıklayınca yine tur bitti": editörden durdurulan oyun closed_at
## yazmıyordu; açılışta kaldırılırken dondurma anı o an sayılıyor, kapalı geçen iki saat oyuna ekleniyordu.
func test_game_stopped_without_close_does_not_age() -> void:
	_begin()
	var db := real_db()
	var real := Time.get_unix_time_from_system()
	var s := new_state(real - 7200.0)   # son otomatik kayıt iki saat önce, kapanış bildirimi yok
	s.speed = 25
	s.round_over = false
	s.round_elapsed_days = 14.5
	check(SaveSystem.save_state(s))
	var name := SaveSystem.archive_current(null)   # açılış: kayıtlı oyunlara kaldırılır (archived_at = şimdi)
	check(SaveSystem.activate(name))
	var loaded := SaveSystem.load_state(db)
	check(loaded != null)
	check_approx(GameClock.now(), real - 7200.0, 5.0, "oyun son kaydından sürer")
	check(not loaded.round_over, "tur bitmedi")
	check_approx(loaded.round_elapsed_days, 14.5, 0.01)
	_end()


func test_frozen_clock_saves_frozen_moment() -> void:
	_begin()
	GameClock.offset = 0.0
	GameClock._frozen_at = Time.get_unix_time_from_system() - 200.0
	check_approx(GameClock.saved_offset(), -200.0, 1.0, "anasayfadayken kayıt donduğu andan sürer")
	GameClock.unfreeze()
	check(not GameClock.is_frozen())
	check_approx(GameClock.offset, -200.0, 1.0, "devam edince saat donduğu andan sürer")
	_end()


func test_list_games_current_first_then_latest() -> void:
	_begin()
	var a := new_state(1000.0)
	a.village.name = "Eski"
	SaveSystem.save_state(a)
	var old_name := SaveSystem.archive_current(null)
	_rewrite(old_name, SaveSystem.ARCHIVED_AT, 2000.0)
	var b := new_state(1000.0)
	b.village.name = "Daha yeni"
	SaveSystem.save_state(b)
	var newer_name := SaveSystem.archive_current(null)
	_rewrite(newer_name, SaveSystem.ARCHIVED_AT, 3000.0)
	var c := new_state(1000.0)
	c.village.name = "Şimdiki"
	SaveSystem.save_state(c)
	var games := SaveSystem.list_games()
	check_eq(games.size(), 3)
	check(games[0]["current"], "önce şu anki oyun")
	check_eq(games[0]["name"], "Şimdiki")
	check_eq(games[1]["name"], "Daha yeni", "sonra en son oynanan")
	check_eq(games[2]["name"], "Eski")
	check_eq(int(games[1]["version"]), SaveCodec.CURRENT_VERSION)
	_end()


func test_old_format_summary_and_bad_names() -> void:
	_begin()
	# v11 biçimi: köy adı üst düzeyde, oyuncu listesi yok.
	var out := FileAccess.open(TEST_ROOT + "save.old-eski.json", FileAccess.WRITE)
	out.store_string(JSON.stringify({"version": 11, "village_name": "Prototip", "speed": 25}))
	out.close()
	var games := SaveSystem.list_games()
	check_eq(games.size(), 1)
	check_eq(games[0]["name"], "Prototip")
	check_eq(int(games[0]["speed"]), 25)
	check(not SaveSystem.activate("../save.json"), "klasör dışına çıkılamaz")
	check(not SaveSystem.activate("save.corrupt-1.json"), "yalnızca kayıtlı oyunlar")
	check(not SaveSystem.delete_saved_game("save.json"), "şu anki oyun silinmez")
	_end()


## Oyuncunun kendi kurduğu oyun hiç oynanmamış olsa da "boş oyun" sayılmaz (açılışta Kayıtlı Oyunlar'a kalkar) ve
## bu işaret kayıtta kalır (Görkem, 2026-12-13: yeni oyun kapatıp açınca listede görünmüyordu).
func test_player_started_game_is_not_fresh() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	check(GameState.is_fresh_state(s), "kendiliğinden kurulan oyun boş sayılır")
	s.player_started = true
	check(not GameState.is_fresh_state(s), "oyuncunun kurduğu oyun boş sayılmaz")
	var warnings := PackedStringArray()
	var back := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), 1000.0, warnings)
	check(back.player_started, "işaret kayıtta kalır")
	var old := SaveCodec.encode(new_state(1000.0))
	old.erase("player_started")
	check(not SaveCodec.decode(db, old, 1000.0, warnings).player_started, "eski kayıtta yok = kendiliğinden")


## İki oyun penceresi aynı anda açıkken: yeni pencere kaydı kaldırınca (ya da başka oyunla değiştirince) eski pencere
## otomatik kayıtla aynı oyunu yeniden yazmaz (Görkem, 2026-12-13: aynı oyun Kayıtlı Oyunlar'da üç kez görünüyordu).
func test_other_window_takes_over_the_save() -> void:
	_begin()
	SaveSystem.set("_lost_warned", true)   # uyarı bildirimi bu testte yayınlanmasın
	var a := new_state(1000.0)
	a.map_seed = 111
	check(SaveSystem.save_state(a), "ilk kayıt")
	check(SaveSystem.save_state(a), "aynı oyun yeniden kaydedilir")
	DirAccess.open(TEST_ROOT).remove(SaveSystem.SAVE_FILE)   # başka pencere kaldırdı
	check(not SaveSystem.save_state(a), "kaldırılmış kayıt yeniden yazılmaz")
	var b := new_state(1000.0)
	b.map_seed = 222
	var out := FileAccess.open(TEST_ROOT + SaveSystem.SAVE_FILE, FileAccess.WRITE)   # başka pencerenin yeni oyunu
	out.store_string(JSON.stringify(SaveCodec.encode(b)))
	out.close()
	check(not SaveSystem.save_state(a), "başka oyunun kaydının üstüne yazılmaz")
	SaveSystem.root = TEST_ROOT   # yeni pencere gibi: sahiplik sıfır
	check(SaveSystem.save_state(b), "kaydın sahibi oyun yazabilir")
	check(SaveSystem.archive_current(b) != "", "kendi kaydını kaldırabilir")
	check(SaveSystem.save_state(a), "kaldırdıktan sonra yeni oyun yazılır")
	SaveSystem.set("_lost_warned", false)
	_end()
