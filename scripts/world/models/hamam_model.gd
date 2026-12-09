extends OttomanModel
## Hamam (çizim: art/gemini/bina_osm_hamam.jpg). Aşamalar: 1 küçük kesme taş hamam, kasnaklı kurşun kubbede fil
## gözleri, kurşun çatılı giriş, külhan bacası; 2 büyük kubbeli sıcaklık, iki küçük kubbe, mukarnaslı taç kapı, kurşun
## çatılı soyunmalık, iki külhan bacası, sedir, küp; 3 büyük hamam: büyük kubbe ve altı küçük kubbe, revaklı avlu ve
## şadırvan, çinili taç kapı, yüksek baca.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.3, y, -0.35)
			_box(Vector3(1.7, 1.15, 1.7), c, "stone")
			_box(Vector3(1.85, 0.12, 1.85), c + Vector3(0, 1.15, 0), "lead")
			_skylight_dome(c + Vector3(0, 1.27, 0), 0.68)
			# Kurşun çatılı giriş (+z) ve kapı.
			_box(Vector3(0.75, 0.8, 0.5), c + Vector3(-0.35, 0, 1.05), "stone")
			_roof(0.95, 0.7, 0.18, y + 0.8, Vector3(c.x - 0.35, 0, c.z + 1.05), "lead")
			_stone_door(c + Vector3(-0.35, 0, 1.3), 0.35, 0.6, Vector3.BACK)
			_arch_window(c + Vector3(0.45, 0.4, 0.85), Vector3.BACK, 0.18, 0.36)
			_furnace(Vector3(c.x + 1.15, y, c.z + 0.45), 1.6)
			_top = y + 2.3
		2:
			var c := Vector3(-0.2, y, -0.45)
			_box(Vector3(2.3, 1.3, 2.1), c, "stone")
			_box(Vector3(2.45, 0.12, 2.25), c + Vector3(0, 1.3, 0), "lead")
			_skylight_dome(c + Vector3(0, 1.42, -0.1), 0.88, 0.3)
			# Yanda iki küçük kubbe (+x).
			_box(Vector3(0.75, 0.95, 1.8), c + Vector3(1.45, 0, 0.1), "stone")
			_box(Vector3(0.85, 0.1, 1.9), c + Vector3(1.45, 0.95, 0.1), "lead")
			for z: float in [-0.35, 0.55]:
				_drum_dome(c + Vector3(1.45, 1.05, z), 0.3, 0.1)
			# Kurşun çatılı soyunmalık (−x) ve iki külhan bacası.
			_box(Vector3(0.8, 0.9, 1.7), c + Vector3(-1.5, 0, 0.0), "stone")
			_roof(1.0, 1.9, 0.25, y + 0.9, Vector3(c.x - 1.5, 0, c.z), "lead")
			_furnace(Vector3(c.x - 1.6, y, c.z + 1.15), 1.9)
			# Mukarnaslı taç kapı (+z).
			var portal := c + Vector3(0.45, 0, 1.05)
			_box(Vector3(0.8, 1.45, 0.25), portal, "stone")
			_box(Vector3(0.84, 0.12, 0.29), portal + Vector3(0, 1.45, 0), "stone_dark")
			_box(Vector3(0.5, 0.3, 0.05), portal + Vector3(0, 0.95, 0.13), "trim")
			_stone_door(portal + Vector3(0, 0, 0.13), 0.36, 0.75, Vector3.BACK)
			for x: float in [-0.55, -0.05]:
				_door(c + Vector3(x - 0.3, 0, 1.05), 0.3, 0.6, Vector3.BACK)
			_bench(Vector3(-0.6, y, 1.15), true, 0.6)
			_amphora(Vector3(1.25, y, 1.3))
			_top = y + 2.8
		3:
			var c := Vector3(-0.35, y, -0.55)
			_box(Vector3(2.5, 1.35, 2.3), c, "stone")
			_box(Vector3(2.65, 0.12, 2.45), c + Vector3(0, 1.35, 0), "lead")
			_box(Vector3(1.4, 0.35, 1.4), c + Vector3(0, 1.47, -0.15), "stone")
			_skylight_dome(c + Vector3(0, 1.82, -0.15), 0.78, 0.22)
			for p: Vector2 in [Vector2(-0.85, 0.75), Vector2(0.85, 0.75), Vector2(-0.85, -0.8), Vector2(0.85, -0.8)]:
				_skylight_dome(c + Vector3(p.x, 1.47, p.y), 0.32, 0.1)
			_capped_chimney(Vector3(c.x + 0.75, y + 1.47, c.z - 1.0), 1.2, 1.0, 0.26)
			# Revaklı avlu (+x, +z köşesi) ve şadırvan.
			_court(Vector2(1.4, 1.35), Vector3(1.25, y, 1.25))
			_wall_run(Vector3(1.95, y, 0.55), Vector3(1.95, y, 1.9), 0.55)
			_wall_run(Vector3(0.6, y, 1.9), Vector3(1.95, y, 1.9), 0.55)
			for x: float in [1.1, 1.5, 1.9]:
				_box(Vector3(0.14, 0.8, 0.14), Vector3(x, y, 0.75), "stone")
			_box(Vector3(1.0, 0.18, 0.4), Vector3(1.5, y + 0.8, 0.75), "stone")
			_roof(1.15, 0.55, 0.15, y + 0.98, Vector3(1.5, 0, 0.75), "lead")
			_fountain(Vector3(1.3, y, 1.3), 0.3)
			# Çinili taç kapı (+z, batı).
			var portal := c + Vector3(-0.55, 0, 1.15)
			_box(Vector3(0.9, 1.55, 0.3), portal, "stone")
			_box(Vector3(0.55, 0.45, 0.05), portal + Vector3(0, 1.0, 0.16), "trim")
			_stone_door(portal + Vector3(0, 0, 0.16), 0.38, 0.8, Vector3.BACK)
			for x: float in [-1.0, 0.35]:
				_arch_window(c + Vector3(x, 0.5, 1.15), Vector3.BACK, 0.18, 0.4)
			_bench(Vector3(-1.45, y, 1.45), true, 0.6)
			_top = y + 3.0


## Külhan: dar, yüksek taş baca (tüter) ve dibinde kemerli ateş ağzı (+z).
func _furnace(g: Vector3, h: float) -> void:
	_box(Vector3(0.45, 0.7, 0.45), g, "stone")
	_arch(g + Vector3(0, 0, 0.23), 0.22, 0.32, Vector3.BACK, "ember")
	_frustum(g + Vector3(0, 0.7, 0), 0.2, 0.15, h - 0.7, "stone", 4)
	_box(Vector3(0.28, 0.06, 0.28), g + Vector3(0, h, 0), "stone_dark")
	_smoke(g + Vector3(0, h + 0.15, 0), 0.8)
