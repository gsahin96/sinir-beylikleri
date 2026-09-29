extends BuildingModel
## Dökümhane — low-poly (stil denemesi) (en fazla seviye 5). 1 bacalı taş demirci ocağı + örs,
## 2 dökümhane binası + ocak + cevher yığını, 3 büyük döküm salonu + yüksek fırın kulesi + iki baca + külçeler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_box(Vector3(1.8, 1.2, 1.5), Vector3(-0.3, y, -0.5), "stone")
			_door(Vector3(-0.3, y, 0.25), 0.55, 0.9, Vector3.BACK)
			_roof(2.2, 1.9, 0.5, y + 1.2, Vector3(-0.3, 0, -0.5))
			_box(Vector3(0.4, 2.3, 0.4), Vector3(0.4, y, -0.9), "stone_dark")
			_anvil(Vector3(0.9, y, 0.9))
			_ore(Vector3(-1.2, y, 1.1))
			_top = y + 2.4
		2:
			_box(Vector3(2.6, 1.45, 1.9), Vector3(-0.4, y, -0.7), "stone")
			for x: float in [-1.0, 0.2]:
				_arch(Vector3(x, y, 0.25), 0.6, 1.0, Vector3.BACK, "ember")
			_roof(3.0, 2.3, 0.6, y + 1.45, Vector3(-0.4, 0, -0.7))
			_box(Vector3(0.5, 2.9, 0.5), Vector3(0.6, y, -1.2), "stone_dark")
			_anvil(Vector3(1.2, y, 0.8))
			_ore(Vector3(-1.2, y, 1.15))
			_ingots(Vector3(0.2, y, 1.3))
			_top = y + 3.0
		3:
			_box(Vector3(2.4, 1.6, 2.2), Vector3(-0.6, y, -0.6), "stone")
			for x: float in [-1.3, -0.1]:
				_arch(Vector3(x, y, 0.5), 0.6, 1.1, Vector3.BACK, "ember")
			_box(Vector3(2.5, 0.1, 2.3), Vector3(-0.6, y + 1.6, -0.6), "trim")
			_roof(2.8, 2.6, 0.65, y + 1.7, Vector3(-0.6, 0, -0.6))
			# Yüksek fırın kulesi.
			_cylinder(Vector3(1.1, y, -0.6), 0.6, 2.4, "stone_dark", 8)
			_box(Vector3(0.35, 0.3, 0.1), Vector3(1.1, y + 0.3, -0.02), "ember")
			_cylinder(Vector3(1.1, y + 2.4, -0.6), 0.35, 0.8, "brick", 8)
			for x: float in [-1.4, 0.2]:
				_box(Vector3(0.35, 1.3, 0.35), Vector3(x, y + 2.0, -1.3), "stone_dark")
			_anvil(Vector3(1.3, y, 1.1))
			_ore(Vector3(-1.4, y, 1.25))
			_ingots(Vector3(0.1, y, 1.35))
			_ingots(Vector3(0.1, y + 0.1, 1.35))
			_top = y + 3.2


func _anvil(ground: Vector3) -> void:
	_box(Vector3(0.3, 0.3, 0.3), ground, "timber")
	_box(Vector3(0.45, 0.14, 0.2), ground + Vector3(0, 0.3, 0), "iron")


## Demir cevheri yığını (küçük piramit kutular).
func _ore(ground: Vector3) -> void:
	_box(Vector3(0.7, 0.2, 0.6), ground, "iron")
	_box(Vector3(0.45, 0.18, 0.4), ground + Vector3(0, 0.2, 0), "iron")
	_box(Vector3(0.2, 0.12, 0.2), ground + Vector3(0, 0.38, 0), "stone_dark")


## Külçe sırası.
func _ingots(ground: Vector3) -> void:
	for i in 3:
		_box(Vector3(0.3, 0.1, 0.14), ground + Vector3((i - 1) * 0.32, 0, 0), "iron")
