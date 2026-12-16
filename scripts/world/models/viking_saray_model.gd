extends "res://scripts/world/models/viking_model.gd"
## Konungshöll (Saray; çizim assets/buildings/viking/saray_*.png; köyün baskın yapılarından). Aşamalar: 1 taş temelli,
## yüksek padavra damlı kral salonu, girişte sundurma, kalkanlar; 2 salon + iki yan kanat, aralarında taş döşeli avlu,
## avlu kapısı; 3 altın süslü büyük kral salonu, yükseltilmiş orta dam, yan kanatlar, revak, avlu, kazık çit, run taşı.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.2, y, -0.5)
			var top := _hall(c, 3.1, 2.2, 1.25, false, "shingle", 1.45, 0.3, true)
			var wall := c + Vector3(0, 0.3, 0)
			# Giriş sundurması (+z ortasında, alınlığı +z'de).
			_hall(Vector3(c.x + 0.2, y, c.z + 1.5), 1.0, 0.8, 0.95, true, "shingle", 0.7, 0.2)
			_v_door(Vector3(c.x + 0.2, y + 0.2, c.z + 1.9), 0.45, 0.8, Vector3.BACK)
			_shield_row(wall + Vector3(1.56, 0.95, -0.7), wall + Vector3(1.56, 0.95, 0.7), 3, Vector3.RIGHT, 0.15)
			_window(wall + Vector3(-1.1, 1.05, 1.1), Vector3.BACK)
			_window(wall + Vector3(1.15, 1.05, 1.1), Vector3.BACK)
			_torch(Vector3(-0.6, y, 1.6))
			_torch(Vector3(0.9, y, 1.6))
			_top = top
		2:
			var top := _hall(Vector3(-0.25, y, -1.0), 3.4, 1.8, 1.4, false, "shingle", 1.7, 0.3, true)
			_hall(Vector3(-1.4, y, 0.65), 1.0, 1.6, 1.0, true, "shingle", 0.9, 0.2)
			_hall(Vector3(1.25, y, 0.5), 1.1, 1.4, 1.0, true, "shingle", 0.95, 0.2)
			_flagstones(Vector2(1.5, 1.8), Vector3(-0.1, y, 0.75))
			_v_door(Vector3(-0.25, y + 0.3, -0.1), 0.6, 1.05, Vector3.BACK)
			_window(Vector3(0.75, y + 1.4, -0.1), Vector3.BACK)
			_window(Vector3(-1.2, y + 1.4, -0.1), Vector3.BACK)
			_v_door(Vector3(-1.4, y + 0.2, 1.45), 0.4, 0.8, Vector3.BACK)
			_v_door(Vector3(1.25, y + 0.2, 1.2), 0.4, 0.8, Vector3.BACK)
			_shield(Vector3(1.8, y + 0.85, 0.5), Vector3.RIGHT, 0.15, "shield_blue")
			# Avlu kapısı.
			for x: float in [-0.65, 0.45]:
				_box(Vector3(0.12, 1.2, 0.12), Vector3(x, y, 1.75), "wood_dark")
			_box(Vector3(1.35, 0.12, 0.16), Vector3(-0.1, y + 1.15, 1.75), "wood_dark")
			_torch(Vector3(-0.85, y, 1.85))
			_torch(Vector3(0.65, y, 1.85))
			_top = top
		3:
			var c := Vector3(-0.3, y, -1.0)
			_box(Vector3(3.4, 0.3, 1.9), c, "stone")
			_plank_walls(c + Vector3(0, 0.3, 0), 3.3, 1.8, 1.55)
			var top := _v_roof(3.3, 1.8, 2.05, y + 1.85, Vector3(c.x, 0, c.z), false, "shingle", true)
			# Altın alınlık ve mahya süsleri.
			_box(Vector3(3.5, 0.08, 0.06), c + Vector3(0, 1.85, 0.97), "gold")
			_box(Vector3(0.06, 0.08, 2.0), c + Vector3(1.72, 1.85, 0), "gold")
			_hall(Vector3(c.x - 0.4, y + 2.55, c.z), 1.0, 0.9, 0.55, true, "shingle", 0.8, 0.0, true)
			_window(Vector3(c.x - 0.4, y + 2.95, c.z + 0.46), Vector3.BACK, 0.2, 0.16)
			# Revak (+z yüzünde).
			for x: float in [-1.4, -0.7, 0.0, 0.7, 1.4]:
				_box(Vector3(0.11, 1.15, 0.11), c + Vector3(x, 0.3, 1.25), "rune")
			var pent := _part(_model, Vector3(3.3, 0.08, 0.75), c + Vector3(0, 1.45, 1.15), _material("shingle"))
			pent.rotation.x = 0.35
			_v_door(c + Vector3(0, 0.3, 0.9), 0.65, 1.1, Vector3.BACK)
			_window(c + Vector3(1.0, 1.2, 0.9), Vector3.BACK)
			_window(c + Vector3(-1.0, 1.2, 0.9), Vector3.BACK)
			# Yan kanatlar ve avlu.
			_hall(Vector3(-1.45, y, 0.75), 0.9, 1.4, 1.0, true, "shingle", 0.85, 0.2)
			_hall(Vector3(1.3, y, 0.6), 1.0, 1.3, 1.0, true, "thatch", 0.9, 0.2)
			_v_door(Vector3(-1.45, y + 0.2, 1.45), 0.36, 0.75, Vector3.BACK)
			_v_door(Vector3(1.3, y + 0.2, 1.25), 0.36, 0.75, Vector3.BACK)
			_flagstones(Vector2(1.5, 1.6), Vector3(-0.1, y, 0.85))
			_palisade(Vector3(-1.9, y, 1.9), Vector3(-0.6, y, 1.9), 0.8)
			_palisade(Vector3(0.45, y, 1.9), Vector3(1.9, y, 1.9), 0.8)
			_rune_stone(Vector3(0.2, y, 1.4), 0.75, Vector3.BACK)
			_shield_row(Vector3(0.65, y + 0.45, 1.98), Vector3(1.65, y + 0.45, 1.98), 3, Vector3.BACK, 0.14)
			_torch(Vector3(-0.75, y, 1.65))
			_torch(Vector3(0.6, y, 1.65))
			_top = maxf(top, y + 3.9)
