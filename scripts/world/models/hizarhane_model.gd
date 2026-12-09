extends OttomanModel
## Hızarhane (çizim: art/gemini/bina_osm_hizarhane.jpg). Aşamalar: 1 tahta çatılı ahşap sundurma, sehpada kütük ve
## iki kişilik hızar, hızar çukuru, kütük yığınları, kütük; 2 kiremit kırma çatılı açık ahşap atölye, tahta perde
## duvarlar, merdiven, biçilmiş tahta yığınları, tezgâh; 3 kiremit çatılı taş-ahşap hızarhane, +z yüzünde taş kanaldan
## dönen su çarkı, önde kızaklı biçme arabası, tahta ve kütük yığınları.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_open_shed(Vector3(-0.5, y, -0.75), 2.1, 1.4, 1.2)
			_log_pile(Vector3(-0.3, y, -0.95), 1.1, 2)
			_log_pile(Vector3(-1.45, y, 0.65), 0.9, 2)
			# Hızar çukuru, sehpada kütük ve hızar.
			_box(Vector3(1.1, 0.03, 0.6), Vector3(0.1, y, 0.65), "soil_dark")
			_sawhorse_log(Vector3(0.95, y, 1.0), 1.2)
			var saw := _part(_model, Vector3(0.9, 0.12, 0.02), Vector3(0.2, y + 0.45, 0.7), _material("iron"))
			saw.rotation.z = 0.4
			_cylinder(Vector3(-1.2, y, -0.1), 0.2, 0.3, "timber", 7)
			_top = y + 1.9
		2:
			var c := Vector3(-0.35, y, -0.5)
			_box(Vector3(2.6, 0.15, 2.0), c, "plank")
			_open_shed(c + Vector3(0, 0.15, 0), 2.6, 2.0, 1.3, true)
			_box(Vector3(2.5, 0.55, 0.05), c + Vector3(0, 0.15, -0.95), "plank")
			_box(Vector3(0.05, 0.55, 1.9), c + Vector3(-1.25, 0.15, 0), "plank")
			_steps(Vector3(0.6, y, 0.75), 0.5, 1, 0.15, 0.25, Vector3.BACK, "plank")
			_sawhorse_log(Vector3(-0.3, y + 0.15, -0.3), 1.1)
			_planks(Vector3(-1.2, y, 1.15), 0.9, 4)
			_planks(Vector3(0.95, y, 0.95), 0.8, 5)
			_log_pile(Vector3(0.1, y, 1.6), 1.0, 2)
			# Tezgâh ve aletler.
			_box(Vector3(0.6, 0.35, 0.3), Vector3(1.45, y, 0.0), "timber")
			_box(Vector3(0.3, 0.03, 0.05), Vector3(1.4, y + 0.36, 0.0), "iron")
			_top = y + 2.3
		3:
			var c := Vector3(-0.15, y, -0.45)
			var w := 2.4
			var d := 2.1
			_box(Vector3(w, 0.8, d), c, "stone")
			# Ön yüz (+x) açık: ahşap direkler; üst kısım ahşap.
			_box(Vector3(w, 0.75, d), c + Vector3(0, 0.8, 0), "plank")
			_half_timber(c + Vector3(0, 0.8, 0), w, d, 0.75, [0.0], [-0.4])
			_box(Vector3(0.1, 1.2, 1.2), c + Vector3(w / 2.0 + 0.01, 0, 0.2), "coal")
			_roof(w + 0.45, d + 0.45, 0.85, y + 1.55, Vector3(c.x, 0, c.z))
			# Su çarkı +z yüzünde, önünden taş kanal akar.
			_water_wheel_z(Vector3(-0.55, y + 0.75, c.z + d / 2.0 + 0.2), 0.65, 0.28)
			_channel(y + 0.0, -1.9, 0.4, c.z + d / 2.0 + 0.55, 0.32)
			_box(Vector3(0.3, 0.9, 0.36), Vector3(-1.75, y, c.z + d / 2.0 + 0.4), "stone")
			_box(Vector3(0.12, 0.08, 0.3), Vector3(-1.75, y + 0.9, c.z + d / 2.0 + 0.4), "water")
			# Kızaklı biçme arabası dışarı uzanır.
			for dz: float in [-0.18, 0.18]:
				_box(Vector3(1.6, 0.06, 0.06), Vector3(1.2, y, c.z + 0.2 + dz), "iron")
			_sawhorse_log(Vector3(1.25, y, c.z + 0.2), 1.0)
			_planks(Vector3(1.4, y, 1.25), 0.8, 5)
			_planks(Vector3(0.6, y, 1.6), 0.8, 3)
			_log_pile(Vector3(1.55, y, -1.35), 0.8, 2)
			_top = y + 2.6


## Açık sundurma: dört direk, `tiled` ise kiremit kırma çatı, değilse tahta beşik çatı.
func _open_shed(c: Vector3, w: float, d: float, h: float, tiled: bool = false) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.11, h, 0.11), c + Vector3(sx * (w / 2.0 - 0.06), 0, sz * (d / 2.0 - 0.06)), "timber")
			var brace := _part(_model, Vector3(0.05, 0.45, 0.05),
					c + Vector3(sx * (w / 2.0 - 0.22), h - 0.4, sz * (d / 2.0 - 0.06)), _material("timber"))
			brace.rotation.z = sx * 0.7
	_box(Vector3(w, 0.09, 0.1), c + Vector3(0, h - 0.09, d / 2.0 - 0.06), "timber")
	_box(Vector3(w, 0.09, 0.1), c + Vector3(0, h - 0.09, -d / 2.0 + 0.06), "timber")
	if tiled:
		_roof(w + 0.4, d + 0.4, 0.8, c.y + h, Vector3(c.x, 0, c.z))
	else:
		_gable(w + 0.3, d + 0.3, 0.5, c.y + h, Vector3(c.x, 0, c.z), false, "plank", "timber")


## İki sehpa üstünde x boyunca uzanan kütük.
func _sawhorse_log(g: Vector3, length: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := _part(_model, Vector3(0.05, 0.42, 0.05), g + Vector3(sx * (length / 2.0 - 0.15), 0, sz * 0.1),
					_material("timber"))
			leg.rotation.x = sz * 0.3
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.15
	log_mesh.bottom_radius = 0.15
	log_mesh.height = length
	log_mesh.radial_segments = 7
	var trunk := _mesh(_model, log_mesh, g + Vector3(0, 0.52, 0), _material("timber"))
	trunk.rotation.z = PI / 2.0
