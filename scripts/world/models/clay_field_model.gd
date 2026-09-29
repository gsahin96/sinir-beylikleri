extends FieldModel
## Kil Ocağı — 0 kızıl toprak lekeleri ve birkaç taş, 1 küçük kazı çukuru + kürek + kil kalıpları,
## 2 büyük çukur + el arabası + kalıp yığınları + kurutma rafı, 3 basamaklı büyük ocak + raflar + kulübe.


func _build_stage(stage: int, y: float) -> void:
	colors["plot"] = "#A8825E"
	var safe := _safe()
	match stage:
		0:
			for i in 3:
				_disc(_spot(i, y, 0.2, safe * 0.8), lerpf(0.3, 0.5, _rand(i, 5)), 0.03, "brick")
			for i in 3:
				_rock(_spot(10 + i, y, 0.3, safe), 0.18, i)
			_top = 0.2
		1:
			_pit(Vector3(-0.2, y, -0.1), 0.65, 1)
			_shovel(Vector3(0.6, y, 0.45))
			_blocks(Vector3(0.75, y, -0.35), 2)
			_top = 0.5
		2:
			_pit(Vector3(-0.35, y, -0.3), 0.85, 2)
			_blocks(Vector3(0.75, y, 0.25), 3)
			_blocks(Vector3(0.35, y, 0.8), 2)
			_barrow(Vector3(-0.35, y, 0.85))
			_rack(Vector3(0.95, y, -0.55))
			_top = 0.8
		3:
			_pit(Vector3(-0.3, y, -0.35), 1.0, 3)
			_hut(Vector3(0.85, y, -0.45), 0.7, 0.6, 0.55)
			_rack(Vector3(0.9, y, 0.4))
			_rack(Vector3(0.45, y, 0.85))
			_blocks(Vector3(-0.35, y, 0.95), 3)
			_barrow(Vector3(-1.0, y, 0.5))
			_top = 1.0


## Kazı çukuru: dışta kızıl kil halkası, içte koyu kil; `steps` basamak.
func _pit(center: Vector3, radius: float, steps: int) -> void:
	for i in steps + 1:
		var r := radius * (1.0 - 0.22 * i)
		var material := "brick" if i < steps else "clay_dark"
		_disc(center + Vector3(0, 0.02 * i, 0), r, 0.04, material, 8)
	# Kazıdan çıkan toprak yığınları.
	for i in 3:
		var a := TAU * (i + 0.3) / 3.0
		_dome(center + Vector3(cos(a), 0, sin(a)) * (radius + 0.15), 0.16, "brick")


func _shovel(ground: Vector3) -> void:
	var handle := _part(_model, Vector3(0.03, 0.5, 0.03), ground, _material("timber"))
	handle.rotation.z = 0.35
	_box(Vector3(0.12, 0.14, 0.02), ground + Vector3(0.05, -0.02, 0), "iron")


## Kil kalıbı yığını.
func _blocks(ground: Vector3, layers: int) -> void:
	for i in layers:
		_box(Vector3(0.4, 0.09, 0.28), ground + Vector3(0, i * 0.1, 0), "brick" if i % 2 == 0 else "clay_dark")


## El arabası.
func _barrow(ground: Vector3) -> void:
	_box(Vector3(0.35, 0.15, 0.25), ground + Vector3(0, 0.12, 0), "timber")
	_box(Vector3(0.3, 0.08, 0.2), ground + Vector3(0, 0.27, 0), "brick")
	_cylinder(ground + Vector3(0.2, 0, 0), 0.07, 0.04, "timber", 6)
	for sz: float in [-0.08, 0.08]:
		_box(Vector3(0.3, 0.03, 0.03), ground + Vector3(-0.3, 0.2, sz), "timber")


## Kurutma rafı: iki direk, iki kat raf, üstünde kalıplar.
func _rack(ground: Vector3) -> void:
	for sx: float in [-0.25, 0.25]:
		_box(Vector3(0.04, 0.5, 0.04), ground + Vector3(sx, 0, 0), "timber")
	for level: float in [0.18, 0.4]:
		_box(Vector3(0.55, 0.03, 0.22), ground + Vector3(0, level, 0), "timber")
		_box(Vector3(0.45, 0.05, 0.16), ground + Vector3(0, level + 0.03, 0), "brick")
