extends "res://scripts/world/models/viking_model.gd"
## Skemma (Depo; çizim assets/buildings/viking/depo_*.png). Aşamalar: 1 dört direkli çimen damlı açık sundurma, altında
## kütükler, yanında tuğla ve demir çubuk yığını; 2 taş temelli çimen damlı tahta depo, fıçılar, sandık, kütük istifi;
## 3 iki kanatlı L biçimli padavra damlı büyük depo, ahşap vinç, kütükler, demir, tuğla, fıçılar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.35, y, -0.3)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.12, 1.35, 0.12), c + Vector3(sx * 1.15, 0, sz * 0.95), "wood_dark")
			_v_roof(2.5, 2.1, 0.55, y + 1.35, Vector3(c.x, 0, c.z), true, "turf")
			_log_pile(c + Vector3(0, 0, 0.1), 1.6, 3)
			_bricks(Vector3(1.35, y, 0.2))
			_box(Vector3(0.42, 0.06, 0.42), Vector3(1.35, y, 0.2), "timber")
			_ingots(Vector3(0.7, y, 1.35))
			_ingots(Vector3(1.0, y, 1.5))
			_top = y + 2.1
		2:
			var c := Vector3(-0.3, y, -0.35)
			var top := _hall(c, 2.6, 2.4, 1.3, true, "turf", 1.45)
			var wall := c + Vector3(0, 0.25, 0)
			_v_door(wall + Vector3(0, 0, 1.2), 0.7, 1.0, Vector3.BACK)
			_window(wall + Vector3(1.3, 1.0, -0.3), Vector3.RIGHT)
			_barrel(Vector3(0.75, y, 1.35))
			_barrel(Vector3(1.05, y, 1.2))
			_barrel(Vector3(0.95, y, 1.55))
			_box(Vector3(0.32, 0.3, 0.32), Vector3(1.5, y, 1.5), "plank")
			_woodpile(Vector3(1.55, y, 0.3), 0.8, false)
			_wall_lamp(wall + Vector3(-0.6, 0.8, 1.2), Vector3.BACK)
			_top = top
		3:
			# Arka kanat x boyunca, sağ kanat z boyunca (alınlığı +z'de); aralarında avlu.
			var top := _hall(Vector3(-0.35, y, -1.0), 3.2, 1.8, 1.5, false, "shingle", 1.5, 0.3, false)
			_hall(Vector3(1.05, y, 0.35), 1.6, 2.3, 1.4, true, "shingle", 1.35, 0.3)
			_v_door(Vector3(-0.8, y + 0.3, -0.1), 0.65, 1.05, Vector3.BACK)
			_v_door(Vector3(1.05, y + 0.3, 1.5), 0.6, 1.0, Vector3.BACK)
			_window(Vector3(0.3, y + 1.35, -0.1), Vector3.BACK)
			_window(Vector3(1.85, y + 1.3, 0.3), Vector3.RIGHT)
			# Ahşap vinç ve yükü.
			_box(Vector3(0.12, 1.7, 0.12), Vector3(-0.2, y, 0.6), "wood_dark")
			var arm := _part(_model, Vector3(0.09, 1.0, 0.09), Vector3(-0.45, y + 1.5, 0.6), _material("wood_dark"))
			arm.rotation.z = 1.1
			_box(Vector3(0.03, 0.6, 0.03), Vector3(-0.85, y + 1.12, 0.6), "iron")
			_box(Vector3(0.26, 0.22, 0.26), Vector3(-0.85, y + 0.9, 0.6), "plank")
			_log_pile(Vector3(-1.1, y, 1.35), 1.0, 2)
			_ingots(Vector3(-0.1, y, 1.55))
			_bricks(Vector3(0.25, y, 1.05))
			_barrel(Vector3(-1.5, y, 0.5))
			_barrel(Vector3(-1.6, y, 0.85))
			_torch(Vector3(0.45, y, 1.6))
			_top = top
