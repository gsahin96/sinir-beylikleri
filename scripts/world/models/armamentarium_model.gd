extends RomanModel
## Armamentarium (Roma'da Silahhane): donanımın geliştirildiği cephanelik. Referans:
## assets/buildings/roma/silahhane_1..3.png. Aşamalar: 1 kiremit sundurmalı atölye, örs, mızrak rafları, kırmızı
## kalkanlar; 2 duvarında kırmızı kalkanlar asılı taş cephanelik, raflar, sandıklar; 3 mazgallı duvarlı avlu, kare
## kule, kemerli kapılar, zırh sergileri, sancak.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_workshop(y)
		2:
			_build_armory(y)
		3:
			_build_armamentarium(y)


## Zırh sergisi: direk üstünde göğüslük, miğfer, yanında kalkan.
func _armor_stand(g: Vector3) -> void:
	_box(Vector3(0.05, 0.55, 0.05), g, "timber")
	_box(Vector3(0.26, 0.3, 0.14), g + Vector3(0, 0.45, 0), "iron")
	_box(Vector3(0.14, 0.14, 0.14), g + Vector3(0, 0.78, 0), "bronze")
	_box(Vector3(0.04, 0.06, 0.12), g + Vector3(0, 0.92, 0), "trim")


## Kalkan sehpası: önde eğik duran iki kalkan.
func _shield_stack(g: Vector3) -> void:
	_box(Vector3(0.5, 0.06, 0.2), g, "timber")
	for i in 2:
		_scutum(g + Vector3(-0.12 + i * 0.24, 0.48, 0.0), Vector3.BACK, 1.0)


func _build_workshop(y: float) -> void:
	_shed(Vector3(0.05, y, -0.55), 1.8, 1.3, 1.05, false, 0.35)
	_anvil(Vector3(0.0, y, -0.45))
	_box(Vector3(0.7, 0.4, 0.35), Vector3(0.0, y, -1.0), "stone")
	_box(Vector3(0.4, 0.04, 0.2), Vector3(0.0, y + 0.4, -1.0), "ember")
	_spear_rack(Vector3(-1.25, y, 0.15), 4, 0.6)
	_spear_rack(Vector3(1.3, y, 0.35), 3, 0.5)
	_shield_stack(Vector3(-0.4, y, 0.75))
	_shield_stack(Vector3(0.75, y, 1.05))
	_box(Vector3(0.6, 0.35, 0.3), Vector3(0.3, y, 0.35), "timber")
	_barrel(Vector3(-1.3, y, 1.1))
	_top = 1.45


func _build_armory(y: float) -> void:
	var c := Vector3(-0.15, y, -0.55)
	_house(c, 2.1, 1.4, 1.15, false, "stone", 0.48)
	_arch(c + Vector3(-0.2, 0, 0.7), 0.5, 0.8, Vector3.BACK, "door")
	for x: float in [-0.85, 0.45, 0.8]:
		_scutum(Vector3(x, y + 1.0, c.z + 0.7), Vector3.BACK)
	for z: float in [-0.85, -0.25]:
		_scutum(Vector3(c.x + 1.05, y + 1.0, z), Vector3.RIGHT)
	_spear_rack(Vector3(-1.1, y, 0.65), 4, 0.6)
	_anvil(Vector3(0.45, y, 0.55))
	_box(Vector3(0.7, 0.35, 0.32), Vector3(-0.2, y, 0.9), "timber")
	_crates([Vector3(1.25, y, 0.6), Vector3(1.25, y, 1.0), Vector3(1.25, y + 0.24, 0.8)], 0.3, "timber")
	_top = 1.75


func _build_armamentarium(y: float) -> void:
	var half := 1.75
	_paving(Vector2(3.5, 3.5), Vector3(0, y, 0))
	# Mazgallı çevre duvarı: önde kemerli kapı açıklığı.
	_crenel_wall(Vector3(-half, y, -half), Vector3(half, y, -half), 0.8, 0.2)
	_crenel_wall(Vector3(half, y, -half), Vector3(half, y, half), 0.8, 0.2)
	_crenel_wall(Vector3(-half, y, half), Vector3(-half, y, -half), 0.8, 0.2)
	_crenel_wall(Vector3(half, y, half), Vector3(0.45, y, half), 0.8, 0.2)
	_crenel_wall(Vector3(-0.45, y, half), Vector3(-half, y, half), 0.8, 0.2)
	var gate := Vector3(0, y, half)
	_box(Vector3(0.95, 1.1, 0.34), gate, "stone")
	_arch(gate + Vector3(0, 0, 0.14), 0.5, 0.8, Vector3.BACK, "door")
	_merlons(gate + Vector3(-0.42, 0, 0), gate + Vector3(0.42, 0, 0), y + 1.1, "stone", 0.18, 0.3)
	_scutum(gate + Vector3(0, 1.05, 0.17), Vector3.BACK, 0.8)
	# Kare kule (sol arka).
	var tower := Vector3(-1.05, y, -1.05)
	_box(Vector3(0.9, 2.1, 0.9), tower, "stone")
	_box(Vector3(1.0, 0.1, 1.0), tower + Vector3(0, 2.1, 0), "stone_dark")
	_merlons(tower + Vector3(-0.45, 0, 0.45), tower + Vector3(0.45, 0, 0.45), y + 2.2, "stone", 0.18, 0.3)
	_merlons(tower + Vector3(0.45, 0, 0.45), tower + Vector3(0.45, 0, -0.45), y + 2.2, "stone", 0.18, 0.3)
	_window(tower + Vector3(0, 1.75, 0.45), Vector3.BACK, 0.18, 0.28)
	_window(tower + Vector3(0.45, 1.75, 0), Vector3.RIGHT, 0.18, 0.28)
	_banner(tower + Vector3(0, 2.2, 0), 0.9)
	# Ana cephanelik binası (sağ arka): kemerli kapılar, kalkanlar.
	var hall := Vector3(0.55, y, -0.85)
	_house(hall, 1.9, 1.3, 1.15, false, "stone", 0.45)
	for x: float in [-0.45, 0.35]:
		_arch(hall + Vector3(x, 0, 0.65), 0.42, 0.75, Vector3.BACK, "door")
	for x: float in [-0.05, 0.75]:
		_scutum(hall + Vector3(x, 1.0, 0.65), Vector3.BACK, 0.8)
	# Avluda zırh sergileri ve raflar.
	_armor_stand(Vector3(-0.8, y, 0.45))
	_armor_stand(Vector3(-0.4, y, 0.6))
	_spear_rack(Vector3(0.7, y, 0.6), 3, 0.55)
	_shield_stack(Vector3(1.2, y, 1.1))
	_top = 2.4 + 0.9
