extends RomanModel
## Fabrica (Roma'da Dökümhane): demir dökümhanesi. Referans: assets/buildings/roma/dokumhane_1..3.png.
## Aşamalar: 1 sundurma altında korlu taş ocak ve körük, örs, kömür yığını, alet rafı; 2 kemerli ağzı korlu taş demirci
## evi, kısa baca, örs, külçeler; 3 yüksek taş fırın kulesi ve bacası, bitişik demirci evi, sundurmada külçe yığınları.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_forge(y)
		2:
			_build_smithy(y)
		3:
			_build_foundry(y)


## Taş ocak: üstü korlu, yanında körük.
func _hearth(g: Vector3) -> void:
	_box(Vector3(0.7, 0.5, 0.55), g, "stone")
	_box(Vector3(0.5, 0.05, 0.38), g + Vector3(0, 0.5, 0), "ember")
	_box(Vector3(0.4, 0.5, 0.3), g + Vector3(0, 0.55, -0.12), "stone")
	_box(Vector3(0.3, 0.16, 0.24), g + Vector3(-0.5, 0.25, 0), "door")


## Duvar boyu alet rafı (x boyunca).
func _tool_rack(g: Vector3) -> void:
	_box(Vector3(0.7, 0.75, 0.06), g, "timber")
	for i in 4:
		_box(Vector3(0.03, 0.4, 0.04), g + Vector3(-0.27 + i * 0.18, 0.25, 0.05), "iron")


## Kömür yığını.
func _coal(g: Vector3, r: float = 0.3) -> void:
	_mound(g, r, r * 0.6, "coal")


func _build_forge(y: float) -> void:
	_shed(Vector3(0.35, y, -0.7), 1.5, 1.1, 1.05, false, 0.35)
	_hearth(Vector3(-0.85, y, 0.05))
	_chimney(Vector3(-0.85, y + 1.05, -0.07), 0.35, 0.22, "stone")
	_anvil(Vector3(0.1, y, 0.45))
	_tool_rack(Vector3(0.45, y, -1.15))
	_coal(Vector3(1.0, y, 0.75))
	_box(Vector3(0.18, 0.1, 0.18), Vector3(0.6, y, 0.6), "iron")
	_box(Vector3(0.6, 0.3, 0.3), Vector3(-0.6, y, 0.75), "timber")
	_barrel(Vector3(1.2, y, -0.2))
	_top = 1.45


func _build_smithy(y: float) -> void:
	var c := Vector3(-0.2, y, -0.5)
	_house(c, 1.8, 1.4, 1.1, false, "stone", 0.45)
	_box(Vector3(1.0, 0.75, 0.06), c + Vector3(0.1, 0, 0.71), "stone_dark")
	_arch(c + Vector3(0.1, 0, 0.71), 0.75, 0.75, Vector3.BACK, "ember")
	_window(Vector3(0.71, y + 0.85, -0.5), Vector3.RIGHT, 0.22, 0.26)
	_chimney(c + Vector3(-0.5, 1.1, -0.2), 0.55, 0.28)
	_anvil(Vector3(0.2, y, 0.65))
	_tool_rack(Vector3(1.15, y, -0.6))
	_coal(Vector3(-1.1, y, 0.75), 0.32)
	_ingots(Vector3(0.95, y, 0.55))
	_crates([Vector3(-0.45, y, 0.9)], 0.3, "timber")
	_box(Vector3(0.5, 0.22, 0.25), Vector3(1.0, y, 1.1), "stone")
	_box(Vector3(0.4, 0.04, 0.16), Vector3(1.0, y + 0.2, 1.1), "water")
	_top = 1.75


func _build_foundry(y: float) -> void:
	# Yüksek taş fırın kulesi (sol arka) ve üstünde baca.
	var tower := Vector3(-0.95, y, -0.9)
	_box(Vector3(1.0, 1.7, 1.0), tower, "stone")
	_box(Vector3(1.1, 0.1, 1.1), tower + Vector3(0, 1.7, 0), "stone_dark")
	_arch(tower + Vector3(0, 0, 0.5), 0.36, 0.5, Vector3.BACK, "ember")
	_arch(tower + Vector3(0.5, 0.0, 0), 0.36, 0.5, Vector3.RIGHT, "ember")
	_chimney(tower + Vector3(0.15, 1.8, -0.1), 0.6, 0.32, "stone")
	# Bitişik demirci evi.
	var c := Vector3(0.45, y, -0.7)
	_house(c, 1.4, 1.3, 1.0, true, "stone", 0.45)
	_arch(c + Vector3(0, 0, 0.65), 0.5, 0.65, Vector3.BACK, "ember")
	_window(Vector3(1.16, y + 0.8, -0.7), Vector3.RIGHT, 0.22, 0.26)
	# Sundurma ve külçeler.
	_shed(Vector3(0.95, y, 0.65), 1.2, 0.9, 0.85, false, 0.3)
	_ingots(Vector3(0.75, y, 0.6))
	_ingots(Vector3(1.2, y, 0.7))
	_anvil(Vector3(-0.3, y, 0.35))
	_coal(Vector3(-1.1, y, 0.65), 0.34)
	_fence(Vector3(-1.6, y, 1.3), Vector3(0.2, y, 1.3), 0.35)
	for p: Vector3 in [Vector3(0.0, y, 1.0), Vector3(-0.6, y, 1.0)]:
		_crates([p], 0.28, "timber")
	_top = 2.5
