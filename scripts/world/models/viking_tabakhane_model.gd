extends "res://scripts/world/models/viking_model.gd"
## Sútarahús (Viking Tabakhanesi; 2026-12-16). Aşamalar: 1 çimen damlı açık sundurma, deri çerçeveleri, tekneler;
## 2 çimen damlı tahta atölye, önünde tekneler ve çerçeveler, odun istifi; 3 padavra damlı büyük atölye, yanında
## kurutma iskelesi (gerili deriler), tekne sırası, çuval ve fıçılar, fener direği.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.8, y, -0.9)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.1, 0.95, 0.1), c + Vector3(sx * 0.75, 0, sz * 0.55), "wood_dark")
			_v_roof(1.7, 1.3, 0.75, y + 0.95, Vector3(c.x, 0, c.z), false, "turf")
			_tub(c + Vector3(-0.35, 0, 0), 0.26, 0.32)
			_tub(c + Vector3(0.35, 0, 0.1), 0.26, 0.32)
			_hide_frame(Vector3(1.0, y, 0.3))
			_hide_frame(Vector3(1.0, y, -0.85))
			_woodpile(Vector3(-0.9, y, 1.1), 0.7)
			_top = y + 1.75
		2:
			var c := Vector3(-0.6, y, -1.0)
			var top := _hall(c, 2.2, 1.4, 1.05, false, "turf", 0.95, 0.2)
			_v_door(c + Vector3(0.3, 0.2, 0.7), 0.55, 0.85, Vector3.BACK)
			_window(c + Vector3(-0.55, 1.0, 0.7), Vector3.BACK)
			_window(c + Vector3(1.1, 1.0, 0.0), Vector3.RIGHT)
			for x: float in [-1.1, -0.4]:
				_tub(Vector3(x, y, 0.8), 0.26, 0.32)
			_hide_frame(Vector3(1.2, y, 0.0))
			_hide_frame(Vector3(1.2, y, 1.0))
			_woodpile(Vector3(0.35, y, 1.45), 0.7)
			_top = top
		3:
			var c := Vector3(-0.5, y, -1.05)
			var top := _hall(c, 2.6, 1.5, 1.15, false, "shingle", 1.1, 0.3)
			_v_door(c + Vector3(-0.4, 0.3, 0.75), 0.6, 0.9, Vector3.BACK)
			_window(c + Vector3(0.6, 1.2, 0.75), Vector3.BACK)
			_window(c + Vector3(1.3, 1.2, 0.0), Vector3.RIGHT)
			_wall_lamp(c + Vector3(0.15, 0.95, 0.76), Vector3.BACK)
			# Kurutma iskelesi: iki direk, kiriş, sarkan deriler.
			for z: float in [-0.7, 1.4]:
				_box(Vector3(0.1, 1.3, 0.1), Vector3(1.45, y, z), "wood_dark")
			_box(Vector3(0.08, 0.08, 2.2), Vector3(1.45, y + 1.25, 0.35), "wood_dark")
			for z: float in [-0.35, 0.35, 1.05]:
				_box(Vector3(0.03, 0.7, 0.5), Vector3(1.47, y + 0.5, z), "hide")
			for x: float in [-1.35, -0.7, -0.05]:
				_tub(Vector3(x, y, 0.85), 0.26, 0.32)
			_goods(Vector3(-1.2, y, 1.45))
			_torch(Vector3(0.6, y, 1.6), 0.9)
			_top = top
