extends Node
## Köy görünümünün ekran görüntüsü (geliştirme aracı; oyuna dahil değil). Ana sahneyi kurar, yeni oyun açar (verilen
## medeniyet), bütün binaları verilen seviyeye çıkarır, saati ayarlar, arayüzü gizler, PNG yazar ve çıkar.
## Kayda dokunmamak için APPDATA geçici bir klasöre yönlendirilerek çalıştırılır (user:// ortak):
##   APPDATA=<geçici> godot --path . --windowed --resolution 1920x1080 res://tools/koy_onizle.tscn -- \
##       --civ roma --level 10 --hour 12 --out C:/.../koy.png [--zoom 30] [--focus x,z] [--view fields|map]

var _args := {"civ": "osmanli", "level": "10", "hour": "12", "out": "user://koy_onizle.png", "zoom": "", "focus": "", "view": "village"}
var _main: Node


func _ready() -> void:
	var raw := OS.get_cmdline_user_args()
	for i in raw.size() - 1:
		if raw[i].begins_with("--"):
			_args[raw[i].substr(2)] = raw[i + 1]
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	GameState.new_game(GameClock.now(), {"civ": _args["civ"], "quiet": true})
	var level := int(_args["level"])
	for id: String in GameState.db.building_ids:
		GameState.data.building_levels[id] = mini(level, GameState.db.buildings[id].max_level)
	var start := float((Ambience.param("sky") as Dictionary).get("start_hour", 8.0))
	GameState.data.round_elapsed_days = fposmod(float(_args["hour"]) - start, 24.0) / 24.0
	GameClock.stop()
	EventBus.state_loaded.emit()
	var view_id := str(_args["view"])
	_main.call("show_view", view_id)
	(_main.get_node("UI") as CanvasLayer).visible = false
	var node_name: String = {"village": "VillageView", "fields": "FieldsView", "map": "MapView"}.get(view_id, "VillageView")
	var view := _main.get_node("World/" + node_name) as EntityView
	if not str(_args["zoom"]).is_empty():
		view.camera.size = float(_args["zoom"])
	if not str(_args["focus"]).is_empty():
		var f: PackedStringArray = str(_args["focus"]).split(",")
		view.camera.focus_on(Vector3(float(f[0]), 0.0, float(f[1])))
	for _i in 40:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	image.save_png(str(_args["out"]))
	print("[koy_onizle] ", _args["out"])
	get_tree().quit()
