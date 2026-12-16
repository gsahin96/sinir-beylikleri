extends "res://scripts/world/models/viking_model.gd"
## Jardhus (Sığınak; çizim assets/buildings/viking/siginak_*.png; küçük, alçak bina). Aşamalar: 1 çimenli toprak
## höyük, eğik tahta kapak, taşlar, fıçı; 2 daha büyük höyük, taş kaplı girişte tahta kapı, taş havalandırma, kütük
## kenarlık; 3 kuru taş istinat duvarlı höyük, büyük kapı, havalandırma bacası, run taşı, taş döşeli giriş.


## Çimenli höyük: toprak taban + çimen kubbe.
func _turf_mound(c: Vector3, r: float, h: float) -> void:
	_mound(c, r, h, "turf")
	_mound(c + Vector3(0, 0, 0), r * 1.04, h * 0.35, "earth")


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_turf_mound(Vector3(-0.3, y, -0.3), 1.5, 0.95)
			var hatch := _part(_model, Vector3(0.75, 0.06, 0.65), Vector3(0.35, y + 0.35, 0.75), _material("door"))
			hatch.rotation.x = -0.55
			for z: float in [0.6, 0.9]:
				var band := _part(_model, Vector3(0.78, 0.03, 0.05), Vector3(0.35, y + 0.2 + (z - 0.6), z + 0.1),
						_material("iron"))
				band.rotation.x = -0.55
			for p: Vector3 in [Vector3(-1.2, y, 0.9), Vector3(1.1, y, -0.6), Vector3(-0.9, y, 1.2)]:
				_box(Vector3(0.22, 0.14, 0.2), p, "stone")
			_barrel(Vector3(1.2, y, 1.0))
			_top = y + 1.0
		2:
			_turf_mound(Vector3(-0.35, y, -0.4), 1.75, 1.15)
			# Taş kaplı giriş: iki yan duvar, kapı.
			for x: float in [-0.05, 0.85]:
				_box(Vector3(0.24, 0.85, 0.9), Vector3(x, y, 0.95), "stone")
			_v_door(Vector3(0.4, y, 0.7), 0.55, 0.8, Vector3.BACK)
			_box(Vector3(1.15, 0.16, 0.3), Vector3(0.4, y + 0.85, 0.75), "stone_dark")
			_box(Vector3(0.36, 0.45, 0.36), Vector3(-0.55, y + 0.95, -0.55), "stone")
			_box(Vector3(0.42, 0.06, 0.42), Vector3(-0.55, y + 1.4, -0.55), "stone_dark")
			_log_pile(Vector3(-1.0, y, 1.45), 1.1, 1)
			_wall_lamp(Vector3(0.85, y + 0.6, 1.4), Vector3.BACK)
			_top = y + 1.6
		3:
			_stone_run(Vector3(-1.75, y, 1.3), Vector3(-0.2, y, 1.3), 0.7, 0.4)
			_stone_run(Vector3(1.3, y, 1.3), Vector3(1.3, y, -1.6), 0.7, 0.4)
			_stone_run(Vector3(-1.75, y, 1.3), Vector3(-1.75, y, -1.6), 0.55, 0.35)
			_turf_mound(Vector3(-0.25, y + 0.3, -0.3), 1.7, 1.2)
			_box(Vector3(2.9, 0.4, 2.7), Vector3(-0.25, y, -0.3), "earth")
			for x: float in [0.15, 1.05]:
				_box(Vector3(0.26, 1.05, 0.5), Vector3(x, y, 1.25), "stone")
			_v_door(Vector3(0.6, y, 1.05), 0.6, 0.9, Vector3.BACK)
			_box(Vector3(1.2, 0.18, 0.5), Vector3(0.6, y + 1.0, 1.15), "stone_dark")
			_flagstones(Vector2(1.0, 0.55), Vector3(0.6, y, 1.72))
			_box(Vector3(0.4, 0.55, 0.4), Vector3(-0.85, y + 1.2, -0.75), "stone")
			_box(Vector3(0.46, 0.07, 0.46), Vector3(-0.85, y + 1.75, -0.75), "stone_dark")
			_rune_stone(Vector3(-0.1, y + 1.0, -1.1), 0.75, Vector3.BACK)
			for x: float in [-0.25, 1.45]:
				var post := _part(_model, Vector3(0.1, 0.9, 0.1), Vector3(x, y, 1.6), _material("wood_dark"))
				post.rotation.x = -0.15
			_torch(Vector3(1.6, y, 1.75), 0.8)
			_top = y + 2.2
