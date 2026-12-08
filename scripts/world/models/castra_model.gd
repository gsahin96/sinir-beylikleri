extends RomanModel
## Castra (Roma'da Kışla). Referans: assets/buildings/roma/kisla_1..3.png.
## Aşamalar: 1 talim kampı (iki çadır, talim kütüğü, sancak); 2 kazık çitli kamp, ahşap kapı kulesi, çadırlar;
## 3 mazgallı taş kale, kiremit külahlı dört köşe kulesi, kemerli kapı ve sancak, içinde iki koğuş.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_camp(y)
		2:
			_build_fort(y)
		3:
			_build_castra(y)


func _post(ground: Vector3) -> void:
	_box(Vector3(0.14, 0.75, 0.14), ground, "timber")
	_box(Vector3(0.36, 0.08, 0.08), ground + Vector3(0, 0.5, 0), "timber")


func _build_camp(y: float) -> void:
	_tent(Vector3(-0.8, y, -0.9), 1.0, 0.9, 0.65)
	_tent(Vector3(0.3, y, -1.2), 1.0, 0.9, 0.65)
	_post(Vector3(0.2, y, 0.4))
	_post(Vector3(-0.4, y, 0.9))
	_banner(Vector3(0.9, y, 0.1), 1.1)
	_top = 1.2


func _build_fort(y: float) -> void:
	var half := 1.75
	var h := 1.0
	# Kazık çit: dört kenar, önde kapı açıklığı.
	for side in 4:
		var count := 18
		for i in count:
			var t := (i + 0.5) / count * 2.0 - 1.0
			var p: Vector3
			match side:
				0:
					p = Vector3(t * half, y, -half)
				1:
					p = Vector3(half, y, t * half)
				2:
					p = Vector3(t * half, y, half)
				_:
					p = Vector3(-half, y, t * half)
			if side == 2 and absf(p.x + 0.7) < 0.35:
				continue
			_cylinder(p, 0.085, h, "timber", 6)
			_cone(p + Vector3(0, h, 0), 0.085, 0.18, "timber", 6)
	# Kapı kulesi (önde, solda).
	var gate := Vector3(-0.7, y, half)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.12, 1.5, 0.12), gate + Vector3(sx * 0.4, 0, sz * 0.25), "timber")
	_box(Vector3(1.0, 0.1, 0.7), gate + Vector3(0, 1.1, 0), "timber")
	_box(Vector3(1.0, 0.3, 0.06), gate + Vector3(0, 1.2, 0.32), "timber")
	_box(Vector3(0.7, 0.8, 0.06), gate + Vector3(0, 0, 0.05), "door")
	_tent(Vector3(-0.6, y, -0.6), 0.95, 0.85, 0.6)
	_tent(Vector3(0.5, y, -0.9), 0.95, 0.85, 0.6)
	_post(Vector3(0.6, y, 0.5))
	_banner(Vector3(0.0, y, 0.6), 0.9)
	_top = 1.5


func _build_castra(y: float) -> void:
	var half := 1.7
	var h := 0.95
	var t := 0.22
	_paving(Vector2(3.4, 3.4), Vector3(0, y, 0))
	var corners := [Vector3(-half, y, -half), Vector3(half, y, -half), Vector3(half, y, half), Vector3(-half, y, half)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		if i == 2:
			# Ön duvar: kapı açıklığı (ortada) iki yanda duvar.
			_crenel_wall(a, Vector3(0.45, y, half), h, t)
			_crenel_wall(Vector3(-0.45, y, half), b, h, t)
		else:
			_crenel_wall(a, b, h, t)
	# Köşe kuleleri.
	for p: Vector3 in corners:
		_box(Vector3(0.62, 1.45, 0.62), p, "stone")
		_box(Vector3(0.66, 0.08, 0.66), p + Vector3(0, 1.45, 0), "stone_dark")
		_pyramid(0.78, 0.45, y + 1.53, Vector3(p.x, 0, p.z))
		_box(Vector3(0.05, 0.2, 0.14), p + Vector3(0.31, 1.05, 0.0), "glass")
	# Kapı yapısı.
	var gate := Vector3(0, y, half)
	_box(Vector3(1.0, 1.25, 0.42), gate, "stone")
	_merlons(gate + Vector3(-0.45, 0, 0), gate + Vector3(0.45, 0, 0), y + 1.25, "stone", 0.18, 0.3)
	_arch(gate + Vector3(0, 0, 0.18), 0.5, 0.8, Vector3.BACK, "door")
	_box(Vector3(0.26, 0.32, 0.04), gate + Vector3(0, 0.85, 0.23), "flag")
	# İçeride iki koğuş.
	for spec: Array in [[Vector3(-0.35, y, -0.75), 2.0, 0.85], [Vector3(0.55, y, 0.35), 1.6, 0.8]]:
		var c: Vector3 = spec[0]
		var bw: float = spec[1]
		var bd: float = spec[2]
		_box(Vector3(bw, 0.75, bd), c, "marble")
		for i in 4:
			var x := (i + 0.5) / 4.0 * bw - bw / 2.0
			_box(Vector3(0.12, 0.18, 0.05), c + Vector3(x, 0.4, bd / 2.0 + 0.01), "glass")
		_door(c + Vector3(-bw / 2.0 + 0.25, 0, bd / 2.0), 0.22, 0.45, Vector3.BACK)
		_gable(bw + 0.2, bd + 0.25, 0.4, y + 0.75, Vector3(c.x, 0, c.z), false, "roof", "marble")
	_top = 1.53 + 0.45
