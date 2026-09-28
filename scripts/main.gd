extends Node
## Ana sahne. 3B görünümleri (World) ve arayüzü (UI) bir arada tutar ve açılış sırasını yönetir:
## veri → kayıt yükleme → GameState.boot (çevrimdışı ilerleme) → saat → otomatik kayıt.
## Görünümler arası geçişi de yönetir (EventBus.view_requested → view_changed).

## Açılışta gösterilen görünüm (prototipte olduğu gibi).
const DEFAULT_VIEW := "fields"

var active_view: String = ""

@onready var _status_label: Label = $UI/StatusLabel
@onready var _hud: Control = $UI/HUD
@onready var _views: Dictionary[String, EntityView] = {
	"fields": $World/FieldsView,
	"village": $World/VillageView,
	"army": $World/ArmyView,
}


func _ready() -> void:
	print("[Main] Sınır Beylikleri başlatıldı (Godot %s)" % Engine.get_version_info().string)
	if not GameData.is_valid():
		_hud.hide()
		for view_id: String in _views:
			_views[view_id].set_active(false)
		_show_data_errors(GameData.db.errors)
		return

	var db := GameData.db
	var now := GameClock.now()
	GameState.boot(SaveSystem.load_state(db, now), now)
	GameClock.start(db.balance.tick_interval_sec)
	SaveSystem.start_autosave(db.balance.autosave_interval_sec)
	EventBus.view_requested.connect(show_view)
	show_view(DEFAULT_VIEW)


## Görünümü etkinleştirir, diğerlerini gizler.
func show_view(view_id: String) -> void:
	if not _views.has(view_id) or view_id == active_view:
		return
	for id: String in _views:
		if id != view_id:
			_views[id].set_active(false)
	_views[view_id].set_active(true)
	active_view = view_id
	EventBus.view_changed.emit(view_id)


## Veri hatalıysa oyunu başlatmak yerine hataları ekranda listeler.
func _show_data_errors(errors: PackedStringArray) -> void:
	_status_label.show()
	_status_label.text = "Veri dosyalarında %d hata var (data/ klasörü):\n\n• %s" % [
			errors.size(), "\n• ".join(errors)]
