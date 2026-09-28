extends Node
## Ana sahne. 3B görünümleri (World) ve arayüzü (UI) bir arada tutar ve açılış sırasını yönetir:
## veri → kayıt yükleme → GameState.boot (çevrimdışı ilerleme) → saat → otomatik kayıt.

@onready var _status_label: Label = $UI/StatusLabel
@onready var _debug_overlay: Label = $UI/DebugOverlay


func _ready() -> void:
	print("[Main] Sınır Beylikleri başlatıldı (Godot %s)" % Engine.get_version_info().string)
	if not GameData.is_valid():
		_debug_overlay.hide()
		_show_data_errors(GameData.db.errors)
		return

	var db := GameData.db
	var now := GameClock.now()
	GameState.boot(SaveSystem.load_state(db, now), now)
	GameClock.start(db.balance.tick_interval_sec)
	SaveSystem.start_autosave(db.balance.autosave_interval_sec)


## Veri hatalıysa oyunu başlatmak yerine hataları ekranda listeler.
func _show_data_errors(errors: PackedStringArray) -> void:
	_status_label.show()
	_status_label.text = "Veri dosyalarında %d hata var (data/ klasörü):\n\n• %s" % [
			errors.size(), "\n• ".join(errors)]
