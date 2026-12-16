extends "res://scripts/world/models/japan_model.gd"
## Tenshu (Japon Merkez Konak; çizim referansı assets/buildings/japon/konak_*.png). Aşamalar:
## 1 alçak taş temelli tek katlı salon, engawa, shoji duvarlar, geniş irimoya çatı, önde basamak ve taş fener;
## 2 eğimli ishigaki temel üstünde iki katlı beyaz kule, arada saçak çatı, taşta kapı ve basamak;
## 3 yüksek ishigaki üstünde üç katlı kale kulesi, chidori alınlıklar, tepede altın shachi, iki taş fener ve sancak.
## Köyün en yüksek binası (aşama 3 ~5,8 m).


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_hall(y)
		2:
			_keep2(y)
		3:
			_keep3(y)


func _hall(y: float) -> void:
	var c := Vector3(-0.25, y, -0.25)
	_box(Vector3(3.0, 0.3, 2.6), c + Vector3(0.1, 0, 0.1), "stone")
	var g := c + Vector3(0, 0.3, 0)
	var w := 2.4
	var d := 2.0
	var h := 1.3
	_engawa(g - Vector3(0, 0.12, 0), w, d, 0.12, 0.42, h)
	_walls(g, w, d, h, "wood", [-0.4, 0.4], [-0.3, 0.35])
	for x: float in [-0.8, 0.0, 0.8]:
		_shoji(g + Vector3(x, 1.05, d / 2.0), Vector3.BACK, 0.5, 0.8)
	_jdoor(g + Vector3(w / 2.0, 0, 0.35), 0.55, 1.05, Vector3.RIGHT)
	_shoji(g + Vector3(w / 2.0, 1.05, -0.45), Vector3.RIGHT, 0.5, 0.8)
	_stairs(Vector3(-0.35, y, 1.62), 0.7, 3, 0.1, Vector3.BACK)
	_irimoya(w + 1.3, d + 1.25, 1.05, g.y + h, Vector3(c.x + 0.12, 0, c.z + 0.12))
	_toro(Vector3(1.6, y, 1.5))
	_rocks(Vector3(1.55, y, -1.4))
	_top = g.y + h + 1.05


func _keep2(y: float) -> void:
	var c := Vector3(-0.2, y, -0.2)
	var bh := 0.95
	_ishigaki(c, 3.1, 2.9, 2.6, 2.4, bh)
	_jdoor(c + Vector3(0, 0, 1.38), 0.6, 0.85, Vector3.BACK)
	_stairs(Vector3(0.0, y, 1.62), 0.7, 2, 0.12, Vector3.BACK)
	var g := c + Vector3(0, bh, 0)
	var w := 2.2
	var d := 2.0
	var h := 1.25
	_walls(g, w, d, h, "white", [-0.35, 0.35], [-0.3, 0.3])
	for x: float in [-0.7, 0.7]:
		_window(g + Vector3(x, 0.95, d / 2.0), Vector3.BACK)
	for z: float in [-0.65, 0.65]:
		_window(g + Vector3(w / 2.0, 0.95, z), Vector3.RIGHT)
	_hip(w + 0.9, d + 0.9, 0.5, g.y + h, Vector3(c.x, 0, c.z))
	var g2 := g + Vector3(0, h + 0.22, 0)
	var w2 := 1.6
	var d2 := 1.45
	var h2 := 0.95
	_walls(g2, w2, d2, h2, "white", [], [])
	_window(g2 + Vector3(-0.35, 0.75, d2 / 2.0), Vector3.BACK)
	_window(g2 + Vector3(0.35, 0.75, d2 / 2.0), Vector3.BACK)
	_window(g2 + Vector3(w2 / 2.0, 0.75, 0.0), Vector3.RIGHT)
	_irimoya(w2 + 0.95, d2 + 0.9, 0.85, g2.y + h2, Vector3(c.x, 0, c.z))
	_toro(Vector3(1.5, y, 1.55))
	_top = g2.y + h2 + 0.85


func _keep3(y: float) -> void:
	var c := Vector3(-0.25, y, -0.25)
	var bh := 1.15
	_ishigaki(c, 3.3, 3.2, 2.7, 2.6, bh)
	_jdoor(c + Vector3(0.1, 0, 1.52), 0.62, 0.95, Vector3.BACK)
	_stairs(Vector3(0.1, y, 1.8), 0.75, 3, 0.12, Vector3.BACK)
	var g := c + Vector3(0, bh, 0)
	var w := 2.35
	var d := 2.2
	var h := 1.15
	_walls(g, w, d, h, "white", [-0.4, 0.4], [-0.35, 0.35])
	for x: float in [-0.75, 0.0, 0.75]:
		_window(g + Vector3(x, 0.9, d / 2.0), Vector3.BACK, 0.26, 0.32)
	for z: float in [-0.7, 0.0, 0.7]:
		_window(g + Vector3(w / 2.0, 0.9, z), Vector3.RIGHT, 0.26, 0.32)
	_hip(w + 0.85, d + 0.85, 0.5, g.y + h, Vector3(c.x, 0, c.z))
	# Saçak çatıda +z ve +x yüzlerinde chidori alınlık.
	_kirizuma(0.9, 0.5, 0.35, g.y + h + 0.05, Vector3(c.x, 0, c.z + d / 2.0 + 0.15), false)
	_kirizuma(0.5, 0.9, 0.35, g.y + h + 0.05, Vector3(c.x + w / 2.0 + 0.15, 0, c.z), true)
	var g2 := g + Vector3(0, h + 0.22, 0)
	var w2 := 1.75
	var d2 := 1.6
	var h2 := 0.95
	_walls(g2, w2, d2, h2, "white", [], [])
	for x: float in [-0.45, 0.45]:
		_window(g2 + Vector3(x, 0.75, d2 / 2.0), Vector3.BACK, 0.26, 0.3)
	for z: float in [-0.4, 0.4]:
		_window(g2 + Vector3(w2 / 2.0, 0.75, z), Vector3.RIGHT, 0.26, 0.3)
	_hip(w2 + 0.75, d2 + 0.75, 0.42, g2.y + h2, Vector3(c.x, 0, c.z))
	var g3 := g2 + Vector3(0, h2 + 0.2, 0)
	var w3 := 1.2
	var d3 := 1.05
	var h3 := 0.8
	_walls(g3, w3, d3, h3, "wood", [], [])
	_rail(Vector3(c.x - w3 / 2.0 - 0.12, g3.y, c.z + d3 / 2.0 + 0.12), Vector3(c.x + w3 / 2.0 + 0.12, g3.y, c.z + d3 / 2.0 + 0.12), 0.25)
	_shoji(g3 + Vector3(0, 0.66, d3 / 2.0), Vector3.BACK, 0.45, 0.5)
	_shoji(g3 + Vector3(w3 / 2.0, 0.66, 0), Vector3.RIGHT, 0.4, 0.5)
	var ry := g3.y + h3
	_irimoya(w3 + 0.8, d3 + 0.75, 0.78, ry, Vector3(c.x, 0, c.z))
	# Altın shachi (sırt uçlarında).
	var gz := _gable_offset(w3 + 0.8, d3 + 0.75)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0.08, 0.2, 0.08), Vector3(c.x, ry + 0.74, c.z + s * gz), "gold")
	_toro(Vector3(-1.75, y, 1.65))
	_toro(Vector3(1.65, y, 1.65))
	_nobori(Vector3(1.7, y, -1.4), 1.6)
	_pine(Vector3(1.55, y, 0.2), 1.0)
	_top = ry + 0.98
