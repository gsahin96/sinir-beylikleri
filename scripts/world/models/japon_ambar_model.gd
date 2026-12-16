extends "res://scripts/world/models/japan_model.gd"
## Kome-gura (Japon Tahıl Ambarı; referans assets/buildings/japon/ambar_*.png). Aşamalar:
## 1 kazıklar üstünde saman damlı küçük ahşap ambar, merdiven, kova ve birkaç balya;
## 2 kazıklar üstünde büyük ahşap ambar, kiremit irimoya çatı, yan balkon ve dış merdiven, altında balya yığınları;
## 3 taş kaideli iki katlı sıvalı ambar, kapı saçağı, alçak taş avlu duvarı, balya yığınları, el arabası.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.3, y, -0.3)
			var stilt := 0.55
			_stilts(c, 1.6, 1.4, stilt)
			var g := c + Vector3(0, stilt, 0)
			_box(Vector3(1.75, 0.08, 1.55), g, "wood_light")
			_walls(g + Vector3(0, 0.08, 0), 1.6, 1.4, 1.1, "wood", [0.0], [0.0])
			_jdoor(g + Vector3(0.35, 0.08, 0.7), 0.45, 0.85, Vector3.BACK)
			_window(g + Vector3(0.8, 0.85, -0.3), Vector3.RIGHT, 0.22, 0.2)
			_kirizuma(2.0, 2.2, 0.85, g.y + 1.18, Vector3(c.x, 0, c.z), true, "thatch")
			_ladder_up(Vector3(0.05, y, 0.95), stilt + 0.08)
			_bales(Vector3(0.9, y, 0.7), 3)
			_tub(Vector3(0.55, y, 1.35), 0.12, 0.18)
			_top = g.y + 1.18 + 0.85
		2:
			var c := Vector3(-0.35, y, -0.35)
			var stilt := 0.65
			var w := 2.3
			var d := 1.9
			_stilts(c, w, d, stilt)
			var g := c + Vector3(0, stilt, 0)
			_box(Vector3(w + 0.15, 0.1, d + 0.15), g, "wood_light")
			_walls(g + Vector3(0, 0.1, 0), w, d, 1.3, "wood", [-0.5, 0.5], [-0.3, 0.4])
			_jdoor(g + Vector3(0.3, 0.1, d / 2.0), 0.55, 1.0, Vector3.BACK, "wood_dark")
			_window(g + Vector3(w / 2.0, 1.15, 0.0), Vector3.RIGHT, 0.3, 0.24)
			_window(g + Vector3(-0.6, 1.15, d / 2.0), Vector3.BACK, 0.3, 0.24)
			# Önde (+z) balkon ve dış merdiven.
			_box(Vector3(w + 0.15, 0.08, 0.45), Vector3(c.x, g.y, c.z + d / 2.0 + 0.3), "wood_light")
			_rail(Vector3(c.x - w / 2.0, g.y + 0.08, c.z + d / 2.0 + 0.5), Vector3(c.x - 0.1, g.y + 0.08, c.z + d / 2.0 + 0.5))
			_wood_stair(Vector3(c.x + 0.85, y, c.z + d / 2.0 + 1.1), 0.5, stilt + 0.08, Vector3.BACK)
			_irimoya(w + 0.9, d + 0.95, 1.0, g.y + 1.4, Vector3(c.x, 0, c.z + 0.1))
			_bales(Vector3(-0.6, y, -0.35), 3, 0.15)
			_bales(Vector3(1.3, y, 0.0), 3, 0.15)
			_bales(Vector3(1.35, y, 1.2), 2, 0.15)
			_tub(Vector3(-1.4, y, 1.4), 0.12, 0.18)
			_top = g.y + 1.4 + 1.0
		3:
			var c := Vector3(-0.3, y, -0.35)
			var w := 2.2
			var d := 1.9
			_box(Vector3(w + 0.2, 0.7, d + 0.2), c, "stone")
			var g := c + Vector3(0, 0.7, 0)
			_walls(g, w, d, 1.15, "plaster", [-0.4, 0.4], [-0.3, 0.3])
			for x: float in [-0.7, 0.7]:
				_window(g + Vector3(x, 0.9, d / 2.0), Vector3.BACK, 0.28, 0.3)
			_window(g + Vector3(w / 2.0, 0.9, -0.5), Vector3.RIGHT, 0.28, 0.3)
			_jdoor(g + Vector3(0.0, 0, d / 2.0), 0.55, 0.95, Vector3.BACK, "wood_dark")
			_kirizuma(0.85, 0.5, 0.25, g.y + 1.05, Vector3(c.x, 0, c.z + d / 2.0 + 0.2))
			_stairs(Vector3(c.x, y, c.z + d / 2.0 + 0.65), 0.6, 4, 0.175, Vector3.BACK)
			_hip(w + 0.55, d + 0.55, 0.25, g.y + 1.15, Vector3(c.x, 0, c.z))
			var g2 := g + Vector3(0, 1.3, 0)
			_walls(g2, w - 0.15, d - 0.15, 0.95, "plaster", [-0.4, 0.4], [-0.3, 0.3])
			for x: float in [-0.5, 0.5]:
				_window(g2 + Vector3(x, 0.75, d / 2.0 - 0.07), Vector3.BACK, 0.26, 0.28)
			_window(g2 + Vector3(w / 2.0 - 0.07, 0.75, 0.0), Vector3.RIGHT, 0.26, 0.28)
			_irimoya(w + 0.7, d + 0.7, 0.9, g2.y + 0.95, Vector3(c.x, 0, c.z))
			# Alçak taş avlu duvarı (arkada ve yanlarda).
			_box(Vector3(0.2, 0.45, 3.6), Vector3(-1.85, y, 0.0), "stone")
			_box(Vector3(3.6, 0.45, 0.2), Vector3(0.0, y, -1.85), "stone")
			_box(Vector3(0.2, 0.45, 1.6), Vector3(1.85, y, -1.0), "stone")
			_bales(Vector3(-1.3, y, 1.25), 3, 0.15)
			_bales(Vector3(1.35, y, 0.25), 3, 0.15)
			_bales(Vector3(1.4, y, -0.9), 3, 0.15)
			_cart(Vector3(0.95, y, 1.4), "hay")
			_top = g2.y + 0.95 + 0.9


## Kazıklar (köşelerde ve ortada), altlarında taş.
func _stilts(c: Vector3, w: float, d: float, h: float) -> void:
	for sx: float in [-1.0, 0.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := c + Vector3(sx * (w / 2.0 - 0.08), 0, sz * (d / 2.0 - 0.08))
			_box(Vector3(0.18, 0.08, 0.18), p, "stone")
			_box(Vector3(0.11, h, 0.11), p, "timber")


## Ambar kapısına dayalı kısa merdiven (+z'den yükselir).
func _ladder_up(foot: Vector3, h: float) -> void:
	for sx: float in [-0.15, 0.15]:
		var rail := _part(_model, Vector3(0.05, h * 1.25, 0.05), foot + Vector3(sx, 0, -0.15), _material("timber"))
		rail.rotation.x = -0.6
	for i in 3:
		_box(Vector3(0.32, 0.03, 0.05), foot + Vector3(0, (i + 0.6) * h / 3.2, -0.1 - i * 0.12), "timber")
