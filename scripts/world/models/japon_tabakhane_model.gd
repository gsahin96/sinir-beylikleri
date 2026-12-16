extends "res://scripts/world/models/japan_model.gd"
## Kawaya (Japon Tabakhanesi; 2026-12-16). Aşamalar: 1 kiremit damlı açık sundurma, deri çerçeveleri, küvetler;
## 2 tahta atölye (beşik dam), noren'li kapı, küvetler ve çerçeveler; 3 sıvalı atölye (irimoya), engawa, sıra sıra
## kurutma çerçeveleri, küvetler, deri balyaları, taş fener.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_jshed(Vector3(-0.7, y, -0.8), 1.7, 1.2, 1.0, false, 0.45)
			_tub(Vector3(-1.05, y, -0.8), 0.26, 0.34)
			_tub(Vector3(-0.35, y, -0.7), 0.26, 0.34)
			_hide_frame(Vector3(1.0, y, 0.3))
			_hide_frame(Vector3(1.0, y, -0.85))
			_bales(Vector3(-0.8, y, 1.0), 2, 0.12)
			_top = y + 1.6
		2:
			var c := Vector3(-0.6, y, -1.0)
			_box(Vector3(2.3, 0.1, 1.4), c, "stone")
			_walls(c + Vector3(0, 0.1, 0), 2.2, 1.3, 1.2, "wood", [-0.5, 0.5], [0.0])
			_kirizuma(2.6, 1.75, 0.7, y + 1.3, Vector3(c.x, 0, c.z))
			_jdoor(c + Vector3(0.3, 0.1, 0.65), 0.6, 0.95, Vector3.BACK)
			_noren(c + Vector3(0.3, 1.1, 0.65), Vector3.BACK, 0.6, 0.28)
			_window(c + Vector3(1.1, 1.05, 0.0), Vector3.RIGHT, 0.28, 0.24)
			for x: float in [-1.15, -0.45]:
				_tub(Vector3(x, y, 0.8), 0.26, 0.34)
			_hide_frame(Vector3(1.2, y, 0.0))
			_hide_frame(Vector3(1.2, y, 1.0))
			_top = y + 2.05
		3:
			var c := Vector3(-0.55, y, -1.1)
			_box(Vector3(2.7, 0.15, 1.5), c, "stone")
			var g := c + Vector3(0, 0.15, 0)
			_walls(g, 2.4, 1.2, 1.3, "plaster", [-0.6, 0.0, 0.6], [0.0])
			_engawa(g, 2.4, 1.2, 0.12, 0.3)
			_shoji(g + Vector3(-0.5, 1.05, 0.6), Vector3.BACK, 0.5, 0.75)
			_jdoor(g + Vector3(0.45, 0.12, 0.6), 0.55, 0.95, Vector3.BACK)
			_noren(g + Vector3(0.45, 1.1, 0.6), Vector3.BACK, 0.55, 0.28)
			_window(g + Vector3(1.2, 1.1, 0.0), Vector3.RIGHT, 0.3, 0.26)
			_irimoya(2.95, 1.85, 0.85, g.y + 1.3, Vector3(c.x, 0, c.z))
			for z: float in [-0.5, 0.4, 1.3]:
				_hide_frame(Vector3(1.45, y, z))
			for x: float in [-1.4, -0.75, -0.1]:
				_tub(Vector3(x, y, 0.95), 0.25, 0.34)
			_bales(Vector3(-0.9, y, 1.6), 3, 0.12)
			_toro(Vector3(0.65, y, 1.55), 0.9)
			_top = y + 2.55
