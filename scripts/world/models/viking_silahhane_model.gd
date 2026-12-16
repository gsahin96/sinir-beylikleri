extends "res://scripts/world/models/viking_model.gd"
## Vapnhus (Silahhane; çizim assets/buildings/viking/silahhane_*.png). Aşamalar: 1 çimen damlı açık atölye, silah
## askıları, örs, küçük ocak (tüter), fıçı, kömür; 2 padavra damlı silahhane, yan duvarda kalkan sırası, mızrak ve balta
## askısı, bileği taşı; 3 ejder başlı silahhane, gözetleme kulesi, kalkanlı kazık çit, zırh askıları, silah rafları.


## Bileği taşı: çerçeve üstünde dik taş disk.
func _grindstone(g: Vector3) -> void:
	for sz: float in [-1.0, 1.0]:
		_box(Vector3(0.5, 0.06, 0.06), g + Vector3(0, 0.3, sz * 0.12), "wood_dark")
		for sx: float in [-1.0, 1.0]:
			_box(Vector3(0.05, 0.3, 0.05), g + Vector3(sx * 0.2, 0, sz * 0.12), "wood_dark")
	var disc := CylinderMesh.new()
	disc.top_radius = 0.22
	disc.bottom_radius = 0.22
	disc.height = 0.08
	disc.radial_segments = 12
	var d := _mesh(_model, disc, g + Vector3(0, 0.45, 0), _material("stone"))
	d.rotation.x = PI / 2.0


## Zırh askısı: direk, omuz çıtası, zincir zırh gövde, miğfer.
func _armor_stand(g: Vector3) -> void:
	_box(Vector3(0.05, 0.95, 0.05), g, "wood_dark")
	_box(Vector3(0.36, 0.05, 0.06), g + Vector3(0, 0.8, 0), "wood_dark")
	_box(Vector3(0.3, 0.4, 0.16), g + Vector3(0, 0.42, 0), "iron")
	_dome(g + Vector3(0, 0.95, 0), 0.1, "iron")


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.35, y, -0.4)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.12, 1.3, 0.12), c + Vector3(sx * 1.1, 0, sz * 0.95), "wood_dark")
			_box(Vector3(2.2, 1.1, 0.1), c + Vector3(0, 0, -0.95), "wood")
			var top := _v_roof(2.4, 2.1, 0.5, y + 1.3, Vector3(c.x, 0, c.z), true, "turf")
			_weapon_rack(c + Vector3(-0.3, 0, -0.75), true)
			_anvil(c + Vector3(0.0, 0, 0.45))
			_forge(c + Vector3(0.8, 0, -0.4), 0.5)
			_barrel(Vector3(1.45, y, 1.1))
			_mound(Vector3(0.6, y, 1.35), 0.25, 0.12, "coal")
			_woodpile(Vector3(-1.45, y, 1.2), 0.6, false)
			_top = top
		2:
			var c := Vector3(-0.4, y, -0.5)
			var top := _hall(c, 2.6, 2.4, 1.35, true, "shingle", 1.6, 0.2)
			var wall := c + Vector3(0, 0.2, 0)
			_v_door(wall + Vector3(0, 0, 1.2), 0.7, 1.05, Vector3.BACK)
			_shield_row(wall + Vector3(1.32, 0.95, -0.85), wall + Vector3(1.32, 0.95, 0.85), 4, Vector3.RIGHT, 0.17)
			_window(wall + Vector3(-0.8, 1.05, 1.2), Vector3.BACK)
			_weapon_rack(Vector3(1.4, y, 1.0), true)
			_grindstone(Vector3(0.3, y, 1.55))
			_shield(Vector3(-1.2, y + 0.22, 1.35), Vector3.BACK, 0.2, "shield_blue")
			_wall_lamp(wall + Vector3(0.55, 0.85, 1.2), Vector3.BACK)
			_top = top
		3:
			var c := Vector3(-0.55, y, -0.65)
			var top := _hall(c, 2.4, 2.2, 1.45, true, "shingle", 1.75, 0.25, true)
			var wall := c + Vector3(0, 0.25, 0)
			_v_door(wall + Vector3(0, 0, 1.1), 0.65, 1.05, Vector3.BACK)
			_shield_row(wall + Vector3(-0.8, 1.35, 1.12), wall + Vector3(0.8, 1.35, 1.12), 4, Vector3.BACK, 0.14)
			_shield_row(wall + Vector3(1.22, 0.95, -0.7), wall + Vector3(1.22, 0.95, 0.7), 3, Vector3.RIGHT, 0.15)
			_watch_tower(Vector3(1.2, y, -1.2), 2.0, 0.85)
			var e := 1.88
			_palisade(Vector3(-0.2, y, e), Vector3(e, y, e), 0.75)
			_palisade(Vector3(e, y, e), Vector3(e, y, -0.5), 0.75)
			_shield_row(Vector3(0.3, y + 0.5, e + 0.08), Vector3(1.6, y + 0.5, e + 0.08), 4, Vector3.BACK, 0.15)
			_armor_stand(Vector3(0.6, y, 0.85))
			_armor_stand(Vector3(1.0, y, 0.85))
			_weapon_rack(Vector3(-1.3, y, 1.2), true)
			_barrel(Vector3(1.5, y, 0.3))
			_torch(Vector3(-0.2, y, 1.6))
			_top = maxf(top, y + 3.4)
