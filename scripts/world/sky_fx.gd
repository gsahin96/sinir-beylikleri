class_name SkyFx
extends MeshInstance3D
## Gök efektleri (yalnızca görsel; Görkem'in isteği, 2026-12-14 "ışık ve bulutlar"). Her 3B görünümün kamerasına
## takılır (EntityView._ready):
##   Gün döngüsü: oyun saati (s.round_elapsed_days + start_hour; hız ne olursa olsun oyun günüyle) sabah pembe-altın,
##     öğle beyaz, akşam turuncu, gece mavi bir tonla görüntüyü çarpar. 2B bina çizimleri ışıktan etkilenmediği için ton
##     ışıkla değil, tüm görüntünün üstünden geçen tam ekran bir dörtgenle verilir (blend_mul).
##   Bulut gölgeleri: aynı dörtgen derinlikten dünyadaki noktayı bulur, rüzgâr yönünde kayan iki katman gürültüyle
##     zemini, binaları, ağaçları yer yer gölgeler (kamera kaydırılınca gölgeler yerinde kalır).
##   Kuşlar: gündüz ara sıra küçük bir kuş sürüsü görünümün üstünden kanat çırparak geçer.
## Sayılar visuals.json › ambience › params.sky'da. Ayarlar › Görüntü › "Gün ve gece, bulutlar, kuşlar" ile kapanır
## (user://settings.cfg [display] sky; açık varsayılan).

const GROUP := &"sky_fx"
const SETTINGS_KEY := "sky"

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mul, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 0.25;
uniform float scale = 0.01;
uniform float cover = 0.5;
uniform float softness = 0.25;
uniform vec2 offset_a = vec2(0.0);
uniform vec2 offset_b = vec2(0.0);
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).x;
	float shade = 0.0;
	if (depth > 0.000001 && strength > 0.0) {
		vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
		vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
		view.xyz /= view.w;
		vec3 world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
		float n = texture(noise, (world.xz + offset_a) * scale).r * 0.65
				+ texture(noise, (world.xz + offset_b) * scale * 2.3).r * 0.35;
		shade = smoothstep(cover, cover + softness, n) * strength;
	}
	ALBEDO = tint.rgb * (1.0 - shade);
}
"""

static var _loaded := false
static var _enabled := true
static var _noise_texture: NoiseTexture2D
static var _bird_mesh: ArrayMesh

var _material := ShaderMaterial.new()
var _camera: Camera3D
var _rules: Dictionary = {}
var _gradient := Gradient.new()
var _offset_a := Vector2.ZERO
var _offset_b := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _bird_wait := 0.0
var _flocks: Array[Dictionary] = []


static func is_enabled() -> bool:
	if not _loaded:
		_loaded = true
		var config := ConfigFile.new()
		config.load(Ambience.SETTINGS_PATH)
		_enabled = bool(config.get_value(Ambience.SETTINGS_SECTION, SETTINGS_KEY, true))
	return _enabled


static func set_enabled(on: bool) -> void:
	is_enabled()
	_enabled = on
	var config := ConfigFile.new()
	config.load(Ambience.SETTINGS_PATH)
	config.set_value(Ambience.SETTINGS_SECTION, SETTINGS_KEY, on)
	config.save(Ambience.SETTINGS_PATH)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		for node in tree.get_nodes_in_group(GROUP):
			(node as SkyFx)._apply_enabled()


## Oyun saati (0–24): turun geçen oyun günü + başlangıç saati (sky.start_hour).
static func hour_of_day(s: GameStateData) -> float:
	var start := float((Ambience.param("sky") as Dictionary).get("start_hour", 8.0))
	return fposmod(s.round_elapsed_days * 24.0 + start, 24.0)


func _ready() -> void:
	_camera = get_parent() as Camera3D
	_rules = Ambience.param("sky")
	_rng.randomize()
	add_to_group(GROUP)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh = quad
	custom_aabb = AABB(Vector3(-1.0e5, -1.0e5, -1.0e5), Vector3(2.0e5, 2.0e5, 2.0e5))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = SHADER
	_material.shader = shader
	_material.render_priority = Material.RENDER_PRIORITY_MAX   # her şeyin üstünden: etiketler ve duman da kararır
	var clouds: Dictionary = _rules.get("clouds", {})
	_material.set_shader_parameter("noise", _noise())
	_material.set_shader_parameter("strength", float(clouds.get("strength", 0.25)))
	_material.set_shader_parameter("scale", float(clouds.get("scale", 0.01)))
	_material.set_shader_parameter("cover", float(clouds.get("cover", 0.5)))
	_material.set_shader_parameter("softness", float(clouds.get("softness", 0.25)))
	material_override = _material
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for key: Variant in _rules.get("day", []):
		var pair: Array = key
		offsets.append(float(pair[0]) / 24.0)
		colors.append(Color.from_string(str(pair[1]), Color.WHITE))
	if not offsets.is_empty():
		_gradient.offsets = offsets
		_gradient.colors = colors
	_bird_wait = _rng.randf_range(4.0, 12.0)
	_apply_enabled()


func _apply_enabled() -> void:
	visible = is_enabled()
	if not visible:
		for flock in _flocks:
			(flock["node"] as Node3D).queue_free()
		_flocks.clear()


func _process(delta: float) -> void:
	if not visible:
		return
	var running := GameState.is_running()
	var hour := hour_of_day(GameState.data) if running else 12.0
	_material.set_shader_parameter("tint", _gradient.sample(hour / 24.0) if running else Color.WHITE)
	var clouds: Dictionary = _rules.get("clouds", {})
	var wind := Ambience.wind()
	var dir := Vector2(wind.x, wind.z)
	dir = dir.normalized() if dir.length() > 0.001 else Vector2(1.0, 0.3).normalized()
	var speed := float(clouds.get("speed", 1.0))
	_offset_a -= dir * speed * delta
	_offset_b -= dir.rotated(0.35) * speed * 1.4 * delta
	_material.set_shader_parameter("offset_a", _offset_a)
	_material.set_shader_parameter("offset_b", _offset_b)
	_birds(delta, hour, dir)


# --- Kuşlar ---

func _birds(delta: float, hour: float, wind: Vector2) -> void:
	var rules: Dictionary = _rules.get("birds", {})
	var hours: Array = rules.get("hours", [6.5, 19.5])
	_bird_wait -= delta
	if _bird_wait <= 0.0 and _camera != null and hour >= float(hours[0]) and hour <= float(hours[1]):
		var interval: Array = rules.get("interval", [30.0, 70.0])
		_bird_wait = _rng.randf_range(float(interval[0]), float(interval[1]))
		_spawn_flock(rules, wind)
	var i := _flocks.size() - 1
	while i >= 0:
		var flock := _flocks[i]
		var node := flock["node"] as Node3D
		flock["t"] = float(flock["t"]) + delta
		var t: float = flock["t"]
		node.global_position = (flock["from"] as Vector3) + (flock["velocity"] as Vector3) * t
		for bird: MeshInstance3D in node.get_children():
			var phase: float = bird.get_meta("phase")
			var flap := 0.55 + 0.45 * absf(sin(t * float(flock["flap"]) + phase))
			bird.scale = Vector3(flap, 1.0, 1.0) * float(flock["size"])
			bird.position.y = bird.get_meta("y") + sin(t * 1.3 + phase) * 0.15
		if t >= float(flock["life"]):
			node.queue_free()
			_flocks.remove_at(i)
		i -= 1


## Görünümün ortasından geçen sürü: rüzgârın biraz yanından, görünümün bir kenarından girip öbüründen çıkar.
func _spawn_flock(rules: Dictionary, wind: Vector2) -> void:
	var view_size := _camera.size if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL else 30.0
	var zoom := view_size / 30.0
	var center := _ground_center()
	var dir2 := wind.rotated(_rng.randf_range(-0.9, 0.9))
	if _rng.randf() < 0.5:
		dir2 = -dir2
	var dir := Vector3(dir2.x, 0.0, dir2.y)
	var side := Vector3(-dir.z, 0.0, dir.x)
	var span := view_size * 1.3
	var height := float(rules.get("height", 9.0))
	var from := center - dir * span + side * _rng.randf_range(-0.35, 0.35) * view_size + Vector3(0, height, 0)
	var speed := float(rules.get("speed", 4.5)) * zoom
	var node := Node3D.new()
	node.top_level = true
	add_child(node)
	node.global_position = from
	node.look_at(from + dir, Vector3.UP)
	var counts: Array = rules.get("count", [4, 8])
	var count := _rng.randi_range(int(counts[0]), int(counts[1]))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color.from_string(str(rules.get("color", "#2E2A26")), Color(0.18, 0.16, 0.15))
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for b in count:
		var bird := MeshInstance3D.new()
		bird.mesh = _bird()
		bird.material_override = material
		bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Gevşek V düzeni: öndeki kuş başta, ötekiler iki yana ve geriye.
		var row := (b + 1) / 2
		var lr := -1.0 if b % 2 == 1 else 1.0
		var y := _rng.randf_range(-0.4, 0.4)
		bird.position = Vector3(lr * row * 0.9, y, row * 1.1) * zoom + Vector3(_rng.randf_range(-0.3, 0.3), 0,
				_rng.randf_range(-0.3, 0.3)) * zoom
		bird.set_meta("y", bird.position.y)
		bird.set_meta("phase", _rng.randf() * TAU)
		node.add_child(bird)
	_flocks.append({"node": node, "from": from, "velocity": dir * speed, "t": 0.0,
			"life": span * 2.0 / speed, "flap": float(rules.get("flap", 9.0)),
			"size": float(rules.get("size", 0.35)) * zoom})


## Kameranın baktığı zemin noktası (y = 0 düzlemi).
func _ground_center() -> Vector3:
	var origin := _camera.global_position
	var forward := -_camera.global_transform.basis.z
	if absf(forward.y) < 0.001:
		return origin
	return origin + forward * (-origin.y / forward.y)


## Yukarıdan görülen kuş: gövdeden iki yana açılan iki üçgen kanat (ileri −z).
static func _bird() -> ArrayMesh:
	if _bird_mesh != null:
		return _bird_mesh
	var points := PackedVector3Array([
		Vector3(0, 0, -0.3), Vector3(-1.0, 0.05, 0.35), Vector3(0, 0, 0.15),
		Vector3(0, 0, -0.3), Vector3(0, 0, 0.15), Vector3(1.0, 0.05, 0.35),
	])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	_bird_mesh = ArrayMesh.new()
	_bird_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _bird_mesh


## Bulut gölgesi gürültüsü (dikişsiz; bir kez üretilir).
static func _noise() -> NoiseTexture2D:
	if _noise_texture != null:
		return _noise_texture
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	noise.seed = 7
	_noise_texture = NoiseTexture2D.new()
	_noise_texture.width = 256
	_noise_texture.height = 256
	_noise_texture.seamless = true
	_noise_texture.generate_mipmaps = true
	_noise_texture.noise = noise
	return _noise_texture
