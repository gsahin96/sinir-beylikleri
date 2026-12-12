class_name ServerSettings
extends RefCounted
## Sunucunun kuracağı dünyanın ayarları (veri klasöründe settings.json): hız, harita boyutu ve takım modu. Dünya ilk oyuncu
## kayıt olunca bu ayarlarla kurulur; ayarlar saklandığı için sunucu arada yeniden başlatılırsa kaybolmaz.
## Komut satırı (--speed, --map, --teams) saklananı geçersiz kılar. Dünya kurulduktan sonra dünyanın kendi hızı ve boyutu
## geçerlidir. Ayrıca oyunun "Oyun kur" ekranı için kayıtlı dünyanın kısa özeti (summary).

const FILE := "settings.json"
## "Yeni dünya kur" ile kenara alınan dünyaların adı: world.old-<zaman>.json (hesaplar accounts.old-<zaman>.json).
const WORLD_OLD_PREFIX := "world.old-"


## Saklanan ayarlar + komut satırı → geçerli ayarlar {"speed", "map_size", "team_mode", "bots"} (geçersizse varsayılan; `warnings`e yazılır).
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
	var team_mode := str(args.get("teams", stored.get("team_mode", db.teams.default_id)))
	var max_players := db.world.size_def(size).spawn_order.size()
	if not db.teams.has_mode(team_mode) or db.teams.player_count(team_mode, max_players) > max_players:
		warnings.append("Geçersiz takım modu (%s); \"%s\" kullanılıyor." % [team_mode, db.teams.default_id])
		team_mode = db.teams.default_id
	var max_bots := db.teams.player_count(team_mode, max_players)
	if max_bots <= 0:
		max_bots = max_players
	max_bots -= 1   # kurucuya yer
	var bots := int(args.get("bots", stored.get("bots", 0)))
	if bots < 0 or bots > max_bots:
		warnings.append("Geçersiz yapay zekâ sayısı (%d); 0–%d arası olmalı." % [bots, max_bots])
		bots = clampi(bots, 0, max_bots)
	return {"speed": speed, "map_size": size, "team_mode": team_mode, "bots": bots}


static func load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func save_file(path: String, settings: Dictionary) -> bool:
	return ServerStorage.write_json(path, settings)


## Kayıtlı dünyanın özeti (oyunun "Oyun kur" ekranı): {"players", "names" (oyuncu adları), "speed", "map_size",
## "team_mode", "day"}; dünya yoksa {}.
static func summary(world_path: String) -> Dictionary:
	if not FileAccess.file_exists(world_path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(world_path))
	if not parsed is Dictionary:
		return {}
	var d: Dictionary = parsed
	var players: Array = d.get("players", []) if d.get("players") is Array else []
	var names := PackedStringArray()
	for p: Variant in players:
		if p is Dictionary and not str(p.get("name", "")).is_empty():
			names.append(str(p["name"]))
	var round_info: Dictionary = d.get("round", {}) if d.get("round") is Dictionary else {}
	return {"players": players.size(), "names": names, "speed": int(d.get("speed", 0)),
			"map_size": int(d.get("map_size", 25)), "team_mode": str(d.get("team_mode", TeamsDef.FFA)), "day": floori(float(round_info.get("elapsed_days", 0.0))) + 1}


## Kayıtlı sunucu dünyaları (Görkem'in isteği, 2026-12-10): önce şu anki (world.json; "id" ""), sonra "Yeni dünya
## kur" ile kenara alınanlar (world.old-<id>.json + accounts.old-<id>.json), en yeniden eskiye. Her biri summary +
## {"id", "current", "saved" (dosyanın değiştirilme anı)}. Saatlik yedekler (world.<zaman>.json) listelenmez.
static func list_worlds(dir: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var current := _entry(dir, "")
	if not current.is_empty():
		result.append(current)
	var d := DirAccess.open(dir)
	if d == null:
		return result
	var others: Array[Dictionary] = []
	for f in d.get_files():
		if f.begins_with(WORLD_OLD_PREFIX) and f.ends_with(".json"):
			var entry := _entry(dir, f.trim_prefix(WORLD_OLD_PREFIX).trim_suffix(".json"))
			if not entry.is_empty():
				others.append(entry)
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["saved"]) > int(b["saved"]))
	result.append_array(others)
	return result


## Kenara alınmış bir dünyayı şu anki yapar: şu anki dünya (varsa) kenara alınır, seçilenin dünyası ve hesapları
## world.json / accounts.json olur. Sunucu kapalıyken çağrılmalı.
static func activate_world(dir: String, id: String) -> bool:
	if id.is_empty() or not FileAccess.file_exists(_world_path(dir, id)):
		return false
	retire_world(dir)
	if DirAccess.rename_absolute(_world_path(dir, id), "%s/world.json" % dir) != OK:
		return false
	if FileAccess.file_exists(_accounts_path(dir, id)):
		DirAccess.rename_absolute(_accounts_path(dir, id), "%s/accounts.json" % dir)
	return true


## Bir dünyayı (id "" = şu anki) hesaplarıyla birlikte çöp kutusuna taşır. Sunucu kapalıyken çağrılmalı.
static func delete_world(dir: String, id: String) -> bool:
	var world := _world_path(dir, id)
	if not FileAccess.file_exists(world):
		return false
	if OS.move_to_trash(ProjectSettings.globalize_path(world)) != OK:
		return false
	var accounts := _accounts_path(dir, id)
	if FileAccess.file_exists(accounts):
		OS.move_to_trash(ProjectSettings.globalize_path(accounts))
	return true


static func _entry(dir: String, id: String) -> Dictionary:
	var path := _world_path(dir, id)
	var entry := summary(path)
	if entry.is_empty():
		return {}
	entry["id"] = id
	entry["current"] = id.is_empty()
	entry["saved"] = FileAccess.get_modified_time(path)
	return entry


static func _world_path(dir: String, id: String) -> String:
	return "%s/world.json" % dir if id.is_empty() else "%s/%s%s.json" % [dir, WORLD_OLD_PREFIX, id]


static func _accounts_path(dir: String, id: String) -> String:
	return "%s/accounts.json" % dir if id.is_empty() else "%s/accounts.old-%s.json" % [dir, id]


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
