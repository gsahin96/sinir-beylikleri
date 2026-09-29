extends BuildingModel
## Depo — low-poly (stil denemesi). Aşamalar: 1 önü açık ahşap sundurma + kütük/sandık,
## 2 büyük kapılı taş ambar + yığınlar, 3 uzun taş depo + ek bina + vinç direği + yığınlar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			# Sundurma: dört direk, arka duvar, kırma çatı; altında sandıklar.
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.1, 1.3, 0.1), Vector3(sx * 1.2, y, -0.4 + sz * 0.8), "timber")
			_box(Vector3(2.5, 1.3, 0.1), Vector3(0, y, -1.2), "timber")
			_roof(2.9, 2.1, 0.55, y + 1.3, Vector3(0, 0, -0.4))
			_crates([Vector3(-0.6, y, -0.6), Vector3(0.1, y, -0.7), Vector3(-0.25, y + 0.32, -0.65)], 0.4, "timber")
			_log_pile(Vector3(0.2, y, 1.2), 1.6, 2)
			_crates([Vector3(-1.3, y, 1.1), Vector3(-1.3, y, 1.55)], 0.35, "iron")
			_top = y + 1.3 + 0.55
		2:
			_box(Vector3(3.0, 1.55, 2.2), Vector3(0, y, -0.5), "stone")
			_arch(Vector3(0, y, 0.6), 1.0, 1.3, Vector3.BACK)
			_window(Vector3(1.5, y + 1.25, -0.5), Vector3.RIGHT, 0.3, 0.3)
			_roof(3.4, 2.6, 0.8, y + 1.55, Vector3(0, 0, -0.5))
			_log_pile(Vector3(-0.7, y, 1.25), 1.4, 2)
			_crates([Vector3(0.9, y, 1.1), Vector3(1.35, y, 1.1), Vector3(1.1, y + 0.32, 1.1)], 0.4, "timber")
			_crates([Vector3(1.4, y, 1.6)], 0.35, "brick")
			_top = y + 1.55 + 0.8
		3:
			_box(Vector3(3.5, 1.7, 2.0), Vector3(0, y, -0.8), "stone")
			for x: float in [-1.0, 1.0]:
				_arch(Vector3(x, y, 0.2), 0.9, 1.35, Vector3.BACK)
			_box(Vector3(3.6, 0.12, 2.1), Vector3(0, y + 1.7, -0.8), "timber")
			_roof(3.9, 2.4, 0.85, y + 1.82, Vector3(0, 0, -0.8))
			# Ek bina (yan).
			_box(Vector3(1.0, 1.2, 1.3), Vector3(1.25, y, 0.85), "plaster")
			_timber_frame(1.0, 1.3, y, 1.2, Vector3(1.25, 0, 0.85))
			_door(Vector3(1.25, y, 1.5), 0.45, 0.85, Vector3.BACK)
			_roof(1.3, 1.6, 0.5, y + 1.2, Vector3(1.25, 0, 0.85))
			# Vinç direği ve kol.
			_box(Vector3(0.12, 2.6, 0.12), Vector3(-1.55, y, 0.6), "timber")
			_box(Vector3(1.2, 0.1, 0.1), Vector3(-1.05, y + 2.45, 0.6), "timber")
			_box(Vector3(0.02, 0.9, 0.02), Vector3(-0.5, y + 1.55, 0.6), "door")
			_crates([Vector3(-0.5, y, 0.6)], 0.4, "timber")
			_log_pile(Vector3(-0.3, y, 1.4), 1.5, 3)
			_crates([Vector3(-1.5, y, 1.45), Vector3(-1.1, y, 1.5)], 0.35, "iron")
			_top = y + 1.82 + 0.85
