extends "res://scripts/world/models/viking_model.gd"
## Timburhus (Hızarhane; çizim assets/buildings/viking/hizarhane_*.png). Aşamalar: 1 tahta düz damlı açık sundurma,
## hızar sehpalarında büyük kütük, kütük yığınları, talaş; 2 padavra damlı açık tezgâh salonu, altında yapımı süren
## gemi iskeleti, tahta yığınları, sehpa; 3 daha büyük açık salon, bitmiş uzun gemi, tahta istifleri, katran kazanı.


## Hızar sehpası (x boyunca).
func _sawhorse(g: Vector3, length: float = 0.6) -> void:
	_box(Vector3(length, 0.07, 0.08), g + Vector3(0, 0.38, 0), "wood_dark")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := _part(_model, Vector3(0.05, 0.42, 0.05), g + Vector3(sx * length * 0.4, 0, sz * 0.08),
					_material("wood_dark"))
			leg.rotation.x = -sz * 0.3


## Açık salon: dört (ya da altı) kalın direk, kirişler, padavra beşik çatı (mahya x boyunca).
func _open_hall(c: Vector3, w: float, d: float, h: float, rise: float) -> float:
	var cols := 3 if w > 2.6 else 2
	for i in cols:
		var x := -w / 2.0 + 0.08 + i * (w - 0.16) / (cols - 1)
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.24, 0.12, 0.24), c + Vector3(x, 0, sz * (d / 2.0 - 0.1)), "stone")
			_box(Vector3(0.15, h, 0.15), c + Vector3(x, 0.12, sz * (d / 2.0 - 0.1)), "wood_dark")
			var brace := _part(_model, Vector3(0.07, 0.5, 0.07), c + Vector3(x, h - 0.2, sz * (d / 2.0 - 0.3)),
					_material("wood_dark"))
			brace.rotation.x = sz * 0.75
	for sz: float in [-1.0, 1.0]:
		_box(Vector3(w, 0.12, 0.14), c + Vector3(0, h, sz * (d / 2.0 - 0.1)), "wood_dark")
	return _v_roof(w, d, rise, c.y + h + 0.12, Vector3(c.x, 0, c.z), false, "shingle")


## Katran kazanı: taş ocak üstünde demir kazan, duman.
func _tar_pot(g: Vector3) -> void:
	for i in 3:
		var a := TAU * i / 3.0
		_box(Vector3(0.12, 0.1, 0.12), g + Vector3(cos(a) * 0.15, 0, sin(a) * 0.15), "stone")
	_cylinder(g + Vector3(0, 0.1, 0), 0.17, 0.2, "coal", 8)
	_box(Vector3(0.12, 0.05, 0.12), g + Vector3(0, 0.02, 0), "ember")
	_smoke(g + Vector3(0, 0.4, 0), 0.6)


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.4, y, -0.5)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.12, 1.2 + sz * 0.15, 0.12), c + Vector3(sx * 1.0, 0, sz * 0.8), "wood_dark")
			var roof := _part(_model, Vector3(2.4, 0.08, 2.0), c + Vector3(0, 1.25, 0), _material("plank"))
			roof.rotation.x = 0.13
			for i in 5:
				_box(Vector3(0.05, 0.04, 2.0), c + Vector3(-1.0 + i * 0.5, 1.33, 0.0), "wood_dark")
			_sawhorse(c + Vector3(-0.4, 0, 0.1), 0.6)
			_sawhorse(c + Vector3(0.5, 0, 0.1), 0.6)
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.22
			trunk.bottom_radius = 0.22
			trunk.height = 1.9
			trunk.radial_segments = 8
			var t := _mesh(_model, trunk, c + Vector3(0.05, 0.62, 0.1), _material("timber"))
			t.rotation.z = PI / 2.0
			_woodpile(Vector3(1.25, y, 0.4), 0.8, false)
			_log_pile(Vector3(-1.2, y, 1.2), 0.9, 2)
			_mound(Vector3(0.6, y, 1.3), 0.35, 0.12, "hay")
			_planks(Vector3(0.0, y, 1.45), 0.7, 2)
			_top = y + 1.6
		2:
			var top := _open_hall(Vector3(-0.2, y, -0.3), 2.8, 2.4, 1.4, 1.4)
			_box(Vector3(2.4, 0.7, 0.1), Vector3(-0.2, y, -1.4), "stone")
			_longship(Vector3(-0.3, y, -0.25), 2.3, true, true)
			_planks(Vector3(1.4, y, 1.3), 0.8, 4)
			_planks(Vector3(-1.4, y, 1.45), 0.7, 3)
			_sawhorse(Vector3(0.1, y, 1.5), 0.6)
			_log_pile(Vector3(1.5, y, 0.0), 0.7, 2)
			_torch(Vector3(1.3, y, 0.95))
			_top = top
		3:
			var top := _open_hall(Vector3(-0.15, y, -0.35), 3.2, 2.6, 1.6, 1.6)
			_longship(Vector3(-0.2, y, -0.3), 2.8, true)
			_planks(Vector3(-1.35, y, 1.45), 0.8, 4)
			_log_pile(Vector3(1.35, y, 1.3), 0.8, 2)
			_tar_pot(Vector3(0.4, y, 1.45))
			_sawhorse(Vector3(1.45, y, 0.25), 0.55)
			_weapon_rack_tools(Vector3(-0.5, y, 1.55))
			_torch(Vector3(1.55, y, 0.85))
			_top = top


## Alet askısı: kısa çerçeve, üstünde balta ve keserler.
func _weapon_rack_tools(g: Vector3) -> void:
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 0.6, 0.05), g + Vector3(sx * 0.3, 0, 0), "wood_dark")
	_box(Vector3(0.66, 0.05, 0.05), g + Vector3(0, 0.55, 0), "wood_dark")
	for i in 3:
		_box(Vector3(0.03, 0.4, 0.03), g + Vector3(-0.15 + i * 0.15, 0.12, 0.03), "timber")
		_box(Vector3(0.1, 0.08, 0.02), g + Vector3(-0.15 + i * 0.15 + 0.04, 0.45, 0.03), "iron")
