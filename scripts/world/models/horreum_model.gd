extends RomanModel
## Horreum (Roma'da Depo). Referans: assets/buildings/roma/depo_1..3.png.
## Aşamalar: 1 kiremit çatılı açık ahşap sundurma, kütük ve tuğla; 2 alınlıklı, kemerli kapılı taş ambar,
## sandık ve küpler; 3 iki katlı kemerli tuğla depo, ahşap vinç, yük yığınları.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_shed(y)
		2:
			_build_storehouse(y)
		3:
			_build_horreum(y)


func _build_shed(y: float) -> void:
	var c := Vector3(-0.3, y, -0.4)
	var w := 1.9
	var d := 1.5
	var h := 1.15
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.12, h, 0.12), c + Vector3(sx * w / 2.0, 0, sz * d / 2.0), "timber")
	_box(Vector3(w + 0.12, 0.1, 0.12), c + Vector3(0, h - 0.1, d / 2.0), "timber")
	_box(Vector3(w + 0.12, 0.1, 0.12), c + Vector3(0, h - 0.1, -d / 2.0), "timber")
	_gable(w + 0.5, d + 0.5, 0.55, y + h, Vector3(c.x, 0, c.z), false, "roof", "timber")
	_log_pile(c + Vector3(-0.2, 0, 0.1), 1.0, 2)
	_bricks(c + Vector3(0.65, 0, -0.1))
	_top = h + 0.55


func _build_storehouse(y: float) -> void:
	var c := Vector3(0.15, y, -0.4)
	var w := 2.0
	var d := 2.4
	var h := 1.45
	_box(Vector3(w + 0.1, 0.22, d + 0.1), c, "stone_dark")
	_box(Vector3(w, h, d), c + Vector3(0, 0.22, 0), "marble")
	_arch(c + Vector3(0, 0.22, d / 2.0), 0.6, 1.0, Vector3.BACK, "door")
	_box(Vector3(0.78, 0.08, 0.06), c + Vector3(0, 1.22, d / 2.0 + 0.03), "stone")
	for z: float in [-0.75, -0.25, 0.25, 0.75]:
		_box(Vector3(0.05, 0.1, 0.2), c + Vector3(w / 2.0 + 0.01, 1.2, z), "glass")
	_gable(w + 0.3, d + 0.35, 0.7, y + 0.22 + h, Vector3(c.x, 0, c.z), true, "roof", "marble")
	_crates([c + Vector3(-1.4, 0, 1.35), c + Vector3(-1.05, 0, 1.45), c + Vector3(-1.25, 0.3, 1.4)], 0.3, "timber")
	for p: Vector3 in [Vector3(0.95, 0, 1.3), Vector3(1.25, 0, 1.4), Vector3(1.55, 0, 1.25)]:
		_amphora(c + p)
	_top = 0.22 + h + 0.7


func _build_horreum(y: float) -> void:
	var c := Vector3(0.35, y, -0.6)
	var w := 3.0
	var d := 2.2
	var floor_h := 1.0
	_box(Vector3(w + 0.1, 0.18, d + 0.1), c, "marble")
	var gy := y + 0.18
	for level in 2:
		var ly := gy + level * floor_h
		_box(Vector3(w, floor_h, d), Vector3(c.x, ly, c.z), "brick")
		_box(Vector3(w + 0.06, 0.1, d + 0.06), Vector3(c.x, ly + floor_h - 0.1, c.z), "marble")
		if level == 0:
			for x: float in [-1.05, -0.35, 0.35, 1.05]:
				_arch(Vector3(c.x + x, ly, c.z + d / 2.0), 0.42, 0.75, Vector3.BACK, "door")
			for z: float in [-0.55, 0.25]:
				_arch(Vector3(c.x + w / 2.0, ly, c.z + z), 0.42, 0.75, Vector3.RIGHT, "door")
		else:
			for x: float in [-1.05, -0.35, 0.35, 1.05]:
				_box(Vector3(0.3, 0.38, 0.05), Vector3(c.x + x, ly + 0.3, c.z + d / 2.0 + 0.02), "marble")
				_box(Vector3(0.2, 0.28, 0.06), Vector3(c.x + x, ly + 0.35, c.z + d / 2.0 + 0.03), "glass")
			for z: float in [-0.55, 0.25]:
				_box(Vector3(0.05, 0.38, 0.3), Vector3(c.x + w / 2.0 + 0.02, ly + 0.3, c.z + z), "marble")
				_box(Vector3(0.06, 0.28, 0.2), Vector3(c.x + w / 2.0 + 0.03, ly + 0.35, c.z + z), "glass")
	var ry := gy + floor_h * 2.0
	_gable(w + 0.35, d + 0.35, 0.75, ry, Vector3(c.x, 0, c.z), false, "roof", "marble")
	_gable(1.3, d * 0.6 + 0.5, 0.75, ry, Vector3(c.x, 0, c.z + d * 0.2 + 0.25), true, "roof", "marble")
	# Ahşap vinç: direk, kol, sarkan yük.
	var crane := Vector3(-1.55, y, 0.45)
	_box(Vector3(0.12, 1.7, 0.12), crane, "timber")
	_box(Vector3(0.35, 0.1, 0.35), crane, "timber")
	_box(Vector3(0.9, 0.1, 0.1), crane + Vector3(0.35, 1.6, 0), "timber")
	_box(Vector3(0.02, 0.5, 0.02), crane + Vector3(0.72, 1.1, 0), "timber")
	_box(Vector3(0.22, 0.2, 0.22), crane + Vector3(0.72, 0.9, 0), "timber")
	_log_pile(Vector3(-0.6, y, 0.85), 0.9, 2)
	_bricks(Vector3(0.25, y, 1.2))
	_ingots(Vector3(0.95, y, 1.45))
	_amphora(Vector3(1.45, y, 1.0))
	_amphora(Vector3(1.6, y, 1.25))
	_crates([Vector3(1.4, y, 1.6)], 0.28, "timber")
	_top = 0.18 + floor_h * 2.0 + 0.75
