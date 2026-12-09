extends OttomanModel
## Değirmen (çizim: art/gemini/bina_osm_degirmen.jpg). Aşamalar: 1 küçük yuvarlak taş yel değirmeni, ahşap külah, dört
## bez kanat (+x'e bakar, döner), kapı, çuval; 2 badanalı yüksek kule, kurşuni külah ve ahşap kuşak, büyük kanatlar,
## merdivenli ahşap sahanlık, çuvallar ve fıçı; 3 aynı kule + önünde kiremit çatılı, kemerli taş un ambarı (raflarda
## çuvallar), başlıklı baca, çuvallı el arabası, fıçılar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var g := Vector3(-0.35, y, -0.35)
			_frustum(g, 0.95, 0.8, 1.5, "stone", 10)
			_cone(g + Vector3(0, 1.5, 0), 0.95, 0.85, "plank", 10)
			_door(g + Vector3(0.88, 0, 0.15), 0.38, 0.75, Vector3.RIGHT)
			_box(Vector3(0.04, 0.18, 0.14), g + Vector3(0.82, 1.0, -0.35), "glass")
			_sails_x(g + Vector3(0.95, 1.55, 0.0), 1.15)
			_sacks(Vector3(0.95, y, 0.9), 1)
			_top = y + 2.8
		2:
			var g := Vector3(-0.35, y, -0.35)
			_frustum(g, 1.05, 0.85, 2.3, "plaster", 12)
			_box(Vector3(0.3, 0.2, 0.06), g + Vector3(-0.3, 0.5, 1.03), "stone")
			_cylinder(g + Vector3(0, 2.3, 0), 0.92, 0.14, "timber", 12)
			_cone(g + Vector3(0, 2.44, 0), 1.0, 1.05, "lead", 12)
			_door(g + Vector3(0.95, 0, 0.35), 0.42, 0.85, Vector3.RIGHT)
			_door(g + Vector3(-0.3, 0.75, 0.93), 0.4, 0.8, Vector3.BACK)
			_box(Vector3(0.05, 0.22, 0.16), g + Vector3(0.88, 1.55, -0.3), "glass")
			_sails_x(g + Vector3(1.05, 2.35, 0.0), 1.5)
			# Ahşap sahanlık ve merdiven (+z).
			_box(Vector3(0.9, 0.08, 0.55), Vector3(-0.65, y + 0.72, 0.85), "plank")
			for x: float in [-1.05, -0.25]:
				_box(Vector3(0.08, 0.72, 0.08), Vector3(x, y, 1.08), "timber")
			_railing(Vector3(-1.1, y + 0.8, 1.12), Vector3(-0.2, y + 0.8, 1.12), 0.35)
			_steps(Vector3(0.05, y, 1.45), 0.45, 5, 0.14, 0.15, Vector3.BACK, "plank")
			_sacks(Vector3(0.75, y, 0.95), 3)
			_barrel(Vector3(1.3, y, 0.55))
			_top = y + 3.5
		3:
			var g := Vector3(-0.55, y, -0.6)
			_frustum(g, 1.0, 0.82, 2.4, "plaster", 12)
			_cylinder(g + Vector3(0, 2.4, 0), 0.9, 0.14, "timber", 12)
			_cone(g + Vector3(0, 2.54, 0), 0.98, 1.05, "lead", 12)
			_sails_x(g + Vector3(1.0, 2.45, 0.1), 1.5)
			# Önde L biçimli un ambarı.
			_storehouse(Vector3(-0.55, y, 0.85), 2.4, 1.1, true)
			_storehouse(Vector3(1.05, y, -0.2), 1.1, 2.0, false)
			_capped_chimney(Vector3(-1.3, y + 1.35, 0.75), 0.55, 0.6, 0.22)
			_cart(Vector3(0.9, y, 1.55), "sack")
			_barrel(Vector3(1.7, y, 0.95))
			_barrel(Vector3(-1.55, y, 1.6))
			_top = y + 3.6


## Kiremit çatılı taş ambar kanadı: `along_x` ise ön yüzü +z, değilse +x; kemerli ağızlarda çuval rafları.
func _storehouse(c: Vector3, w: float, d: float, along_x: bool) -> void:
	var h := 1.0
	_box(Vector3(w, h, d), c, "stone")
	_roof(w + 0.35, d + 0.35, 0.55, c.y + h, Vector3(c.x, 0, c.z))
	var face := Vector3.BACK if along_x else Vector3.RIGHT
	var span := w if along_x else d
	for k in 2:
		var off := (k - 0.5) * span * 0.45
		var at := c + (Vector3(off, 0, d / 2.0) if along_x else Vector3(w / 2.0, 0, off))
		_arch(at, 0.46, 0.85, face, "coal")
		_box(Vector3(0.36, 0.2, 0.06) if along_x else Vector3(0.06, 0.2, 0.36), at + face * 0.04, "sack")
	_window(c + (Vector3(-span * 0.38, 0.8, d / 2.0) if along_x else Vector3(w / 2.0, 0.8, -span * 0.38)), face,
			0.18, 0.22)


## Yel değirmeni kanatları: `hub`'da, +x'e bakar, x ekseni etrafında döner; bez kafesli dört kanat.
func _sails_x(hub: Vector3, length: float, count: int = 4) -> void:
	var pivot := _spinner(hub, Vector3.RIGHT, 0.6)
	for i in count:
		var arm := Node3D.new()
		arm.rotation.x = TAU * i / count
		pivot.add_child(arm)
		_part(arm, Vector3(0.05, length, 0.08), Vector3(0, 0, 0), _material("timber"))
		_part(arm, Vector3(0.02, length * 0.72, 0.34), Vector3(0.03, length * 0.25, -0.2), _material("canvas"))
		for k: float in [0.4, 0.7, 0.97]:
			_part(arm, Vector3(0.03, 0.03, 0.38), Vector3(0.04, length * k, -0.2), _material("timber"))
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.1
	hub_mesh.bottom_radius = 0.1
	hub_mesh.height = 0.3
	hub_mesh.radial_segments = 6
	var hub_instance := _mesh(pivot, hub_mesh, Vector3.ZERO, _material("timber"))
	hub_instance.rotation.z = PI / 2.0
