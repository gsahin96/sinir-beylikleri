extends BuildingModel
## Kışla — low-poly, düz renk (stil denemesi). Parçalar ve sözleşme BuildingModel'de.
## Aşamalar (visuals.json › params.stage):
##   1 ahşap çatkılı uzun koğuş + bayrak direği,
##   2 kemerli kapılı taş avlu duvarı, arkada taş koğuş, bayrak,
##   3 mazgallı yüksek avlu, iki katlı koğuş, köşede kule, kapı üstünde bayrak.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_barrack(y)
		2:
			_build_yard(y)
		3:
			_build_fort(y)


## Aşama 1: taş temel üstünde uzun, alçak koğuş; önde kapı ve pencereler, yanda bayrak.
func _build_barrack(y: float) -> void:
	var w := 3.2
	var d := 1.9
	var z := -0.35
	_box(Vector3(w + 0.15, 0.3, d + 0.15), Vector3(0, y, z), "stone")
	var wall_y := y + 0.3
	var wall_h := 1.2
	_box(Vector3(w, wall_h, d), Vector3(0, wall_y, z), "plaster")
	_timber_frame(w, d, wall_y, wall_h, Vector3(0, 0, z))
	_door(Vector3(0.0, wall_y, z + d / 2.0), 0.6, 0.95, Vector3.BACK)
	for x: float in [-1.0, 1.0]:
		_window(Vector3(x, wall_y + 0.9, z + d / 2.0), Vector3.BACK, 0.3, 0.36)
	_window(Vector3(w / 2.0, wall_y + 0.9, z), Vector3.RIGHT, 0.3, 0.36)
	_roof(w + 0.5, d + 0.5, 0.75, wall_y + wall_h, Vector3(0, 0, z))
	_flag(Vector3(1.45, y, 1.3), 2.6)
	# Talim alanında iki hedef kütüğü.
	for x: float in [-1.0, -0.4]:
		_cylinder(Vector3(x, y, 1.2), 0.12, 0.55, "timber", 6)
	_top = wall_y + wall_h + 0.75


## Aşama 2: arsa kenarında taş avlu duvarı (önde kemerli kapı), arkada taş koğuş.
func _build_yard(y: float) -> void:
	var half := 1.75
	var wall_h := 0.85
	var t := 0.22
	_yard_walls(y, half, wall_h, t, false)
	# Koğuş: avlunun arka yarısında.
	var w := 3.1
	var d := 1.4
	var z := -0.95
	_box(Vector3(w, 1.5, d), Vector3(0, y, z), "stone")
	for x: float in [-0.9, 0.0, 0.9]:
		_arch(Vector3(x, y, z + d / 2.0), 0.4, 0.85, Vector3.BACK)
	_window(Vector3(w / 2.0, y + 1.2, z), Vector3.RIGHT, 0.3, 0.36)
	_roof(w + 0.45, d + 0.45, 0.7, y + 1.5, Vector3(0, 0, z))
	_flag(Vector3(1.35, y, 0.9), 2.8)
	_top = y + 1.5 + 0.7


## Aşama 3: mazgallı yüksek avlu, iki katlı koğuş, sağ arka köşede kule, kapının üstünde bayrak.
func _build_fort(y: float) -> void:
	var half := 1.8
	var wall_h := 1.05
	var t := 0.26
	_yard_walls(y, half, wall_h, t, true)
	var w := 2.4
	var d := 1.35
	var z := -1.0
	var x0 := -0.45
	_box(Vector3(w, 1.35, d), Vector3(x0, y, z), "stone")
	for x: float in [-0.9, 0.0]:
		_arch(Vector3(x0 + x + 0.45, y, z + d / 2.0), 0.4, 0.85, Vector3.BACK)
	_box(Vector3(w + 0.1, 0.1, d + 0.1), Vector3(x0, y + 1.35, z), "trim")
	_box(Vector3(w, 1.05, d), Vector3(x0, y + 1.45, z), "plaster")
	_timber_frame(w, d, y + 1.45, 1.05, Vector3(x0, 0, z))
	for x: float in [-0.7, 0.0, 0.7]:
		_window(Vector3(x0 + x, y + 2.2, z + d / 2.0), Vector3.BACK, 0.28, 0.36)
	_roof(w + 0.45, d + 0.45, 0.7, y + 2.5, Vector3(x0, 0, z))
	# Köşe kulesi.
	var tower := Vector3(1.35, y, -1.35)
	_box(Vector3(0.95, 2.9, 0.95), tower, "stone")
	_window(tower + Vector3(0.475, 2.4, 0), Vector3.RIGHT, 0.18, 0.3)
	_window(tower + Vector3(0, 2.4, 0.475), Vector3.BACK, 0.18, 0.3)
	_roof(1.25, 1.25, 0.8, y + 2.9, Vector3(tower.x, 0, tower.z))
	_flag(Vector3(0.0, y + wall_h + 0.3, half), 1.6, Vector2(0.6, 0.4))
	_top = y + 2.9 + 0.8


## Arsayı çevreleyen avlu duvarı; önde (+z) ortada kemerli kapı açıklığı. İstenirse mazgallı.
func _yard_walls(y: float, half: float, h: float, t: float, crenellated: bool) -> void:
	var gate := 0.9
	var side := (2.0 * half - gate) / 2.0
	# Arka ve yanlar.
	_box(Vector3(2.0 * half, h, t), Vector3(0, y, -half + t / 2.0), "stone")
	_box(Vector3(t, h, 2.0 * half), Vector3(-half + t / 2.0, y, 0), "stone")
	_box(Vector3(t, h, 2.0 * half), Vector3(half - t / 2.0, y, 0), "stone")
	# Ön: kapının iki yanı + kapı kemeri.
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(side, h, t), Vector3(sx * (gate / 2.0 + side / 2.0), y, half - t / 2.0), "stone")
	_box(Vector3(gate + 0.1, 0.25, t + 0.04), Vector3(0, y + h, half - t / 2.0), "stone_dark")
	_arch(Vector3(0, y, half - t / 2.0 - 0.02), gate - 0.1, h, Vector3.BACK, "door")
	if crenellated:
		var top := y + h
		_merlons(Vector3(-half, 0, half - t / 2.0), Vector3(-gate / 2.0, 0, half - t / 2.0), top, "stone")
		_merlons(Vector3(gate / 2.0, 0, half - t / 2.0), Vector3(half, 0, half - t / 2.0), top, "stone")
		_merlons(Vector3(half - t / 2.0, 0, -half), Vector3(half - t / 2.0, 0, half), top, "stone")
		_merlons(Vector3(-half + t / 2.0, 0, -half), Vector3(-half + t / 2.0, 0, half), top, "stone")
