extends "res://scripts/world/models/japan_model.gd"
## Gosho (Japon Sarayı; referans assets/buildings/japon/saray_*.png). Aşamalar:
## 1 alçak taş kaideli geniş ahşap salon, engawa ve shoji, büyük irimoya çatı, bambu çit, çam;
## 2 yükseltilmiş taş kaideli büyük salon, korkuluklu engawa ve merdiven, önde kiremit başlıklı sıvalı duvar ve
##   çatılı kapı, taş fener, çam;
## 3 iki katlı saray: alt katta chidori alınlıklı saçak, üstte irimoya ve altın süsler; sıvalı duvarla çevrili avlu,
##   çatılı ön kapı, çamlar, taş fenerler. Japon köyünün baskın binalarından (aşama 3 ~4,9 m).


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.3, y, -0.35)
			var w := 2.6
			var d := 2.0
			_box(Vector3(w + 0.55, 0.25, d + 0.55), c + Vector3(0.15, 0, 0.15), "stone")
			var g := c + Vector3(0, 0.25, 0)
			_engawa(g - Vector3(0, 0.08, 0), w, d, 0.08, 0.45, 1.3)
			_walls(g, w, d, 1.3, "wood", [-0.45, 0.45], [-0.3, 0.3])
			for x: float in [-0.9, 0.0, 0.9]:
				_shoji(g + Vector3(x, 1.05, d / 2.0), Vector3.BACK, 0.5, 0.8)
			_shoji(g + Vector3(w / 2.0, 1.05, -0.4), Vector3.RIGHT, 0.5, 0.8)
			_shoji(g + Vector3(w / 2.0, 1.05, 0.45), Vector3.RIGHT, 0.5, 0.8)
			_irimoya(w + 1.05, d + 1.1, 1.1, g.y + 1.3, Vector3(c.x + 0.15, 0, c.z + 0.15))
			_wood_stair(Vector3(c.x + 0.2, y, c.z + d / 2.0 + 0.75), 0.6, 0.25, Vector3.BACK)
			_bamboo_fence(Vector3(1.8, y, -1.4), Vector3(1.8, y, 1.0), 0.55)
			_bamboo_fence(Vector3(0.8, y, 1.8), Vector3(1.8, y, 1.8), 0.55)
			_pine(Vector3(1.45, y, 1.35), 0.9)
			_top = g.y + 1.3 + 1.1
		2:
			var c := Vector3(-0.3, y, -0.6)
			var w := 2.7
			var d := 1.9
			_box(Vector3(w + 0.6, 0.45, d + 0.6), c + Vector3(0.1, 0, 0.1), "stone")
			var g := c + Vector3(0, 0.45, 0)
			_engawa(g - Vector3(0, 0.1, 0), w, d, 0.1, 0.35, 1.35)
			_rail(Vector3(c.x + w / 2.0 + 0.32, g.y, c.z - d / 2.0), Vector3(c.x + w / 2.0 + 0.32, g.y, c.z + d / 2.0 + 0.32), 0.28)
			_walls(g, w, d, 1.35, "plaster", [-0.45, 0.45], [-0.3, 0.3])
			for x: float in [-0.9, 0.9]:
				_shoji(g + Vector3(x, 1.1, d / 2.0), Vector3.BACK, 0.5, 0.75)
			_jdoor(g + Vector3(0, 0, d / 2.0), 0.65, 1.05, Vector3.BACK)
			_shoji(g + Vector3(w / 2.0, 1.1, -0.35), Vector3.RIGHT, 0.5, 0.75)
			_irimoya(w + 0.95, d + 1.1, 1.2, g.y + 1.35, Vector3(c.x + 0.1, 0, c.z + 0.1))
			_stairs(Vector3(c.x, y, c.z + d / 2.0 + 0.85), 0.7, 3, 0.15, Vector3.BACK)
			# Önde sıvalı duvar ve çatılı kapı.
			_plaster_wall(Vector3(-1.8, y, 1.72), Vector3(-0.85, y, 1.72), 0.65)
			_plaster_wall(Vector3(0.25, y, 1.72), Vector3(1.0, y, 1.72), 0.65)
			_gate(Vector3(-0.3, y, 1.72))
			_toro(Vector3(1.45, y, 1.2), 0.9)
			_pine(Vector3(1.55, y, 0.2), 1.0)
			_top = g.y + 1.35 + 1.2
		3:
			var c := Vector3(-0.25, y, -0.5)
			var w := 2.6
			var d := 2.1
			_box(Vector3(w + 0.45, 0.55, d + 0.45), c + Vector3(0.05, 0, 0.05), "stone")
			var g := c + Vector3(0, 0.55, 0)
			_engawa(g - Vector3(0, 0.1, 0), w, d, 0.1, 0.25, 0.0)
			_walls(g, w, d, 1.3, "plaster", [-0.45, 0.45], [-0.35, 0.35])
			for x: float in [-0.9, 0.9]:
				_shoji(g + Vector3(x, 1.05, d / 2.0), Vector3.BACK, 0.5, 0.7)
			_jdoor(g + Vector3(0, 0, d / 2.0), 0.65, 1.05, Vector3.BACK)
			_shoji(g + Vector3(w / 2.0, 1.05, -0.45), Vector3.RIGHT, 0.5, 0.7)
			_shoji(g + Vector3(w / 2.0, 1.05, 0.45), Vector3.RIGHT, 0.5, 0.7)
			_hip(w + 0.9, d + 0.9, 0.42, g.y + 1.3, Vector3(c.x, 0, c.z))
			_kirizuma(1.2, 0.6, 0.45, g.y + 1.35, Vector3(c.x, 0, c.z + d / 2.0 + 0.2))
			_kirizuma(0.6, 1.1, 0.45, g.y + 1.35, Vector3(c.x + w / 2.0 + 0.2, 0, c.z), true)
			var g2 := g + Vector3(0, 1.55, 0)
			_walls(g2, 1.9, 1.5, 1.1, "white", [-0.35, 0.35], [0.0])
			for x: float in [-0.55, 0.55]:
				_shoji(g2 + Vector3(x, 0.88, 0.75), Vector3.BACK, 0.4, 0.55)
			_shoji(g2 + Vector3(0.95, 0.88, 0.0), Vector3.RIGHT, 0.45, 0.55)
			var ry := g2.y + 1.1
			_irimoya(2.75, 2.35, 1.15, ry, Vector3(c.x, 0, c.z))
			var gz := _gable_offset(2.75, 2.35)
			for s: float in [-1.0, 1.0]:
				_box(Vector3(0.07, 0.16, 0.07), Vector3(c.x, ry + 1.07, c.z + s * gz), "gold")
			# Sıvalı avlu duvarı, ön kapı.
			_plaster_wall(Vector3(-1.8, y, 1.75), Vector3(-0.75, y, 1.75), 0.65)
			_plaster_wall(Vector3(0.35, y, 1.75), Vector3(1.8, y, 1.75), 0.65)
			_plaster_wall(Vector3(1.8, y, -1.0), Vector3(1.8, y, 1.75), 0.65)
			_gate(Vector3(-0.2, y, 1.75))
			_stairs(Vector3(c.x, y, c.z + d / 2.0 + 0.55), 0.7, 3, 0.15, Vector3.BACK)
			_pine(Vector3(1.45, y, 0.85), 0.95)
			_pine(Vector3(-1.6, y, 1.3), 0.85)
			_toro(Vector3(1.0, y, 1.45), 0.85)
			_top = ry + 1.26


## Çatılı kapı (yakuimon biçimi): iki dikme, kanatlar, kiremit beşik çatı (+z'ye açılır).
func _gate(g: Vector3) -> void:
	for sx: float in [-0.45, 0.45]:
		_box(Vector3(0.12, 1.15, 0.12), g + Vector3(sx, 0, 0), "wood_dark")
	_box(Vector3(0.8, 1.0, 0.05), g + Vector3(0, 0, -0.03), "door")
	_box(Vector3(1.0, 0.1, 0.14), g + Vector3(0, 1.05, 0), "wood_dark")
	_kirizuma(1.4, 0.5, 0.38, g.y + 1.15, Vector3(g.x, 0, g.z), false)
	_lantern(g + Vector3(0.6, 1.05, 0.12), 0.07)
