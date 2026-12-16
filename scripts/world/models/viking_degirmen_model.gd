extends "res://scripts/world/models/viking_model.gd"
## Kvern (Değirmen; çizim assets/buildings/viking/degirmen_*.png). Aşamalar: 1 çimen damlı açık sundurmada masa
## üstünde el değirmeni taşı, çuvallar, sepet, çit; 2 dere üstünde direkli tahta değirmen evi, çimen dam, iskele ve
## basamaklar, çuvallar; 3 taş alt katlı padavra damlı değirmen, taş kanallı dere, dönen su çarkı, el arabası.


## Değirmen taşı (el değirmeni): masa ve üstünde iki taş disk.
func _quern(g: Vector3) -> void:
	_box(Vector3(0.9, 0.42, 0.6), g, "plank")
	_cylinder(g + Vector3(0, 0.42, 0), 0.25, 0.1, "stone", 12)
	_cylinder(g + Vector3(0, 0.52, 0), 0.23, 0.09, "stone_dark", 12)
	_box(Vector3(0.04, 0.2, 0.04), g + Vector3(0.15, 0.61, 0), "wood_dark")


## Dere: arsayı x boyunca geçen su şeridi (toprak kıyılı).
func _stream(y: float, z: float, w: float = 0.55) -> void:
	_box(Vector3(4.0, 0.03, w + 0.2), Vector3(0, y, z), "soil_dark")
	_box(Vector3(4.0, 0.04, w), Vector3(0, y + 0.01, z), "water")


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.3, y, -0.3)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.12, 1.3, 0.12), c + Vector3(sx * 1.1, 0, sz * 0.95), "wood_dark")
			_box(Vector3(2.2, 0.75, 0.08), c + Vector3(0, 0, -0.95), "wood")
			_v_roof(2.4, 2.1, 0.45, y + 1.3, Vector3(c.x, 0, c.z), false, "turf")
			_quern(c + Vector3(0.1, 0, 0.1))
			_sacks(Vector3(-1.4, y, 0.9), 3)
			_sacks(Vector3(0.95, y, 1.35), 2)
			_tub(Vector3(1.35, y, 0.55), 0.2, 0.18)
			_fence(Vector3(1.6, y, -1.5), Vector3(1.6, y, 0.2), 0.45)
			_top = y + 1.9
		2:
			_stream(y, 1.15)
			var c := Vector3(-0.2, y, -0.35)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.14, 0.4, 0.14), c + Vector3(sx * 0.95, 0, sz * 0.95), "wood_dark")
			var top := _hall(c + Vector3(0, 0.4, 0), 2.1, 2.1, 1.2, false, "turf", 1.3, 0.0)
			_v_door(c + Vector3(1.05, 0.4, 0.3), 0.5, 0.9, Vector3.RIGHT)
			_window(c + Vector3(-0.3, 1.35, 1.05), Vector3.BACK)
			_window(c + Vector3(1.05, 1.35, -0.5), Vector3.RIGHT)
			_box(Vector3(0.9, 0.08, 1.4), Vector3(1.4, y + 0.35, 0.55), "plank")
			for z: float in [0.0, 1.1]:
				_box(Vector3(0.08, 0.35, 0.08), Vector3(1.75, y, z), "wood_dark")
			_steps(Vector3(1.4, y, 1.75), 0.6, 3, 0.12, 0.16, Vector3.BACK, "plank")
			_sacks(Vector3(1.4, y + 0.43, 0.2), 2)
			_water_wheel_z(Vector3(-0.5, y + 0.45, 1.15), 0.42, 0.18)
			_wall_lamp(c + Vector3(1.05, 1.2, 0.8), Vector3.RIGHT)
			_top = top
		3:
			# Taş kanallı dere +z önünde, çark kanalın üstünde.
			_box(Vector3(4.0, 0.3, 0.75), Vector3(0, y, 1.2), "stone")
			_box(Vector3(4.0, 0.06, 0.45), Vector3(0, y + 0.26, 1.2), "water")
			var c := Vector3(-0.35, y, -0.5)
			_box(Vector3(2.4, 1.1, 2.2), c, "stone")
			_box(Vector3(2.45, 0.06, 2.25), c + Vector3(0, 1.1, 0), "stone_dark")
			var top := _hall(c + Vector3(0, 1.16, 0), 2.4, 2.2, 1.1, false, "shingle", 1.45, 0.0)
			_arch(c + Vector3(1.2, 0, 0.35), 0.55, 0.95, Vector3.RIGHT, "door")
			_window(c + Vector3(1.2, 2.0, -0.4), Vector3.RIGHT)
			_window(c + Vector3(-0.45, 2.0, 1.1), Vector3.BACK)
			_window(c + Vector3(0.45, 2.0, 1.1), Vector3.BACK)
			_water_wheel_z(Vector3(0.3, y + 0.7, 1.15), 0.62, 0.22)
			# Sağda sundurmalı yan oda.
			_hall(Vector3(1.4, y, -0.9), 0.8, 1.1, 0.9, false, "shingle", 0.45, 0.0)
			_cart(Vector3(1.35, y, 0.45), "sack")
			_wall_lamp(c + Vector3(1.2, 1.0, -0.15), Vector3.RIGHT)
			_top = top
