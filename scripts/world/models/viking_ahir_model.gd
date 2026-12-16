extends "res://scripts/world/models/viking_model.gd"
## Hesthus (Ahır; çizim assets/buildings/viking/ahir_*.png). Aşamalar: 1 çimen damlı, önü açık tahta ahır, at, saman,
## kova; 2 saman damlı ahır, yanda sundurma, örgü çitli padok, at, yalak; 3 taş alt katlı, çatkılı üst katlı, samanlık
## kapaklı padavra damlı ahır (mahyada at başları), çitli padok, saman yığınları, at, yalak.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.5, y, -0.5)
			_box(Vector3(2.2, 1.2, 0.12), c + Vector3(0, 0, -0.85), "wood")
			_box(Vector3(0.12, 1.2, 1.8), c + Vector3(-1.05, 0, 0), "wood")
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.12, 1.2, 0.12), c + Vector3(sx * 1.05, 0, sz * 0.85), "wood_dark")
			_box(Vector3(0.08, 0.5, 1.6), c + Vector3(0.0, 0, 0.0), "wood")
			var top := _v_roof(2.2, 1.8, 1.15, y + 1.2, Vector3(c.x, 0, c.z), true, "turf")
			_horse(Vector3(0.9, y, 0.9), -1.0)
			_hay_pile(Vector3(-0.9, y, 1.2), 0.4)
			_tub(Vector3(0.1, y, 1.4), 0.15, 0.2)
			_top = top
		2:
			var c := Vector3(-0.5, y, -0.6)
			var top := _hall(c, 2.5, 2.0, 1.2, false, "thatch", 1.4, 0.0, true)
			_v_door(c + Vector3(0.4, 0, 1.0), 0.65, 1.0, Vector3.BACK)
			_window(c + Vector3(1.25, 1.0, -0.2), Vector3.RIGHT)
			# Sol önde sundurma (saman).
			for x: float in [-1.75, -0.95]:
				_box(Vector3(0.1, 0.85, 0.1), Vector3(x, y, 0.95), "wood_dark")
			var shed := _part(_model, Vector3(1.0, 0.1, 0.75), Vector3(-1.35, y + 0.95, 0.75), _material("thatch"))
			shed.rotation.x = 0.3
			_hay_pile(Vector3(-1.35, y, 0.7), 0.32)
			_wattle(Vector3(-0.2, y, 1.85), Vector3(1.85, y, 1.85), 0.42)
			_wattle(Vector3(1.85, y, 1.85), Vector3(1.85, y, 0.6), 0.42)
			_horse(Vector3(0.75, y, 1.25), 1.0)
			_box(Vector3(0.7, 0.2, 0.25), Vector3(1.4, y, 0.85), "wood")
			_box(Vector3(0.6, 0.03, 0.17), Vector3(1.4, y + 0.19, 0.85), "water")
			_top = top
		3:
			var c := Vector3(-0.35, y, -0.6)
			_box(Vector3(2.5, 1.05, 2.1), c, "stone")
			_box(Vector3(2.7, 0.1, 2.3), c + Vector3(0, 1.05, 0), "wood_dark")
			_box(Vector3(2.6, 1.0, 2.2), c + Vector3(0, 1.15, 0), "plaster")
			for x: float in [-1.25, -0.4, 0.45, 1.25]:
				_box(Vector3(0.09, 1.0, 0.04), c + Vector3(x, 1.15, 1.11), "wood_dark")
			for z: float in [-1.05, 0.0, 1.05]:
				_box(Vector3(0.04, 1.0, 0.09), c + Vector3(1.31, 1.15, z), "wood_dark")
			for k: float in [-1.0, 1.0]:
				var b := _part(_model, Vector3(0.04, 1.1, 0.06), c + Vector3(1.32, 1.2, k * 0.5), _material("wood_dark"))
				b.rotation.x = k * 0.7
			var top := _v_roof(2.6, 2.2, 1.6, y + 2.15, Vector3(c.x, 0, c.z), true, "shingle", true)
			# Samanlık kapağı (+z alınlığında) ve kemerli ahır kapısı.
			_box(Vector3(0.6, 0.55, 0.06), c + Vector3(0, 2.2, 1.12), "door")
			_box(Vector3(0.5, 0.06, 0.4), c + Vector3(0, 2.75, 1.3), "wood_dark")
			_arch(c + Vector3(0.0, 0, 1.06), 0.75, 0.95, Vector3.BACK, "door")
			_window(c + Vector3(1.26, 0.8, -0.4), Vector3.RIGHT)
			_window(c + Vector3(1.32, 1.85, 0.5), Vector3.RIGHT)
			_fence(Vector3(-1.85, y, 1.85), Vector3(1.85, y, 1.85), 0.45)
			_fence(Vector3(1.85, y, 1.85), Vector3(1.85, y, 0.7), 0.45)
			_hay_pile(Vector3(-1.4, y, 1.2), 0.35)
			_hay_pile(Vector3(-0.9, y, 1.45), 0.28)
			_horse(Vector3(0.6, y, 1.35), 1.0)
			_box(Vector3(0.7, 0.2, 0.25), Vector3(1.45, y, 0.5), "wood")
			_box(Vector3(0.6, 0.03, 0.17), Vector3(1.45, y + 0.19, 0.5), "water")
			_wall_lamp(c + Vector3(0.55, 0.8, 1.06), Vector3.BACK)
			_top = top
