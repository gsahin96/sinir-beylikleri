extends OttomanModel
## Kuşatma Atölyesi (geçici low-poly model, Görkem'in kararı 2026-12-14: Gemini çizimleri gelene kadar; istemler
## docs/GEMINI_PROMPTLARI.md §20). Aşamalar: 1 açık ahşap sundurma, kütük yığını, yarım kalmış koçbaşı;
## 2 kiremit çatılı taş atölye, ocak bacası, çatılı koçbaşı, tahta istifi, yedek tekerlek; 3 iki atölyeli avlu,
## sancak, koçbaşı ve kollu mancınık. Makineler kameranın gördüğü +x / +z tarafında.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_shed(Vector3(-0.7, y, -0.8), 2.0, 1.5, 1.2, false, 0.45)
			_log_pile(Vector3(-0.8, y, -0.75), 1.4, 2)
			_ram(Vector3(0.55, y, 0.85), false)
			_planks(Vector3(1.3, y, -0.6), 0.8, 3)
			_box(Vector3(0.5, 0.45, 0.3), Vector3(-1.35, y, 0.65), "timber")   # tezgâh
			_top = y + 1.8
		2:
			var c := Vector3(-0.6, y, -0.85)
			var w := 2.2
			var d := 1.7
			var h := 1.4
			_box(Vector3(w, h, d), c, "stone")
			_roof(w + 0.4, d + 0.4, 0.85, y + h, Vector3(c.x, 0, c.z))
			_capped_chimney(Vector3(c.x - 0.6, y + h + 0.2, c.z - 0.35), 0.8, 0.8, 0.28)
			_arch(c + Vector3(0.25, 0, d / 2.0), 0.9, 1.05, Vector3.BACK)
			_window(c + Vector3(w / 2.0, 0.9, 0.0), Vector3.RIGHT)
			_ram(Vector3(0.65, y, 0.95), true)
			_wheel(Vector3(1.55, y, -0.35), Vector3.RIGHT, 0.26)
			_planks(Vector3(-1.2, y, 0.95), 0.9, 4)
			_anvil(Vector3(1.4, y, -1.25))
			_top = y + h + 1.3
		3:
			var e := 1.85
			# Arkada iki atölye (L biçimi).
			var c := Vector3(-0.75, y, -1.0)
			_box(Vector3(2.1, 1.6, 1.5), c, "stone")
			_roof(2.5, 1.9, 0.9, y + 1.6, Vector3(c.x, 0, c.z))
			_capped_chimney(Vector3(c.x - 0.6, y + 1.8, c.z - 0.3), 0.9, 0.9, 0.28)
			_arch(c + Vector3(0.3, 0, 0.75), 0.9, 1.15, Vector3.BACK)
			var c2 := Vector3(-1.25, y, 0.45)
			_box(Vector3(1.1, 1.2, 1.3), c2, "stone")
			_roof(1.45, 1.6, 0.6, y + 1.2, Vector3(c2.x, 0, c2.z))
			_arch(c2 + Vector3(0.55, 0, 0.1), 0.6, 0.85, Vector3.RIGHT)
			# Avlu duvarı (önde alçak, kapı +x).
			_wall_run(Vector3(-e, y, e), Vector3(e, y, e), 0.45)
			_wall_run(Vector3(e, y, -e), Vector3(e, y, -0.3), 0.45)
			_wall_run(Vector3(e, y, 0.6), Vector3(e, y, e), 0.45)
			_flag(Vector3(e - 0.1, y + 0.45, e - 0.1), 1.3, Vector2(0.55, 0.36))
			_catapult(Vector3(0.9, y, 0.0))
			_ram(Vector3(0.45, y, 1.15), true)
			_log_pile(Vector3(-1.2, y, 1.45), 0.9, 2)
			_top = y + 2.8


## Koçbaşı: dört tekerlek, x boyunca kütük ve demir başı (+x), isteğe bağlı çatı.
func _ram(g: Vector3, roofed: bool) -> void:
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.33, 0.33]:
			_wheel(g + Vector3(x, 0, z), Vector3.BACK, 0.17)
	_box(Vector3(1.1, 0.08, 0.6), g + Vector3(0, 0.17, 0), "plank")
	var log := CylinderMesh.new()
	log.top_radius = 0.11
	log.bottom_radius = 0.11
	log.height = 1.35
	log.radial_segments = 6
	var beam := _mesh(_model, log, g + Vector3(0.1, 0.42, 0), _material("timber"))
	beam.rotation.z = PI / 2.0
	_box(Vector3(0.2, 0.24, 0.24), g + Vector3(0.82, 0.3, 0), "iron")
	if roofed:
		for x: float in [-0.5, 0.5]:
			for z: float in [-0.32, 0.32]:
				_box(Vector3(0.07, 0.65, 0.07), g + Vector3(x, 0.25, z), "timber")
		_roof(1.25, 0.85, 0.35, g.y + 0.9, Vector3(g.x, 0, g.z), "roof_dark")


## Kollu mancınık: kızaklı taban, iki dikme, eğik kol (uzun ucu −x yukarıda, kısa ucunda karşı ağırlık), taş.
func _catapult(g: Vector3) -> void:
	for z: float in [-0.32, 0.32]:
		_box(Vector3(1.5, 0.12, 0.12), g + Vector3(0, 0, z), "timber")
		_box(Vector3(0.1, 1.15, 0.1), g + Vector3(0, 0.12, z), "timber")
		var brace := BoxMesh.new()
		brace.size = Vector3(0.07, 0.95, 0.07)
		var b := _mesh(_model, brace, g + Vector3(0.28, 0.55, z), _material("timber"))
		b.rotation.z = 0.5
	_box(Vector3(0.12, 0.12, 0.78), g + Vector3(0, 0.06, 0), "timber")
	var axle := CylinderMesh.new()
	axle.top_radius = 0.05
	axle.bottom_radius = 0.05
	axle.height = 0.8
	axle.radial_segments = 6
	var pin := _mesh(_model, axle, g + Vector3(0, 1.25, 0), _material("iron"))
	pin.rotation.x = PI / 2.0
	var arm := BoxMesh.new()
	arm.size = Vector3(2.0, 0.09, 0.09)
	# Mil kolun 0,35 m sağında: kolun ortası milden kol yönünün tersine 0,35 m.
	var a := _mesh(_model, arm, g + Vector3(-0.35 * cos(0.45), 1.25 + 0.35 * sin(0.45), 0), _material("plank"))
	a.rotation.z = -0.45
	# Kısa uçta (+x, aşağıda) karşı ağırlık sandığı; uzun uçta sapan taşı.
	_box(Vector3(0.36, 0.34, 0.36), g + Vector3(0.58, 0.55, 0), "iron")
	_box(Vector3(0.16, 0.14, 0.16), g + Vector3(-1.25, 1.55, 0), "stone_dark")


## Tekerlek: `axis` yönünde dingilli silindir.
func _wheel(center_ground: Vector3, axis: Vector3, r: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = 0.07
	mesh.radial_segments = 8
	var wheel := _mesh(_model, mesh, center_ground + Vector3(0, r, 0), _material("timber"))
	if axis == Vector3.RIGHT:
		wheel.rotation.z = PI / 2.0
	else:
		wheel.rotation.x = PI / 2.0
