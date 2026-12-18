extends TestCase
## Bu bilgisayardaki sunucu dünyaları (ServerSettings.list_worlds / activate_world). Gerçek user://server'a dokunmamak
## için ayrı bir klasörde çalışır (silme çöp kutusunu kullandığı için burada denenmez).

const DIR := "user://test_server_worlds"


func _begin() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_clear()


func _clear() -> void:
	var d := DirAccess.open(DIR)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)


func _write(file: String, data: Dictionary) -> void:
	var out := FileAccess.open("%s/%s" % [DIR, file], FileAccess.WRITE)
	out.store_string(JSON.stringify(data))
	out.close()


func _world(names: Array, day: float, speed: int) -> Dictionary:
	var players := []
	for n: String in names:
		players.append({"name": n})
	return {"players": players, "speed": speed, "map_size": 51, "round": {"elapsed_days": day}}


func test_list_activate_worlds() -> void:
	_begin()
	_write("world.json", _world(["Görkem", "Ali"], 8.4, 2))
	_write("accounts.json", {"users": {}})
	_write("world.old-2026-12-01T10-00-00.json", _world(["Görkem", "Veli", "Ayşe"], 2.0, 5))
	_write("accounts.old-2026-12-01T10-00-00.json", {"users": {"veli": {}}})
	_write("world.2026-12-05T19-49-20.json", _world(["yedek"], 1.0, 2))   # saatlik yedek: listelenmez
	var worlds := ServerSettings.list_worlds(DIR)
	check_eq(worlds.size(), 2, "şu anki + kenara alınmış (saatlik yedek yok)")
	check(worlds[0]["current"])
	check_eq(int(worlds[0]["players"]), 2)
	check_eq(", ".join(worlds[0]["names"]), "Görkem, Ali")
	check_eq(int(worlds[0]["day"]), 9)
	check_eq(int(worlds[1]["players"]), 3)
	check_eq(str(worlds[1]["id"]), "2026-12-01T10-00-00")
	# Eski dünyayı aç: o şu anki olur, şu anki kenara alınır.
	check(ServerSettings.activate_world(DIR, "2026-12-01T10-00-00"))
	worlds = ServerSettings.list_worlds(DIR)
	check_eq(worlds.size(), 2)
	check(worlds[0]["current"])
	check_eq(int(worlds[0]["players"]), 3, "açılan dünya artık şu anki")
	check(FileAccess.file_exists(DIR + "/accounts.json"), "hesapları da geldi")
	check_eq(", ".join(worlds[1]["names"]), "Görkem, Ali", "önceki şu anki dünya listede")
	check(not ServerSettings.activate_world(DIR, "yok"), "olmayan dünya açılmaz")
	_clear()


## Yerine koyarken kesilen yazmada world.json yoktur, .tmp tamdır: dünya .tmp'den okunur (boş dünya kurulmaz).
func test_load_world_falls_back_to_tmp() -> void:
	_begin()
	var db := real_db()
	var s := new_state()
	s.village.name = "Yarım"
	check(ServerStorage.write_json(DIR + "/world.json", SaveCodec.encode(s)))
	check(not FileAccess.file_exists(DIR + "/world.json.tmp"), "başarılı yazmada .tmp kalmaz")
	DirAccess.rename_absolute(DIR + "/world.json", DIR + "/world.json.tmp")
	var loaded := ServerStorage.load_world(db, DIR + "/world.json", 1000.0)
	check(loaded != null, ".tmp okundu")
	if loaded != null:
		check_eq(loaded.village.name, "Yarım")
	check_eq(ServerStorage.load_world(db, DIR + "/yok.json", 1000.0), null, "hiçbiri yoksa dünya yok")
	_clear()
