extends "res://scripts/world/models/japan_model.gd"
## Tatara (Japon Dökümhane; referans assets/buildings/japon/dokumhane_*.png). Aşamalar:
## 1 kiremit beşik çatılı açık sundurma, altında korlu taş ocak, örs, kömür yığını, demir çubuklar;
## 2 taş kenarlı avlu: kil eritme fırını (tatara, korlu ağız, duman), körük, isli geniş sundurma, kömür ve demir
##   kumu yığınları, su tekneleri;
## 3 iki katlı döküm evi: altta açık korlu ocaklar, tuğla baca tüter, yanında kömür bölmeleri, sıvalı avlu duvarı,
##   külçe istifleri.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_jshed(Vector3(-0.3, y, -0.45), 2.0, 1.7, 1.4, true, 0.7)
			_forge(Vector3(-0.45, y, -0.75))
			_anvil(Vector3(0.35, y, -0.1))
			_coal(Vector3(1.0, y, 0.55), 0.3)
			_ingots(Vector3(-0.2, y, 0.9))
			_tub(Vector3(0.6, y, 0.95), 0.12, 0.18)
			_top = y + 1.4 + 0.7
		2:
			_yard(y)
			var g := y + 0.12
			_tatara(Vector3(-0.85, g, -0.3))
			_box(Vector3(0.5, 0.35, 0.6), Vector3(-0.15, g, -0.3), "timber")   # körük
			_box(Vector3(0.04, 0.5, 0.04), Vector3(-0.15, g + 0.35, -0.5), "timber")
			# İsli geniş sundurma (+x arkada).
			_jshed(Vector3(0.8, g, -0.5), 2.0, 2.2, 1.45, true, 0.6)
			_box(Vector3(0.8, 0.3, 0.4), Vector3(0.8, g, -1.1), "iron")
			_beam(Vector3(0.6, g, 0.0), Vector3(0.6, g + 1.4, 0.0), 0.1, "timber")
			_beam(Vector3(0.2, g + 1.2, 0.0), Vector3(1.0, g + 1.2, 0.0), 0.08, "timber")
			_coal(Vector3(-0.6, g, 1.05), 0.35)
			_mound(Vector3(0.25, g, 1.2), 0.3, 0.18, "earth")
			for x: float in [0.75, 1.35]:
				_box(Vector3(0.45, 0.16, 0.3), Vector3(x, g, 1.3), "timber")
				_box(Vector3(0.38, 0.03, 0.22), Vector3(x, g + 0.14, 1.3), "water")
			_top = g + 1.45 + 0.6
		3:
			_yard(y)
			var g := y + 0.12
			var c := Vector3(-0.3, g, -0.55)
			var w := 2.4
			var d := 1.9
			# Alt kat: ön (+z) yüzü açık, içi koyu, korlu ocaklar.
			_walls(c, w, d, 1.3, "wood", [], [-0.3, 0.3])
			_box(Vector3(w * 0.75, 1.1, 0.05), c + Vector3(-0.1, 0, d / 2.0 + 0.01), "coal")
			_forge(c + Vector3(-0.45, 0, d / 2.0 - 0.1))
			_forge(c + Vector3(0.45, 0, d / 2.0 - 0.1))
			_window(c + Vector3(w / 2.0, 1.05, -0.4), Vector3.RIGHT, 0.3, 0.3)
			_hip(w + 0.7, d + 0.7, 0.32, g + 1.3, Vector3(c.x, 0, c.z))
			var g2 := c + Vector3(0, 1.52, 0)
			_walls(g2, w - 0.35, d - 0.35, 0.9, "plaster", [-0.45, 0.0, 0.45], [-0.3, 0.3])
			for x: float in [-0.4, 0.4]:
				_window(g2 + Vector3(x, 0.68, (d - 0.35) / 2.0), Vector3.BACK, 0.28, 0.28)
			_window(g2 + Vector3((w - 0.35) / 2.0, 0.68, 0), Vector3.RIGHT, 0.28, 0.28)
			_irimoya(w + 0.4, d + 0.4, 0.85, g2.y + 0.9, Vector3(c.x, 0, c.z))
			_chimney(Vector3(1.3, g, -0.2), 2.6, 0.32, "brick", 1.0)
			# Kömür bölmeleri, külçeler, avlu duvarı.
			_bins(Vector3(-1.4, g, 0.9))
			_ingots(Vector3(0.4, g, 1.45))
			_ingots(Vector3(0.85, g, 1.45))
			_anvil(Vector3(1.4, g, 0.85))
			_plaster_wall(Vector3(1.75, g, -1.75), Vector3(1.75, g, 0.4), 0.55)
			_top = g2.y + 0.9 + 0.85


## Taş kenarlı, toprak avlu.
func _yard(y: float) -> void:
	_box(Vector3(4.0, 0.15, 4.0), Vector3(0, y - 0.03, 0), "stone")
	_box(Vector3(3.75, 0.04, 3.75), Vector3(0, y + 0.08, 0), "earth")


## Taş ocak: korlu ağız (+z), üstünde küçük baca, duman.
func _forge(g: Vector3) -> void:
	_box(Vector3(0.6, 0.55, 0.5), g, "stone")
	_box(Vector3(0.3, 0.22, 0.04), g + Vector3(0, 0.15, 0.25), "ember")
	_box(Vector3(0.22, 0.4, 0.22), g + Vector3(0, 0.55, -0.1), "stone_dark")
	_smoke(g + Vector3(0, 1.0, -0.1), 0.5)


## Kil eritme fırını (tatara): kesik piramit gövde, korlu ağız, tepeden alev ve duman.
func _tatara(g: Vector3) -> void:
	_ishigaki(g, 1.0, 0.8, 0.6, 0.5, 0.9, "clay")
	_box(Vector3(0.3, 0.25, 0.04), g + Vector3(0, 0.15, 0.39), "ember")
	_box(Vector3(0.3, 0.06, 0.25), g + Vector3(0, 0.9, 0), "ember")
	_smoke(g + Vector3(0, 1.05, 0), 1.0)


## Kömür yığını.
func _coal(g: Vector3, r: float) -> void:
	_mound(g, r, r * 0.6, "coal")


## Kömür ve demir kumu bölmeleri (ahşap kasalar).
func _bins(g: Vector3) -> void:
	for i in 2:
		var p := g + Vector3(0, 0, i * 0.55 - 0.25)
		_box(Vector3(0.6, 0.3, 0.5), p, "timber")
		_box(Vector3(0.52, 0.04, 0.42), p + Vector3(0, 0.28, 0), "coal" if i == 0 else "iron")
