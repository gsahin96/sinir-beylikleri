extends "res://scripts/world/models/viking_model.gd"
## Badstofa (Hamam; çizim assets/buildings/viking/hamam_*.png). Aşamalar: 1 taş temelli çimen damlı küçük sauna, duman
## deliği, odun yığını, kova; 2 padavra damlı hamam evi, dışta taş baca (tüter), odun, sıcak su teknesi; 3 yan kanatlı
## büyük hamam, taş döşeli avlu, buharı tüten taş kenarlı sıcak havuz, odun yığını.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.3, y, -0.35)
			var top := _hall(c, 2.4, 2.0, 1.1, false, "turf", 1.15)
			_v_door(c + Vector3(0.6, 0.25, 1.0), 0.5, 0.9, Vector3.BACK)
			_window(c + Vector3(1.2, 1.15, -0.2), Vector3.RIGHT, 0.18, 0.16)
			_box(Vector3(0.25, 0.15, 0.25), Vector3(c.x - 0.4, y + 2.25, c.z - 0.2), "wood_dark")
			_smoke(Vector3(c.x - 0.4, y + 2.45, c.z - 0.2), 0.6)
			_woodpile(Vector3(-0.8, y, 1.3), 0.8)
			_tub(Vector3(1.4, y, 0.9), 0.17, 0.25)
			_wall_lamp(c + Vector3(1.0, 0.95, 1.0), Vector3.BACK)
			_top = top
		2:
			var c := Vector3(-0.35, y, -0.45)
			var top := _hall(c, 2.6, 2.2, 1.25, false, "shingle", 1.45)
			_v_door(c + Vector3(0.5, 0.25, 1.1), 0.55, 0.95, Vector3.BACK)
			_window(c + Vector3(1.3, 1.25, -0.4), Vector3.RIGHT)
			# Dış taş baca (+z yüzünde, solda).
			_box(Vector3(0.45, 2.9, 0.4), c + Vector3(-0.4, 0, 1.25), "stone")
			_box(Vector3(0.5, 0.08, 0.45), c + Vector3(-0.4, 2.9, 1.25), "stone_dark")
			_smoke(c + Vector3(-0.4, 3.1, 1.25), 1.0)
			_woodpile(Vector3(-1.2, y, 1.45), 0.7)
			_tub(Vector3(1.25, y, 1.2), 0.35, 0.32)
			_wall_lamp(c + Vector3(0.95, 0.95, 1.1), Vector3.BACK)
			_top = top
		3:
			var top := _hall(Vector3(0.3, y, -0.75), 2.4, 2.3, 1.35, true, "shingle", 1.75)
			_hall(Vector3(-1.2, y, 0.0), 1.2, 1.6, 1.05, false, "shingle", 0.85)
			_v_door(Vector3(0.3, y + 0.25, 0.4), 0.55, 1.0, Vector3.BACK)
			_window(Vector3(1.5, y + 1.3, -0.4), Vector3.RIGHT)
			_window(Vector3(1.5, y + 1.3, -1.2), Vector3.RIGHT)
			_window(Vector3(-1.2, y + 1.1, 0.8), Vector3.BACK)
			_flagstones(Vector2(2.4, 1.3), Vector3(0.6, y, 1.2))
			# Sıcak havuz: taş kenar halka, su, buhar.
			_cylinder(Vector3(1.05, y, 1.25), 0.62, 0.18, "stone", 12)
			_cylinder(Vector3(1.05, y + 0.05, 1.25), 0.5, 0.15, "water", 12)
			_smoke(Vector3(1.05, y + 0.25, 1.25), 0.5)
			_woodpile(Vector3(-1.35, y, 1.35), 0.8)
			_torch(Vector3(-0.35, y, 1.4))
			_top = top
