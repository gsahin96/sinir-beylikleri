extends Node
## Ana sahne. 3B görünümleri (World) ve arayüzü (UI) bir arada tutar.

@onready var _status_label: Label = $UI/StatusLabel


func _ready() -> void:
	print("[Main] Sınır Beylikleri başlatıldı (Godot %s)" % Engine.get_version_info().string)
	if not GameData.is_valid():
		_show_data_errors(GameData.db.errors)
		return
	var db := GameData.db
	_status_label.text = "Sınır Beylikleri\nFaz 1 · Veri yüklendi\n\n%d kaynak · %d bina · %d arazi türü · %d alan" % [
			db.resource_ids.size(), db.building_ids.size(), db.fields.type_ids.size(), db.fields.layout.size()]


## Veri hatalıysa oyunu başlatmak yerine hataları ekranda listeler.
func _show_data_errors(errors: PackedStringArray) -> void:
	_status_label.add_theme_color_override("font_color", Color("#E05A4F"))
	_status_label.add_theme_font_size_override("font_size", 22)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_status_label.text = "Veri dosyalarında %d hata var (data/ klasörü):\n\n• %s" % [
			errors.size(), "\n• ".join(errors)]
