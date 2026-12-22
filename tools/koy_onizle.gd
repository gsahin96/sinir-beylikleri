extends Node
## Köy görünümünün ekran görüntüsü (geliştirme aracı; oyuna dahil değil). Ana sahneyi kurar, yeni oyun açar (verilen
## medeniyet), bütün binaları verilen seviyeye çıkarır, saati ayarlar, arayüzü gizler, PNG yazar ve çıkar.
## Kayda dokunmamak için APPDATA geçici bir klasöre yönlendirilerek çalıştırılır (user:// ortak):
##   APPDATA=<geçici> godot --path . --windowed --resolution 1920x1080 res://tools/koy_onizle.tscn -- \
##       --civ roma --level 10 --hour 12 --out C:/.../koy.png [--zoom 30] [--focus x,z] [--view fields|map] \
##       [--season ilkbahar|yaz|sonbahar|kis] [--bench 1]
## --bench 1: görüntü yerine kare süresi ölçer (vsync kapalı, 150 karenin medyanı).

var _args := {"civ": "osmanli", "level": "10", "hour": "12", "out": "user://koy_onizle.png", "zoom": "", "focus": "", "view": "village", "season": "ilkbahar", "bench": ""}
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
	var season_start := season_start_days(GameState.db, str(_args["season"]))
	GameState.data.round_elapsed_days = season_start + fposmod((float(_args["hour"]) - start) / 24.0 - season_start, 1.0)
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
	if not str(_args["bench"]).is_empty():
		await _bench(view_id)
		get_tree().quit()
		return
	for _i in 40:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	image.save_png(str(_args["out"]))
	print("[koy_onizle] ", _args["out"])
	get_tree().quit()


## Mevsimin başladığı oyun günü (yılın içinde; önceki mevsimlerin payları).
static func season_start_days(db: GameDb, season_id: String) -> float:
	var share := 0.0
	for season: Dictionary in db.seasons.seasons:
		if str(season["id"]) == season_id:
			break
		share += float(season["share"])
	return share * db.seasons.year_days


## Kare süresi: `BENCH|görünüm|gpu medyan|gpu p95|cpu medyan|çizim|gölge çizimi|VRAM MB` (süreler ms).
func _bench(view_id: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await get_tree().create_timer(4.0).timeout   # çevre kareler arasında üretilir (points_per_frame)
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for _i in 45:
		await get_tree().process_frame
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	for _i in 150:
		await get_tree().process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
	gpu.sort()
	cpu.sort()
	var draws := RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
	print("BENCH|%s|%.2f|%.2f|%.2f|%d|%d|%d" % [view_id, gpu[75], gpu[142], cpu[75],
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, draws),
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, draws),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
