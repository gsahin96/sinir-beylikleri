extends BuildingModel
## Kiremithane — low-poly (stil denemesi) (en fazla seviye 5). Kil fırını:
## 1 küçük kubbeli fırın + tuğla yığınları, 2 fırın + kurutma sundurması, 3 iki fırın + yüksek baca + sundurma.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_kiln(Vector3(-0.3, y, -0.3), 0.9)
			_bricks(Vector3(0.9, y, 0.9), 2)
			_bricks(Vector3(0.2, y, 1.3), 1)
			_top = y + 1.4
		2:
			_kiln(Vector3(-0.7, y, -0.5), 1.0)
			_drying_shed(Vector3(0.9, y, -0.4))
			_bricks(Vector3(0.0, y, 1.2), 2)
			_bricks(Vector3(-1.2, y, 1.2), 2)
			_top = y + 1.6
		3:
			_kiln(Vector3(-0.9, y, -0.8), 0.9)
			_kiln(Vector3(0.2, y, -1.1), 0.75)
			_box(Vector3(0.45, 2.9, 0.45), Vector3(-0.3, y, 0.1), "brick")
			_box(Vector3(0.55, 0.12, 0.55), Vector3(-0.3, y + 2.9, 0.1), "stone_dark")
			_drying_shed(Vector3(1.2, y, 0.2))
			_bricks(Vector3(-1.2, y, 1.2), 3)
			_bricks(Vector3(0.1, y, 1.35), 2)
			_top = y + 3.1


## Kubbeli kil fırını: taş kaide, tuğla kubbe, önde ağız (kor).
func _kiln(ground: Vector3, radius: float) -> void:
	_cylinder(ground, radius + 0.1, 0.35, "stone_dark", 10)
	_dome(ground + Vector3(0, 0.35, 0), radius, "brick")
	_box(Vector3(0.4, 0.35, 0.1), ground + Vector3(0, 0.35, radius - 0.02), "ember")
	_box(Vector3(0.14, 0.3, 0.14), ground + Vector3(0, 0.35 + radius - 0.05, 0), "brick")


## Kurutma sundurması: direkler, çatı, altında raflar.
func _drying_shed(center: Vector3) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.08, 1.1, 0.08), center + Vector3(sx * 0.5, 0, sz * 0.6), "timber")
	for i in 3:
		_box(Vector3(1.0, 0.05, 1.2), center + Vector3(0, 0.25 + i * 0.3, 0), "timber")
		_box(Vector3(0.8, 0.07, 1.0), center + Vector3(0, 0.3 + i * 0.3, 0), "brick")
	_roof(1.4, 1.6, 0.4, center.y + 1.1, Vector3(center.x, 0, center.z))


## Tuğla/kiremit yığını.
func _bricks(ground: Vector3, layers: int) -> void:
	for i in layers:
		_box(Vector3(0.7, 0.14, 0.45), ground + Vector3(0, i * 0.15, 0), "brick" if i % 2 == 0 else "roof")
