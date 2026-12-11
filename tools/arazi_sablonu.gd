extends SceneTree
## Gemini'ye verilecek boş arazi şablonunu çizer (oyuna dahil değil; GEMINI_PROMPTLARI §14): oyunun kamerasıyla
## (ortografik, −30° / 45°) sivri tepeli altıgen arazi bloğu (FieldModel ile aynı yönelim: CylinderMesh, 6 dilim,
## köşesi +z'ye bakar), üstü çimen, yanları toprak, düz macenta (#FF00FF) zemin üstünde. Gemini her arazi aşamasını bu
## resmin üstüne çizer; altıgenin şekli, boyutu ve konumu değişmediği için çizimler arazilere birebir oturur.
##   godot --path . -s res://tools/arazi_sablonu.gd -- <çıktı.png>

const SIZE := 1024
const THICKNESS := 0.5
## Kameranın ortografik boyutu (metre): altıgen resmin yaklaşık %70'ini kaplar.
const CAMERA_SIZE := 6.2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var db := GameDb.load_from_dir("res://data")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(SIZE, SIZE))
	root.size = Vector2i(SIZE, SIZE)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#FF00FF")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.82)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 1.0
	world.add_child(sun)
	var radius := db.fields_layout.hex_radius()
	# Yanlar toprak, üst yüz ince çimen katmanı.
	for layer: Array in [[THICKNESS, Color("#8A6A48"), 0.0], [0.06, Color("#9DBA72"), THICKNESS]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = float(layer[0])
		mesh.radial_segments = 6
		mesh.rings = 1
		var material := StandardMaterial3D.new()
		material.albedo_color = layer[1]
		material.roughness = 1.0
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.material_override = material
		instance.position.y = float(layer[2]) + float(layer[0]) / 2.0 - THICKNESS
		world.add_child(instance)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = CAMERA_SIZE
	camera.rotation_degrees = Vector3(-30, 45, 0)
	camera.position = Vector3(0, 0.6, 0) + camera.basis.z * 40.0
	world.add_child(camera)
	camera.make_current()
	for _k in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("kaydedildi: ", out)
	quit()
