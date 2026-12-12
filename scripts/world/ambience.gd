class_name Ambience
extends Node3D
## Ortam efektleri (yalnızca görsel; oyun durumuna bakmaz, kayıt yok): görünümün üstünde rüzgârla sürüklenen
## yapraklar (bu düğüm), bacalardan tüten duman (BuildingModel._smoke → Ambience.smoke), ağaçların, otların ve
## bayrakların rüzgârda sallanması (gölgelendiriciler `assets/shaders/wind_sway`, `flag_wave`; küresel gölgelendirici
## değişkeni `wind`). Ayarlar visuals.json › ambience.params; görünümler kurarken `configure` çağırır. Oyuncu
## Ayarlar › Görüntü'den kapatabilir (user://settings.cfg [display] ambient_effects; açık varsayılan).

## visuals.json'daki görsel varlık (GameDb.VIEW_ENTITY_IDS).
const ENTITY_ID := "ambience"
const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "display"
const SETTINGS_KEY := "ambient_effects"
const REGIONS_KEY := "map_regions"
const SMOKE_GROUP := &"ambient_smoke"
const WIND_GLOBAL := &"wind"
const SWAY_SHADER := "res://assets/shaders/wind_sway.gdshader"
const FLAG_SHADER := "res://assets/shaders/flag_wave.gdshader"
const WATER_SHADER := "res://assets/shaders/water.gdshader"

## visuals.json'da ayar yoksa (ör. model önizleme aracı) kullanılan değerler.
const DEFAULTS := {
	"wind_direction": [1.0, 0.35], "wind_strength": 1.0,
	"sway": {"amplitude": 0.07, "frequency": 1.3, "height": 1.8},
	"flag": {"amplitude": 0.07, "speed": 4.0},
	"water": {"scale": 1.4, "speed": 0.25, "sparkle": 0.55, "ripple": 0.22},
	"smoke": {"amount": 9, "lifetime": 4.0, "speed": 0.45, "drift": 0.3, "rise": 0.12, "size": 0.16,
			"grow": 3.2, "color": "#D6D2C8", "alpha": 0.55},
	"leaves": {"enabled": false, "amount": 70, "lifetime": 11.0, "height_min": 1.0, "height_max": 7.0, "speed": 0.7, "fall": 0.08,
			"size": [0.2, 0.11], "colors": ["#C9A227", "#D9822B", "#B5532E", "#86AE5C", "#5E8F4A"]},
}

static var _params: Dictionary = {}
static var _enabled := true
static var _loaded := false
static var _smoke_process: ParticleProcessMaterial
static var _smoke_mesh: Mesh

var _leaves: GPUParticles3D


## Görünümler kurulurken: visuals.json › ambience.params'ı alır ve rüzgârı küresel değişkene yazar.
static func configure(params: Dictionary) -> void:
	_params = params
	_smoke_process = null
	_smoke_mesh = null
	apply_wind()


static func param(key: String) -> Variant:
	var value: Variant = _params.get(key, DEFAULTS.get(key))
	if value is Dictionary and DEFAULTS.get(key) is Dictionary:
		var merged: Dictionary = (DEFAULTS[key] as Dictionary).duplicate()
		merged.merge(value, true)
		return merged
	return value


static func is_enabled() -> bool:
	if not _loaded:
		_loaded = true
		var config := ConfigFile.new()
		config.load(SETTINGS_PATH)
		_enabled = bool(config.get_value(SETTINGS_SECTION, SETTINGS_KEY, true))
	return _enabled


## Haritada bölge sınırları ve boyaması görünsün mü (user://settings.cfg [display] map_regions; açık varsayılan;
## haritadaki "Sınırlar" düğmesi, MapBox).
static func regions_shown() -> bool:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	return bool(config.get_value(SETTINGS_SECTION, REGIONS_KEY, true))


static func set_regions_shown(shown: bool) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SETTINGS_SECTION, REGIONS_KEY, shown)
	config.save(SETTINGS_PATH)
	EventBus.map_regions_toggled.emit(shown)


## Ayarlar › Görüntü: efektleri açar/kapatır, ayarı saklar; açık duman ve yaprakları günceller.
static func set_enabled(on: bool) -> void:
	is_enabled()
	_enabled = on
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SETTINGS_SECTION, SETTINGS_KEY, on)
	config.save(SETTINGS_PATH)
	apply_wind()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		for node in tree.get_nodes_in_group(SMOKE_GROUP):
			_show_particles(node as GPUParticles3D, on)
		var bus := tree.root.get_node_or_null("/root/EventBus")
		if bus != null:
			bus.emit_signal("ambient_effects_changed", on)


## Rüzgâr yönü (x, z; birim) ve gücü (efektler kapalıysa 0).
static func wind() -> Vector3:
	var src: Array = param("wind_direction")
	var dir := Vector2(float(src[0]), float(src[1])).normalized()
	return Vector3(dir.x, dir.y, float(param("wind_strength")) if is_enabled() else 0.0)


static func apply_wind() -> void:
	var w := wind()
	RenderingServer.global_shader_parameter_set(WIND_GLOBAL, Vector4(w.x, w.y, w.z, 0.0))


static func _show_particles(particles: GPUParticles3D, on: bool) -> void:
	if particles == null:
		return
	particles.visible = on
	particles.emitting = on
	if on:
		particles.restart()


## Görünüm çevresinin malzemesi: köşe rengi + rüzgârda sallanma (zemin `ground_y`'de).
static func sway_material(ground_y: float) -> ShaderMaterial:
	var sway: Dictionary = param("sway")
	var material := ShaderMaterial.new()
	material.shader = load(SWAY_SHADER)
	material.set_shader_parameter("ground_y", ground_y)
	material.set_shader_parameter("amplitude", float(sway["amplitude"]))
	material.set_shader_parameter("frequency", float(sway["frequency"]))
	material.set_shader_parameter("sway_height", float(sway["height"]))
	return material


## Dalgalanan bayrak bezinin malzemesi (`color` bayrağın rengi; `hanging`: üstten asılı sancak, daha az salınır).
static func flag_material(color: Color, hanging: bool = false, texture: Texture2D = null) -> ShaderMaterial:
	var flag: Dictionary = param("flag")
	var material := ShaderMaterial.new()
	material.shader = load(FLAG_SHADER)
	material.set_shader_parameter("color", color)
	if texture != null:   # medeniyet bayrağı (yatay; asılı sancakta döndürülür)
		material.set_shader_parameter("use_texture", true)
		material.set_shader_parameter("flag_texture", texture)
	material.set_shader_parameter("amplitude", float(flag["amplitude"]) * (0.55 if hanging else 1.0))
	material.set_shader_parameter("speed", float(flag["speed"]) * (0.7 if hanging else 1.0))
	material.set_shader_parameter("hanging", hanging)
	return material


static var _flag_textures: Dictionary[String, Texture2D] = {}


## Medeniyetin bayrak dokusu (civilizations.json › flag; SVG, mipmap'li, önbellekte); bayrağı yoksa null. Haritadaki
## sefer sancakları ve sur kapılarındaki bayraklar kullanır.
static func flag_texture(db: GameDb, civ: String) -> Texture2D:
	if db == null or civ.is_empty() or not db.civilizations.flags.has(civ):
		return null
	if not _flag_textures.has(civ):
		var texture := Portraits.load_texture(db.civilizations.flags[civ], 256)
		if texture != null:
			var image := texture.get_image()
			image.generate_mipmaps()   # uzaktan küçülünce pürüzsüz
			texture = ImageTexture.create_from_image(image)
		_flag_textures[civ] = texture
	return _flag_textures[civ]


## Hareketli su (`assets/shaders/water.gdshader`): düz renkli su yüzeyi (modellerin havuz, kanal, çeşme parçaları).
## `vertex_colors` ise köşe rengi kullanılır ve yalnızca rengi `water_colors`'tan birine yakın, yukarı bakan yüzler
## dalgalanır (harita kareleri tek mesh olduğu için). Efektler kapalıyken desen durur (küresel `wind`).
static func water_material(color: Color, vertex_colors: bool = false, water_colors: Array[Color] = []) -> ShaderMaterial:
	var water: Dictionary = param("water")
	var material := ShaderMaterial.new()
	material.shader = load(WATER_SHADER)
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("use_vertex_color", vertex_colors)
	if not water_colors.is_empty():
		material.set_shader_parameter("water_a", water_colors[0])
		material.set_shader_parameter("water_b", water_colors[mini(1, water_colors.size() - 1)])
	for key: String in ["scale", "speed", "sparkle", "ripple"]:
		material.set_shader_parameter(key, float(water[key]))
	return material


## Bacadan tüten duman: `parent`'ın içinde `at`'ta (baca ağzı) küçük low-poly bulutlar yükselir, rüzgârla sürüklenir,
## büyüyüp solar. `strength` miktar ve boyut çarpanı (ocak ve fırınlar daha çok tüter).
static func smoke(parent: Node3D, at: Vector3, strength: float = 1.0) -> GPUParticles3D:
	var rules: Dictionary = param("smoke")
	var particles := GPUParticles3D.new()
	particles.name = "Smoke"
	particles.position = at
	particles.amount = maxi(2, roundi(float(rules["amount"]) * strength))
	particles.lifetime = float(rules["lifetime"])
	particles.preprocess = particles.lifetime
	particles.randomness = 0.3
	particles.local_coords = false
	particles.process_material = _smoke_material()
	particles.draw_pass_1 = _smoke_draw_mesh()
	particles.scale = Vector3.ONE * lerpf(1.0, strength, 0.5)
	particles.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 9, 8))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.add_to_group(SMOKE_GROUP)
	parent.add_child(particles)
	_show_particles(particles, is_enabled())
	return particles


static func _smoke_material() -> ParticleProcessMaterial:
	if _smoke_process != null:
		return _smoke_process
	var rules: Dictionary = param("smoke")
	var w := wind()
	var dir := Vector2(w.x, w.y)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.05
	m.direction = Vector3(0, 1, 0)
	m.spread = 10.0
	m.initial_velocity_min = float(rules["speed"]) * 0.75
	m.initial_velocity_max = float(rules["speed"]) * 1.25
	m.gravity = Vector3(dir.x * float(rules["drift"]), float(rules["rise"]), dir.y * float(rules["drift"]))
	m.damping_min = 0.05
	m.damping_max = 0.12
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.scale_min = 0.8
	m.scale_max = 1.2
	var grow := Curve.new()
	grow.max_value = float(rules["grow"])
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, float(rules["grow"])))
	var grow_texture := CurveTexture.new()
	grow_texture.curve = grow
	m.scale_curve = grow_texture
	var base := Color.from_string(str(rules["color"]), Color(0.84, 0.82, 0.78))
	var alpha := float(rules["alpha"])
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.55, 1.0])
	ramp.colors = PackedColorArray([Color(base, 0.0), Color(base, alpha), Color(base.darkened(0.05), alpha * 0.6),
			Color(base.darkened(0.1), 0.0)])
	var ramp_texture := GradientTexture1D.new()
	ramp_texture.gradient = ramp
	m.color_ramp = ramp_texture
	_smoke_process = m
	return m


static func _smoke_draw_mesh() -> Mesh:
	if _smoke_mesh != null:
		return _smoke_mesh
	var size := float(param("smoke")["size"])
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 1.7
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mesh.material = material
	_smoke_mesh = mesh
	return mesh


## Görünüm kurulurken: `area` (x, z; zeminin kapsadığı dikdörtgen) üstünde rüzgârla sürüklenen yapraklar.
func setup(area: Rect2, ground_y: float) -> void:
	var rules: Dictionary = param("leaves")
	if not bool(rules.get("enabled", true)):
		return  # Görkem 2026-12-10: yapraklar beğenilmedi, veriden kapalı (leaves.enabled).
	var w := wind()
	var dir := Vector3(w.x, 0, w.y)
	var h_min := float(rules["height_min"])
	var h_max := float(rules["height_max"])
	_leaves = GPUParticles3D.new()
	_leaves.name = "Leaves"
	_leaves.amount = int(rules["amount"])
	_leaves.lifetime = float(rules["lifetime"])
	_leaves.preprocess = _leaves.lifetime
	_leaves.randomness = 0.4
	# Rüzgâr yapraklarını geldiği yönden taşıdığı için yayılım alanı rüzgâra karşı biraz kaydırılır.
	var drift := dir * float(rules["speed"]) * _leaves.lifetime * 0.5
	var center := Vector3(area.get_center().x, ground_y + (h_min + h_max) / 2.0, area.get_center().y) - drift
	_leaves.position = center
	_leaves.visibility_aabb = AABB(Vector3(-area.size.x, -h_max - 2.0, -area.size.y),
			Vector3(area.size.x * 2.0, h_max * 2.0 + 4.0, area.size.y * 2.0))
	_leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(area.size.x / 2.0, (h_max - h_min) / 2.0, area.size.y / 2.0)
	m.direction = dir + Vector3(0, 0.15, 0)
	m.spread = 25.0
	m.initial_velocity_min = float(rules["speed"]) * 0.6
	m.initial_velocity_max = float(rules["speed"]) * 1.3
	m.gravity = Vector3(0, -float(rules["fall"]), 0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.2
	m.turbulence_noise_scale = 6.0
	m.turbulence_noise_speed = Vector3(0.2, 0.1, 0.2)
	m.turbulence_influence_min = 0.05
	m.turbulence_influence_max = 0.15
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.angular_velocity_min = -160.0
	m.angular_velocity_max = 160.0
	m.scale_min = 0.8
	m.scale_max = 1.3
	var palette: Array = rules["colors"]
	var colors := Gradient.new()
	var offsets := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in palette.size():
		offsets.append(i / float(maxi(palette.size() - 1, 1)))
		cols.append(Color.from_string(str(palette[i]), Color.OLIVE))
	colors.offsets = offsets
	colors.colors = cols
	var initial := GradientTexture1D.new()
	initial.gradient = colors
	m.color_initial_ramp = initial
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.08, 0.85, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var fade_texture := GradientTexture1D.new()
	fade_texture.gradient = fade
	m.color_ramp = fade_texture
	_leaves.process_material = m
	_leaves.draw_pass_1 = _leaf_mesh(rules["size"])
	add_child(_leaves)
	_show_particles(_leaves, is_enabled())
	var bus := get_node_or_null("/root/EventBus")
	if bus != null:
		bus.connect("ambient_effects_changed", func(on: bool) -> void: _show_particles(_leaves, on))


## Yaprak: ince eşkenar dörtgen (kameraya dönük; açı parçacıkla döner).
static func _leaf_mesh(size_src: Array) -> Mesh:
	var half := Vector2(float(size_src[0]), float(size_src[1])) / 2.0
	var verts := PackedVector3Array([Vector3(0, half.y, 0), Vector3(half.x, 0, 0), Vector3(0, -half.y, 0),
			Vector3(0, half.y, 0), Vector3(0, -half.y, 0), Vector3(-half.x, 0, 0)])
	var normals := PackedVector3Array()
	for v in verts:
		normals.append(Vector3.BACK)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	mesh.surface_set_material(0, material)
	return mesh
