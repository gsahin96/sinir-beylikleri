class_name EventFx
## 3B olay efektleri (yalnızca görsel; Görkem'in isteği, 2026-12-14 "olaylar canlansın"). Oyun durumuna dokunmaz.
##   build_done: inşaat bitince arsada toz halkası, yükselen altın kıvılcımlar ve bina yukarıdan yerine oturur
##               (EntityView, görünür görünümde seviye artınca).
##   float_gain: Araziler'de alanın üstünden kaynak simgesi ve "+3" yükselip söner (FieldsView).

## Toz halkası: renk, parçacık sayısı, ömür (sn), dışa savrulma hızı (m/sn).
const DUST_COLOR := Color(0.80, 0.70, 0.54)
const DUST_AMOUNT := 26
const DUST_LIFETIME := 1.2
const DUST_SPEED := Vector2(2.2, 3.6)
const DUST_SIZE := 0.38
## Kıvılcımlar: renk, sayı, ömür, yükselme hızı.
const SPARK_COLOR := Color(1.0, 0.86, 0.38)
const SPARK_AMOUNT := 22
const SPARK_LIFETIME := 1.5
const SPARK_SPEED := Vector2(3.0, 5.5)
const SPARK_SIZE := 0.13
## Bina bu yükseklikten (m) bu sürede (sn) yerine oturur.
const SETTLE_DROP := 1.6
const SETTLE_TIME := 0.5
## Yere değince bir an basılıp (yatay genişler, dikey kısalır) toparlanır.
const SQUASH := Vector3(1.08, 0.88, 1.08)
const SQUASH_TIME := 0.25
## Üretim sayısı: yükselme (m), süre (sn), simge ve yazı ölçeği (m / piksel).
## (Görkem, 2026-12-15: "çok büyük, küçült": 0,022'den.)
const GAIN_RISE := 1.1
const GAIN_TIME := 1.8
const GAIN_PIXEL := 0.011
const GAIN_FONT := 48
const GAIN_ICON := 48

static var _dust_process: ParticleProcessMaterial
static var _dust_mesh: Mesh
static var _spark_process: ParticleProcessMaterial
static var _spark_mesh: Mesh


## `slot` (varlığın konum düğümü, `parent`'ın içinde) için inşaat bitişi; `radius` arsanın yarı genişliği (m).
## Yeni aşamanın çizimi o karede yüklenir (uzun bir kare); efekt iki kare sonra başlar ki o kare yutmasın.
static func build_done(parent: Node3D, slot: Node3D, radius: float) -> void:
	# Yer konumu ilk çağrıda saklanır: düşüş sürerken gelen ikinci bitiş (aynı arazi, üst üste iki seviye) havadaki
	# konumu yer sanıyor, arazi 1,6 m yukarıda kalıyordu (Görkem, 2026-12-18: "kil arazisi havada kaldı").
	var at := rest_position(slot)
	var token := int(slot.get_meta(&"fx_token", 0)) + 1
	slot.set_meta(&"fx_token", token)
	var running: Variant = slot.get_meta(&"fx_tween") if slot.has_meta(&"fx_tween") else null
	if running is Tween and (running as Tween).is_valid():
		(running as Tween).kill()
	slot.scale = Vector3.ONE
	slot.position.y = at.y + SETTLE_DROP
	if not parent.is_inside_tree():
		return   # ağaçta değil (eşzamanlı testler): kare beklenemez
	for i in 2:
		await parent.get_tree().process_frame
	if not is_instance_valid(slot) or not is_instance_valid(parent):
		return
	if int(slot.get_meta(&"fx_token", 0)) != token:
		return   # bu arada yeni bir bitiş geldi: o oturtur
	# Yere değdiği an: toz halkası ve kıvılcımlar.
	var land := func() -> void:
		if is_instance_valid(parent):
			_burst(parent, at + Vector3(0, 0.15, 0), _dust(), _dust_draw(), DUST_AMOUNT, DUST_LIFETIME, radius)
			_burst(parent, at + Vector3(0, 0.4, 0), _sparks(), _spark_draw(), SPARK_AMOUNT, SPARK_LIFETIME,
					radius * 0.7)
	var tween := slot.create_tween()
	tween.tween_property(slot, "position:y", at.y, SETTLE_TIME).set_trans(Tween.TRANS_QUAD) \
			.set_ease(Tween.EASE_IN)
	tween.tween_callback(land)
	tween.tween_property(slot, "scale", SQUASH, SQUASH_TIME * 0.3)
	tween.tween_property(slot, "scale", Vector3.ONE, SQUASH_TIME).set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		if is_instance_valid(slot):
			slot.remove_meta(&"fx_rest")
			slot.remove_meta(&"fx_tween"))
	slot.set_meta(&"fx_tween", tween)


## `slot`'un yer konumu: efekt sürüyorsa saklanan, değilse şimdiki (ve saklanır).
static func rest_position(slot: Node3D) -> Vector3:
	if not slot.has_meta(&"fx_rest"):
		slot.set_meta(&"fx_rest", slot.position)
	return slot.get_meta(&"fx_rest")


static func _burst(parent: Node3D, at: Vector3, process: ParticleProcessMaterial, mesh: Mesh, amount: int,
		lifetime: float, radius: float) -> void:
	var particles := GPUParticles3D.new()
	particles.position = at
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 0.85
	particles.randomness = 0.4
	particles.process_material = process
	particles.draw_pass_1 = mesh
	particles.scale = Vector3.ONE * maxf(0.5, radius / 2.0)
	particles.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 10, 12))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


## Yerden dışa savrulan, büyüyüp solan toz bulutları.
static func _dust() -> ParticleProcessMaterial:
	if _dust_process != null:
		return _dust_process
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = 1.9
	m.emission_ring_inner_radius = 1.4
	m.emission_ring_height = 0.1
	m.direction = Vector3(0, 0.25, 0)
	m.spread = 20.0
	m.initial_velocity_min = 0.2
	m.initial_velocity_max = 0.6
	m.radial_velocity_min = DUST_SPEED.x
	m.radial_velocity_max = DUST_SPEED.y
	m.gravity = Vector3(0, 0.6, 0)
	m.damping_min = 3.0
	m.damping_max = 4.5
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.scale_min = 0.7
	m.scale_max = 1.3
	m.scale_curve = _curve_texture([Vector2(0.0, 0.5), Vector2(0.35, 1.0), Vector2(1.0, 1.6)], 1.6)
	m.color_ramp = _ramp(DUST_COLOR, 0.75)
	_dust_process = m
	return m


## Yukarı fışkırıp yavaşça düşen, solan altın kıvılcımlar.
static func _sparks() -> ParticleProcessMaterial:
	if _spark_process != null:
		return _spark_process
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 1.0
	m.direction = Vector3.UP
	m.spread = 30.0
	m.initial_velocity_min = SPARK_SPEED.x
	m.initial_velocity_max = SPARK_SPEED.y
	m.gravity = Vector3(0, -3.0, 0)
	m.damping_min = 1.0
	m.damping_max = 2.0
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.angular_velocity_min = -360.0
	m.angular_velocity_max = 360.0
	m.scale_min = 0.6
	m.scale_max = 1.4
	m.scale_curve = _curve_texture([Vector2(0.0, 1.0), Vector2(0.7, 0.8), Vector2(1.0, 0.0)], 1.0)
	m.color_ramp = _ramp(SPARK_COLOR, 1.0)
	_spark_process = m
	return m


static func _dust_draw() -> Mesh:
	if _dust_mesh == null:
		var mesh := SphereMesh.new()
		mesh.radius = DUST_SIZE
		mesh.height = DUST_SIZE * 1.6
		mesh.radial_segments = 6
		mesh.rings = 3
		mesh.material = _vertex_color_material(false)
		_dust_mesh = mesh
	return _dust_mesh


static func _spark_draw() -> Mesh:
	if _spark_mesh == null:
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * SPARK_SIZE
		mesh.material = _vertex_color_material(true)
		_spark_mesh = mesh
	return _spark_mesh


## Parçacık rengini (renk rampası) kullanan saydam malzeme; `glow` ışıktan bağımsız parlar. Derinlik sınaması yok:
## 2B bina çizimleri (derinlik yazan dikey levha) arsanın çoğunu örtüyor, toz ve kıvılcım onların önünde görünsün.
static func _vertex_color_material(glow: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.no_depth_test = true
	material.render_priority = 5
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	return material


static func _curve_texture(points: Array[Vector2], max_value: float) -> CurveTexture:
	var curve := Curve.new()
	curve.max_value = max_value
	for p in points:
		curve.add_point(p)
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture


## Belirip solan renk rampası.
static func _ramp(color: Color, alpha: float) -> GradientTexture1D:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.1, 0.6, 1.0])
	ramp.colors = PackedColorArray([Color(color, 0.0), Color(color, alpha), Color(color.darkened(0.05), alpha * 0.7),
			Color(color.darkened(0.1), 0.0)])
	var texture := GradientTexture1D.new()
	texture.gradient = ramp
	return texture


## `at`'ta (parent içinde) kaynak simgesi ve yazı yükselip söner (kameraya dönük; binaların önünde görünür).
static func float_gain(parent: Node3D, at: Vector3, icon: Texture2D, text: String, color: Color) -> void:
	var holder := Node3D.new()
	holder.position = at
	parent.add_child(holder)
	var sprite: Sprite3D = null
	if icon != null:
		sprite = Sprite3D.new()
		sprite.texture = icon
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.no_depth_test = true
		sprite.render_priority = 10
		sprite.pixel_size = GAIN_PIXEL
		sprite.offset = Vector2(-GAIN_ICON * 0.55, 0)
		holder.add_child(sprite)
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 11
	label.outline_render_priority = 10
	label.pixel_size = GAIN_PIXEL * 0.75
	label.font_size = GAIN_FONT
	label.outline_size = 14
	label.modulate = color
	label.outline_modulate = Color(0.16, 0.09, 0.03)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.offset = Vector2(GAIN_ICON * 0.1 if icon != null else 0.0, 0)
	holder.add_child(label)
	var fade := func(alpha: float) -> void:
		label.modulate.a = alpha
		label.outline_modulate.a = alpha
		if sprite != null:
			sprite.modulate.a = alpha
	var tween := holder.create_tween()
	tween.tween_property(holder, "position:y", at.y + GAIN_RISE, GAIN_TIME).set_trans(Tween.TRANS_QUAD) \
			.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_method(fade, 1.0, 0.0, GAIN_TIME * 0.45).set_delay(GAIN_TIME * 0.55)
	tween.tween_callback(holder.queue_free)
