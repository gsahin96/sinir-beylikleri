extends BuildingModel
## Değirmen — low-poly (stil denemesi). Taş yel değirmeni, kanatlar yavaşça döner (en fazla seviye 5):
## 1 alçak kule + küçük kanatlar, 2 yüksek kule + büyük kanatlar + çuvallar, 3 + un ambarı ve çuval yığını.


func _build_stage(stage: int, y: float) -> void:
	var radius := 0.75 if stage == 1 else 0.85
	var h := 1.8 if stage == 1 else 2.5
	var tower := Vector3(-0.3 if stage == 3 else 0.0, y, -0.2)
	_cylinder(tower, radius + 0.1, 0.25, "stone_dark", 10)
	_cylinder(tower + Vector3(0, 0.25, 0), radius, h, "plaster", 10)
	_door(tower + Vector3(0, 0.25, radius - 0.02), 0.4, 0.8, Vector3.BACK)
	_window(tower + Vector3(radius - 0.02, 0.25 + h * 0.7, 0), Vector3.RIGHT, 0.2, 0.26)
	var cap_y := 0.25 + h
	_cone(tower + Vector3(0, cap_y, 0), radius + 0.15, 0.8, "roof", 10)
	_sails(tower + Vector3(0, cap_y - 0.05, radius + 0.25), 1.1 if stage == 1 else 1.45)
	_top = y + cap_y + (1.2 if stage == 1 else 1.5)
	if stage >= 2:
		_crates([Vector3(1.1, y, 0.9), Vector3(1.45, y, 1.0), Vector3(1.25, y + 0.25, 0.95)], 0.32, "hay")
	if stage == 3:
		_box(Vector3(1.2, 1.1, 1.3), Vector3(1.2, y, -0.6), "stone")
		_door(Vector3(1.2, y, 0.05), 0.45, 0.8, Vector3.BACK)
		_roof(1.5, 1.6, 0.5, y + 1.1, Vector3(1.2, 0, -0.6))
		_crates([Vector3(-1.3, y, 1.2), Vector3(-0.95, y, 1.3), Vector3(-1.15, y + 0.25, 1.25)], 0.32, "hay")
