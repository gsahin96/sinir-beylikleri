extends OttomanModel
## Kiremithane (çizim: art/gemini/bina_osm_kiremithane.jpg). Aşamalar: 1 korlu ağızlı kubbeli taş fırın, kil
## yığınları, tuğla istifi; 2 fırın + raflarında kiremit kuruyan kiremit çatılı ahşap kurutma sundurması, odun yığını,
## kil teknesi, paletli tuğla ve kiremitler; 3 iki fırın, yüksek tuğla baca (tüter), uzun kurutma sundurması, küçük
## taş ev, tezgâh, tekne, küpler ve paletler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_stone_kiln(Vector3(-0.3, y, -0.35), 0.8, Vector3.RIGHT)
			_mound(Vector3(-1.0, y, 0.55), 0.38, 0.28, "clay")
			_mound(Vector3(-0.55, y, 0.85), 0.3, 0.22, "clay")
			_bricks(Vector3(0.85, y, -0.85))
			_bricks(Vector3(0.85, y + 0.3, -0.85))
			_top = y + 1.6
		2:
			_stone_kiln(Vector3(-0.95, y, -0.5), 0.78, Vector3.BACK)
			_drying_shed(Vector3(0.65, y, -0.85), 1.9, 1.15, true)
			_log_pile(Vector3(-1.2, y, 0.75), 0.8, 2)
			_cylinder(Vector3(-0.25, y, 0.7), 0.26, 0.22, "timber", 8)
			_cylinder(Vector3(-0.25, y + 0.16, 0.7), 0.21, 0.04, "clay", 8)
			for p: Vector3 in [Vector3(0.45, y, 1.05), Vector3(0.9, y, 1.05), Vector3(1.35, y, 0.6), Vector3(1.35, y, 0.15)]:
				_bricks(p)
			_tiles(Vector3(0.45, y, 0.6))
			_top = y + 2.0
		3:
			_stone_kiln(Vector3(-1.35, y, -0.15), 0.6, Vector3.BACK)
			_stone_kiln(Vector3(-0.6, y, -0.85), 0.66, Vector3.BACK)
			# Yüksek kare tuğla baca.
			var base := Vector3(0.05, y, -1.35)
			_box(Vector3(0.5, 0.5, 0.5), base, "brick")
			_frustum(base + Vector3(0, 0.5, 0), 0.24, 0.17, 2.4, "brick", 4)
			_box(Vector3(0.38, 0.1, 0.38), base + Vector3(0, 2.9, 0), "stone_dark")
			_smoke(base + Vector3(0, 3.1, 0), 1.6)
			_drying_shed(Vector3(0.95, y, -0.75), 1.6, 1.1, true)
			# Küçük taş ev.
			var house := Vector3(1.4, y, 0.4)
			_box(Vector3(0.9, 0.75, 0.8), house, "stone")
			_door(house + Vector3(0.45, 0, 0.0), 0.3, 0.55, Vector3.RIGHT)
			_gable(1.05, 0.95, 0.4, y + 0.75, Vector3(house.x, 0, house.z), true, "roof", "stone")
			# Tezgâh, tekne, küpler, paletler.
			_box(Vector3(0.7, 0.32, 0.35), Vector3(0.1, y, 0.2), "timber")
			_box(Vector3(0.6, 0.2, 0.3), Vector3(-0.85, y, 0.7), "timber")
			_box(Vector3(0.5, 0.04, 0.22), Vector3(-0.85, y + 0.18, 0.7), "clay")
			_amphora(Vector3(-1.55, y, 0.75))
			_amphora(Vector3(1.6, y, 1.35))
			for p: Vector3 in [Vector3(0.05, y, 1.1), Vector3(0.5, y, 1.1), Vector3(0.95, y, 1.45)]:
				_bricks(p)
			_tiles(Vector3(0.5, y, 1.55))
			_top = y + 3.2


## Kurutma sundurması: ahşap çatkı, kiremit beşik çatı, içinde kiremit dizili raflar.
func _drying_shed(c: Vector3, w: float, d: float, tiled: bool) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.09, 1.1, 0.09), c + Vector3(sx * (w / 2.0 - 0.05), 0, sz * (d / 2.0 - 0.05)), "timber")
	for k in 3:
		var shelf_y := 0.25 + k * 0.3
		_box(Vector3(w - 0.2, 0.04, d - 0.3), c + Vector3(0, shelf_y, 0), "plank")
		for i in 6:
			_box(Vector3(0.1, 0.03, d - 0.4), c + Vector3(-w / 2.0 + 0.25 + i * (w - 0.5) / 5.0, shelf_y + 0.04, 0),
					"brick")
	_gable(w + 0.3, d + 0.35, 0.5, c.y + 1.1, Vector3(c.x, 0, c.z), false, "roof" if tiled else "plank", "timber")


## Paletli kiremit yığını.
func _tiles(g: Vector3) -> void:
	_box(Vector3(0.44, 0.06, 0.36), g, "timber")
	for i in 4:
		var tile := _part(_model, Vector3(0.38, 0.05, 0.3), g + Vector3(0, 0.06 + i * 0.05, 0), _material("roof"))
		tile.rotation.x = 0.08 * (1 if i % 2 == 0 else -1)
