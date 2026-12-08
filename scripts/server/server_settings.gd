class_name ServerSettings
extends RefCounted
## Sunucunun kuracağı dünyanın ayarları (veri klasöründe settings.json): hız ve harita boyutu. Dünya ilk oyuncu
## kayıt olunca bu ayarlarla kurulur; ayarlar saklandığı için sunucu arada yeniden başlatılırsa kaybolmaz.
## Komut satırı (--speed, --map) saklananı geçersiz kılar. Dünya kurulduktan sonra dünyanın kendi hızı ve boyutu
## geçerlidir. Ayrıca oyunun "Oyun kur" ekranı için kayıtlı dünyanın kısa özeti (summary).

const FILE := "settings.json"


## Saklanan ayarlar + komut satırı → geçerli ayarlar {"speed", "map_size"} (geçersizse varsayılan; `warnings`e yazılır).
static func resolve(db: GameDb, args: Dictionary, stored: Dictionary, warnings: PackedStringArray) -> Dictionary:
	var speed := int(args.get("speed", stored.get("speed", db.balance.multiplayer_default_speed)))
	if speed <= 0:
		warnings.append("Geçersiz hız (%s); ×%d kullanılıyor." % [args.get("speed", stored.get("speed")),
				db.balance.multiplayer_default_speed])
		speed = db.balance.multiplayer_default_speed
	var sizes := db.world.sizes_for(GameStateData.MODE_MULTIPLAYER)
	var size := int(args.get("map", stored.get("map_size", db.world.default_multiplayer_size)))
	if size not in sizes:
		warnings.append("Geçersiz harita boyutu (%s); seçenekler %s, %d kullanılıyor." % [
				args.get("map", stored.get("map_size")), str(sizes), db.world.default_multiplayer_size])
		size = db.world.default_multiplayer_size
	return {"speed": speed, "map_size": size}


static func load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func save_file(path: String, settings: Dictionary) -> bool:
	return ServerStorage.write_json(path, settings)


## Kayıtlı dünyanın özeti (oyunun "Oyun kur" ekranı): {"players", "speed", "map_size", "day"}; dünya yoksa {}.
static func summary(world_path: String) -> Dictionary:
	if not FileAccess.file_exists(world_path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(world_path))
	if not parsed is Dictionary:
		return {}
	var d: Dictionary = parsed
	var players: Array = d.get("players", []) if d.get("players") is Array else []
	var round_info: Dictionary = d.get("round", {}) if d.get("round") is Dictionary else {}
	return {"players": players.size(), "speed": int(d.get("speed", 0)), "map_size": int(d.get("map_size", 25)),
			"day": floori(float(round_info.get("elapsed_days", 0.0))) + 1}


## Eski dünyayı ve hesapları yedek adıyla kenara alır (yeni dünya kurulacak; herkes yeniden davetle girer).
## Yedeklenen dosyaların adları.
static func retire_world(dir: String) -> PackedStringArray:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var moved := PackedStringArray()
	for file_name in ["world.json", "accounts.json"]:
		var path := "%s/%s" % [dir, file_name]
		if FileAccess.file_exists(path):
			var target := "%s/%s.old-%s.json" % [dir, file_name.get_basename(), stamp]
			if DirAccess.rename_absolute(path, target) == OK:
				moved.append(target.get_file())
	return moved
