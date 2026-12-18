class_name ServerStorage
extends RefCounted
## Sunucu dosyaları: güvenli JSON yazma (önce .tmp, sonra yerine koyma), dünya kaydı, yedekler.
## `write_json` yerel kaydın da (SaveSystem) tek yazma yoludur.

## Dosyaya güvenli yazar: önce `path`.tmp; yazma hatasızsa (disk dolu değil) asıl dosyanın yerine konur, yoksa asıl
## dosyaya dokunulmaz. Başarılıysa true. Yerine koyarken kesilirse asıl dosya yoktur, .tmp tamdır (okuyanlar ona bakar).
static func write_json(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("[Kayıt] Yazılamadı: %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	var written := file.store_string(JSON.stringify(data, "\t", false, true))
	file.flush()
	var err := file.get_error()
	file.close()
	if not written or err != OK:
		push_error("[Kayıt] Yazma yarım kaldı, asıl dosyaya dokunulmadı: %s (%s)" % [tmp, error_string(err)])
		return false
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	err = DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_error("[Kayıt] Yerine konamadı: %s (%s)" % [path, error_string(err)])
		return false
	return true


## Dünyayı okur (yoksa null). Okunamazsa dosya kenara alınır. world.json yoksa ama .tmp varsa önceki yazma yerine
## konurken kesilmiştir: .tmp okunur (yoksa boş dünya kurulup eskisinin üzerine yazılırdı).
static func load_world(db: GameDb, path: String, now: float) -> GameStateData:
	if not FileAccess.file_exists(path):
		if not FileAccess.file_exists(path + ".tmp"):
			return null
		push_warning("[Sunucu] %s yok, yarıda kalan yazmanın .tmp dosyası okunuyor." % path)
		path += ".tmp"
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
