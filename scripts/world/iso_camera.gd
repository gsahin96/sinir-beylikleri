class_name IsoCamera
extends Camera3D
## Ortografik izometrik kamera (X −30°, Y 45°). Bir zemin noktasına (target) bakar.
##   Sürükleme (sol/sağ/orta tuş): zemin imleçle birlikte kayar.
##   Tekerlek / touchpad kıstırma: imlecin altındaki noktaya doğru yakınlaştırır.
##   Sol tuşla sürüklemeden tıklama: `clicked` sinyali (seçim için).
## Olaylar _unhandled_input'ta işlenir; arayüz panelleri üzerindeki tıklamalar dünyaya geçmez.

signal clicked(screen_position: Vector2)

@export var pitch_degrees: float = -30.0
@export var yaw_degrees: float = 45.0
## Hedeften uzaklık; ortografikte görüntüyü etkilemez, yalnızca kırpma düzlemleri için.
@export var distance: float = 80.0
@export var zoom_default: float = 30.0
@export var zoom_min: float = 10.0
@export var zoom_max: float = 60.0
## Tekerleğin her adımında boyut bu oranla çarpılır/bölünür.
@export var zoom_step: float = 1.12
## Hedefin gezebileceği alan (x, z). Görünüm bu alanın dışına kaydırılamaz.
@export var pan_bounds: Rect2 = Rect2(-24, -19, 48, 38)
## Bu kadar pikselden az hareket tıklama sayılır.
@export var drag_threshold_px: float = 6.0

var target: Vector3 = Vector3.ZERO

var _drag_button: int = -1
var _dragging: bool = false
var _press_position: Vector2
var _last_position: Vector2
var _ground := Plane(Vector3.UP, 0.0)


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	size = zoom_default
	near = 0.1
	far = distance * 2.0 + 100.0
	_apply_transform()


## Kamerayı bir zemin noktasına ortalar.
func focus_on(point: Vector3) -> void:
	target = point
	_clamp_target()
	_apply_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion:
		_on_mouse_motion(event)
	elif event is InputEventMagnifyGesture:
		var magnify := event as InputEventMagnifyGesture
		_zoom_at(1.0 / magnify.factor, magnify.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventPanGesture:
		var pan := event as InputEventPanGesture
		_pan_screen(pan.position, pan.position - pan.delta * 8.0)
		get_viewport().set_input_as_handled()


func _on_mouse_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				_zoom_at(1.0 / zoom_step, event.position)
				get_viewport().set_input_as_handled()
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				_zoom_at(zoom_step, event.position)
				get_viewport().set_input_as_handled()
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			if event.pressed:
				# Dünyaya tıklanınca yazı alanları odağı bıraksın (kısayol tuşları tekrar çalışsın).
				get_viewport().gui_release_focus()
				if _drag_button == -1:
					_drag_button = event.button_index
					_dragging = false
					_press_position = event.position
					_last_position = event.position
			elif event.button_index == _drag_button:
				if not _dragging and _drag_button == MOUSE_BUTTON_LEFT:
					clicked.emit(event.position)
				_drag_button = -1
				_dragging = false
			get_viewport().set_input_as_handled()


func _on_mouse_motion(event: InputEventMouseMotion) -> void:
	if _drag_button == -1:
		return
	if not _dragging and event.position.distance_to(_press_position) >= drag_threshold_px:
		_dragging = true
	if _dragging:
		_pan_screen(_last_position, event.position)
		_last_position = event.position
		get_viewport().set_input_as_handled()


## Zemini `from` ekran noktasından `to` noktasına taşır (tutup sürükleme hissi).
func _pan_screen(from: Vector2, to: Vector2) -> void:
	var a: Variant = ground_point(from)
	var b: Variant = ground_point(to)
	if a == null or b == null:
		return
	target += (a as Vector3) - (b as Vector3)
	_clamp_target()
	_apply_transform()


## Boyutu `factor` ile çarpar; imlecin altındaki zemin noktası yerinde kalır.
func _zoom_at(factor: float, screen_position: Vector2) -> void:
	var before: Variant = ground_point(screen_position)
	size = clampf(size * factor, zoom_min, zoom_max)
	var after: Variant = ground_point(screen_position)
	if before != null and after != null:
		target += (before as Vector3) - (after as Vector3)
	_clamp_target()
	_apply_transform()


## Ekran noktasının zemin düzlemindeki (y = 0) karşılığı; yoksa null.
func ground_point(screen_position: Vector2) -> Variant:
	return _ground.intersects_ray(project_ray_origin(screen_position), project_ray_normal(screen_position))


func _clamp_target() -> void:
	target.x = clampf(target.x, pan_bounds.position.x, pan_bounds.end.x)
	target.z = clampf(target.z, pan_bounds.position.y, pan_bounds.end.y)


func _apply_transform() -> void:
	var rig := Basis.from_euler(Vector3(deg_to_rad(pitch_degrees), deg_to_rad(yaw_degrees), 0.0))
	global_transform = Transform3D(rig, target + rig.z * distance)
