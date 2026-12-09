extends OttomanModel
## Depo (çizim: art/gemini/bina_osm_depo.jpg). Aşamalar: 1 tahta arka duvarlı açık sundurma, altında kütükler, yanında
## tuğla ve demir çubuk yığınları; 2 alınlığı önde, kemer kapılı taş ambar + yan sundurma, sandık, çuval, fıçı; 3 iki
## katlı uzun taş depo: önde iki kemer kapı, üstte kemerli pencereler, uçta yük vinci, yan sundurma, yığınlar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_lean_to(y)
		2:
			_storehouse(y)
		3:
			_warehouse(y)


## Demir çubukları sehpa üstünde (x boyunca).
func _iron_bars(g: Vector3, length: float = 1.0) -> void:
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.08, 0.22, 0.3), g + Vector3(sx * (length / 2.0 - 0.12), 0, 0), "timber")
	for i in 2:
		_box(Vector3(length, 0.07, 0.08), g + Vector3(0, 0.22, (i - 0.5) * 0.14), "iron")


func _lean_to(y: float) -> void:
	_shed(Vector3(-0.5, y, -0.55), 2.0, 1.5, 1.25, false, 0.5)
	_box(Vector3(2.0, 1.05, 0.06), Vector3(-0.5, y, -1.28), "plank")
	_box(Vector3(0.06, 1.05, 1.4), Vector3(-1.48, y, -0.55), "plank")
	_log_pile(Vector3(-0.85, y, -0.5), 1.0, 2)
	_log_pile(Vector3(-0.2, y, -0.75), 0.9, 2)
	_log_pile(Vector3(-0.7, y, 0.55), 1.0, 2)
	_bricks(Vector3(0.95, y, -0.2))
	_bricks(Vector3(1.4, y, -0.2))
	_bricks(Vector3(1.18, y + 0.3, -0.2))
	_iron_bars(Vector3(1.05, y, 0.95))
	_top = y + 1.85


func _storehouse(y: float) -> void:
	var c := Vector3(-0.55, y, -0.35)
	var w := 1.8
	var d := 2.4
	var h := 1.55
	_box(Vector3(w, h, d), c, "stone")
	_box(Vector3(w + 0.06, 0.1, d + 0.06), c + Vector3(0, h - 0.1, 0), "stone_dark")
	_gable(w + 0.3, d + 0.3, 0.85, y + h, Vector3(c.x, 0, c.z), true, "roof", "stone")
	_stone_door(c + Vector3(0, 0, d / 2.0), 0.6, 1.05, Vector3.BACK)
	_steps(Vector3(c.x, y, c.z + d / 2.0 + 0.2), 0.7, 1, 0.08, 0.2, Vector3.BACK, "stone")
	_window(c + Vector3(w / 2.0, 1.25, -0.6), Vector3.RIGHT, 0.2, 0.26)
	# Yan sundurma (+x), altında fıçılar.
	_shed(Vector3(0.75, y, -0.45), 0.85, 1.5, 1.15, true, 0.22)
	_barrel(Vector3(0.8, y, -0.85))
	_barrel(Vector3(1.05, y, -0.6))
	_crates([Vector3(0.15, y, 0.85), Vector3(0.5, y, 0.85), Vector3(0.32, y + 0.26, 0.85)], 0.32, "plank")
	_sacks(Vector3(0.6, y, 0.25), 3)
	_bricks(Vector3(1.25, y, 0.75))
	_bricks(Vector3(1.6, y, 0.75))
	_log_pile(Vector3(0.95, y, 1.55), 0.9, 2)
	_amphora(Vector3(-0.15, y, 1.15))
	_top = y + h + 1.0


func _warehouse(y: float) -> void:
	var c := Vector3(-0.35, y, -0.6)
	var w := 2.9
	var d := 1.75
	var h := 2.35
	_box(Vector3(w + 0.08, 0.15, d + 0.08), c, "stone_dark")
	_box(Vector3(w, h, d), c + Vector3(0, 0.15, 0), "stone")
	_box(Vector3(w + 0.05, 0.08, d + 0.05), c + Vector3(0, 1.3, 0), "stone_dark")
	var roof_y := y + 0.15 + h
	_gable(w + 0.3, d + 0.3, 0.85, roof_y, Vector3(c.x, 0, c.z), false, "roof", "stone")
	for x: float in [-0.65, 0.55]:
		_stone_door(c + Vector3(x, 0.15, d / 2.0), 0.6, 1.05, Vector3.BACK)
	for x: float in [-1.05, -0.35, 0.3, 1.0]:
		_arch_window(c + Vector3(x, 1.55, d / 2.0), Vector3.BACK, 0.2, 0.42)
	_arch_window(c + Vector3(w / 2.0, 1.55, 0.0), Vector3.RIGHT, 0.2, 0.42)
	# Batı ucunda yük vinci: duvardan öne çıkan kiriş, ip ve asılı sandık.
	var beam := c + Vector3(-w / 2.0 + 0.25, roof_y - 0.35, d / 2.0)
	_box(Vector3(0.1, 0.1, 0.95), beam + Vector3(0, 0, 0.42), "timber")
	var strut := _part(_model, Vector3(0.07, 0.75, 0.07), beam + Vector3(0, -0.6, 0.25), _material("timber"))
	strut.rotation.x = 0.7
	_box(Vector3(0.025, 0.75, 0.025), beam + Vector3(0, -0.72, 0.85), "canvas")
	_box(Vector3(0.36, 0.26, 0.3), beam + Vector3(0, -0.98, 0.85), "plank")
	# Doğu ucunda sundurma.
	_shed(Vector3(1.55, y, -0.3), 0.8, 1.7, 1.2, true, 0.22)
	_crates([Vector3(1.55, y, -0.6), Vector3(1.55, y, -0.25)], 0.32, "plank")
	_barrel(Vector3(1.3, y, 0.85))
	_barrel(Vector3(1.0, y, 1.05))
	_log_pile(Vector3(-1.1, y, 1.0), 1.0, 2)
	_log_pile(Vector3(-0.55, y, 1.55), 1.0, 2)
	_iron_bars(Vector3(0.35, y, 1.45), 0.9)
	_bricks(Vector3(1.1, y, 1.5))
	_bricks(Vector3(1.5, y, 1.5))
	_bricks(Vector3(1.3, y + 0.3, 1.5))
	_sacks(Vector3(0.55, y, 0.75), 2)
	_top = roof_y + 1.0
