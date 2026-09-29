extends BuildingModel
## Silahhane — low-poly (stil denemesi). 1 ocaklı ahşap atölye + örs + silah askısı,
## 2 bacalı taş atölye + askılar + kalkanlar, 3 iki katlı cephanelik + kule çatı + kalkanlı cephe + askılar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_box(Vector3(2.0, 1.2, 1.6), Vector3(-0.4, y, -0.6), "plaster")
			_timber_frame(2.0, 1.6, y, 1.2, Vector3(-0.4, 0, -0.6))
			_door(Vector3(-0.4, y, 0.2), 0.55, 0.9, Vector3.BACK)
			_roof(2.4, 2.0, 0.55, y + 1.2, Vector3(-0.4, 0, -0.6))
			_box(Vector3(0.35, 1.9, 0.35), Vector3(0.3, y, -1.2), "stone_dark")
			_anvil(Vector3(0.9, y, 0.8))
			_rack(Vector3(-0.8, y, 1.1))
			_top = y + 2.0
		2:
			_box(Vector3(2.8, 1.5, 1.9), Vector3(-0.3, y, -0.7), "stone")
			_arch(Vector3(-0.7, y, 0.25), 0.7, 1.1, Vector3.BACK)
			_shield(Vector3(0.4, y + 0.95, 0.27), Vector3.BACK)
			_shield(Vector3(1.1, y + 0.95, -0.7), Vector3.RIGHT)
			_roof(3.2, 2.3, 0.65, y + 1.5, Vector3(-0.3, 0, -0.7))
			_box(Vector3(0.4, 2.6, 0.4), Vector3(0.6, y, -1.3), "stone_dark")
			_anvil(Vector3(1.2, y, 0.9))
			_rack(Vector3(-0.7, y, 1.2))
			_rack(Vector3(0.3, y, 1.25))
			_top = y + 2.7
		3:
			_box(Vector3(2.8, 1.5, 2.1), Vector3(-0.4, y, -0.6), "stone")
			_arch(Vector3(-0.4, y, 0.45), 0.8, 1.2, Vector3.BACK)
			for x: float in [-1.3, 0.5]:
				_shield(Vector3(x, y + 1.0, 0.47), Vector3.BACK)
			_box(Vector3(2.9, 0.1, 2.2), Vector3(-0.4, y + 1.5, -0.6), "trim")
			_box(Vector3(2.6, 1.05, 1.9), Vector3(-0.4, y + 1.6, -0.6), "plaster")
			_timber_frame(2.6, 1.9, y + 1.6, 1.05, Vector3(-0.4, 0, -0.6))
			for x: float in [-1.1, -0.4, 0.3]:
				_window(Vector3(x, y + 2.4, 0.37), Vector3.BACK, 0.26, 0.34)
			_roof(3.0, 2.3, 0.65, y + 2.65, Vector3(-0.4, 0, -0.6))
			# Kule (sağ ön köşe).
			_box(Vector3(0.9, 3.2, 0.9), Vector3(1.3, y, 0.4), "stone")
			_shield(Vector3(1.78, y + 2.3, 0.4), Vector3.RIGHT)
			_roof(1.2, 1.2, 0.9, y + 3.2, Vector3(1.3, 0, 0.4))
			_rack(Vector3(-1.2, y, 1.35))
			_rack(Vector3(-0.2, y, 1.4))
			_top = y + 4.1


func _anvil(ground: Vector3) -> void:
	_box(Vector3(0.3, 0.3, 0.3), ground, "timber")
	_box(Vector3(0.45, 0.14, 0.2), ground + Vector3(0, 0.3, 0), "iron")


## Silah askısı: iki direk, yatay kiriş, dikili mızraklar.
func _rack(ground: Vector3) -> void:
	for sx: float in [-0.4, 0.4]:
		_box(Vector3(0.07, 0.8, 0.07), ground + Vector3(sx, 0, 0), "timber")
	_box(Vector3(0.9, 0.07, 0.07), ground + Vector3(0, 0.7, 0), "timber")
	for i in 4:
		_box(Vector3(0.03, 1.1, 0.03), ground + Vector3(-0.3 + i * 0.2, 0, 0.06), "timber")
		_box(Vector3(0.06, 0.12, 0.04), ground + Vector3(-0.3 + i * 0.2, 1.1, 0.06), "iron")


## Yuvarlak kalkan: duvar yüzeyine yaslı disk (mavi, kırmızı göbek).
func _shield(center: Vector3, facing: Vector3) -> void:
	for layer: Array in [[0.28, "trim", 0.03], [0.1, "flag", 0.06]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = layer[0]
		mesh.bottom_radius = layer[0]
		mesh.height = 0.04
		mesh.radial_segments = 10
		var instance := _mesh(_model, mesh, center + facing * float(layer[2]), _material(layer[1]))
		instance.rotation = Vector3(PI / 2.0, 0, 0) if facing == Vector3.BACK else Vector3(0, 0, PI / 2.0)
