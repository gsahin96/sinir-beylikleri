class_name ServerStorage
extends RefCounted
## Sunucu dosyaları: güvenli JSON yazma (önce .tmp, sonra yerine koyma), dünya kaydı, yedekler.

## Dosyaya güvenli yazar. Başarılıysa true.
static func write_json(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("[Sunucu] Yazılamadı: %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "\t", false, true))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_error("[Sunucu] Yerine konamadı: %s (%s)" % [path, error_string(err)])
		return false
	return true


## Dünyayı okur (yoksa null). Okunamazsa dosya kenara alınır.
static func load_world(db: GameDb, path: String, now: float) -> GameStateData:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_error("[Sunucu] Dünya kaydı okunamadı: %s" % path)
		DirAccess.rename_absolute(path, path + ".corrupt-%d" % int(now))
		return null
	var warnings := PackedStringArray()
	var s := SaveCodec.decode(db, json.data, now, warnings)
	for w in warnings:
		push_warning("[Sunucu] " + w)
	return s


static func save_world(s: GameStateData, path: String) -> bool:
	return write_json(path, SaveCodec.encode(s))


## Saatlik yedek: world.<zaman>.json; en fazla `keep` tane tutulur (eskiler silinir).
static func backup_world(s: GameStateData, dir: String, keep: int) -> void:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	write_json("%s/world.%s.json" % [dir, stamp], SaveCodec.encode(s))
	var backups: Array[String] = []
	for file_name in DirAccess.get_files_at(dir):
		if file_name.begins_with("world.") and file_name.ends_with(".json") and file_name != "world.json":
			backups.append(file_name)
	backups.sort()
	while backups.size() > keep:
		DirAccess.remove_absolute("%s/%s" % [dir, backups.pop_front()])
