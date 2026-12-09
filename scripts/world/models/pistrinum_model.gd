extends RomanModel
## Pistrinum (Roma'da Değirmen): değirmen ve fırın. Referans: assets/buildings/roma/degirmen_1..3.png.
## Aşamalar: 1 açık sundurma altında eşeğin döndürdüğü kum saati biçimli taş değirmen, çuvallar; 2 sıvalı fırın evi,
## kubbeli ekmek fırını, yanında değirmen sundurması; 3 su çarklı taş değirmen evi, kanal, fırın ve bacası, araba.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_mill(y)
		2:
			_build_bakery(y)
		3:
			_build_watermill(y)


## Kum saati biçimli Roma değirmen taşı (meta + catillus).
func _millstone(g: Vector3) -> void:
	_cylinder(g, 0.34, 0.12, "stone_dark", 10)
	_cone(g + Vector3(0, 0.12, 0), 0.26, 0.4, "stone", 8)
	var top := CylinderMesh.new()
	top.top_radius = 0.26
	top.bottom_radius = 0.06
	top.height = 0.34
	top.radial_segments = 8
	_mesh(_model, top, g + Vector3(0, 0.62, 0), _material("stone"))
	_box(Vector3(0.9, 0.06, 0.06), g + Vector3(0, 0.5, 0), "timber")


func _build_mill(y: float) -> void:
	_shed(Vector3(0.15, y, -0.75), 1.7, 1.3, 1.2)
	_cylinder(Vector3(0, y, -0.1), 0.9, 0.02, "earth", 14)
	_millstone(Vector3(0, y, -0.1))
	_horse(Vector3(-0.35, y, 0.75), 1.0)
	_sacks(Vector3(-1.2, y, 0.9), 3)
	_sacks(Vector3(1.2, y, 1.1), 2)
	_top = 1.5


func _build_bakery(y: float) -> void:
	_house(Vector3(-0.45, y, -0.6), 1.5, 1.4, 1.1, false)
	_door(Vector3(-0.45, y, 0.1), 0.34, 0.6, Vector3.BACK)
	_window(Vector3(-0.95, y + 0.9, 0.1), Vector3.BACK, 0.22, 0.26)
	_shed(Vector3(0.85, y, -0.45), 1.1, 1.3, 0.9, true)
	_millstone(Vector3(0.85, y, -0.45))
	_kiln(Vector3(-1.1, y, 0.85), 0.42)
	_chimney(Vector3(-1.1, y + 0.4, 0.6), 0.45, 0.18)
	_box(Vector3(0.7, 0.35, 0.4), Vector3(0.2, y, 0.95), "timber")
	_sacks(Vector3(0.95, y, 1.05), 3)
	_top = 1.55


func _build_watermill(y: float) -> void:
	var h := 1.35
	_house(Vector3(0.25, y, -0.45), 2.0, 1.6, h, false, "stone", 0.5)
	_box(Vector3(2.0, 0.12, 1.6), Vector3(0.25, y + 0.62, -0.45), "stone_dark")
	_door(Vector3(0.55, y, 0.35), 0.36, 0.62, Vector3.BACK)
	_window(Vector3(-0.2, y + 1.15, 0.35), Vector3.BACK, 0.22, 0.26)
	_window(Vector3(1.25, y + 1.15, -0.45), Vector3.RIGHT, 0.22, 0.26)
	# Kanal ve çark (ön yüzün solunda).
	_channel(y, -1.9, 0.1, 0.75)
	_water_wheel_z(Vector3(-0.75, y + 0.62, 0.75), 0.62, 0.22)
	_box(Vector3(0.12, 0.65, 0.12), Vector3(-0.75, y, 0.55), "timber")
	# Fırın ve bacası (sağ arka), araba.
	_kiln(Vector3(1.4, y, 0.55), 0.34)
	_chimney(Vector3(1.0, y, -1.2), 1.95, 0.26)
	_cart(Vector3(0.55, y, 1.25))
	_sacks(Vector3(1.5, y, 1.25), 2)
	_top = h + 0.6
