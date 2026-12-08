extends SceneTree
## Bina modelinin üç aşamasını oyunun izometrik kamerasıyla yan yana çizip PNG'ye kaydeder (oyuna dahil değil).
## Pencere açar (görüntü için headless olmaz):
##   godot --path . -s res://tools/model_onizle.gd -- res://scenes/models/forum_model.tscn cikti.png [stage...]

const SIZE := Vector2i(1500, 640)
const SPACING := 6.5


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("Kullanım: -- <sahne.tscn> <çıktı.png> [aşama...]")
		quit(1)
		return
	root.size = SIZE
	var stages: Array[int] = []
	for a in args.slice(2):
		stages.append(int(a))
	if stages.is_empty():
		stages = [1, 2, 3]
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#DDDDDD")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.78)
	env.environment.ambient_light_energy = 0.7
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	world.add_child(sun)
	var right := Vector3(cos(deg_to_rad(45.0)), 0, -sin(deg_to_rad(45.0)))
	var scene := load(args[0]) as PackedScene
	for i in stages.size():
		var model := scene.instantiate() as Node3D
		model.position = right * (i - (stages.size() - 1) / 2.0) * SPACING
		world.add_child(model)
	await process_frame
	for i in stages.size():
		var model := world.get_child(world.get_child_count() - stages.size() + i) as Node3D
		model.call("apply_visual", {"id": "onizleme", "name": "", "level": 1, "max_level": 10,
				"params": {"stage": stages[i], "radius_x": 21, "radius_z": 14.5, "segments": 40, "towers": 10},
				"selected": false, "under_construction": false})
		var label := model.get_node_or_null("Label") as Label3D
		if label != null:
			label.visible = false
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9.0
	camera.rotation_degrees = Vector3(-30, 45, 0)
	camera.position = Vector3(0, 1.2, 0) + camera.basis.z * 40.0
	world.add_child(camera)
	camera.make_current()
	for _i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[1])
	print("kaydedildi: ", args[1])
	quit()
