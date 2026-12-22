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
##   Mevsimler (Görkem, 2026-12-15; Seasons): dörtgen ekranı okur, yeşilleri mevsime göre dönüştürür (ilkbahar taze,
##     yaz sarımsı, sonbahar turuncu, kış soluk) ve kışın yukarı bakan yüzeylere kar serper; mevsim geçişleri yumuşak.
##     Gün tonu gün doğumu ve batımına (mevsime göre kayar) uyar.
##   Hava (Görkem, 2026-12-16; Weather): yağış sürerken görüntü kararır, bulutlar koyulaşır, kameranın önünde yağmur
##     çizgileri (kışın kar taneleri) düşer; fırtınada şimşek ekranı aydınlatır. Kışın kar örtüsü zemini tamamen kaplar.
## Sayılar visuals.json › ambience › params.sky'da. Ayarlar › Görüntü › "Gün ve gece, bulutlar, kuşlar" ile kapanır
## (user://settings.cfg [display] sky; açık varsayılan).

const GROUP := &"sky_fx"
const SETTINGS_KEY := "sky"
## Malzemedeki mevsim renkleri (küresel `season_leaf`, `season_ground`; yeni doğa, gorseller.md §4.72): ayar yokken ve
## gök efektleri kapalıyken yaz. project.godot › [shader_globals] aynı değerlerle başlar.
const SUMMER := {"leaf": Color("#6B7F42"), "ground": Color("#7A8348")}

const SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 foliage = vec3(1.0);
uniform float foliage_amount = 0.0;
uniform float ground_ratio = 1.0;
uniform float snow = 0.0;
uniform vec4 snow_color : source_color = vec4(0.95, 0.96, 1.0, 1.0);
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
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float depth = texture(depth_tex, SCREEN_UV).x;
	float shade = 0.0;
	if (depth > 0.000001) {
		vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
		vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
		view.xyz /= view.w;
		vec3 world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
		// Mevsim: yeşiller dönüşür; kışın yukarı bakan yüzeylerde kar.
		float lum = dot(c, vec3(0.3, 0.59, 0.11));
		float green = clamp((c.g - max(c.r, c.b)) * 5.0, 0.0, 1.0);
		vec3 n_view = texture(normal_tex, SCREEN_UV).xyz * 2.0 - 1.0;
		float up = (INV_VIEW_MATRIX * vec4(n_view, 0.0)).y;
		// Düz zemin (çimen) ağaç taçlarından az dönüşür (ground_ratio): sonbaharda yapraklar turuncu, çimen yeşilimsi.
		float flat_ground = smoothstep(0.86, 0.97, up);
		c = mix(c, lum * foliage * 1.7, green * foliage_amount * mix(1.0, ground_ratio, flat_ground));
		if (snow > 0.0) {
			// Kış (Görkem, 2026-12-16: "her yer karla kaplansın"): yukarı bakan yüzeyler tamamen, yanlar yer yer;
			// her şey biraz ağarır (ayaz).
			float patch = texture(noise, world.xz * 0.09).r;
			float cover_snow = smoothstep(0.35, 0.7, up) * smoothstep(0.15, 0.45, patch + snow * 0.6) * snow;
			float side_snow = smoothstep(0.62, 0.8, patch) * (1.0 - smoothstep(0.35, 0.7, up)) * snow * 0.35;
			c = mix(c, vec3(lum) * 1.05 + 0.06, snow * 0.22);
			c = mix(c, snow_color.rgb * (0.86 + 0.14 * lum), clamp(cover_snow + side_snow, 0.0, 1.0));
		}
		if (strength > 0.0) {
			float n = texture(noise, (world.xz + offset_a) * scale).r * 0.65
					+ texture(noise, (world.xz + offset_b) * scale * 2.3).r * 0.35;
			shade = smoothstep(cover, cover + softness, n) * strength;
		}
	}
	ALBEDO = c * tint.rgb * (1.0 - shade);
}
"""

static var _loaded := false
static var _enabled := true
static var _noise_texture: NoiseTexture2D
static var _bird_mesh: ArrayMesh
static var _season_written: Dictionary = {}

## false: yeşiller ekranda boyanmaz (görünümün doğası mevsim rengini malzemeden alır); kar sürer.
var screen_foliage := true

var _material := ShaderMaterial.new()
var _camera: Camera3D
var _rules: Dictionary = {}
var _gradient := Gradient.new()
var _offset_a := Vector2.ZERO
var _offset_b := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _bird_wait := 0.0
var _flocks: Array[Dictionary] = []
## Yağış parçacıkları (kameranın önünde, dünya uzayında düşer) ve malzemeleri (gece tonuyla boyanır).
var _rain: GPUParticles3D
var _snow: GPUParticles3D
var _rain_mat := StandardMaterial3D.new()
var _snow_mat := StandardMaterial3D.new()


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
	# Ekranı okuyup yeniden yazar: saydamların ilki (etiket, duman, parçacık sonra, üstüne çizilir).
	_material.render_priority = Material.RENDER_PRIORITY_MIN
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
	_build_precipitation()
	_apply_enabled()


func _apply_enabled() -> void:
	visible = is_enabled()
	if not visible:
		for flock in _flocks:
			(flock["node"] as Node3D).queue_free()
		_flocks.clear()
		_set_season_globals(SUMMER)


func _process(delta: float) -> void:
	if not visible:
		return
	var running := GameState.is_running()
	var hour := hour_of_day(GameState.data) if running else 12.0
	var tint := _gradient.sample(_solar_hour(hour) / 24.0) if running else Color.WHITE
	var weather := Weather.state(GameState.db, GameState.data) if running else {"intensity": 0.0, "storm": false, "snow": false}
	var wp := Weather.params()
	var intensity := float(weather["intensity"])
	var dim := Color.from_string(str(wp["snow_tint"] if weather["snow"] else wp["rain_tint"]), Color.WHITE)
	tint = tint * Color.WHITE.lerp(dim, intensity)
	if weather["storm"]:
		tint = tint.lerp(Color(1.45, 1.45, 1.6), Weather.flash() * 0.5)
	_material.set_shader_parameter("tint", tint)
	_apply_season(running)
	var clouds: Dictionary = _rules.get("clouds", {})
	_material.set_shader_parameter("strength", float(clouds.get("strength", 0.25)) + float(wp["cloud_boost"]) * intensity)
	_update_precipitation(weather, wp, tint)
	var wind := Ambience.wind()
	var dir := Vector2(wind.x, wind.z)
	dir = dir.normalized() if dir.length() > 0.001 else Vector2(1.0, 0.3).normalized()
	var speed := float(clouds.get("speed", 1.0))
	_offset_a -= dir * speed * delta
	_offset_b -= dir.rotated(0.35) * speed * 1.4 * delta
	_material.set_shader_parameter("offset_a", _offset_a)
	_material.set_shader_parameter("offset_b", _offset_b)
	_birds(delta, hour, dir)


## Gün tonu gün doğumu ve batımına uysun: saat, tonların tanımlandığı düzene (gün doğumu 07:00, batımı 19:30)
## parça parça doğrusal eşlenir; kışın geç doğan ve erken batan güneş tonu da kaydırır.
func _solar_hour(hour: float) -> float:
	var db := GameState.db
	var s := GameState.data
	var sunrise := Seasons.day_time(db, s, "sunrise")
	var sunset := Seasons.day_time(db, s, "sunset")
	var base_rise := float(_rules.get("base_sunrise", 7.0))
	var base_set := float(_rules.get("base_sunset", 19.5))
	if hour < sunrise:
		return hour / sunrise * base_rise
	if hour < sunset:
		return base_rise + (hour - sunrise) / (sunset - sunrise) * (base_set - base_rise)
	return base_set + (hour - sunset) / (24.0 - sunset) * (24.0 - base_set)


## Mevsim görünüşü (visuals.json › sky.seasons[mevsim kimliği]: foliage renk çarpanı, foliage_amount, ground_ratio,
## snow). Her mevsim tam haliyle başlar; son `season_blend` yıl payı boyunca sıradakine karışır (tur ilkbaharın ilk
## anında başlar: karışım baştaysa açılışta yarı kış görünüyordu).
func _apply_season(running: bool) -> void:
	var looks: Dictionary = _rules.get("seasons", {})
	var look := {}
	var colors: Dictionary = SUMMER
	if running and not looks.is_empty():
		var db := GameState.db
		var s := GameState.data
		var k := Seasons.index(db, s)
		var seasons := db.seasons.seasons
		var f := Seasons.year_fraction(db, s)
		var end := 0.0
		for n in k + 1:
			end += float(seasons[n]["share"])
		var blend := float(_rules.get("season_blend", 0.03))
		var t := clampf((f - (end - blend)) / blend, 0.0, 1.0) if blend > 0.0 else 0.0
		var a: Dictionary = looks.get(str(seasons[k]["id"]), {})
		var b: Dictionary = looks.get(str(seasons[(k + 1) % seasons.size()]["id"]), {})
		colors = season_colors(looks, str(seasons[k]["id"]), str(seasons[(k + 1) % seasons.size()]["id"]), t)
		var ca := Color.from_string(str(a.get("foliage", "#FFFFFF")), Color.WHITE)
		var cb := Color.from_string(str(b.get("foliage", "#FFFFFF")), Color.WHITE)
		var c := ca.lerp(cb, t)
		look = {"color": Vector3(c.r, c.g, c.b),
				"amount": lerpf(float(a.get("foliage_amount", 0.0)), float(b.get("foliage_amount", 0.0)), t),
				"snow": lerpf(float(a.get("snow", 0.0)), float(b.get("snow", 0.0)), t),
				"ground": lerpf(float(a.get("ground_ratio", 1.0)), float(b.get("ground_ratio", 1.0)), t)}
	_material.set_shader_parameter("foliage", look.get("color", Vector3.ONE))
	_material.set_shader_parameter("foliage_amount", look.get("amount", 0.0) if screen_foliage else 0.0)
	_set_season_globals(colors)
	_material.set_shader_parameter("snow", look.get("snow", 0.0))
	_material.set_shader_parameter("ground_ratio", look.get("ground", 1.0))


## Yaprak ve zemin rengi: `a_id` mevsiminden `b_id`'ye `t` oranında (visuals.json › sky.seasons[kimlik].leaf / ground).
static func season_colors(rules: Dictionary, a_id: String, b_id: String, t: float) -> Dictionary:
	var result := {}
	for key: String in SUMMER:
		var from := Color.from_string(str((rules.get(a_id, {}) as Dictionary).get(key, "")), SUMMER[key])
		var to := Color.from_string(str((rules.get(b_id, {}) as Dictionary).get(key, "")), SUMMER[key])
		result[key] = from.lerp(to, t)
	return result


## Yalnızca değişince yazılır: küresel değişken her yazışta yeniden yüklenir.
static func _set_season_globals(colors: Dictionary) -> void:
	if colors == _season_written:
		return
	_season_written = colors
	for key: String in SUMMER:
		RenderingServer.global_shader_parameter_set(StringName("season_" + key), colors[key])


# --- Yağış ---

func _build_precipitation() -> void:
	var p := Weather.params()
	var rain: Dictionary = p["rain"]
	var snow: Dictionary = p["snow"]
	_rain = _particles(int(rain["amount"]), 1.1, _rain_mat, Vector2(float(rain["width"]), float(rain["length"])),
			BaseMaterial3D.BILLBOARD_FIXED_Y)
	_rain_mat.albedo_color = Color.from_string(str(rain["color"]), Color.WHITE)
	_rain_mat.albedo_color.a = float(rain["alpha"])
	_snow = _particles(int(snow["amount"]), 9.0, _snow_mat, Vector2.ONE * float(snow["size"]),
			BaseMaterial3D.BILLBOARD_ENABLED)
	_snow_mat.albedo_color = Color.from_string(str(snow["color"]), Color.WHITE)
	_snow_mat.albedo_color.a = float(snow["alpha"])
	var dot := GradientTexture2D.new()
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	dot.gradient = g
	_snow_mat.albedo_texture = dot


func _particles(amount: int, lifetime: float, material: StandardMaterial3D, size: Vector2,
		billboard: BaseMaterial3D.BillboardMode) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.amount = maxi(amount, 1)
	particles.lifetime = lifetime
	particles.local_coords = false
	particles.preprocess = lifetime
	particles.emitting = false
	particles.visibility_aabb = AABB(Vector3(-1.0e4, -1.0e4, -1.0e4), Vector3(2.0e4, 2.0e4, 2.0e4))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.initial_velocity_min = 0.0
	process.initial_velocity_max = 0.0
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = size
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = billboard
	material.billboard_keep_scale = true
	material.no_depth_test = false
	quad.material = material
	particles.draw_pass_1 = quad
	add_child(particles)
	return particles


## Yağışı havaya göre açar, kameranın görüş kutusunu kaplatır, rüzgârla eğer ve gece tonuyla boyar.
func _update_precipitation(weather: Dictionary, wp: Dictionary, tint: Color) -> void:
	if _rain == null or _camera == null:
		return
	var intensity := float(weather["intensity"])
	var snowing := bool(weather["snow"])
	var view := get_viewport().get_visible_rect().size
	var half_h := _camera.size * 0.5 if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL else 20.0
	var half_w := half_h * view.x / maxf(view.y, 1.0)
	var wind := Ambience.wind()
	for pair: Array in [[_rain, not snowing], [_snow, snowing]]:
		var particles: GPUParticles3D = pair[0]
		var on: bool = pair[1] and intensity > 0.02
		particles.emitting = on
		particles.visible = on
		if not on:
			continue
		particles.amount_ratio = intensity
		particles.position = Vector3(0, 0, -40.0)
		var process := particles.process_material as ParticleProcessMaterial
		process.emission_box_extents = Vector3(half_w + 2.0, half_h + 8.0, 25.0)
		var def: Dictionary = wp["snow" if snowing else "rain"]
		var fall := float(def["speed"])
		if snowing:
			process.gravity = Vector3(wind.x * 0.6, -fall * 0.4, wind.y * 0.6)
			process.initial_velocity_min = fall * 0.6
			process.initial_velocity_max = fall
			process.direction = Vector3(0, -1, 0)
			process.spread = 25.0
			process.turbulence_enabled = true
			process.turbulence_noise_strength = 0.6
			process.turbulence_influence_min = 0.05
			process.turbulence_influence_max = 0.15
		else:
			process.gravity = Vector3(wind.x * 2.0, -fall * 3.0, wind.y * 2.0)
			process.initial_velocity_min = fall * 0.8
			process.initial_velocity_max = fall
			process.direction = _camera.global_transform.basis.inverse() * Vector3(0, -1, 0)
			process.spread = 2.0
		var mat := _snow_mat if snowing else _rain_mat
		var base := Color.from_string(str(def["color"]), Color.WHITE)
		var shaded := base * Color(tint.r, tint.g, tint.b, 1.0)
		mat.albedo_color = Color(shaded.r, shaded.g, shaded.b, float(def["alpha"]))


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
