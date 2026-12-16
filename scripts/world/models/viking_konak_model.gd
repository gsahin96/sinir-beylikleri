extends "res://scripts/world/models/viking_model.gd"
## Langhus (Merkez Konak; çizim assets/buildings/viking/konak_*.png). Aşamalar: 1 taş temelli, çimen damlı küçük tahta
## ev, duman deliği, kapı önünde basamak; 2 saman damlı uzun ev, eğik dış payandalar, mahyada ejder başları, yanında
## küçük ambar; 3 padavra damlı büyük salon (köyün en yüksek yapısı), duvarda kalkan sırası, işlemeli kapı, yanda
## sundurmalı giriş kanadı, örgü çit, run taşı, meşaleler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.2, y, -0.15)
			var top := _hall(c, 3.0, 2.2, 1.25, false, "turf", 1.25)
			var wall := c + Vector3(0, 0.25, 0)
			_v_door(wall + Vector3(0.6, 0, 1.1), 0.55, 1.0, Vector3.BACK)
			_window(wall + Vector3(-0.7, 1.0, 1.1), Vector3.BACK)
			_window(wall + Vector3(1.5, 1.0, -0.3), Vector3.RIGHT)
			_steps(Vector3(c.x + 0.6, y, c.z + 1.45), 0.7, 2, 0.12, 0.14, Vector3.BACK, "stone")
			_box(Vector3(0.3, 0.18, 0.3), Vector3(c.x - 0.6, wall.y + 1.25 + 0.55, c.z - 0.2), "wood_dark")
			_smoke(Vector3(c.x - 0.6, wall.y + 1.25 + 0.8, c.z - 0.2), 0.7)
			_woodpile(Vector3(1.55, y, 1.35), 0.6, false)
			_wall_lamp(wall + Vector3(1.05, 0.75, 1.1), Vector3.BACK)
			_top = top
		2:
			var c := Vector3(-0.35, y, -0.25)
			var top := _hall(c, 3.2, 2.3, 1.35, false, "thatch", 1.55, 0.2, true)
			var wall := c + Vector3(0, 0.2, 0)
			_buttresses(y, 1.55, Vector3.BACK, c.z + 1.15, [c.x - 1.2, c.x - 0.1, c.x + 1.0])
			_v_door(wall + Vector3(0.45, 0, 1.15), 0.6, 1.05, Vector3.BACK)
			_window(wall + Vector3(-0.65, 1.05, 1.15), Vector3.BACK)
			_window(wall + Vector3(1.6, 1.05, -0.4), Vector3.RIGHT)
			# Yanda küçük ambar (+x önü).
			_hall(Vector3(1.35, y, 1.25), 0.9, 0.8, 0.7, true, "shingle", 0.55, 0.0)
			_v_door(Vector3(1.8, y, 1.25), 0.32, 0.55, Vector3.RIGHT)
			_torch(Vector3(-1.4, y, 1.5))
			_top = top
		3:
			# Mahya z boyunca: işlemeli kapı +z alınlığında, kalkan sırası +x uzun duvarında.
			var c := Vector3(0.0, y, -0.4)
			var top := _hall(c, 2.7, 3.1, 1.85, true, "shingle", 2.35, 0.3, true)
			var wall := c + Vector3(0, 0.3, 0)
			_v_door(wall + Vector3(0, 0, 1.55), 0.75, 1.25, Vector3.BACK)
			_box(Vector3(1.15, 0.14, 0.08), wall + Vector3(0, 1.38, 1.6), "gold")
			for x: float in [-0.55, 0.55]:
				_box(Vector3(0.14, 1.5, 0.12), wall + Vector3(x, 0, 1.61), "wood_dark")
			_shield_row(wall + Vector3(1.37, 1.4, -1.2), wall + Vector3(1.37, 1.4, 1.2), 5, Vector3.RIGHT, 0.15)
			_window(wall + Vector3(1.35, 0.85, -0.6), Vector3.RIGHT)
			_window(wall + Vector3(1.35, 0.85, 0.6), Vector3.RIGHT)
			# Sol yanda giriş kanadı (alınlığı +z'de).
			var wing := Vector3(-1.4, y, 0.55)
			_hall(wing, 0.9, 1.3, 1.0, true, "shingle", 0.8, 0.2)
			_v_door(wing + Vector3(0, 0.2, 0.65), 0.4, 0.8, Vector3.BACK)
			_wattle(Vector3(-1.9, y, 1.9), Vector3(1.9, y, 1.9), 0.36)
			_wattle(Vector3(1.9, y, 1.9), Vector3(1.9, y, -1.6), 0.36)
			_rune_stone(Vector3(1.55, y, 1.35), 0.75, Vector3.BACK)
			_torch(Vector3(0.7, y, 1.5))
			_torch(Vector3(-0.7, y, 1.5))
			_top = top
