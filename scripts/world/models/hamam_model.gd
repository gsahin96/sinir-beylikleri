extends BuildingModel
## Hamam — low-poly (stil denemesi). 1 tek kubbeli küçük taş hamam, 2 büyük kubbe + iki küçük kubbe
## (sıcaklık/soğukluk), 3 büyük kubbe + üç küçük kubbe + kırma çatılı giriş (camekân) + baca.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_box(Vector3(2.0, 1.2, 2.0), Vector3(0, y, -0.2), "stone")
			_door(Vector3(0, y, 0.8), 0.55, 0.9, Vector3.BACK)
			_box(Vector3(1.4, 0.2, 1.4), Vector3(0, y + 1.2, -0.2), "stone")
			_dome(Vector3(0, y + 1.4, -0.2), 0.75, "lead")
			_box(Vector3(0.25, 0.8, 0.25), Vector3(0.8, y + 1.2, -1.0), "stone_dark")
			_top = y + 2.2
		2:
			_box(Vector3(2.0, 1.4, 2.0), Vector3(-0.5, y, -0.6), "stone")
			_box(Vector3(1.4, 0.22, 1.4), Vector3(-0.5, y + 1.4, -0.6), "stone")
			_dome(Vector3(-0.5, y + 1.62, -0.6), 0.8, "lead")
			_box(Vector3(1.1, 1.05, 2.0), Vector3(1.05, y, -0.6), "stone")
			for z: float in [-1.05, -0.15]:
				_dome(Vector3(1.05, y + 1.05, z), 0.38, "lead")
			_door(Vector3(-0.5, y, 0.4), 0.6, 0.95, Vector3.BACK)
			_window(Vector3(1.6, y + 0.8, -0.6), Vector3.RIGHT, 0.22, 0.28)
			_top = y + 2.5
		3:
			# Sıcaklık (büyük kubbe) arkada, halvetler yanda, camekân (giriş) önde.
			_box(Vector3(2.2, 1.6, 1.9), Vector3(-0.4, y, -0.9), "stone")
			_box(Vector3(1.6, 0.25, 1.6), Vector3(-0.4, y + 1.6, -0.9), "stone")
			_dome(Vector3(-0.4, y + 1.85, -0.9), 0.85, "lead")
			_box(Vector3(0.08, 0.3, 0.08), Vector3(-0.4, y + 2.65, -0.9), "timber")
			_box(Vector3(1.0, 1.15, 1.9), Vector3(1.2, y, -0.9), "stone")
			for z: float in [-1.4, -0.9, -0.4]:
				_dome(Vector3(1.2, y + 1.15, z), 0.3, "lead")
			_box(Vector3(2.6, 1.3, 1.3), Vector3(0.0, y, 0.75), "plaster")
			_timber_frame(2.6, 1.3, y, 1.3, Vector3(0, 0, 0.75))
			_arch(Vector3(0, y, 1.4), 0.6, 1.0, Vector3.BACK)
			for x: float in [-0.8, 0.8]:
				_window(Vector3(x, y + 1.0, 1.4), Vector3.BACK, 0.26, 0.32)
			_roof(3.0, 1.7, 0.55, y + 1.3, Vector3(0, 0, 0.75))
			_box(Vector3(0.3, 1.1, 0.3), Vector3(-1.35, y + 1.6, -1.6), "stone_dark")
			_top = y + 2.95
