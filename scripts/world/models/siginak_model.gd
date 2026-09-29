extends BuildingModel
## Sığınak — low-poly (stil denemesi). Toprak altı mahzen: 1 ahşap kapaklı küçük höyük,
## 2 taş çerçeveli kapılı büyük höyük, 3 kemerli taş girişli, bacalı büyük höyük + gözcü direği.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_mound(Vector3(-0.2, y, -0.3), 1.4, 0.7)
			_mound(Vector3(-0.2, y + 0.02, -0.3), 1.2, 0.72, "grass")
			_box(Vector3(0.8, 0.12, 0.8), Vector3(0.6, y, 0.9), "timber")
			_box(Vector3(0.1, 0.14, 0.7), Vector3(0.6, y + 0.12, 0.9), "door")
			_top = y + 0.8
		2:
			_mound(Vector3(0, y, -0.4), 1.7, 1.0)
			_mound(Vector3(0, y + 0.02, -0.4), 1.5, 1.02, "grass")
			_box(Vector3(1.2, 0.9, 0.5), Vector3(0, y, 0.95), "stone")
			_door(Vector3(0, y, 1.2), 0.6, 0.75, Vector3.BACK)
			_box(Vector3(1.3, 0.12, 0.6), Vector3(0, y + 0.9, 0.95), "stone_dark")
			_top = y + 1.1
		3:
			_mound(Vector3(0, y, -0.3), 1.85, 1.2)
			_mound(Vector3(0, y + 0.02, -0.3), 1.65, 1.22, "grass")
			_box(Vector3(1.5, 1.1, 0.6), Vector3(0, y, 1.1), "stone")
			_arch(Vector3(0, y, 1.4), 0.7, 0.95, Vector3.BACK)
			_box(Vector3(1.6, 0.14, 0.7), Vector3(0, y + 1.1, 1.1), "stone_dark")
			for x: float in [-0.7, 0.7]:
				_box(Vector3(0.22, 0.5, 0.22), Vector3(x, y + 0.9, -0.5), "stone_dark")
			_flag(Vector3(1.5, y, 1.4), 2.0, Vector2(0.5, 0.32))
			_top = y + 1.5
