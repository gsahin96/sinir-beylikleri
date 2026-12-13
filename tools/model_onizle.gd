extends SceneTree
## Bir varlığın (visuals.json kimliği, ör. "roma:konak" veya "kisla") aşamalarını oyunun izometrik kamerasıyla yan
## yana çizip PNG'ye kaydeder (oyuna dahil değil). Sahne ve params visuals.json'dan; her kuralın min_level'ı
## (en az 1) seviye olarak verilir. Pencere açar (görüntü için headless olmaz):
##   godot --path . -s res://tools/model_onizle.gd -- roma:konak cikti.png [anahtar=değer ...]
## anahtar=değer params'ı geçersiz kılar (sayı ise sayı), ör. radius_x=3 radius_z=3 segments=12 towers=4 size=12.
## insan=1: her modelin önüne ölçü için 1,75 m'lik insan konur (bina boyları, Görkem 2026-12-13).
## info.anahtar=değer apply_visual'ın info'suna eklenir; değer "a|b|c" ise her biri için ayrı model çizilir
## (ör. harita karesi: -- map_tile cikti.png info.site_kind=rival info.site_civ=roma info.site_level=2|5|9).

const WINDOW := Vector2i(1500, 640)
const SPACING := 6.5


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("Kullanım: -- <varlık> <çıktı.png> [anahtar=değer ...]")
		quit(1)
		return
	var db := GameDb.load_from_dir("res://data")
	var entity := args[0]
	var overrides := {}
	var info_extra := {}
	var variants: Array = []
	var variant_key := ""
	var camera_size := 9.0
	var human := false
	for a in args.slice(2):
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		if kv[0] == "size":
			camera_size = float(kv[1])
			continue
		if kv[0] == "insan":
			human = kv[1] == "1"
			continue
		if kv[0].begins_with("info."):
			var k := kv[0].substr(5)
			if kv[1].contains("|"):
				variant_key = k
				variants = Array(kv[1].split("|")).map(func(v: String) -> Variant: return float(v) if v.is_valid_float() else v)
			else:
				info_extra[k] = float(kv[1]) if kv[1].is_valid_float() else kv[1]
			continue
		overrides[kv[0]] = float(kv[1]) if kv[1].is_valid_float() else kv[1]
	var rules: Array = db.visuals.entity_rules.get(entity, [])
	if rules.is_empty():
		print("visuals.json'da yok: ", entity)
		quit(1)
		return
	if not variants.is_empty():
		var expanded: Array = []
		for v: Variant in variants:
			var rule: Dictionary = (rules[0] as Dictionary).duplicate(true)
			rule["variant"] = v
			expanded.append(rule)
		rules = expanded
	# Proje pencereyi büyütülmüş açar; kadraj WINDOW oranında kalsın diye pencereli kipe alınır.
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(WINDOW)
	root.size = WINDOW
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
	var spacing := SPACING * camera_size / 9.0
	var models: Array[Node3D] = []
	for i in rules.size():
		var model := (load(str(rules[i]["scene"])) as PackedScene).instantiate() as Node3D
		model.position = right * (i - (rules.size() - 1) / 2.0) * spacing
		world.add_child(model)
		models.append(model)
	await process_frame
	for i in rules.size():
		var params: Dictionary = (rules[i]["params"] as Dictionary).duplicate(true)
		params.merge(overrides, true)
		var info := {"id": "onizleme", "name": "", "level": maxi(1, int(rules[i]["min_level"])),
				"max_level": 10, "params": params, "selected": false, "under_construction": false}
		info.merge(info_extra, true)
		if rules[i].has("variant"):
			info[variant_key] = rules[i]["variant"]
		models[i].call("apply_visual", info)
		if human:
			_add_human(world, models[i].position + Vector3(2.35, 0, 2.35))
		var label := models[i].get_node_or_null("Label") as Label3D
		if label != null:
			label.visible = false
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = camera_size
	camera.rotation_degrees = Vector3(-30, 45, 0)
	camera.position = Vector3(0, 1.2, 0) + camera.basis.z * 60.0
	world.add_child(camera)
	camera.make_current()
	for _i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[1])
	print("kaydedildi: ", args[1])
	quit()


## Ölçü insanı: 1,75 m (gövde 1,45 m + baş), koyu kırmızı; arsanın ön köşesinin hemen dışında.
func _add_human(world: Node3D, at: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#8E2424")
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.42, 1.45, 0.26)
	body.mesh = box
	body.material_override = material
	body.position = at + Vector3(0, 0.725, 0)
	world.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.15
	sphere.height = 0.3
	head.mesh = sphere
	head.material_override = material
	head.position = at + Vector3(0, 1.6, 0)
	world.add_child(head)
