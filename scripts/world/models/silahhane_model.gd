extends OttomanModel
## Silahhane (çizim: art/gemini/bina_osm_silahhane.jpg). Aşamalar: 1 kiremit çatılı ahşap atölye, korlu taş ocak ve
## bacası, mızrak sehpası, örs, tezgâh, yuvarlak kalkanlar; 2 kiremit çatılı taş atölye, başlıklı baca, kemerli ağız,
## duvarda kırmızı-altın kalkanlar, mızrak sehpaları, bileği taşı, kılıç sandığı; 3 sancaklı mazgallı kule, iki katlı
## taş cephanelik, kemer kapılı avlu duvarı, zırh askıları, kalkanlar, mızrak rafları, ok hedefi.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.3, y, -0.6)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.1, 1.25, 0.1), c + Vector3(sx * 0.85, 0, sz * 0.75), "timber")
			_roof(2.1, 1.9, 0.75, y + 1.25, Vector3(c.x, 0, c.z))
			_box(Vector3(0.75, 0.75, 0.55), c + Vector3(-0.3, 0, -0.45), "stone")
			_arch(c + Vector3(-0.3, 0.25, -0.17), 0.35, 0.4, Vector3.BACK, "ember")
			_frustum(c + Vector3(-0.3, 0.75, -0.5), 0.2, 0.15, 1.2, "stone", 4)
			_smoke(c + Vector3(-0.3, 2.1, -0.5), 0.8)
			_box(Vector3(0.7, 0.35, 0.35), c + Vector3(0.45, 0, 0.1), "timber")
			_spear_frame(Vector3(-1.45, y, 0.35))
			_anvil(Vector3(-0.85, y, 0.75))
			_round_shield(Vector3(0.75, y + 0.2, 0.6), Vector3.RIGHT)
			_round_shield(Vector3(0.95, y + 0.2, 0.3), Vector3.RIGHT)
			_round_shield(Vector3(0.0, y + 0.03, 0.85), Vector3.UP)
			_top = y + 2.2
		2:
			var c := Vector3(-0.2, y, -0.55)
			var w := 2.0
			var d := 1.9
			var h := 1.45
			_box(Vector3(w, h, d), c, "stone")
			_roof(w + 0.5, d + 0.5, 0.95, y + h, Vector3(c.x, 0, c.z))
			_capped_chimney(Vector3(c.x - 0.55, y + h + 0.25, c.z - 0.45), 0.8, 1.0, 0.3)
			_stone_door(c + Vector3(-0.25, 0, d / 2.0), 0.55, 1.0, Vector3.BACK)
			_window(c + Vector3(0.55, 1.15, d / 2.0), Vector3.BACK, 0.2, 0.28)
			for z: float in [-0.35, 0.35]:
				_round_shield(c + Vector3(w / 2.0 + 0.03, 0.85, z), Vector3.RIGHT)
			_spear_frame(Vector3(-1.5, y, 0.55))
			_spear_frame(Vector3(-0.3, y, 1.55))
			# Bileği taşı ve kılıç sandığı.
			var stone := CylinderMesh.new()
			stone.top_radius = 0.2
			stone.bottom_radius = 0.2
			stone.height = 0.08
			stone.radial_segments = 10
			var wheel := _mesh(_model, stone, Vector3(0.65, y + 0.38, 0.85), _material("stone_dark"))
			wheel.rotation.x = PI / 2.0
			_box(Vector3(0.45, 0.2, 0.12), Vector3(0.65, y, 0.85), "timber")
			_crates([Vector3(1.35, y, 0.1)], 0.36, "plank")
			_box(Vector3(0.3, 0.03, 0.04), Vector3(1.35, y + 0.3, 0.1), "iron")
			_barrel(Vector3(0.25, y, 1.0))
			_top = y + h + 1.6
		3:
			var e := 1.8
			# Kuzeybatıda sancaklı mazgallı kule.
			var t := Vector3(-1.05, y, -1.05)
			_box(Vector3(1.2, 2.6, 1.2), t, "stone")
			_box(Vector3(1.28, 0.1, 1.28), t + Vector3(0, 2.6, 0), "stone_dark")
			for a: Array in [[Vector3(-0.6, 0, 0.6), Vector3(0.6, 0, 0.6)], [Vector3(0.6, 0, -0.6), Vector3(0.6, 0, 0.6)],
					[Vector3(-0.6, 0, -0.6), Vector3(0.6, 0, -0.6)], [Vector3(-0.6, 0, -0.6), Vector3(-0.6, 0, 0.6)]]:
				_merlons(t + (a[0] as Vector3), t + (a[1] as Vector3), y + 2.7, "stone", 0.2, 0.4)
			_box(Vector3(0.08, 0.3, 0.04), t + Vector3(0, 1.8, 0.61), "glass")
			_box(Vector3(0.04, 0.3, 0.08), t + Vector3(0.61, 1.8, 0), "glass")
			_flag(t + Vector3(-0.2, 2.7, -0.2), 1.1, Vector2(0.6, 0.38))
			# İki katlı cephanelik.
			var c := Vector3(0.25, y, -0.85)
			_box(Vector3(1.7, 1.9, 1.5), c, "stone")
			_box(Vector3(1.74, 0.07, 1.54), c + Vector3(0, 1.0, 0), "stone_dark")
			_roof(2.1, 1.9, 0.9, y + 1.9, Vector3(c.x, 0, c.z))
			for x: float in [-0.35, 0.4]:
				_stone_door(c + Vector3(x, 0, 0.75), 0.45, 0.85, Vector3.BACK)
			_window(c + Vector3(0.0, 1.65, 0.75), Vector3.BACK, 0.22, 0.3)
			_window(c + Vector3(0.85, 1.65, 0.0), Vector3.RIGHT, 0.22, 0.3)
			# Avlu duvarı, kemer kapı (+x).
			_wall_run(Vector3(-e, y, 0.0), Vector3(-e, y, e), 0.8)
			_wall_run(Vector3(-e, y, e), Vector3(e, y, e), 0.8)
			_wall_run(Vector3(e, y, -e), Vector3(e, y, 0.05), 0.8)
			_wall_run(Vector3(e, y, 0.85), Vector3(e, y, e), 0.8)
			_box(Vector3(0.3, 1.15, 0.95), Vector3(e, y, 0.45), "stone")
			_stone_door(Vector3(e + 0.15, y, 0.45), 0.45, 0.85, Vector3.RIGHT)
			for x: float in [-1.35, -0.95]:
				_round_shield(Vector3(x, y + 0.45, e + 0.12), Vector3.BACK)
			_armor_stand(Vector3(-0.35, y, 0.15))
			_armor_stand(Vector3(0.6, y, 0.15))
			_spear_frame(Vector3(-0.4, y, 1.25))
			_spear_rack(Vector3(1.2, y, -0.4), 4, 0.6)
			_box(Vector3(0.05, 0.6, 0.05), Vector3(1.15, y, 0.6), "timber")
			var face := CylinderMesh.new()
			face.top_radius = 0.2
			face.bottom_radius = 0.2
			face.height = 0.05
			face.radial_segments = 10
			var target := _mesh(_model, face, Vector3(1.15, y + 0.7, 0.6), _material("canvas"))
			target.rotation.z = PI / 2.0
			_top = y + 3.9


## Yuvarlak kalkan: kırmızı yüz, altın kenar ve göbek. `facing` yüzün baktığı yön (RIGHT, BACK veya UP).
func _round_shield(center: Vector3, facing: Vector3) -> void:
	for layer: Array in [[0.2, "gold", 0.0], [0.17, "flag", 0.012], [0.05, "gold", 0.024]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = float(layer[0])
		mesh.bottom_radius = float(layer[0])
		mesh.height = 0.03
		mesh.radial_segments = 12
		var disc := _mesh(_model, mesh, center + facing * float(layer[2]), _material(str(layer[1])))
		if facing == Vector3.RIGHT:
			disc.rotation.z = PI / 2.0
		elif facing == Vector3.BACK:
			disc.rotation.x = PI / 2.0


## A biçimli mızrak sehpası (z boyunca).
func _spear_frame(g: Vector3) -> void:
	for sz: float in [-0.3, 0.3]:
		for sx: float in [-1.0, 1.0]:
			var leg := _part(_model, Vector3(0.05, 0.7, 0.05), g + Vector3(sx * 0.1, 0, sz), _material("timber"))
			leg.rotation.z = sx * 0.3
	_box(Vector3(0.05, 0.05, 0.7), g + Vector3(0, 0.62, 0), "timber")
	for i in 4:
		var spear := _part(_model, Vector3(0.03, 1.15, 0.03), g + Vector3(0.12, 0, -0.24 + i * 0.16), _material("timber"))
		spear.rotation.z = -0.25
		_box(Vector3(0.05, 0.12, 0.05), g + Vector3(0.26, 1.08, -0.24 + i * 0.16), "iron")


## Zırh askısı: direk, demir gövde, miğfer.
func _armor_stand(g: Vector3) -> void:
	_box(Vector3(0.24, 0.04, 0.24), g, "timber")
	_box(Vector3(0.05, 0.55, 0.05), g, "timber")
	_box(Vector3(0.3, 0.38, 0.18), g + Vector3(0, 0.55, 0), "iron")
	_box(Vector3(0.4, 0.06, 0.08), g + Vector3(0, 0.88, 0), "iron")
	_cone(g + Vector3(0, 0.95, 0), 0.1, 0.22, "iron", 8)
