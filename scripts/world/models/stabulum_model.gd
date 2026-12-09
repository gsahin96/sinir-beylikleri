extends RomanModel
## Stabulum (Roma'da Ahır): süvarinin yetiştiği ahır. Referans: assets/buildings/roma/ahir_1..3.png.
## Aşamalar: 1 açık ahşap ahır, bir at, saman yığını ve yaba; 2 ahır evi, çitli padok, iki at, saman, yalak;
## 3 kiremit damlı uzun taş ahır, kemerli bölmeler, üstte samanlık, çitli padok, üç at, kuyu ve saman balyaları.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_open(y)
		2:
			_build_paddock(y)
		3:
			_build_stabulum(y)


## Su yalağı (x boyunca).
func _trough(g: Vector3) -> void:
	_box(Vector3(0.6, 0.2, 0.25), g, "timber")
	_box(Vector3(0.5, 0.03, 0.17), g + Vector3(0, 0.18, 0), "water")


## Saman balyası.
func _bale(g: Vector3) -> void:
	_box(Vector3(0.34, 0.22, 0.24), g, "hay")


func _build_open(y: float) -> void:
	_shed(Vector3(0.1, y, -0.55), 1.7, 1.3, 1.1, false, 0.38)
	_box(Vector3(1.7, 0.7, 0.08), Vector3(0.1, y, -1.16), "timber")
	_box(Vector3(0.08, 0.7, 1.2), Vector3(-0.72, y, -0.55), "timber")
	_horse(Vector3(0.3, y, -0.25), 1.0)
	_hay_pile(Vector3(-1.0, y, 0.55), 0.45)
	var fork := _part(_model, Vector3(0.03, 0.9, 0.03), Vector3(-0.75, y, 0.5), _material("timber"))
	fork.rotation.z = -0.4
	_trough(Vector3(0.6, y, 0.75))
	_top = 1.5


func _build_paddock(y: float) -> void:
	var c := Vector3(-0.35, y, -0.75)
	_house(c, 1.9, 1.1, 1.0, false, "plaster", 0.42)
	_timber_frame(1.9, 1.1, y, 1.0, Vector3(c.x, 0, c.z))
	for x: float in [-0.85, -0.1]:
		_box(Vector3(0.5, 0.75, 0.06), Vector3(x, y, -0.19), "door")
	_shed(Vector3(1.05, y, -0.75), 0.8, 1.1, 0.85, true, 0.3)
	_hay_pile(Vector3(1.05, y, -0.75), 0.32)
	# Çitli padok (ön).
	_fence(Vector3(-1.6, y, 0.05), Vector3(-1.6, y, 1.5))
	_fence(Vector3(-1.6, y, 1.5), Vector3(0.8, y, 1.5))
	_fence(Vector3(0.8, y, 1.5), Vector3(0.8, y, 0.05))
	_horse(Vector3(-0.8, y, 0.55), 1.0)
	_horse(Vector3(0.1, y, 1.0), -1.0)
	_trough(Vector3(-0.2, y, 0.25))
	_bale(Vector3(1.3, y, 0.5))
	_bale(Vector3(1.3, y, 0.9))
	_top = 1.5


func _build_stabulum(y: float) -> void:
	# Uzun iki katlı taş ahır: alt katta kemerli bölmeler, üst katta samanlık.
	var c := Vector3(0.0, y, -0.95)
	_box(Vector3(3.2, 0.85, 1.2), c, "stone")
	_box(Vector3(3.2, 0.1, 1.3), c + Vector3(0, 0.85, 0.05), "stone_dark")
	_box(Vector3(3.2, 0.55, 1.2), c + Vector3(0, 0.95, 0), "plaster")
	_gable(3.4, 1.5, 0.45, y + 1.5, Vector3(c.x, 0, c.z), false, "roof", "plaster")
	for x: float in [-1.1, -0.35, 0.4, 1.15]:
		_arch(Vector3(x, y, c.z + 0.6), 0.45, 0.7, Vector3.BACK, "door")
	for x: float in [-0.8, 0.0, 0.8]:
		_box(Vector3(0.36, 0.3, 0.05), Vector3(x, y + 1.05, c.z + 0.62), "hay")
	# Padok: çit, üç at.
	_fence(Vector3(-1.6, y, -0.25), Vector3(-1.6, y, 1.55))
	_fence(Vector3(-1.6, y, 1.55), Vector3(0.75, y, 1.55))
	_fence(Vector3(0.75, y, 1.55), Vector3(0.75, y, 0.4))
	_horse(Vector3(-1.0, y, 0.2), 1.0)
	_horse(Vector3(-0.2, y, 0.75), -1.0)
	_horse(Vector3(-0.9, y, 1.15), 1.0)
	# Kuyu, balyalar, araba.
	var well := Vector3(1.25, y, 0.95)
	_cylinder(well, 0.24, 0.32, "stone", 8)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 0.55, 0.05), well + Vector3(sx * 0.22, 0.32, 0), "timber")
	_gable(0.6, 0.4, 0.16, y + 0.87, Vector3(well.x, 0, well.z), false, "roof", "timber")
	_bale(Vector3(1.3, y, 0.0))
	_bale(Vector3(1.3, y + 0.22, 0.0))
	_bale(Vector3(1.0, y, 0.25))
	_trough(Vector3(0.15, y, 0.15))
	_top = 2.0
