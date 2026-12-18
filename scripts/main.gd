class_name Main
extends Node
## Ana sahne. 3B görünümleri (World) ve arayüzü (UI) bir arada tutar ve açılış sırasını yönetir:
## veri → kayıt yükleme → GameState.boot (çevrimdışı ilerleme) → saat → otomatik kayıt.
##
## Sekme geçişini de yönetir (EventBus.view_requested → view_changed). İki tür sekme vardır:
##   3B görünümler (_views): biri etkin, diğerleri gizli.
##   Arayüz sayfaları (PAGE_TABS): son 3B görünüm arkada görünür kalır ama duraklatılır;
##   sayfayı HUD gösterir. view_requested("") son 3B görünüme döner.

## Açılışta gösterilen görünüm (prototipte olduğu gibi).
## Kullanıcı argümanı: oyunu sunucu olarak aç (scenes/server.tscn; bkz. docs/SUNUCU.md).
const SERVER_FLAG := "--server"
const SERVER_SCENE := "res://scenes/server.tscn"
const DEFAULT_VIEW := "fields"
## 3B görünümü olmayan, yalnızca arayüz paneli olan sekmeler.
const PAGE_TABS: Array[String] = ["army", "hero", "reports", "quests", "settings", "standings", "help", "overview", "tree", "bazaar", "realm"]

## Etkin sekme (3B görünüm veya sayfa).
var active_view: String = ""
## En son etkinleştirilen 3B görünüm (sayfa açıkken arkada duran).
var world_view: String = ""

@onready var _status_label: Label = $UI/StatusLabel
@onready var _hud: Control = $UI/HUD
@onready var _views: Dictionary[String, EntityView] = {
	"fields": $World/FieldsView,
	"village": $World/VillageView,
	"map": $World/MapView,
}


func _ready() -> void:
	# Sunucu kipi: aynı oyun dosyası (dışa aktarılmış exe dahil) sunucu olarak açılır:
	#   <oyun> --headless -- --server [--port 7777] [--speed 2] [--data klasör]
	if SERVER_FLAG in OS.get_cmdline_user_args():
		print("[Main] Sunucu kipi")
		get_tree().change_scene_to_file.call_deferred(SERVER_SCENE)
		return
	print("[Main] Sınır Beylikleri başlatıldı (Godot %s)" % Engine.get_version_info().string)
	if not GameData.is_valid():
		_hud.hide()
		for view_id: String in _views:
			_views[view_id].set_active(false)
		_show_data_errors(GameData.db.errors)
		return

	add_child(FxLayer.new())   # arayüz efektleri (uçan kaynak simgeleri vb.)
	var db := GameData.db
	# Headless çalışma (betik denetimi `--headless --path . --quit`) oyuncunun kaydına dokunmaz (2026-12-18: oyun
	# açıkken denetim kaydı kayıtlı oyunlara kaldırıyordu; açık pencere "başka pencerede açılmış" deyip kaydetmeyi
	# bırakıyor, sonraki ilerleme (ör. yeni köy) kayboluyordu). Sunucu kipi yukarıda ayrıldı.
	var headless := DisplayServer.get_name() == "headless"
	var loaded: GameStateData = null if headless else SaveSystem.load_state(db)   # kaydın saat kaymasını da kurar
	# Açılışta bütün oyunlar kapalı (Görkem'in isteği, 2026-12-13): oynanmış son oyun olduğu gibi kayıtlı oyunlara
	# kaldırılır (dondurulur; kapalıyken geçen süre açılınca işlenir), arkada oynanmamış boş bir oyun durur.
	if loaded != null and not GameState.is_fresh_state(loaded):
		SaveSystem.archive_current(null)
		loaded = null
		GameClock.offset = 0.0
	GameState.boot(loaded, GameClock.now(), {"quiet": true})
	GameClock.start(db.balance.tick_interval_sec)
	if not headless:
		SaveSystem.start_autosave(db.balance.autosave_interval_sec)
	EventBus.view_requested.connect(show_view)
	# Anasayfadayken 3B sahne (bulutlar, kuşlar, efektler) durur (Görkem, 2026-12-15).
	EventBus.home_requested.connect(func() -> void: $World.process_mode = Node.PROCESS_MODE_DISABLED)
	EventBus.home_closed.connect(func() -> void: $World.process_mode = Node.PROCESS_MODE_INHERIT)
	show_view(DEFAULT_VIEW)


## Sekmeyi etkinleştirir. "" son 3B görünüme döner.
func show_view(view_id: String) -> void:
	if view_id.is_empty():
		view_id = world_view
	if view_id == active_view:
		return
	if _views.has(view_id):
		for id: String in _views:
			if id != view_id:
				_views[id].set_active(false)
		_views[view_id].set_active(true)
		world_view = view_id
	elif view_id in PAGE_TABS:
		if _views.has(world_view):
			_views[world_view].set_paused(true)
	else:
		return
	active_view = view_id
	EventBus.view_changed.emit(view_id)


## Veri hatalıysa oyunu başlatmak yerine hataları ekranda listeler.
func _show_data_errors(errors: PackedStringArray) -> void:
	_status_label.show()
	_status_label.text = "Veri dosyalarında %d hata var (data/ klasörü):\n\n• %s" % [
			errors.size(), "\n• ".join(errors)]
