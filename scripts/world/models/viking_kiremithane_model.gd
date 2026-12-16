extends "res://scripts/world/models/viking_model.gd"
## Leirgerd (Kiremithane; çizim assets/buildings/viking/kiremithane_*.png). Aşamalar: 1 kil çukuru, merdiven, kürek,
## çömlek rafı, kil topakları, tahta döşek; 2 taş halkalı kil fırını (tüter), çimen damlı açık sundurmada çömlek
## rafları, odun; 3 iki fırın, çimen damlı atölye, çömlek ve tuğla yığınları, sandıklar.


## Çömlek rafı: iki dikme, üç raf, üstlerinde çömlekler (x boyunca).
func _pot_shelf(g: Vector3, w: float = 0.8) -> void:
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 0.95, 0.05), g + Vector3(sx * w / 2.0, 0, 0), "wood_dark")
	for k in 3:
		var yy := 0.2 + k * 0.32
		_box(Vector3(w, 0.04, 0.24), g + Vector3(0, yy, 0), "plank")
		for i in 3:
			_cylinder(g + Vector3(-w / 3.0 + i * w / 3.0, yy + 0.04, 0), 0.07, 0.14, "clay", 6)


## Kil çukuru: koyu toprak içi, toprak kenar.
func _clay_pit(c: Vector3, w: float, d: float) -> void:
	_box(Vector3(w + 0.3, 0.08, d + 0.3), c, "earth")
	_box(Vector3(w, 0.03, d), c + Vector3(0, 0.07, 0), "soil_dark")
	_box(Vector3(w * 0.6, 0.02, d * 0.5), c + Vector3(-w * 0.1, 0.09, 0.0), "clay")


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_clay_pit(Vector3(-0.4, y, -0.1), 2.0, 1.6)
			var ladder := _part(_model, Vector3(0.32, 0.9, 0.05), Vector3(0.2, y + 0.05, -0.4), _material("timber"))
			ladder.rotation.x = 0.5
			_pot_shelf(Vector3(0.6, y, -1.5), 0.8)
			for p: Vector3 in [Vector3(1.1, y, 0.9), Vector3(1.35, y, 1.1), Vector3(1.2, y, 1.35)]:
				_dome(p, 0.14, "clay")
			_box(Vector3(0.9, 0.05, 0.6), Vector3(-0.5, y, 1.45), "plank")
			var spade := _part(_model, Vector3(0.04, 0.8, 0.04), Vector3(1.4, y, -0.6), _material("timber"))
			spade.rotation.x = 0.25
			_top = y + 1.1
		2:
			_clay_kiln(Vector3(-0.85, y, 0.5), 0.55)
			_woodpile(Vector3(-1.4, y, 1.45), 0.7)
			var c := Vector3(0.7, y, -0.55)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.12, 1.25, 0.12), c + Vector3(sx * 0.85, 0, sz * 0.95), "wood_dark")
			var top := _v_roof(1.9, 2.1, 0.75, y + 1.25, Vector3(c.x, 0, c.z), true, "turf")
			_pot_shelf(c + Vector3(0, 0, -0.75), 1.3)
			_box(Vector3(0.9, 0.5, 0.45), c + Vector3(0, 0, 0.2), "plank")
			for i in 3:
				_cylinder(c + Vector3(-0.3 + i * 0.3, 0.5, 0.2), 0.08, 0.15, "clay", 6)
			_bricks(Vector3(0.6, y, 1.4))
			_top = top
		3:
			var top := _hall(Vector3(0.5, y, -0.85), 2.6, 1.8, 1.3, false, "turf", 1.3)
			_v_door(Vector3(0.0, y + 0.25, 0.05), 0.55, 0.95, Vector3.BACK)
			_window(Vector3(1.0, y + 1.25, 0.05), Vector3.BACK)
			_window(Vector3(1.8, y + 1.25, -0.85), Vector3.RIGHT)
			_clay_kiln(Vector3(-1.2, y, -0.9), 0.5)
			_clay_kiln(Vector3(-1.25, y, 0.45), 0.45)
			_pot_shelf(Vector3(0.0, y, 1.0), 0.9)
			_bricks(Vector3(0.9, y, 1.1))
			_bricks(Vector3(1.4, y, 1.4))
			_crates([Vector3(1.5, y, 0.6)], 0.3, "plank")
			for p: Vector3 in [Vector3(-0.6, y, 1.4), Vector3(-0.85, y, 1.55), Vector3(-0.4, y, 1.6)]:
				_cylinder(p, 0.09, 0.2, "clay", 6)
			_woodpile(Vector3(1.5, y, -0.05), 0.6, false)
			_wall_lamp(Vector3(0.35, y + 0.9, 0.05), Vector3.BACK)
			_top = top
