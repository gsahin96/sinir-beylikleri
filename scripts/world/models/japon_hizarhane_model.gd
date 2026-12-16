extends "res://scripts/world/models/japan_model.gd"
## Kobiki-ba (Japon Hızarhane; referans assets/buildings/japon/hizarhane_*.png). Aşamalar:
## 1 saman damlı açık sundurma, sehpalar üstünde kütük, büyük testere, kütük yığını, talaş;
## 2 kiremit irimoya çatılı ahşap atölye, önü açık, yan sundurma, sehpalarda kütük, tahta istifleri;
## 3 iki katlı atölye ve yan sundurma, ahşap vinçte asılı kütük, tahta ve kütük yığınları, taş döşeli kenar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_jshed(Vector3(-0.45, y, -0.45), 2.3, 1.9, 1.35, false, 0.85, "thatch")
			_box(Vector3(2.1, 1.0, 0.07), Vector3(-0.45, y, -1.35), "timber")
			_sawhorse_log(Vector3(-0.5, y, -0.3))
			_saw(Vector3(0.45, y, 0.55))
			_log_pile(Vector3(0.9, y, 1.2), 1.0, 2)
			_box(Vector3(0.7, 0.02, 0.5), Vector3(-0.3, y, 0.6), "plank")   # talaş
			_top = y + 1.35 + 0.85
		2:
			var c := Vector3(-0.25, y, -0.5)
			var w := 2.6
			var d := 1.8
			var h := 1.35
			_box(Vector3(w + 0.1, 0.12, d + 0.1), c, "stone")
			var g := c + Vector3(0, 0.12, 0)
			_box(Vector3(w, h, 0.08), g + Vector3(0, 0, -d / 2.0), "timber")
			_box(Vector3(0.08, h, d), g + Vector3(-w / 2.0, 0, 0), "timber")
			_walls(g + Vector3(w / 2.0 - 0.45, 0, 0), 0.9, d, h, "plaster", [], [-0.3, 0.3])
			_window(g + Vector3(w / 2.0, 1.05, -0.35), Vector3.RIGHT, 0.3, 0.3)
			for x: float in [-w / 2.0, -0.4]:
				_box(Vector3(0.1, h, 0.1), g + Vector3(x, 0, d / 2.0 - 0.05), "wood_dark")
			_box(Vector3(w, 0.1, 0.1), g + Vector3(0, h - 0.1, d / 2.0 - 0.05), "wood_dark")
			_sawhorse_log(Vector3(-0.85, y, -0.2))
			_irimoya(w + 0.85, d + 0.85, 1.0, g.y + h, Vector3(c.x, 0, c.z))
			_kirizuma(0.9, 0.8, 0.3, y + 1.0, Vector3(1.4, 0, 0.6), true)
			for z: float in [0.3, 0.9]:
				_box(Vector3(0.08, 1.0, 0.08), Vector3(1.8, y, z), "timber")
			_planks(Vector3(1.2, y, 0.7), 0.7, 4)
			_sawhorse_log(Vector3(0.2, y, 1.2))
			_planks(Vector3(-1.1, y, 1.35), 0.9, 3)
			_log_pile(Vector3(1.0, y, 1.6), 0.9, 1)
			_top = g.y + h + 1.0
		3:
			_box(Vector3(3.9, 0.04, 3.9), Vector3(0, y, 0), "paving")
			var c := Vector3(-0.3, y, -0.55)
			var w := 2.3
			var d := 1.8
			var g := c + Vector3(0, 0.04, 0)
			_walls(g, w, d, 1.25, "wood", [-0.4, 0.4], [-0.3, 0.3])
			_box(Vector3(w * 0.6, 1.0, 0.05), g + Vector3(0.1, 0, d / 2.0 + 0.01), "wood_dark")   # açık ağız
			_planks(g + Vector3(0.1, 0, d / 2.0 + 0.3), 0.9, 3)
			_window(g + Vector3(w / 2.0, 1.0, -0.4), Vector3.RIGHT, 0.3, 0.3)
			_hip(w + 0.65, d + 0.65, 0.32, g.y + 1.25, Vector3(c.x, 0, c.z))
			var g2 := g + Vector3(0, 1.47, 0)
			_walls(g2, w - 0.3, d - 0.3, 0.9, "plaster", [-0.45, 0.0, 0.45], [-0.3, 0.3])
			for x: float in [-0.4, 0.4]:
				_window(g2 + Vector3(x, 0.68, (d - 0.3) / 2.0), Vector3.BACK, 0.28, 0.28)
			_window(g2 + Vector3((w - 0.3) / 2.0, 0.68, 0), Vector3.RIGHT, 0.28, 0.28)
			_irimoya(w + 0.45, d + 0.45, 0.85, g2.y + 0.9, Vector3(c.x, 0, c.z))
			# +x yanında tahta sundurma.
			_jshed(Vector3(1.35, y, -0.4), 0.9, 1.4, 1.05, true, 0.35)
			_planks(Vector3(1.35, y, -0.4), 0.7, 5)
			# Vinç ve asılı kütük, yığınlar.
			_hoist(Vector3(-1.45, y, 1.0))
			_log_pile(Vector3(0.3, y, 1.5), 1.0, 2)
			_sawhorse_log(Vector3(1.25, y, 1.25))
			_top = g2.y + 0.9 + 0.85


## İki sehpa üstünde x boyunca kütük.
func _sawhorse_log(g: Vector3) -> void:
	for sx: float in [-0.35, 0.35]:
		for sz: float in [-0.12, 0.12]:
			var leg := _part(_model, Vector3(0.05, 0.42, 0.05), g + Vector3(sx, 0, sz), _material("timber"))
			leg.rotation.x = -sz * 2.5
		_box(Vector3(0.08, 0.06, 0.3), g + Vector3(sx, 0.36, 0), "timber")
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.14
	mesh.bottom_radius = 0.14
	mesh.height = 1.1
	mesh.radial_segments = 7
	mesh.rings = 1
	var trunk := _mesh(_model, mesh, g + Vector3(0, 0.56, 0), _material("timber"))
	trunk.rotation.z = PI / 2.0


## Büyük çerçeveli testere (yere dayalı).
func _saw(g: Vector3) -> void:
	var blade := _part(_model, Vector3(0.7, 0.16, 0.02), g + Vector3(0, 0.25, 0), _material("iron"))
	blade.rotation.z = 0.5
	var handle := _part(_model, Vector3(0.05, 0.45, 0.05), g + Vector3(-0.3, 0.0, 0), _material("timber"))
	handle.rotation.z = 0.5


## A çerçeveli ahşap vinç, halatla asılı kütük.
func _hoist(g: Vector3) -> void:
	for sz: float in [-0.4, 0.4]:
		_box(Vector3(0.09, 1.6, 0.09), g + Vector3(0, 0, sz), "timber")
	_box(Vector3(0.1, 0.1, 1.0), g + Vector3(0, 1.55, 0), "timber")
	_box(Vector3(0.025, 0.55, 0.025), g + Vector3(0, 1.0, 0), "wood_dark")
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.13
	mesh.bottom_radius = 0.13
	mesh.height = 0.95
	mesh.radial_segments = 7
	mesh.rings = 1
	var trunk := _mesh(_model, mesh, g + Vector3(0, 0.9, 0), _material("timber"))
	trunk.rotation.x = PI / 2.0
