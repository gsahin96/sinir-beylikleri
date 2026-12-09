extends OttomanModel
## Medrese (çizim: art/gemini/bina_osm_medrese.jpg). Aşamalar: 1 alçak avlu duvarı arkasında kubbeli taş dershane,
## küçük havuz, sedir; 2 iki kubbeli dershane, kurşun çatılı kemerli revak, avluda şadırvan, serviler, kemer kapı;
## 3 büyük kubbeli ana dershane, avlunun çevresinde küçük kubbeli hücreler ve revaklar, yüksek taç kapı, külahlı
## minare, şadırvan, servi.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.2, y, -0.45)
			_box(Vector3(1.6, 1.3, 1.6), c, "stone")
			_box(Vector3(1.7, 0.1, 1.7), c + Vector3(0, 1.3, 0), "lead")
			_drum_dome(c + Vector3(0, 1.4, 0), 0.66, 0.25)
			_stone_door(c + Vector3(0.3, 0, 0.8), 0.42, 0.85, Vector3.BACK)
			_window(c + Vector3(-0.4, 1.0, 0.8), Vector3.BACK, 0.18, 0.28)
			_window(c + Vector3(0.8, 1.0, -0.3), Vector3.RIGHT, 0.18, 0.28)
			_yard_wall(1.75, 0.5, 0.95)
			_pool(Vector3(-1.15, y, 0.65))
			_bench(Vector3(1.2, y, 0.95), false, 0.55)
			_top = y + 2.6
		2:
			for p: Vector3 in [Vector3(-1.15, y, -1.1), Vector3(-1.15, y, 0.25)]:
				_box(Vector3(1.2, 1.25, 1.2), p, "stone")
				_box(Vector3(1.28, 0.08, 1.28), p + Vector3(0, 1.25, 0), "lead")
				_drum_dome(p + Vector3(0, 1.33, 0), 0.5, 0.2)
				_arch_window(p + Vector3(0.6, 0.45, 0.0), Vector3.RIGHT, 0.18, 0.38)
			# Kemerli revak (kuzey kanadı), kurşun çatı.
			_arcade(Vector3(0.55, y, -1.15), 2.4, 0.75, true)
			_cypress(Vector3(1.2, y, 0.95), 1.0)
			_cypress(Vector3(-0.35, y, 1.35), 1.0)
			_sadirvan(Vector3(0.55, y, 0.3), 0.45)
			_yard_wall(1.85, 0.55, 0.2)
			_top = y + 2.4
		3:
			# Ana dershane (kuzeybatı), büyük kubbe.
			var c := Vector3(-0.85, y, -0.85)
			_box(Vector3(1.9, 1.5, 1.9), c, "stone")
			_box(Vector3(2.0, 0.1, 2.0), c + Vector3(0, 1.5, 0), "lead")
			_drum_dome(c + Vector3(0, 1.6, 0), 0.8, 0.3)
			# Avlu çevresinde hücreler: küçük kubbeler.
			for p: Vector2 in [Vector2(0.55, -1.45), Vector2(1.2, -1.45), Vector2(1.45, -0.75), Vector2(1.45, -0.05),
					Vector2(1.45, 0.65), Vector2(1.45, 1.35), Vector2(-1.45, 0.55), Vector2(-1.45, 1.25)]:
				var cell := Vector3(p.x, y, p.y)
				_box(Vector3(0.62, 0.95, 0.62), cell, "stone")
				_box(Vector3(0.66, 0.06, 0.66), cell + Vector3(0, 0.95, 0), "lead")
				_drum_dome(cell + Vector3(0, 1.01, 0), 0.24, 0.08)
			for x: float in [0.55, 1.2]:
				_arch_window(Vector3(x, y + 0.35, -1.14), Vector3.BACK, 0.14, 0.3)
			# Avlu revakları.
			_arcade(Vector3(0.35, y, -0.75), 1.3, 0.5, true)
			_arcade(Vector3(0.95, y, 0.3), 1.5, 0.5, false)
			_sadirvan(Vector3(0.15, y, 0.5), 0.38)
			_cypress(Vector3(-0.5, y, 0.75), 0.9)
			# Yüksek taç kapı (+z) ve yanlarında hücre duvarı.
			_wall_run(Vector3(-1.75, y, 1.75), Vector3(1.75, y, 1.75), 0.9, 0.3)
			var portal := Vector3(-0.35, y, 1.75)
			_box(Vector3(1.0, 1.75, 0.45), portal, "stone")
			_box(Vector3(1.04, 0.12, 0.49), portal + Vector3(0, 1.75, 0), "stone_dark")
			_box(Vector3(0.62, 1.25, 0.06), portal + Vector3(0, 0.2, 0.22), "stone_dark")
			_box(Vector3(0.4, 0.12, 0.05), portal + Vector3(0, 1.3, 0.25), "trim")
			_stone_door(portal + Vector3(0, 0, 0.25), 0.38, 0.85, Vector3.BACK)
			# Minare (kuzeydoğu köşesi).
			var m := Vector3(-0.1, y, -1.65)
			_cylinder(m, 0.2, 2.6, "stone", 8)
			_cylinder(m + Vector3(0, 2.1, 0), 0.27, 0.1, "stone_dark", 8)
			_cylinder(m + Vector3(0, 2.6, 0), 0.16, 0.35, "stone", 8)
			_cone(m + Vector3(0, 2.95, 0), 0.19, 0.8, "lead", 8)
			_cylinder(m + Vector3(0, 3.72, 0), 0.02, 0.15, "gold", 4)
			_top = y + 3.9


## Avlu duvarı: arsanın kenarında üç yan; +z yüzünde `gate_x`'te kemerli geçit.
func _yard_wall(e: float, h: float, gate_x: float) -> void:
	var y := ground_height
	_wall_run(Vector3(-e, y, -e), Vector3(-e, y, e), h)
	_wall_run(Vector3(e, y, -e), Vector3(e, y, e), h)
	_wall_run(Vector3(-e, y, e), Vector3(gate_x - 0.4, y, e), h)
	_wall_run(Vector3(gate_x + 0.4, y, e), Vector3(e, y, e), h)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.22, h + 0.35, 0.22), Vector3(gate_x + sx * 0.4, y, e), "stone")
	_box(Vector3(1.02, 0.15, 0.24), Vector3(gate_x, y + h + 0.2, e), "stone")


## Küçük taş havuz.
func _pool(g: Vector3) -> void:
	_box(Vector3(0.7, 0.18, 0.5), g, "stone")
	_box(Vector3(0.58, 0.04, 0.38), g + Vector3(0, 0.15, 0), "water")


## Kemerli revak: `c` taban ortası, uzunluk `length`, derinlik `depth`; `along_x` ise x boyunca (önü +z), değilse z
## boyunca (önü −x, avluya bakar). Kurşun kaplı tek eğimli çatı.
func _arcade(c: Vector3, length: float, depth: float, along_x: bool) -> void:
	var h := 0.95
	var n := maxi(2, roundi(length / 0.45))
	for i in n + 1:
		var t := -length / 2.0 + i * length / n
		var p := c + (Vector3(t, 0, depth / 2.0) if along_x else Vector3(-depth / 2.0, 0, t))
		_box(Vector3(0.1, h, 0.1), p, "stone")
	var beam := Vector3(length + 0.1, 0.2, 0.14) if along_x else Vector3(0.14, 0.2, length + 0.1)
	_box(beam, c + (Vector3(0, h, depth / 2.0) if along_x else Vector3(-depth / 2.0, h, 0)), "stone")
	var back := Vector3(length, h + 0.2, 0.1) if along_x else Vector3(0.1, h + 0.2, length)
	_box(back, c + (Vector3(0, 0, -depth / 2.0) if along_x else Vector3(depth / 2.0, 0, 0)), "stone")
	var size := Vector2(length + 0.2, depth + 0.3) if along_x else Vector2(depth + 0.3, length + 0.2)
	_roof(size.x, size.y, 0.22, c.y + h + 0.2, Vector3(c.x, 0, c.z), "lead")


## Şadırvan: sekizgen havuz, direkler üstünde kurşun külah.
func _sadirvan(g: Vector3, r: float) -> void:
	_cylinder(g, r, 0.22, "stone", 8)
	_cylinder(g + Vector3(0, 0.18, 0), r - 0.06, 0.04, "water", 8)
	for i in 6:
		var a := TAU * i / 6.0
		_box(Vector3(0.06, 0.7, 0.06), g + Vector3(cos(a) * (r - 0.05), 0.22, sin(a) * (r - 0.05)), "stone")
	_cylinder(g + Vector3(0, 0.92, 0), r + 0.08, 0.06, "lead", 8)
	_cone(g + Vector3(0, 0.98, 0), r + 0.08, 0.4, "lead", 8)
