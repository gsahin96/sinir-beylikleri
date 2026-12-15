class_name FxLayer
extends CanvasLayer
## Arayüz efektleri katmanı (yalnızca görsel; Görkem'in isteği, 2026-12-14 "olaylar canlansın"). Arayüzün üstünde,
## fareyi engellemez. Oyun durumuna dokunmaz, yalnızca EventBus'ı dinler.
##
## Görev ödülü (EventBus.resources_gained): her kaynak için birkaç simge fareden (tıklanan "Ödülü al" düğmesi)
## dört yana saçılır, bir an asılı kalır, eğri bir yolla üst çubuktaki kaynak kutusuna uçar; her varışta kutu payını
## ekler ve zıplar (ResourceDisplay.hold / arrive). Tıklanan yerden "+1.200" yazısı yükselir.
##
## Tehlike: köylerinden birine eşkıya, rakip ya da oyuncu ordusu yürürken 3B görünümün kenarlarında kızıl bir hale
## yavaşça atar (arayüzün altında, yazılar okunur kalır). Savunma savaşı sonuçlanınca (EventBus.defense_fought)
## kamera sarsılır, ekran yenilgide kızıl, zaferde altın bir an parlar.

## Arayüzün (UI katmanı 1) üstünde.
const LAYER := 20
## Uçan simgenin boyu (piksel).
const ICON_SIZE := 44
## Bir kaynağın simge sayısı: her UNITS_PER_ICON birime bir, MIN_ICONS..MAX_ICONS arası.
const UNITS_PER_ICON := 120.0
const MIN_ICONS := 5
const MAX_ICONS := 12
## Saçılma: tıklanan yerden bu uzaklık aralığına (piksel), bu sürede (sn).
const BURST_RADIUS := Vector2(60.0, 150.0)
const BURST_TIME := 0.34
## Saçıldıktan sonra asılı kalma süresi aralığı (sn).
const HOVER_TIME := Vector2(0.05, 0.25)
## Kutuya uçuş süresi aralığı (sn) ve yolun yana kavislenmesi (piksel).
const FLY_TIME := Vector2(0.55, 0.9)
const ARC := Vector2(60.0, 200.0)
## Simgelerin ardışık çıkış arası (sn).
const STAGGER := 0.035
## Uçarken simge bu ölçeğe küçülür.
const END_SCALE := 0.55
## Yükselen yazı: yükselme (piksel) ve süre (sn).
const FLOAT_RISE := 70.0
const FLOAT_TIME := 1.3
## Nüfus: birim başına simge sayısı ve binanın yere oturmasını (EventFx.SETTLE_TIME) bekleme.
const POPULATION_ICONS_PER_UNIT := 4.0
const POPULATION_DELAY := 0.55
## Aynı anda uçan nüfus simgesi sınırı (birçok alan birden biterse sayı doğrudan artar, ekran dolmaz).
const POPULATION_MAX_IN_FLIGHT := 12
## Tehlike halesi: en koyu kenar saydamlığı, atış süresi (sn), renk.
const DANGER_ALPHA := Vector2(0.3, 0.55)
const DANGER_PERIOD := 1.6
const DANGER_COLOR := Color(0.75, 0.05, 0.02)
## Savaş: sarsıntı süresi (sn) ve genliği (kameranın görüş genişliğine oranı), parlama süresi ve renkleri.
const SHAKE_TIME := 0.55
const SHAKE_AMOUNT := 0.012
const FLASH_TIME := 0.7
const FLASH_LOSS := Color(0.8, 0.05, 0.02, 0.38)
const FLASH_WIN := Color(1.0, 0.82, 0.3, 0.22)
## Halenin gölgelendiricisi: ortası saydam, kenarlara doğru koyulaşır.
const VIGNETTE_SHADER := """
shader_type canvas_item;
uniform vec4 tint : source_color;
uniform float strength = 0.0;
void fragment() {
	vec2 d = abs(UV - vec2(0.5)) * 2.0;
	float edge = smoothstep(0.5, 1.0, max(d.x, d.y) * 0.65 + length(d) * 0.35);
	COLOR = vec4(tint.rgb, tint.a * edge * strength);
}
"""

var _root := Control.new()
var _rng := RandomNumberGenerator.new()
## Arayüzün altında (3B görünümün üstünde) hale ve parlama.
var _under := CanvasLayer.new()
var _vignette := ColorRect.new()
var _flash := ColorRect.new()
var _danger := false
var _danger_time := 0.0
var _flash_tween: Tween
var _population_in_flight := 0


func _ready() -> void:
	layer = LAYER
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_rng.randomize()
	_under.layer = 0
	add_child(_under)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = VIGNETTE_SHADER
	material.set_shader_parameter("tint", DANGER_COLOR)
	for rect: ColorRect in [_vignette, _flash]:
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.hide()
		_under.add_child(rect)
	_vignette.material = material
	EventBus.resources_gained.connect(_on_resources_gained)
	EventBus.simulation_advanced.connect(func(now: float) -> void: _check_danger(now))
	EventBus.raid_changed.connect(func() -> void: _check_danger(GameClock.now()))
	EventBus.state_loaded.connect(func() -> void: _check_danger(GameClock.now()))
	EventBus.defense_fought.connect(_on_defense_fought)
	EventBus.population_gained.connect(_on_population_gained)


## Köylerinden birine ordu yürüyor mu (BaskınŞeridi'yle aynı kaynaklar).
func _check_danger(now: float) -> void:
	var danger := false
	if GameState.is_running():
		var s := GameState.data
		danger = Raids.warning_active(GameState.db, s, now) or not Rivals.armies_against(s).is_empty()
		if not danger:
			for attack in Pvp.incoming(s):
				if float(attack["end_time"]) > now:
					danger = true
					break
	if danger == _danger:
		return
	_danger = danger
	_danger_time = 0.0
	_vignette.visible = danger


func _process(delta: float) -> void:
	if not _danger:
		return
	_danger_time += delta
	var wave := 0.5 - 0.5 * cos(_danger_time * TAU / DANGER_PERIOD)
	(_vignette.material as ShaderMaterial).set_shader_parameter("strength",
			lerpf(DANGER_ALPHA.x, DANGER_ALPHA.y, wave))


func _on_defense_fought(won: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var amount := SHAKE_AMOUNT * (camera.size if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else 20.0)
		var jolt := func(t: float) -> void:
			camera.h_offset = _rng.randf_range(-1.0, 1.0) * amount * (1.0 - t)
			camera.v_offset = _rng.randf_range(-1.0, 1.0) * amount * (1.0 - t)
		var shake := camera.create_tween()
		shake.tween_method(jolt, 0.0, 1.0, SHAKE_TIME)
		shake.tween_method(jolt, 1.0, 1.0, 0.0)   # son karede ortaya döner
	if _flash_tween != null:
		_flash_tween.kill()
	var color := FLASH_WIN if won else FLASH_LOSS
	_flash.color = color
	_flash.show()
	_flash_tween = _flash.create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, FLASH_TIME).set_trans(Tween.TRANS_QUAD) \
			.set_ease(Tween.EASE_OUT)
	_flash_tween.tween_callback(_flash.hide)


func _on_resources_gained(gained: Dictionary) -> void:
	if not GameState.is_running():
		return
	var origin := _root.get_global_mouse_position()
	if not _root.get_global_rect().has_point(origin):
		origin = _root.get_global_rect().get_center()
	var displays := {}
	for node in get_tree().get_nodes_in_group(ResourceDisplay.GROUP):
		var display := node as ResourceDisplay
		if display != null and display.is_visible_in_tree():
			displays[display.resource_id] = display
	var lane := 0
	var total := 0.0
	for res_id: String in gained:
		var amount := float(gained[res_id])
		var display: ResourceDisplay = displays.get(res_id)
		if amount < 1.0 or display == null:
			continue
		total = maxf(total, amount)
		var count := clampi(roundi(amount / UNITS_PER_ICON), MIN_ICONS, MAX_ICONS)
		display.hold(count)
		var texture := Icons.texture(GameState.db, res_id, ICON_SIZE * 2)
		for i in count:
			_launch(texture, GameState.db.resources[res_id].color, origin, display, amount / count,
					(i * gained.size() + lane) * STAGGER)
		lane += 1
	if total > 0.0:
		float_text(origin, "+" + UiText.number(total), Color(1.0, 0.92, 0.55))


## Nüfus arttı (ekranda biten inşaat): bina yere oturunca üstünden nüfus simgeleri saçılıp Nüfus yazısına uçar.
func _on_population_gained(amount: float, world_position: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	var top := get_tree().get_first_node_in_group(&"population_display")
	if amount <= 0.0 or camera == null or top == null or not (top as Control).is_visible_in_tree() \
			or camera.is_position_behind(world_position):
		return
	var pixel := camera.unproject_position(world_position)
	var origin := get_viewport().get_final_transform().affine_inverse() * pixel
	if not _root.get_global_rect().has_point(origin):
		return
	var count := clampi(roundi(amount * POPULATION_ICONS_PER_UNIT), MIN_ICONS - 1, MAX_ICONS - 4)
	if _population_in_flight + count > POPULATION_MAX_IN_FLIGHT:
		return
	_population_in_flight += count
	get_tree().create_timer(POPULATION_DELAY + 2.5).timeout.connect(func() -> void:
		_population_in_flight = maxi(0, _population_in_flight - count))
	top.call("population_hold", count, amount)
	var texture := Icons.texture(GameState.db, "population", ICON_SIZE * 2)
	for i in count:
		_launch(texture, Color(0.9, 0.85, 0.7), origin, top, amount / count, POPULATION_DELAY + i * STAGGER * 1.5)
	var label_at := origin
	get_tree().create_timer(POPULATION_DELAY).timeout.connect(func() -> void:
		float_text(label_at, "+" + UiText.number(amount) + " nüfus", Color(0.95, 0.92, 0.8)))


## Tek simgenin yolculuğu: saçıl, asılı kal, kutuya uç, var. `display` hedef: icon_center() ve arrive(part) verir
## (ResourceDisplay ya da üst çubuğun nüfusu).
func _launch(texture: Texture2D, fallback: Color, origin: Vector2, display: Control, part: float,
		delay: float) -> void:
	var icon: Control
	if texture != null:
		var rect := TextureRect.new()
		rect.texture = texture
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon = rect
	else:
		var swatch := ColorRect.new()
		swatch.color = fallback
		icon = swatch
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.pivot_offset = icon.size / 2.0
	icon.position = origin - icon.pivot_offset
	icon.scale = Vector2.ZERO
	_root.add_child(icon)
	var burst := origin + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(BURST_RADIUS.x, BURST_RADIUS.y)
	var arc := _rng.randf_range(ARC.x, ARC.y) * (1.0 if _rng.randf() < 0.5 else -1.0)
	var spin := _rng.randf_range(-0.7, 0.7)
	var tween := icon.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(icon, "position", burst - icon.pivot_offset, BURST_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(icon, "scale", Vector2.ONE * 1.15, BURST_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(icon, "rotation", spin, BURST_TIME)
	tween.tween_interval(_rng.randf_range(HOVER_TIME.x, HOVER_TIME.y))
	tween.tween_method(func(t: float) -> void: _fly(icon, burst, display, arc, spin, t), 0.0, 1.0,
			_rng.randf_range(FLY_TIME.x, FLY_TIME.y)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		if is_instance_valid(display):
			display.call("arrive", part)
		icon.queue_free())


## Uçuşun bir anı: tıklanan yerin çevresinden kutuya yana kavisli (ikinci derece Bézier) yol; hedef her karede
## yeniden okunur (pencere boyutu değişse de doğru yere iner).
func _fly(icon: Control, start: Vector2, display: Control, arc: float, spin: float, t: float) -> void:
	if not is_instance_valid(display):
		return
	var target: Vector2 = display.call("icon_center")
	var middle := (start + target) / 2.0 + (target - start).orthogonal().normalized() * arc
	var point := start.lerp(middle, t).lerp(middle.lerp(target, t), t)
	icon.position = point - icon.pivot_offset
	icon.scale = Vector2.ONE * lerpf(1.15, END_SCALE, t)
	icon.rotation = lerpf(spin, 0.0, t)


## Verilen ekran noktasından yükselip sönen yazı (ör. "+1.200").
func float_text(at: Vector2, text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.18, 0.1, 0.04))
	label.add_theme_constant_override("outline_size", 8)
	_root.add_child(label)
	label.position = at - label.get_combined_minimum_size() / 2.0 - Vector2(0.0, 30.0)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - FLOAT_RISE, FLOAT_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, FLOAT_TIME * 0.5).set_delay(FLOAT_TIME * 0.5)
	tween.tween_callback(label.queue_free)
