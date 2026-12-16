extends "res://scripts/world/models/japan_model.gd"
## Kawara-gama (Japon Kiremithane; referans assets/buildings/japon/kiremithane_*.png). Aşamalar:
## 1 yarısı saman yarısı kiremit damlı açık sundurma, raflarda kurumaya bırakılmış kiremitler, kil çukuru ve yığınları, tezgâh;
## 2 taş kenarlı avlu: basamaklı fırın (noborigama, ağzı korlu, tuğla baca tüter), iki raflı sundurma, kiremit istifleri,
##   kil tekneleri;
## 3 yamaçta üç odalı büyük fırın ve iki baca, arkada iki katlı usta evi, solda raflı uzun sundurma, kiremit istifleri.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.4, y, -0.7)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.09, 1.3, 0.09), c + Vector3(sx * 0.9, 0, sz * 0.55), "timber")
			_gable(2.25, 1.55, 0.55, y + 1.3, Vector3(c.x - 0.5, 0, c.z), true, "thatch", "gable")
			_gable(1.25, 1.55, 0.55, y + 1.3, Vector3(c.x + 0.55, 0, c.z), true, "clay", "gable")
			_shelves(c + Vector3(-0.3, 0, -0.2), 1.1)
			_box(Vector3(0.8, 0.4, 0.4), Vector3(1.1, y, 0.0), "timber")   # tezgâh
			_box(Vector3(0.5, 0.06, 0.3), Vector3(1.1, y + 0.4, 0.0), "clay")
			_box(Vector3(1.0, 0.03, 0.8), Vector3(-0.8, y, 0.95), "earth")   # kil çukuru
			_box(Vector3(0.7, 0.04, 0.55), Vector3(-0.8, y + 0.0, 0.95), "clay_dark")
			_mound(Vector3(0.55, y, 1.0), 0.32, 0.22, "clay")
			_mound(Vector3(1.4, y, 1.3), 0.25, 0.16, "clay")
			_tub(Vector3(0.1, y, 0.55), 0.12, 0.18)
			_top = y + 1.85
		2:
			_box(Vector3(4.0, 0.15, 4.0), Vector3(0, y - 0.03, 0), "stone")
			_box(Vector3(3.75, 0.04, 3.75), Vector3(0, y + 0.08, 0), "earth")
			var g := y + 0.12
			_noborigama(Vector3(-0.2, g, -0.4), 2, 0.55)
			_chimney(Vector3(0.95, g + 0.25, -0.55), 1.6, 0.3, "brick", 1.0)
			_jshed(Vector3(-1.35, g, -0.95), 0.9, 1.6, 1.15, true, 0.35)
			_shelves(Vector3(-1.35, g, -1.0), 0.6)
			_jshed(Vector3(1.2, g, -1.4), 1.2, 0.8, 1.05, false, 0.3)
			_tiles(Vector3(-0.2, g, 1.2))
			_tiles(Vector3(0.3, g, 1.2))
			_box(Vector3(0.6, 0.18, 0.35), Vector3(1.1, g, 0.85), "timber")
			_box(Vector3(0.5, 0.03, 0.25), Vector3(1.1, g + 0.16, 0.85), "clay")
			_box(Vector3(0.6, 0.18, 0.35), Vector3(1.2, g, 0.25), "timber")
			_box(Vector3(0.5, 0.03, 0.25), Vector3(1.2, g + 0.16, 0.25), "water")
			_mound(Vector3(-1.3, g, 1.1), 0.3, 0.2, "clay")
			_top = g + 0.25 + 1.6
		3:
			var g := y
			# Yamaç (−x'e doğru yükselen toprak) ve üç odalı fırın; tepedeki ucunda iki baca.
			_ishigaki(Vector3(-0.25, g, 0.35), 2.6, 1.5, 2.2, 1.1, 0.3, "earth")
			_noborigama(Vector3(0.6, g + 0.1, 0.35), 3, 0.48, -1.0)
			_chimney(Vector3(-1.4, g + 0.3, 0.15), 1.8, 0.28, "brick", 1.0)
			_chimney(Vector3(-1.4, g + 0.3, 0.6), 1.8, 0.28, "brick", 0.8)
			# Sağ arkada (−z) iki katlı usta evi.
			var h := Vector3(0.95, g, -1.25)
			_walls(h, 1.7, 1.0, 1.1, "wood", [0.0], [])
			_jdoor(h + Vector3(0.85, 0, 0.0), 0.45, 0.95, Vector3.RIGHT)
			_shoji(h + Vector3(-0.35, 0.95, 0.5), Vector3.BACK, 0.45, 0.55)
			_hip(2.15, 1.45, 0.28, g + 1.1, Vector3(h.x, 0, h.z))
			_walls(h + Vector3(0, 1.32, 0), 1.4, 0.8, 0.8, "plaster", [-0.45, 0.0, 0.45], [-0.3, 0.3])
			_window(h + Vector3(0.0, 1.95, 0.4), Vector3.BACK, 0.36, 0.26)
			_window(h + Vector3(0.7, 1.95, 0.0), Vector3.RIGHT, 0.26, 0.26)
			_irimoya(1.9, 1.3, 0.7, g + 2.12, Vector3(h.x, 0, h.z), "gable", 1)
			# Sol arkada raflı sundurma.
			_jshed(Vector3(-1.35, g, -1.1), 0.9, 1.4, 1.05, true, 0.35)
			_shelves(Vector3(-1.35, g, -1.1), 0.6)
			_tiles(Vector3(-0.5, g, 1.5))
			_tiles(Vector3(-0.05, g, 1.5))
			_tiles(Vector3(0.4, g, 1.5))
			_mound(Vector3(1.35, g, 0.95), 0.3, 0.2, "clay")
			_log_pile(Vector3(1.2, g, 1.6), 0.6, 1)
			_top = g + 2.12 + 0.7


## Basamaklı fırın (noborigama): x boyunca (`dir` yönünde) yükselen kubbeli odalar, ilk odanın +z'de korlu ağzı.
func _noborigama(g: Vector3, n: int, r: float, dir: float = 1.0) -> void:
	for i in n:
		var p := g + Vector3(dir * i * r * 1.45, i * 0.14, 0)
		_box(Vector3(r * 1.5, 0.14 + i * 0.14, r * 2.3), Vector3(p.x, g.y - i * 0.14, p.z), "brick")
		var mesh := SphereMesh.new()
		mesh.radius = r
		mesh.height = r
		mesh.is_hemisphere = true
		mesh.radial_segments = 9
		mesh.rings = 3
		var dome := _mesh(_model, mesh, p + Vector3(0, 0.14, 0), _material("clay"))
		dome.scale = Vector3(0.85, 1.0, 1.15)
		if i == 0:
			_arch(p + Vector3(0, 0.1, r * 1.12), r * 0.6, r * 0.75, Vector3.BACK, "ember")
	_smoke(g + Vector3(dir * r * 0.5, r + 0.2, 0), 0.5)


## Raflar (x boyunca, z'de dar): üç kat, üstlerinde kurumaya bırakılmış kiremitler.
func _shelves(g: Vector3, length: float) -> void:
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 1.0, 0.35), g + Vector3(sx * length / 2.0, 0, 0), "timber")
	for k in 3:
		_box(Vector3(length, 0.04, 0.35), g + Vector3(0, 0.25 + k * 0.3, 0), "plank")
		_box(Vector3(length * 0.85, 0.06, 0.25), g + Vector3(0, 0.29 + k * 0.3, 0), "clay" if k != 1 else "roof")


## Pişmiş kiremit istifi (koyu gri).
func _tiles(g: Vector3) -> void:
	_box(Vector3(0.36, 0.06, 0.36), g, "timber")
	_box(Vector3(0.32, 0.26, 0.3), g + Vector3(0, 0.06, 0), "roof")
	_box(Vector3(0.33, 0.03, 0.31), g + Vector3(0, 0.18, 0), "roof_dark")
