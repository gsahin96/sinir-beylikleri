class_name FieldModel
extends BuildingModel
## Kaynak alanı modellerinin ortak temeli (low-poly, düz renk): altıgen taban ve altıgen tıklama alanı,
## "Ad · seviye" etiketi, seviye 0'da da model (işlenmemiş arazi). Aşama visuals.json › params.stage
## (0 işlenmemiş, 1–3). Yerleşim her alanda farklı ama tohumlu (alan kimliğinden), her açılışta aynı.
## info'da ek olarak `hex_radius` (merkezden köşeye, metre) gelir.

## Modelin yerleşebileceği güvenli yarıçap (altıgenin iç çemberinin bu oranı).
const SAFE_RATIO := 0.85
## Tıklama alanı: tüm tabanı kaplayan alçak levha (zeminden bu kadar yüksek) + ortada modelin tam
## yüksekliğinde çekirdek (yarıçapın bu oranı). Tam yükseklikte tek prizma, öndeki alanın havadaki boş
## kısmıyla arkadaki alana yapılan tıklamayı yutuyordu.
const CLICK_LOW_HEIGHT := 0.35
const CLICK_CORE_RATIO := 0.6

var _radius := 2.0
var _seed := 0


func _init() -> void:
	ground_height = 0.25


func apply_visual(info: Dictionary) -> void:
	var radius := float(info.get("hex_radius", 2.0))
	_seed = int(str(info.get("id", "0")).hash() & 0xFFFF)
	if not is_equal_approx(radius, _radius):
		_radius = radius
		plot_size = _inner() * 1.6
		_rebuild_plot()
		_built_stage = -1
	super.apply_visual(info)


## Altıgenin iç çemberi (kenara uzaklık).
func _inner() -> float:
	return _radius * sqrt(3.0) / 2.0


## Modelin kullanabileceği yarıçap.
func _safe() -> float:
	return _inner() * SAFE_RATIO


func _builds_at_level_zero() -> bool:
	return true


func _plot_color(_level: int) -> Color:
	return _color("plot")


func _label_text(info: Dictionary, level: int, constructing: bool) -> String:
	var status := str(level)
	if constructing:
		status = "%d → %d" % [level, info.get("target_level", level + 1)]
	return "%s · %s" % [info.get("name", ""), status]


func _rebuild_plot() -> void:
	_plot.mesh = _hex_mesh(_radius, ground_height)
	_plot.position.y = ground_height / 2.0
	_shape.shape = BoxShape3D.new()


func _fit_shape(height: float) -> void:
	var low := minf(height, ground_height + CLICK_LOW_HEIGHT)
	_shape.shape = _hex_mesh(_radius, low).create_convex_shape()
	_shape.position.y = low / 2.0
	var core := _core_shape()
	core.shape = _hex_mesh(_radius * CLICK_CORE_RATIO, height).create_convex_shape()
	core.position.y = height / 2.0


## Tıklama çekirdeği: Body altında ikinci şekil (ilk çağrıda kurulur).
func _core_shape() -> CollisionShape3D:
	var body := _shape.get_parent()
	var core := body.get_node_or_null(^"CoreShape") as CollisionShape3D
	if core == null:
		core = CollisionShape3D.new()
		core.name = "CoreShape"
		body.add_child(core)
	return core


static func _hex_mesh(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	mesh.rings = 1
	return mesh


# --- Tohumlu yerleşim ---

## 0..1 arası tohumlu sayı (alan + i + tuz).
func _rand(i: int, salt: int) -> float:
	return SeededRandom.hash2(_seed, i, salt)


## Güvenli yarıçap içinde, `min_r`..`max_r` halkasında tohumlu bir nokta (y = `y`).
## `avoid` merkezli `avoid_r` yarıçaplı bölgeden kaçınır (birkaç deneme).
func _spot(i: int, y: float, min_r: float, max_r: float, avoid: Vector3 = Vector3(99, 0, 99),
		avoid_r: float = 0.0) -> Vector3:
	for attempt in 6:
		var a := _rand(i, 11 + attempt * 7) * TAU
		var r := lerpf(min_r, max_r, sqrt(_rand(i, 13 + attempt * 7)))
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		if Vector2(p.x - avoid.x, p.z - avoid.z).length() >= avoid_r:
			return p
	return Vector3(0, y, 0)


# --- Parçalar ---

## Low-poly ağaç: gövde + bir iki kat yaprak konisi. `scale` boyut çarpanı.
func _tree(ground: Vector3, scale: float, dark: bool = false) -> void:
	_cylinder(ground, 0.06 * scale, 0.35 * scale, "timber", 5)
	var leaf := "leaf_dark" if dark else "leaf"
	_cone(ground + Vector3(0, 0.25 * scale, 0), 0.38 * scale, 0.7 * scale, leaf, 6)
	_cone(ground + Vector3(0, 0.6 * scale, 0), 0.28 * scale, 0.55 * scale, leaf, 6)


## Kütük (kesilmiş ağaç).
func _stump(ground: Vector3) -> void:
	_cylinder(ground, 0.1, 0.14, "timber", 6)
	_cylinder(ground + Vector3(0, 0.14, 0), 0.08, 0.01, "hay", 6)


## Kaya (yassı, eğik kutu).
func _rock(ground: Vector3, size: float, i: int) -> void:
	var instance := _part(_model, Vector3(size, size * 0.6, size * 0.8), ground, _material("rock" if i % 2 == 0 else "rock_dark"))
	instance.rotation = Vector3(0.15 * (_rand(i, 51) - 0.5), _rand(i, 52) * TAU, 0.2 * (_rand(i, 53) - 0.5))


## Yassı disk (toprak, çukur, çayır lekesi).
func _disc(center: Vector3, radius: float, height: float, material: String, sides: int = 8) -> void:
	_cylinder(center, radius, height, material, sides)


## Küçük kulübe: badanalı gövde, kırma çatı, kapı.
func _hut(ground: Vector3, w: float, d: float, h: float) -> void:
	_box(Vector3(w, h, d), ground, "plaster")
	_timber_frame(w, d, ground.y, h, Vector3(ground.x, 0, ground.z))
	_door(ground + Vector3(0, 0, d / 2.0), w * 0.3, h * 0.75, Vector3.BACK)
	_roof(w + 0.25, d + 0.25, 0.35, ground.y + h, Vector3(ground.x, 0, ground.z))
