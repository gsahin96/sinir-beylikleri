extends BuildingModel
## Medrese — low-poly. 1 kubbeli tek dershane + önünde alçak avlu duvarı ve küçük havuz, 2 iki kubbeli dershane +
## yanda revak + avluda şadırvan, 3 büyük kubbeli dershane + kubbeli revak + minare + çeşme.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_domed_room(Vector3(-0.3, y, -0.6), Vector2(1.9, 1.7), 1.2, 0.72)
			_arch(Vector3(-0.3, y, 0.27), 0.55, 0.85, Vector3.BACK)
			_window(Vector3(0.67, y + 0.8, -0.6), Vector3.RIGHT, 0.24, 0.36)
			# Alçak avlu duvarı (önü açık) ve ortada küçük havuz.
			_box(Vector3(0.18, 0.4, 1.3), Vector3(-1.45, y, 0.95), "stone_dark")
			_box(Vector3(0.18, 0.4, 1.3), Vector3(1.0, y, 0.95), "stone_dark")
			_pool(Vector3(-0.3, y, 1.1), 0.3)
			_box(Vector3(0.75, 0.22, 0.26), Vector3(1.2, y, -0.1), "timber")  # bank
			_top = y + 2.35
		2:
			for x: float in [-1.0, 0.6]:
				_domed_room(Vector3(x, y, -1.0), Vector2(1.5, 1.5), 1.35, 0.6)
				_arch(Vector3(x, y, -0.25), 0.45, 0.85, Vector3.BACK)
			_window(Vector3(1.37, y + 0.9, -1.0), Vector3.RIGHT, 0.24, 0.36)
			# Sol yanda revak: direkler ve kurşun damlı sundurma.
			for z: float in [-0.05, 0.75, 1.55]:
				_box(Vector3(0.15, 1.05, 0.15), Vector3(-1.05, y, z), "plaster")
			_box(Vector3(0.9, 0.1, 2.0), Vector3(-1.4, y + 1.05, 0.75), "stone_dark")
			_roof(1.0, 2.1, 0.25, y + 1.15, Vector3(-1.4, 0, 0.75), "lead")
			_box(Vector3(0.7, 1.05, 2.0), Vector3(-1.5, y, 0.75), "plaster")
			# Avluda şadırvan.
			_fountain(Vector3(0.4, y, 0.9))
			_top = y + 2.6
		3:
			# Büyük dershane: kare gövde, kasnak, büyük kubbe, alem.
			_domed_room(Vector3(-0.4, y, -0.8), Vector2(2.3, 2.0), 1.6, 0.95)
			for z: float in [-1.3, -0.3]:
				_window(Vector3(0.77, y + 1.0, z), Vector3.RIGHT, 0.26, 0.5)
			# Önde üç bölmeli revak, her bölmenin üstünde küçük kubbe.
			_box(Vector3(2.4, 0.12, 0.85), Vector3(-0.4, y + 1.1, 0.65), "stone_dark")
			for x: float in [-1.55, -0.78, -0.02, 0.75]:
				_box(Vector3(0.16, 1.1, 0.16), Vector3(x, y, 0.98), "plaster")
			for x: float in [-1.17, -0.4, 0.37]:
				_arch(Vector3(x, y, 0.21), 0.45, 0.9, Vector3.BACK)
				_dome(Vector3(x, y + 1.22, 0.65), 0.32, "lead")
			# Minare (arka sağ): gövde, şerefe, külah.
			var m := Vector3(1.35, y, -1.45)
			_box(Vector3(0.6, 0.5, 0.6), m, "stone_dark")
			_cylinder(m + Vector3(0, 0.5, 0), 0.22, 2.4, "plaster", 10)
			_cylinder(m + Vector3(0, 2.3, 0), 0.34, 0.12, "stone_dark", 10)
			_cylinder(m + Vector3(0, 2.42, 0), 0.19, 0.55, "plaster", 10)
			_cone(m + Vector3(0, 2.97, 0), 0.24, 0.85, "lead", 10)
			_cylinder(m + Vector3(0, 3.82, 0), 0.03, 0.22, "awning", 6)
			# Ön sağda çeşme.
			_fountain(Vector3(1.2, y, 1.2))
			_top = y + 4.05


## Kare gövde + kasnak + kubbe + alem (dershane). `size`: gövdenin x/z ölçüsü.
func _domed_room(bottom: Vector3, size: Vector2, height: float, dome_radius: float) -> void:
	_box(Vector3(size.x + 0.15, 0.18, size.y + 0.15), bottom, "stone_dark")
	_box(Vector3(size.x, height, size.y), bottom + Vector3(0, 0.18, 0), "stone")
	_box(Vector3(size.x + 0.08, 0.08, size.y + 0.08), bottom + Vector3(0, 0.18 + height, 0), "trim")
	var drum_y := bottom.y + 0.26 + height
	_cylinder(Vector3(bottom.x, drum_y, bottom.z), dome_radius, 0.25, "plaster", 10)
	_dome(Vector3(bottom.x, drum_y + 0.25, bottom.z), dome_radius, "lead")
	_cylinder(Vector3(bottom.x, drum_y + 0.25 + dome_radius, bottom.z), 0.04, 0.3, "awning", 6)


## Taş kenarlı yuvarlak havuz.
func _pool(center: Vector3, radius: float) -> void:
	_cylinder(center, radius + 0.08, 0.18, "stone_dark", 10)
	_cylinder(center + Vector3(0, 0.04, 0), radius, 0.16, "water", 10)


## Şadırvan: sekizgen havuz, ortada taş gövde ve küçük kurşun kubbe.
func _fountain(center: Vector3) -> void:
	_pool(center, 0.38)
	_cylinder(center, 0.12, 0.55, "stone", 8)
	_dome(center + Vector3(0, 0.55, 0), 0.2, "lead")
