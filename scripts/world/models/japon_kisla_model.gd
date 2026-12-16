extends "res://scripts/world/models/japan_model.gd"
## Dōjō (Japon Kışla; referans assets/buildings/japon/kisla_*.png). Aşamalar:
## 1 önü açık ahşap salon, irimoya çatı, mızrak rafı ve saman talim kuklası;
## 2 taş kaideli sıvalı dōjō, engawa ve basamaklar, ok hedefi (mato), raf, kuklalar;
## 3 iki katlı dōjō (alt kat saçak çatılı, üstte irimoya), yanında gözetleme kulesi, hedef, kuklalar, çit.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.3, y, -0.4)
			var w := 2.5
			var d := 2.0
			var h := 1.35
			_box(Vector3(w + 0.1, 0.12, d + 0.1), c, "stone")
			var g := c + Vector3(0, 0.12, 0)
			_box(Vector3(w, h, 0.08), g + Vector3(0, 0, -d / 2.0), "timber")
			_box(Vector3(0.08, h, d), g + Vector3(-w / 2.0, 0, 0), "timber")
			_box(Vector3(0.08, h, d * 0.55), g + Vector3(w / 2.0, 0, -d * 0.22), "timber")
			_box(Vector3(w, 0.04, d), g, "wood_light")
			for x: float in [-w / 2.0, -0.4, 0.4, w / 2.0]:
				_box(Vector3(0.1, h, 0.1), g + Vector3(x, 0, d / 2.0 - 0.05), "wood_dark")
			_box(Vector3(w + 0.06, 0.1, 0.1), g + Vector3(0, h - 0.1, d / 2.0 - 0.05), "wood_dark")
			_window(g + Vector3(w / 2.0, 1.05, -0.5), Vector3.RIGHT, 0.36, 0.3)
			_irimoya(w + 0.9, d + 0.85, 1.0, g.y + h, Vector3(c.x, 0, c.z))
			_spear_rack(Vector3(1.2, y, 0.55), 3, 0.6)
			_dummy(Vector3(0.9, y, 1.45))
			_top = g.y + h + 1.0
		2:
			var c := Vector3(-0.25, y, -0.45)
			var w := 2.7
			var d := 1.9
			var h := 1.3
			_box(Vector3(w + 0.5, 0.35, d + 0.5), c + Vector3(0.1, 0, 0.1), "stone")
			var g := c + Vector3(0, 0.35, 0)
			_engawa(g - Vector3(0, 0.1, 0), w, d, 0.1, 0.35, 0.0)
			_walls(g, w, d, h, "plaster", [-0.45, 0.45], [-0.3, 0.3])
			for x: float in [-0.95, 0.95]:
				_window(g + Vector3(x, 1.0, d / 2.0), Vector3.BACK, 0.4, 0.5)
			_jdoor(g + Vector3(0.0, 0, d / 2.0), 0.7, 1.05, Vector3.BACK)
			_window(g + Vector3(w / 2.0, 1.0, 0.0), Vector3.RIGHT, 0.4, 0.5)
			_stairs(Vector3(c.x, y, c.z + d / 2.0 + 0.75), 0.8, 3, 0.115, Vector3.BACK, "wood_light")
			_irimoya(w + 0.8, d + 0.9, 1.1, g.y + h, Vector3(c.x + 0.05, 0, c.z + 0.05))
			_mato(Vector3(1.55, y, 0.55))
			_spear_rack(Vector3(-1.35, y, 1.25), 3, 0.5)
			_dummy(Vector3(-0.55, y, 1.55))
			_dummy(Vector3(0.45, y, 1.6))
			_top = g.y + h + 1.1
		3:
			var c := Vector3(-0.3, y, -0.45)
			var w := 2.6
			var d := 2.2
			var h := 1.25
			_box(Vector3(w + 0.4, 0.3, d + 0.4), c + Vector3(0.05, 0, 0.05), "stone")
			var g := c + Vector3(0, 0.3, 0)
			_engawa(g - Vector3(0, 0.1, 0), w, d, 0.1, 0.35, h)
			_walls(g, w, d, h, "plaster", [-0.45, 0.45], [-0.35, 0.35])
			for x: float in [-0.9, 0.9]:
				_window(g + Vector3(x, 1.0, d / 2.0), Vector3.BACK, 0.4, 0.5)
			_jdoor(g + Vector3(0, 0, d / 2.0), 0.7, 1.05, Vector3.BACK)
			_window(g + Vector3(w / 2.0, 1.0, -0.4), Vector3.RIGHT, 0.4, 0.5)
			_window(g + Vector3(w / 2.0, 1.0, 0.45), Vector3.RIGHT, 0.4, 0.5)
			_hip(w + 0.9, d + 0.9, 0.45, g.y + h, Vector3(c.x + 0.1, 0, c.z + 0.1))
			_kirizuma(1.1, 0.6, 0.4, g.y + h + 0.05, Vector3(c.x, 0, c.z + d / 2.0 + 0.3))
			var g2 := g + Vector3(0, h + 0.22, 0)
			_walls(g2, 1.9, 1.6, 0.95, "plaster", [], [])
			for x: float in [-0.5, 0.5]:
				_window(g2 + Vector3(x, 0.75, 0.8), Vector3.BACK, 0.3, 0.32)
			_window(g2 + Vector3(0.95, 0.75, 0.0), Vector3.RIGHT, 0.3, 0.32)
			_irimoya(2.7, 2.35, 0.9, g2.y + 0.95, Vector3(c.x, 0, c.z))
			_stairs(Vector3(c.x, y, c.z + d / 2.0 + 0.8), 0.8, 3, 0.1, Vector3.BACK)
			_watchtower(Vector3(1.5, y, -1.2))
			_mato(Vector3(1.6, y, 0.75))
			_dummy(Vector3(-0.6, y, 1.6))
			_dummy(Vector3(0.6, y, 1.65))
			_spear_rack(Vector3(-1.4, y, 1.45), 3, 0.5)
			_fence(Vector3(-1.85, y, 1.85), Vector3(-1.0, y, 1.85), 0.35)
			_top = g2.y + 0.95 + 0.9


## Saman talim kuklası (makiwara): dikme, kollar, saman sargı.
func _dummy(g: Vector3) -> void:
	_box(Vector3(0.07, 1.0, 0.07), g, "timber")
	_box(Vector3(0.45, 0.06, 0.06), g + Vector3(0, 0.72, 0), "timber")
	_cylinder(g + Vector3(0, 0.4, 0), 0.1, 0.32, "hay", 6)
	_cylinder(g + Vector3(0, 0.95, 0), 0.08, 0.14, "hay", 6)


## Ok hedefi (mato): sehpa ve halkalı yuvarlak hedef (+z'ye bakar).
func _mato(g: Vector3) -> void:
	for sx: float in [-0.15, 0.15]:
		_box(Vector3(0.05, 0.65, 0.05), g + Vector3(sx, 0, -0.05), "timber")
	for ring: Array in [[0.26, "plaster", 0.0], [0.17, "wood_dark", 0.02], [0.08, "red", 0.04]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = ring[0]
		mesh.bottom_radius = ring[0]
		mesh.height = 0.04
		mesh.radial_segments = 12
		mesh.rings = 1
		var disc := _mesh(_model, mesh, g + Vector3(0, 0.75, float(ring[2])), _material(ring[1]))
		disc.rotation.x = PI / 2.0


## Gözetleme kulesi (yagura): dört dikme, çapraz kuşak, üstte korkuluklu döşeme ve küçük kiremit çatı.
func _watchtower(g: Vector3) -> void:
	var h := 2.4
	for sx: float in [-0.28, 0.28]:
		for sz: float in [-0.28, 0.28]:
			_box(Vector3(0.08, h, 0.08), g + Vector3(sx, 0, sz), "timber")
	_box(Vector3(0.62, 0.05, 0.05), g + Vector3(0, 0.9, 0.28), "timber")
	_box(Vector3(0.05, 0.05, 0.62), g + Vector3(0.28, 0.9, 0), "timber")
	_box(Vector3(0.75, 0.07, 0.75), g + Vector3(0, 1.7, 0), "wood_light")
	_box(Vector3(0.75, 0.3, 0.04), g + Vector3(0, 1.77, 0.36), "timber")
	_box(Vector3(0.04, 0.3, 0.75), g + Vector3(0.36, 1.77, 0), "timber")
	_lantern(g + Vector3(0.3, 2.35, 0.3), 0.06)
	_hip(0.95, 0.95, 0.4, g.y + h, Vector3(g.x, 0, g.z))
