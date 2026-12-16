extends "res://scripts/world/models/japan_model.gd"
## Terakoya (Japon Medrese; referans assets/buildings/japon/medrese_*.png). Aşamalar:
## 1 alçak taş kaideli ahşap okul salonu, açık engawa ve tatami, shoji, irimoya çatı, basamak taşları, kova;
## 2 taş kaide üstünde yükseltilmiş salon, korkuluklu engawa, ahşap merdiven, küçük çan çerçevesi, çam, taş fener;
## 3 iki katlı salon, ön merdiven ve çatılı giriş, yanında küçük köşk, çamlar ve taş fenerler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.25, y, -0.35)
			var w := 2.5
			var d := 2.0
			_box(Vector3(w + 0.55, 0.22, d + 0.55), c + Vector3(0.15, 0, 0.15), "stone")
			var g := c + Vector3(0, 0.22, 0)
			_engawa(g - Vector3(0, 0.08, 0), w, d, 0.08, 0.45, 1.3)
			_walls(g, w, d, 1.3, "wood", [-0.4, 0.4], [-0.3, 0.3])
			_box(Vector3(0.9, 0.9, 0.05), g + Vector3(0.0, 0, d / 2.0 + 0.01), "tatami")   # açık sürgü, içi tatami
			_shoji(g + Vector3(-0.85, 1.05, d / 2.0), Vector3.BACK, 0.5, 0.8)
			_shoji(g + Vector3(0.85, 1.05, d / 2.0), Vector3.BACK, 0.5, 0.8)
			_shoji(g + Vector3(w / 2.0, 1.05, -0.4), Vector3.RIGHT, 0.5, 0.8)
			_shoji(g + Vector3(w / 2.0, 1.05, 0.45), Vector3.RIGHT, 0.5, 0.8)
			_irimoya(w + 1.25, d + 1.2, 1.05, g.y + 1.3, Vector3(c.x + 0.15, 0, c.z + 0.15))
			_steps(Vector3(0.0, y, 1.6), 0.6, 1, 0.12, 0.25, Vector3.BACK, "stone")
			_mound(Vector3(0.55, y, 1.7), 0.14, 0.04, "stone")
			_tub(Vector3(-1.4, y, 1.55), 0.1, 0.16)
			_top = g.y + 1.3 + 1.05
		2:
			var c := Vector3(-0.3, y, -0.4)
			var w := 2.5
			var d := 1.9
			_box(Vector3(w + 0.7, 0.45, d + 0.7), c + Vector3(0.15, 0, 0.15), "stone")
			var g := c + Vector3(0, 0.45, 0)
			_engawa(g - Vector3(0, 0.1, 0), w, d, 0.1, 0.4, 1.3)
			_rail(Vector3(c.x - w / 2.0, g.y, c.z + d / 2.0 + 0.36), Vector3(c.x - 0.2, g.y, c.z + d / 2.0 + 0.36), 0.28)
			_rail(Vector3(c.x + w / 2.0 + 0.36, g.y, c.z - d / 2.0), Vector3(c.x + w / 2.0 + 0.36, g.y, c.z + d / 2.0 + 0.36), 0.28)
			_walls(g, w, d, 1.3, "plaster", [-0.4, 0.4], [-0.3, 0.3])
			for x: float in [-0.8, 0.0, 0.8]:
				_shoji(g + Vector3(x, 1.1, d / 2.0), Vector3.BACK, 0.45, 0.75)
			_shoji(g + Vector3(w / 2.0, 1.1, -0.35), Vector3.RIGHT, 0.5, 0.75)
			_shoji(g + Vector3(w / 2.0, 1.1, 0.4), Vector3.RIGHT, 0.5, 0.75)
			_irimoya(w + 1.2, d + 1.15, 1.1, g.y + 1.3, Vector3(c.x + 0.15, 0, c.z + 0.15))
			_wood_stair(Vector3(c.x + 0.45, y, c.z + d / 2.0 + 0.95), 0.6, 0.45, Vector3.BACK)
			_bell(Vector3(-1.2, y, 1.55))
			_pine(Vector3(1.55, y, 1.35), 1.0)
			_toro(Vector3(1.0, y, 1.65), 0.9)
			_top = g.y + 1.3 + 1.1
		3:
			var c := Vector3(-0.35, y, -0.5)
			var w := 2.5
			var d := 2.0
			_box(Vector3(w + 0.6, 0.45, d + 0.6), c + Vector3(0.1, 0, 0.1), "stone")
			var g := c + Vector3(0, 0.45, 0)
			_engawa(g - Vector3(0, 0.1, 0), w, d, 0.1, 0.35, 0.0)
			_rail(Vector3(c.x + w / 2.0 + 0.32, g.y, c.z - d / 2.0), Vector3(c.x + w / 2.0 + 0.32, g.y, c.z + d / 2.0 + 0.32), 0.28)
			_walls(g, w, d, 1.25, "plaster", [-0.4, 0.4], [-0.3, 0.3])
			for x: float in [-0.85, 0.85]:
				_shoji(g + Vector3(x, 1.05, d / 2.0), Vector3.BACK, 0.45, 0.7)
			_jdoor(g + Vector3(0, 0, d / 2.0), 0.6, 1.0, Vector3.BACK)
			_shoji(g + Vector3(w / 2.0, 1.05, -0.35), Vector3.RIGHT, 0.5, 0.7)
			_hip(w + 0.95, d + 0.95, 0.4, g.y + 1.25, Vector3(c.x + 0.1, 0, c.z + 0.1))
			_kirizuma(1.1, 0.75, 0.4, g.y + 1.05, Vector3(c.x, 0, c.z + d / 2.0 + 0.4))   # giriş saçağı
			var g2 := g + Vector3(0, 1.47, 0)
			_walls(g2, 1.9, 1.5, 0.95, "plaster", [], [])
			for x: float in [-0.45, 0.45]:
				_window(g2 + Vector3(x, 0.72, 0.75), Vector3.BACK, 0.32, 0.3)
			_window(g2 + Vector3(0.95, 0.72, 0.0), Vector3.RIGHT, 0.32, 0.3)
			_irimoya(2.75, 2.3, 0.95, g2.y + 0.95, Vector3(c.x, 0, c.z))
			_wood_stair(Vector3(c.x, y, c.z + d / 2.0 + 1.1), 0.7, 0.45, Vector3.BACK)
			# Sağda küçük köşk (chōzuya biçiminde).
			_pavilion(Vector3(1.45, y, 0.55))
			_pine(Vector3(-1.55, y, 1.35), 0.9)
			_pine(Vector3(1.5, y, -1.45), 0.9)
			_toro(Vector3(0.75, y, 1.6), 0.9)
			_top = g2.y + 0.95 + 0.95


## Küçük çan çerçevesi: iki dikme, kiriş, asılı çan.
func _bell(g: Vector3) -> void:
	for sx: float in [-0.25, 0.25]:
		_box(Vector3(0.06, 0.9, 0.06), g + Vector3(sx, 0, 0), "wood_dark")
	_box(Vector3(0.65, 0.07, 0.08), g + Vector3(0, 0.88, 0), "wood_dark")
	_cylinder(g + Vector3(0, 0.5, 0), 0.12, 0.3, "bronze", 8)
	_box(Vector3(0.02, 0.08, 0.02), g + Vector3(0, 0.8, 0), "wood_dark")


## Dört dikmeli küçük köşk, kiremit irimoya çatı, ortada taş tekne.
func _pavilion(g: Vector3) -> void:
	for sx: float in [-0.28, 0.28]:
		for sz: float in [-0.28, 0.28]:
			_box(Vector3(0.07, 0.95, 0.07), g + Vector3(sx, 0, sz), "wood_dark")
	_box(Vector3(0.45, 0.25, 0.35), g, "stone")
	_box(Vector3(0.35, 0.03, 0.25), g + Vector3(0, 0.23, 0), "water")
	_irimoya(0.95, 0.95, 0.5, g.y + 0.95, Vector3(g.x, 0, g.z))
