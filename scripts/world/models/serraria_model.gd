extends RomanModel
## Serraria (Roma'da Hızarhane). Referans: assets/buildings/roma/hizarhane_1..3.png.
## Aşamalar: 1 sundurma, iki hızar sehpası ve el testeresi, kütükler; 2 su çarkının çevirdiği çerçeveli hızar, açık
## ahşap atölye, kanal, tahtalar; 3 taş-ahşap büyük atölye, çark ve kanal, tahta yığınları, kütük vinci, araba.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_lean_to(y)
		2:
			_build_shed_mill(y)
		3:
			_build_sawmill(y)


## X ayaklı hızar sehpası, üstünde kütük.
func _sawhorse(g: Vector3) -> void:
	for sx: float in [-0.3, 0.3]:
		for sz: float in [-1.0, 1.0]:
			var leg := _part(_model, Vector3(0.06, 0.5, 0.06), g + Vector3(sx, 0, sz * 0.08), _material("timber"))
			leg.rotation.x = sz * 0.35
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.12
	log_mesh.bottom_radius = 0.12
	log_mesh.height = 1.0
	log_mesh.radial_segments = 6
	var lg := _mesh(_model, log_mesh, g + Vector3(0, 0.55, 0), _material("timber"))
	lg.rotation.z = PI / 2.0


## Çerçeveli dikey hızar.
func _frame_saw(g: Vector3) -> void:
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.1, 1.1, 0.1), g + Vector3(sx * 0.35, 0, 0), "timber")
	_box(Vector3(0.8, 0.1, 0.1), g + Vector3(0, 1.0, 0), "timber")
	_box(Vector3(0.03, 0.85, 0.12), g + Vector3(0, 0.15, 0), "iron")
	_box(Vector3(1.2, 0.3, 0.35), g + Vector3(0.2, 0.0, 0), "timber")


func _build_lean_to(y: float) -> void:
	_shed(Vector3(0, y, -0.6), 1.9, 1.3, 1.05)
	_sawhorse(Vector3(-0.55, y, 0.35))
	_sawhorse(Vector3(0.45, y, -0.6))
	_box(Vector3(0.7, 0.03, 0.12), Vector3(-0.55, y + 0.62, 0.35), "iron")
	_log_pile(Vector3(0.8, y, 0.75), 0.9, 2)
	_log_pile(Vector3(-1.1, y, -0.75), 0.8, 2)
	_box(Vector3(0.3, 0.1, 0.12), Vector3(-1.1, y, 1.0), "plank")
	_top = 1.45


func _build_shed_mill(y: float) -> void:
	_shed(Vector3(0.1, y, -0.45), 2.2, 1.7, 1.25)
	_box(Vector3(2.2, 0.7, 0.12), Vector3(0.1, y, -1.25), "stone")
	_frame_saw(Vector3(0.1, y, -0.4))
	_channel(y, -1.9, -0.6, 0.75)
	_water_wheel_z(Vector3(-0.95, y + 0.6, 0.6), 0.58, 0.2)
	_planks(Vector3(0.9, y, 0.95), 0.9, 5)
	_log_pile(Vector3(-1.2, y, -1.35), 0.8, 2)
	_box(Vector3(0.55, 0.32, 0.4), Vector3(0.0, y, 1.1), "timber")
	_top = 1.65


func _build_sawmill(y: float) -> void:
	var h := 1.3
	# Taş arka duvar ve sağ duvar, ön yüzü açık ahşap atölye.
	_box(Vector3(2.6, h, 0.2), Vector3(0.15, y, -1.3), "stone")
	_box(Vector3(0.2, h, 1.6), Vector3(1.35, y, -0.6), "stone")
	_window(Vector3(1.45, y + 1.0, -0.6), Vector3.RIGHT, 0.22, 0.26)
	for x: float in [-1.1, 0.15]:
		_box(Vector3(0.12, h, 0.12), Vector3(x, y, 0.15), "timber")
	_box(Vector3(2.6, 0.1, 0.12), Vector3(0.15, y + h - 0.1, 0.15), "timber")
	_gable(2.85, 1.9, 0.5, y + h, Vector3(0.15, 0, -0.55), false, "roof", "timber")
	_frame_saw(Vector3(0.0, y, -0.6))
	_channel(y, -1.9, -0.3, 0.7)
	_water_wheel_z(Vector3(-0.95, y + 0.65, 0.55), 0.62, 0.22)
	# Tahtalar, kütükler, vinç, araba.
	_planks(Vector3(0.75, y, 0.85), 0.9, 6)
	_planks(Vector3(-0.3, y, 1.25), 0.8, 4)
	_log_pile(Vector3(-1.4, y, -1.0), 0.7, 2)
	_box(Vector3(0.14, 1.6, 0.14), Vector3(1.55, y, 0.6), "timber")
	var boom := _part(_model, Vector3(1.0, 0.08, 0.08), Vector3(1.25, y + 1.5, 0.6), _material("timber"))
	boom.rotation.z = 0.25
	_box(Vector3(0.02, 0.7, 0.02), Vector3(0.85, y + 0.85, 0.6), "iron")
	_cart(Vector3(1.0, y, 1.45), "timber")
	_top = h + 0.5
