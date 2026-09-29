extends BuildingModel
## Tahıl Ambarı — low-poly (stil denemesi). Direkler üstünde ahşap ambar (serender) geleneği:
## 1 küçük serender, 2 büyük serender + çuvallar, 3 taş ambar + serender + çuval yığınları.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_serender(Vector3(0, y, 0), 1.7, 1.4, 0.9, 1.0)
			_crates([Vector3(1.2, y, 1.0), Vector3(1.5, y, 1.25)], 0.3, "hay")
			_top = y + 0.9 + 1.0 + 0.7
		2:
			_serender(Vector3(-0.2, y, -0.3), 2.4, 1.8, 1.0, 1.25)
			_crates([Vector3(1.1, y, 1.1), Vector3(1.45, y, 1.1), Vector3(1.25, y + 0.25, 1.1), Vector3(-1.2, y, 1.2)],
					0.32, "hay")
			_top = y + 1.0 + 1.25 + 0.85
		3:
			# Arkada uzun taş ambar, önde serender.
			_box(Vector3(3.4, 1.4, 1.5), Vector3(0, y, -1.0), "stone")
			for x: float in [-1.0, 0.0, 1.0]:
				_door(Vector3(x, y, -0.25), 0.5, 0.95, Vector3.BACK)
			_roof(3.8, 1.9, 0.7, y + 1.4, Vector3(0, 0, -1.0))
			_serender(Vector3(0.8, y, 0.85), 1.5, 1.3, 0.8, 1.0)
			_crates([Vector3(-1.4, y, 0.5), Vector3(-1.05, y, 0.5), Vector3(-1.25, y + 0.25, 0.5),
					Vector3(-1.2, y, 1.0), Vector3(-0.85, y, 1.0)], 0.32, "hay")
			_top = y + 1.4 + 0.7


## Serender: dört direk üstünde farelere karşı tablalı ahşap ambar, kırma çatı.
func _serender(ground: Vector3, w: float, d: float, stilt: float, body_h: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := ground + Vector3(sx * (w / 2.0 - 0.15), 0, sz * (d / 2.0 - 0.15))
			_box(Vector3(0.12, stilt, 0.12), p, "timber")
			_box(Vector3(0.3, 0.05, 0.3), p + Vector3(0, stilt - 0.1, 0), "stone_dark")
	_box(Vector3(w, 0.1, d), ground + Vector3(0, stilt, 0), "timber")
	_box(Vector3(w - 0.1, body_h, d - 0.1), ground + Vector3(0, stilt + 0.1, 0), "hay")
	_timber_frame(w - 0.1, d - 0.1, ground.y + stilt + 0.1, body_h, Vector3(ground.x, 0, ground.z))
	_door(ground + Vector3(0.2, stilt + 0.1, d / 2.0 - 0.05), 0.4, body_h * 0.75, Vector3.BACK)
	_roof(w + 0.5, d + 0.5, 0.7, ground.y + stilt + 0.1 + body_h, Vector3(ground.x, 0, ground.z))
	# Merdiven.
	_box(Vector3(0.3, 0.06, stilt * 1.2), ground + Vector3(0.2, stilt * 0.45, d / 2.0 + 0.35), "timber")
