extends FieldModel
## Demir Madeni — 0 kayalık, 1 kaya tepesinde ahşap çerçeveli maden ağzı,
## 2 daha büyük tepe + raylar + maden arabası + cevher yığını, 3 büyük tepe + iki ağız + raylar + iki araba + kulübe.


func _build_stage(stage: int, y: float) -> void:
	colors["plot"] = "#8E9486"
	var safe := _safe()
	match stage:
		0:
			_hill(Vector3(-0.2, y, -0.3), 0.7, 0.45)
			for i in 5:
				_rock(_spot(i, y, 0.4, safe), lerpf(0.18, 0.32, _rand(i, 7)), i)
			_top = 0.5
		1:
			_hill(Vector3(-0.3, y, -0.45), 1.0, 0.75)
			_entrance(Vector3(-0.3, y, 0.35))
			for i in 3:
				_rock(_spot(i, y, 0.9, safe), 0.2, i)
			_ore(Vector3(0.7, y, 0.6))
			_top = 0.8
		2:
			_hill(Vector3(-0.35, y, -0.5), 1.15, 0.95)
			_entrance(Vector3(-0.35, y, 0.45))
			_rails(Vector3(-0.35, y, 0.6), Vector3(0.7, y, 1.05))
			_ore_cart(Vector3(0.3, y, 0.85))
			_ore(Vector3(1.0, y, 0.2))
			_ore(Vector3(0.9, y, -0.35))
			_top = 1.0
		3:
			_hill(Vector3(-0.3, y, -0.55), 1.3, 1.15)
			_entrance(Vector3(-0.75, y, 0.3))
			_entrance(Vector3(0.45, y, 0.25))
			_rails(Vector3(-0.75, y, 0.45), Vector3(-0.2, y, 1.2))
			_rails(Vector3(0.45, y, 0.4), Vector3(0.95, y, 0.95))
			_ore_cart(Vector3(-0.45, y, 0.9))
			_ore_cart(Vector3(0.75, y, 0.75))
			_hut(Vector3(1.05, y, -0.35), 0.55, 0.5, 0.5)
			_ore(Vector3(0.1, y, 1.1))
			_top = 1.2


## Kaya tepesi: yassı kubbe + çevresinde kaya parçaları.
func _hill(center: Vector3, radius: float, height: float) -> void:
	_mound(center, radius, height, "rock")
	for i in 4:
		var a := TAU * (i + _rand(i, 71)) / 4.0
		_rock(center + Vector3(cos(a), 0, sin(a)) * radius * 0.75, radius * 0.35, i + 3)


## Maden ağzı: koyu açıklık, ahşap çerçeve (iki direk + başlık).
func _entrance(ground: Vector3) -> void:
	_box(Vector3(0.45, 0.45, 0.2), ground + Vector3(0, 0, -0.12), "glass")
	for sx: float in [-0.25, 0.25]:
		_box(Vector3(0.07, 0.5, 0.07), ground + Vector3(sx, 0, 0), "timber")
	_box(Vector3(0.62, 0.08, 0.1), ground + Vector3(0, 0.5, 0), "timber")


## İki raylı hat (düz), traversler.
func _rails(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	var dir := (to - from).normalized()
	var yaw := atan2(-dir.z, dir.x)
	var side := Vector3(-dir.z, 0, dir.x) * 0.1
	for s: float in [-1.0, 1.0]:
		var rail := _part(_model, Vector3(length, 0.03, 0.03), (from + to) / 2.0 + side * s, _material("iron"))
		rail.rotation.y = yaw
	var count := maxi(2, floori(length / 0.2))
	for i in count:
		var sleeper := _part(_model, Vector3(0.05, 0.02, 0.3), from.lerp(to, (i + 0.5) / count), _material("timber"))
		sleeper.rotation.y = yaw


## Maden arabası: kasa + cevher + tekerlekler.
func _ore_cart(ground: Vector3) -> void:
	_box(Vector3(0.32, 0.18, 0.22), ground + Vector3(0, 0.07, 0), "timber")
	_box(Vector3(0.26, 0.08, 0.16), ground + Vector3(0, 0.25, 0), "iron")
	for sx: float in [-0.1, 0.1]:
		for sz: float in [-0.12, 0.12]:
			_box(Vector3(0.07, 0.07, 0.03), ground + Vector3(sx, 0, sz), "rock_dark")


## Cevher yığını.
func _ore(ground: Vector3) -> void:
	_box(Vector3(0.4, 0.12, 0.35), ground, "iron")
	_box(Vector3(0.25, 0.1, 0.22), ground + Vector3(0, 0.12, 0), "iron")
	_box(Vector3(0.12, 0.06, 0.1), ground + Vector3(0, 0.22, 0), "rock_dark")
