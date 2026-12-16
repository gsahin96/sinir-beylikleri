extends "res://scripts/world/models/japan_model.gd"
## Kōjō-sho (Japon Kuşatma Atölyesi; 2026-12-16, medeniyete göre). Aşamalar: 1 kiremit damlı açık sundurma, kütükler,
## yarım koçbaşı; 2 tahta atölye (beşik dam), noren'li kapı, çatılı koçbaşı, tahta istifi, nobori; 3 sıvalı alçak
## duvarlı avlu, irimoya damlı atölye ve yan sundurma, mancınık, koçbaşı, nobori, taş fener.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_jshed(Vector3(-0.7, y, -0.85), 2.0, 1.4, 1.1, false, 0.5)
			_log_pile(Vector3(-0.8, y, -0.85), 1.4, 2)
			_ram(Vector3(0.55, y, 0.85), false)
			_planks(Vector3(1.3, y, -0.6), 0.8, 3)
			_top = y + 1.7
		2:
			var c := Vector3(-0.6, y, -0.9)
			_box(Vector3(2.4, 0.1, 1.7), c, "stone")
			_walls(c + Vector3(0, 0.1, 0), 2.3, 1.6, 1.3, "wood", [-0.7, 0.7], [0.0])
			_kirizuma(2.75, 2.05, 0.75, y + 1.4, Vector3(c.x, 0, c.z))
			_jdoor(c + Vector3(0.25, 0.1, 0.8), 0.8, 1.0, Vector3.BACK, "wood_dark")
			_noren(c + Vector3(0.25, 1.15, 0.8), Vector3.BACK, 0.8, 0.26)
			_window(c + Vector3(1.15, 1.1, 0.0), Vector3.RIGHT, 0.28, 0.24)
			_ram(Vector3(0.65, y, 0.95), true)
			_wheel(Vector3(1.55, y, -0.35), Vector3.RIGHT, 0.26)
			_planks(Vector3(-1.2, y, 0.95), 0.9, 4)
			_nobori(Vector3(-1.7, y, 1.6), 1.4)
			_top = y + 2.2
		3:
			var e := 1.85
			var c := Vector3(-0.75, y, -1.05)
			_box(Vector3(2.4, 0.15, 1.6), c, "stone")
			var g := c + Vector3(0, 0.15, 0)
			_walls(g, 2.2, 1.4, 1.4, "plaster", [-0.55, 0.55], [0.0])
			_jdoor(g + Vector3(0.3, 0, 0.7), 0.85, 1.05, Vector3.BACK, "wood_dark")
			_window(g + Vector3(-0.6, 1.15, 0.7), Vector3.BACK, 0.3, 0.26)
			_window(g + Vector3(1.1, 1.15, 0.0), Vector3.RIGHT, 0.3, 0.26)
			_irimoya(2.65, 1.85, 0.85, g.y + 1.4, Vector3(c.x, 0, c.z))
			_jshed(Vector3(-1.3, y, 0.55), 0.95, 1.2, 1.0, true, 0.35)
			for seg: Array in [[Vector3(-e, y, e), Vector3(e, y, e)], [Vector3(e, y, -e), Vector3(e, y, -0.3)],
					[Vector3(e, y, 0.6), Vector3(e, y, e)]]:
				_plaster_wall(seg[0], seg[1], 0.55)
			_catapult(Vector3(0.9, y, 0.0))
			_ram(Vector3(0.45, y, 1.15), true)
			_nobori(Vector3(e - 0.2, y + 0.0, 0.45), 1.5)
			_toro(Vector3(1.4, y, -1.4), 0.9)
			_top = y + 2.65
