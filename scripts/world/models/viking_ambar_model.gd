extends "res://scripts/world/models/viking_model.gd"
## Kornhlada (Tahıl Ambarı; çizim assets/buildings/viking/ambar_*.png). Aşamalar: 1 taş ayaklar üstünde direkli küçük
## padavra damlı ambar, merdiven; 2 iki katlı stabbur (üst kat taşkın), çuvallar, basamaklar; 3 çimen damlı taş temelli
## tahıl evi + yanında direkli ambar, fıçılar, çuvallar, sandıklar, el arabası.


## Direkli ambar: taş ayaklar, kalın direkler, tahta gövde, padavra çatı. `c` zemin ortası. Tepenin y'sini döndürür.
func _stilt_store(c: Vector3, w: float, d: float, lift: float, h: float, rise: float) -> float:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := c + Vector3(sx * (w / 2.0 - 0.12), 0, sz * (d / 2.0 - 0.12))
			_box(Vector3(0.24, 0.12, 0.24), p, "stone")
			_box(Vector3(0.14, lift, 0.14), p + Vector3(0, 0.12, 0), "wood_dark")
	_box(Vector3(w + 0.1, 0.1, d + 0.1), c + Vector3(0, lift + 0.02, 0), "wood_dark")
	return _hall(c + Vector3(0, lift + 0.12, 0), w, d, h, true, "shingle", rise, 0.0)


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.15, y, -0.2)
			var top := _stilt_store(c, 2.1, 2.0, 0.55, 1.15, 1.3)
			var floor_y := y + 0.67
			_v_door(Vector3(c.x + 0.3, floor_y, c.z + 1.0), 0.45, 0.85, Vector3.BACK)
			_window(Vector3(c.x + 1.05, floor_y + 0.85, c.z), Vector3.RIGHT)
			var ladder := _part(_model, Vector3(0.36, 0.9, 0.05), Vector3(c.x + 0.3, y, c.z + 1.35), _material("timber"))
			ladder.rotation.x = -0.45
			_sacks(Vector3(1.2, y, 1.3), 2)
			_top = top
		2:
			var c := Vector3(-0.2, y, -0.2)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var p := c + Vector3(sx * 0.85, 0, sz * 0.8)
					_box(Vector3(0.24, 0.12, 0.24), p, "stone")
					_box(Vector3(0.16, 0.5, 0.16), p + Vector3(0, 0.12, 0), "wood_dark")
			_plank_walls(c + Vector3(0, 0.62, 0), 2.0, 1.9, 1.0)
			_box(Vector3(2.4, 0.12, 2.3), c + Vector3(0.1, 1.62, 0.1), "wood_dark")
			var top := _hall(c + Vector3(0.1, 1.74, 0.1), 2.4, 2.3, 0.9, true, "shingle", 1.1, 0.0)
			_brackets_v(c, 1.62)
			_v_door(c + Vector3(0.3, 0.62, 0.95), 0.5, 0.85, Vector3.BACK)
			_window(c + Vector3(-0.3, 2.55, 1.25), Vector3.BACK, 0.3, 0.16)
			_window(c + Vector3(1.3, 2.55, 0.1), Vector3.RIGHT, 0.3, 0.16)
			_steps(Vector3(c.x + 0.3, y, c.z + 1.6), 0.6, 4, 0.14, 0.16, Vector3.BACK, "plank")
			_sacks(Vector3(-0.9, y, 1.2), 3)
			_sacks(Vector3(1.25, y, 1.35), 2)
			_top = top
		3:
			var top := _hall(Vector3(-0.6, y, -0.65), 2.6, 2.2, 1.35, false, "turf", 1.35)
			_v_door(Vector3(-0.3, y + 0.25, 0.45), 0.6, 1.0, Vector3.BACK)
			_window(Vector3(-1.3, y + 1.3, 0.45), Vector3.BACK)
			_window(Vector3(0.7, y + 1.3, -0.9), Vector3.RIGHT)
			_stilt_store(Vector3(1.15, y, 0.25), 1.3, 1.3, 0.5, 0.9, 0.95)
			_v_door(Vector3(1.8, y + 0.62, 0.25), 0.36, 0.65, Vector3.RIGHT)
			_barrel(Vector3(-1.45, y, 1.1))
			_barrel(Vector3(-1.15, y, 1.25))
			_sacks(Vector3(-0.55, y, 1.25), 3)
			_crates([Vector3(0.75, y, 1.6), Vector3(1.1, y, 1.55)], 0.28, "plank")
			_cart(Vector3(0.1, y, 1.55), "sack")
			_wall_lamp(Vector3(0.15, y + 1.0, 0.45), Vector3.BACK)
			_top = top


## Üst katın taşkınlığının altında eğik destekler (+z ve +x yüzlerinde).
func _brackets_v(c: Vector3, edge_y: float) -> void:
	for x: float in [-0.75, 0.75]:
		var b := _part(_model, Vector3(0.07, 0.4, 0.07), c + Vector3(x, edge_y - 0.35, 1.0), _material("wood_dark"))
		b.rotation.x = 0.6
	for z: float in [-0.7, 0.7]:
		var b := _part(_model, Vector3(0.07, 0.4, 0.07), c + Vector3(1.05, edge_y - 0.35, z), _material("wood_dark"))
		b.rotation.z = -0.6
