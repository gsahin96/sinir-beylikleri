class_name HeroMotion
extends RefCounted
## Kahraman çizimlerinin "canlı resim" hareketi (Görkem'in isteği, 2026-12-13; §4.37 notu `docs/mimari/gorseller.md`).
## Sayılar visuals.json › hero_motion'da. İki yer kullanır: Bey sayfasındaki katmanlı çizim (HeroFigure: nefes, silah ve
## kalkan salınımı, tüy/pelerin dalgası) ve medeniyet seçim ekranının arka plan resmi (CivSelectScreen: kahraman
## bölgesinde nefes, bayrak/duman dalgası, titreyen ışıklar, süzülen kıvılcım ya da yaprak). Yalnızca görsel; Ayarlar ›
## Görüntü › Ortam efektleri kapalıysa durur (Ambience.is_enabled).

const SHADER := "res://assets/shaders/hero_motion.gdshader"
const MAX_WAVES := 6
const MAX_LIGHTS := 6
const ANCHORS := {"left": 0, "right": 1, "top": 2, "bottom": 3}
## Bey çiziminin tuvali (HeroFigure; katmanlar 600 × 900).
const CANVAS := Vector2(600, 900)
## Tuvalde dalga bölgelerinin sönme genişliği (px).
const FIGURE_WAVE_EDGE := 10.0
## Parçacık dokusunun boyu (px); `size` bu dokunun görünen çapına göre ölçeklenir.
const PARTICLE_TEXTURE := 32

static var _shader: Shader
static var _dot: Texture2D


static func enabled() -> bool:
	return Ambience.is_enabled()


## visuals.json › hero_motion › `part` (figure / picture) ayarları, medeniyetin `civs` girdisi `civ` anahtarında.
static func params(db: GameDb, part: String, civ: String) -> Dictionary:
	var section: Dictionary = db.visuals.hero_motion.get(part, {})
	var result := section.duplicate()
	result.erase("civs")
	result["civ"] = (section.get("civs", {}) as Dictionary).get(civ, {})
	return result


## Bey çiziminin bir katmanı için dalga malzemesi; o katmanda dalga yoksa null.
static func layer_material(db: GameDb, civ: String, layer: String) -> ShaderMaterial:
	var waves: Array = []
	for wave: Dictionary in params(db, "figure", civ)["civ"].get("waves", []):
		if str(wave.get("layer", "")) == layer:
			waves.append(wave)
	if waves.is_empty():
		return null
	var material := _material()
	var rects := PackedVector4Array()
	var settings := PackedVector4Array()
	for wave: Dictionary in waves.slice(0, MAX_WAVES):
		var r: Array = wave["rect"]
		rects.append(Vector4(float(r[0]) / CANVAS.x, float(r[1]) / CANVAS.y, float(r[2]) / CANVAS.x,
				float(r[3]) / CANVAS.y))
		var anchor := int(ANCHORS.get(str(wave.get("anchor", "top")), 2))
		# Bağlı kenar sol/sağsa dalga dikey (genlik y'de, dalga boyu x'te); üst/altsa yatay.
		var amplitude_axis := CANVAS.y if anchor <= 1 else CANVAS.x
		var length_axis := CANVAS.x if anchor <= 1 else CANVAS.y
		settings.append(Vector4(float(wave.get("amplitude", 3.0)) / amplitude_axis,
				float(wave.get("wavelength", 80.0)) / length_axis, float(wave.get("speed", 2.0)), anchor))
	_set_waves(material, rects, settings)
	material.set_shader_parameter("wave_edge", FIGURE_WAVE_EDGE / CANVAS.x)
	material.set_shader_parameter("aspect", CANVAS.x / CANVAS.y)
	return material


## Seçim ekranı resmi için malzeme (nefes, dalgalar, ışıklar); medeniyetin girdisi yoksa null.
static func picture_material(db: GameDb, civ: String) -> ShaderMaterial:
	var p := params(db, "picture", civ)
	var c: Dictionary = p["civ"]
	if c.is_empty():
		return null
	var material := _material()
	var hero: Array = c.get("hero", [0, 0, 0, 0])
	material.set_shader_parameter("breath_rect", Vector4(hero[0], hero[1], hero[2], hero[3]))
	material.set_shader_parameter("breath_feet", float(c.get("feet", hero[3])))
	material.set_shader_parameter("breath_amount", float(p.get("breath_amount", 0.0)))
	material.set_shader_parameter("breath_period", float(p.get("breath_period", 4.0)))
	material.set_shader_parameter("edge", float(p.get("edge", 0.02)))
	material.set_shader_parameter("wave_edge", float(p.get("edge", 0.02)) * 0.5)
	material.set_shader_parameter("flicker_speed", float(p.get("flicker_speed", 7.0)))
	var rects := PackedVector4Array()
	var settings := PackedVector4Array()
	for wave: Dictionary in (c.get("waves", []) as Array).slice(0, MAX_WAVES):
		var r: Array = wave["rect"]
		rects.append(Vector4(r[0], r[1], r[2], r[3]))
		settings.append(Vector4(float(wave.get("amplitude", 0.003)), float(wave.get("wavelength", 0.05)),
				float(wave.get("speed", 2.0)), int(ANCHORS.get(str(wave.get("anchor", "left")), 0))))
	_set_waves(material, rects, settings)
	var lights := PackedVector4Array()
	for light: Array in (c.get("lights", []) as Array).slice(0, MAX_LIGHTS):
		lights.append(Vector4(light[0], light[1], light[2], light[3]))
	var count := lights.size()
	lights.resize(MAX_LIGHTS)
	material.set_shader_parameter("lights", lights)
	material.set_shader_parameter("light_count", count)
	return material


## Seçim ekranında süzülen kıvılcım / toz / yaprak; `picture` resmin ekrandaki dikdörtgeni. Ayar yoksa null.
static func particles(db: GameDb, civ: String, picture: Rect2) -> CPUParticles2D:
	var p := params(db, "picture", civ)
	var base: Dictionary = p.get("particles", {})
	var own: Dictionary = (p["civ"] as Dictionary).get("particles", {})
	if base.is_empty() or own.is_empty():
		return null
	var area: Array = base.get("area", [0.0, 0.0, 1.0, 1.0])
	var rect := Rect2(picture.position + picture.size * Vector2(area[0], area[1]),
			picture.size * Vector2(float(area[2]) - float(area[0]), float(area[3]) - float(area[1])))
	var falling := str(own.get("direction", "up")) == "down"
	var speed := float(base.get("speed", 18.0))
	var size: Array = base.get("size", [2.0, 4.0])
	var lifetime := float(base.get("lifetime", 10.0))
	var parts := CPUParticles2D.new()
	parts.amount = int(base.get("amount", 24))
	parts.lifetime = lifetime
	parts.preprocess = lifetime
	parts.texture = _dot_texture()
	parts.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	parts.position = rect.get_center()
	parts.emission_rect_extents = rect.size / 2.0
	parts.direction = Vector2(0.35, 1.0) if falling else Vector2(0.25, -1.0)
	parts.spread = 30.0
	parts.gravity = Vector2(0, speed * 0.15) if falling else Vector2(0, -speed * 0.1)
	parts.initial_velocity_min = speed * 0.5
	parts.initial_velocity_max = speed * 1.2
	var scale := (2.0 if falling else 1.0) / (PARTICLE_TEXTURE * 0.5)
	parts.scale_amount_min = float(size[0]) * scale
	parts.scale_amount_max = float(size[1]) * scale
	if falling:
		parts.angular_velocity_min = -60.0
		parts.angular_velocity_max = 60.0
		parts.orbit_velocity_min = -0.01
		parts.orbit_velocity_max = 0.01
	parts.color = Color(str(own.get("color", "#FFC88A")))
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.15, Color(1, 1, 1, 0.9))
	fade.add_point(0.8, Color(1, 1, 1, 0.7))
	parts.color_ramp = fade
	return parts


static func _material() -> ShaderMaterial:
	if _shader == null:
		_shader = load(SHADER) as Shader
	var material := ShaderMaterial.new()
	material.shader = _shader
	return material


static func _set_waves(material: ShaderMaterial, rects: PackedVector4Array, settings: PackedVector4Array) -> void:
	var count := rects.size()
	rects.resize(MAX_WAVES)
	settings.resize(MAX_WAVES)
	material.set_shader_parameter("wave_rects", rects)
	material.set_shader_parameter("wave_params", settings)
	material.set_shader_parameter("wave_count", count)


## Yumuşak kenarlı yuvarlak parçacık dokusu.
static func _dot_texture() -> Texture2D:
	if _dot == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.35, Color(1, 1, 1, 0.85))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.width = PARTICLE_TEXTURE
		texture.height = PARTICLE_TEXTURE
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		_dot = texture
	return _dot
