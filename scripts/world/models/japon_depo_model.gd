extends "res://scripts/world/models/japan_model.gd"
## Kura (Japon Depo; referans assets/buildings/japon/depo_*.png). Aşamalar:
## 1 kiremit beşik çatılı açık ahşap sundurma, altında kütükler, taş blok ve demir çubuklar, bambu sepetler;
## 2 iki katlı kura: altta koyu ahşap kuşak, üstte beyaz sıva, saçaklı küçük pencereler, kalın kapı, sandıklar;
## 3 üç katlı kura ve yanında alçak ek depo, kat saçakları, namako (kafesli) kaide, ahşap vinç, kütük ve taş yığını.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_jshed(Vector3(-0.3, y, -0.3), 2.8, 2.0, 1.45, false, 0.85)
			_box(Vector3(2.6, 1.1, 0.08), Vector3(-0.3, y, -1.25), "timber")   # arka tahta perde
			_log_pile(Vector3(-0.75, y, -0.1), 1.3, 3)
			_crates([Vector3(0.45, y, -0.65), Vector3(0.45, y + 0.26, -0.65), Vector3(0.8, y, -0.65)], 0.32, "stone")
			_ingots(Vector3(0.65, y, 0.3))
			_bales(Vector3(1.15, y, -0.2), 3, 0.12)
			_rocks(Vector3(1.4, y, 1.3))
			_top = y + 1.45 + 0.85
		2:
			var c := Vector3(-0.25, y, -0.3)
			var w := 2.0
			var d := 1.8
			_box(Vector3(w + 0.2, 0.2, d + 0.2), c, "stone")
			var g := c + Vector3(0, 0.2, 0)
			var h := 2.3
			_walls(g, w, d, h, "plaster", [], [])
			_box(Vector3(w + 0.04, 0.75, d + 0.04), g, "wood_dark")   # alt kuşak
			_box(Vector3(w + 0.05, 0.06, d + 0.05), g + Vector3(0, 1.15, 0), "wood_dark")   # kat kuşağı
			_kura_window(g + Vector3(-0.45, 1.85, d / 2.0), Vector3.BACK)
			_kura_window(g + Vector3(0.45, 1.85, d / 2.0), Vector3.BACK)
			_kura_window(g + Vector3(w / 2.0, 1.85, -0.3), Vector3.RIGHT)
			_jdoor(g + Vector3(w / 2.0, 0, 0.35), 0.6, 1.05, Vector3.RIGHT, "wood_dark")
			_kirizuma(0.5, 0.95, 0.22, g.y + 1.25, Vector3(c.x + w / 2.0 + 0.18, 0, c.z + 0.35), true)   # kapı saçağı
			_stairs(Vector3(c.x + w / 2.0 + 0.35, y, c.z + 0.35), 0.6, 1, 0.12, Vector3.RIGHT)
			_irimoya(w + 0.8, d + 0.75, 0.95, g.y + h, Vector3(c.x, 0, c.z))
			_crates([Vector3(0.5, y, 1.25), Vector3(0.85, y, 1.25), Vector3(0.68, y + 0.25, 1.25)], 0.3, "timber")
			_top = g.y + h + 0.95
		3:
			var c := Vector3(-0.45, y, -0.45)
			var w := 2.1
			var d := 1.8
			_box(Vector3(w + 0.2, 0.2, d + 0.2), c, "stone")
			var g := c + Vector3(0, 0.2, 0)
			var hf := 0.95
			for i in 3:
				var fg := g + Vector3(0, i * (hf + 0.12), 0)
				_walls(fg, w, d, hf, "plaster", [], [])
				if i == 0:
					_namako(fg, w, d, 0.7)
				for x: float in [-0.5, 0.5]:
					_kura_window(fg + Vector3(x, 0.85, d / 2.0), Vector3.BACK)
				_kura_window(fg + Vector3(w / 2.0, 0.85, -0.35), Vector3.RIGHT)
				if i < 2:
					_hip(w + 0.55, d + 0.55, 0.22, fg.y + hf, Vector3(c.x, 0, c.z))
			var ry := g.y + 3.0 * (hf + 0.12) - 0.12
			_irimoya(w + 0.75, d + 0.7, 0.9, ry, Vector3(c.x, 0, c.z))
			_jdoor(g + Vector3(-0.2, 0, d / 2.0), 0.55, 0.65, Vector3.BACK, "wood_dark")
			# Sağda (+x) alçak ek depo.
			var a := Vector3(1.25, y, -0.75)
			_box(Vector3(1.2, 0.15, 1.5), a, "stone")
			_walls(a + Vector3(0, 0.15, 0), 1.0, 1.3, 1.2, "plaster", [], [])
			_namako(a + Vector3(0, 0.15, 0), 1.0, 1.3, 0.55)
			_kura_window(a + Vector3(0.5, 1.15, 0.0), Vector3.RIGHT)
			_jdoor(a + Vector3(0.1, 0.15, 0.65), 0.5, 0.95, Vector3.BACK, "wood_dark")
			_irimoya(1.4, 1.7, 0.6, a.y + 1.35, Vector3(a.x, 0, a.z))
			# Avlu: vinç, kütükler, taş blokları.
			_crane(Vector3(0.55, y, 0.75))
			_log_pile(Vector3(-0.6, y, 1.35), 1.0, 2)
			_crates([Vector3(1.1, y, 1.3), Vector3(1.45, y, 1.3), Vector3(1.28, y + 0.25, 1.3)], 0.3, "stone")
			_ingots(Vector3(1.55, y, 0.55))
			_top = ry + 0.9


## Kura penceresi: kalın sıvalı çerçeve, ışıklı kafes, üstünde küçük kiremit saçak.
func _kura_window(center: Vector3, facing: Vector3) -> void:
	_window(center, facing, 0.26, 0.26)
	var on_z := facing == Vector3.BACK
	_box(Vector3(0.44, 0.05, 0.16) if on_z else Vector3(0.16, 0.05, 0.44), center + facing * 0.08 + Vector3(0, 0.04, 0),
			"roof")


## Namako kaide: alt duvarda koyu karo kuşak ve açık çapraz derzler (görünen yüzlerde).
func _namako(g: Vector3, w: float, d: float, h: float) -> void:
	_box(Vector3(w + 0.04, h, d + 0.04), g, "roof_dark")
	for i in 3:
		var x := -w / 2.0 + (i + 0.5) * w / 3.0
		var p := _part(_model, Vector3(0.04, h * 1.15, 0.02), g + Vector3(x, -0.08, d / 2.0 + 0.02), _material("plaster"))
		p.rotation.z = 0.7
		var q := _part(_model, Vector3(0.02, h * 1.15, 0.04), g + Vector3(w / 2.0 + 0.02, -0.08, -d / 2.0 + (i + 0.5) * d / 3.0),
				_material("plaster"))
		q.rotation.x = 0.7


## Ahşap vinç (iki ayak, kiriş, sarkan halat ve taş blok).
func _crane(g: Vector3) -> void:
	for sz: float in [-0.35, 0.35]:
		_box(Vector3(0.09, 1.5, 0.09), g + Vector3(0, 0, sz), "timber")
	_box(Vector3(0.1, 0.1, 0.95), g + Vector3(0, 1.45, 0), "timber")
	_box(Vector3(0.03, 0.7, 0.03), g + Vector3(0, 0.75, 0), "wood_dark")
	_box(Vector3(0.3, 0.25, 0.3), g + Vector3(0, 0.5, 0), "stone")
