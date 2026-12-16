extends "res://scripts/world/models/viking_model.gd"
## Vígsmiðja (Viking Kuşatma Atölyesi; 2026-12-16, medeniyete göre). Aşamalar: 1 çimen damlı açık sundurma, kütükler,
## yarım koçbaşı; 2 tahta atölye (çimen dam), ocak, çatılı koçbaşı, tahta istifi; 3 kazık çitli avlu, padavra damlı
## büyük atölye ve yan sundurma, mancınık, koçbaşı, kalkan sırası, meşaleler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.7, y, -0.85)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.1, 1.1, 0.1), c + Vector3(sx * 0.95, 0, sz * 0.65), "wood_dark")
			_v_roof(2.1, 1.5, 0.8, y + 1.1, Vector3(c.x, 0, c.z), false, "turf")
			_log_pile(Vector3(-0.8, y, -0.85), 1.4, 2)
			_ram(Vector3(0.55, y, 0.85), false)
			_planks(Vector3(1.3, y, -0.6), 0.8, 3)
			_top = y + 1.95
		2:
			var c := Vector3(-0.6, y, -0.9)
			var top := _hall(c, 2.3, 1.6, 1.15, false, "turf", 1.05, 0.2)
			_v_door(c + Vector3(0.25, 0.2, 0.8), 0.75, 0.9, Vector3.BACK)
			_window(c + Vector3(1.15, 1.05, 0.0), Vector3.RIGHT)
			_forge(Vector3(1.4, y, -1.2), 0.5)
			_ram(Vector3(0.65, y, 0.95), true)
			_wheel(Vector3(1.55, y, -0.2), Vector3.RIGHT, 0.26)
			_planks(Vector3(-1.2, y, 0.95), 0.9, 4)
			_top = top
		3:
			var e := 1.85
			var c := Vector3(-0.7, y, -1.05)
			var top := _hall(c, 2.3, 1.5, 1.3, false, "shingle", 1.15, 0.3, true)
			_v_door(c + Vector3(0.3, 0.3, 0.75), 0.8, 1.0, Vector3.BACK)
			_shield_row(c + Vector3(-0.85, 1.25, 0.78), c + Vector3(-0.35, 1.25, 0.78), 2, Vector3.BACK)
			var c2 := Vector3(-1.3, y, 0.55)
			for sz: float in [-1.0, 1.0]:
				_box(Vector3(0.1, 1.0, 0.1), c2 + Vector3(0.45, 0, sz * 0.55), "wood_dark")
			_box(Vector3(0.1, 1.0, 1.2), c2 + Vector3(-0.45, 0, 0), "wood")
			_v_roof(1.1, 1.3, 0.6, y + 1.0, Vector3(c2.x, 0, c2.z), true, "turf")
			_palisade(Vector3(-e, y, e), Vector3(e, y, e), 0.5)
			_palisade(Vector3(e, y, -e), Vector3(e, y, -0.3), 0.5)
			_palisade(Vector3(e, y, 0.6), Vector3(e, y, e), 0.5)
			_catapult(Vector3(0.9, y, 0.0))
			_ram(Vector3(0.45, y, 1.15), true)
			_torch(Vector3(e - 0.15, y, 0.45), 0.9)
			_torch(Vector3(e - 0.15, y, -0.15), 0.9)
			_top = top
