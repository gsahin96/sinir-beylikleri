extends "res://scripts/world/models/japan_model.gd"
## Suisha (Japon Değirmen; referans assets/buildings/japon/degirmen_*.png). Aşamalar:
## 1 saman damlı açık sundurma, altında tahta havan (usu), ayakla çalışan tokmak (kara-usu), balyalar, kovalar;
## 2 su değirmeni evi: +z önünde taş kenarlı su kanalı ve dönen su çarkı, irimoya çatı, sırtta ışıklık, balyalar;
## 3 iki katlı değirmen evi ve yanında beyaz ek ambar, +x yanında kanal ve dönen çark, taş döşeme, el arabası.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_jshed(Vector3(-0.35, y, -0.35), 2.3, 2.0, 1.4, false, 0.85, "thatch")
			_usu(Vector3(-0.85, y, -0.2))
			_kara_usu(Vector3(0.2, y, -0.4))
			_bales(Vector3(0.95, y, 0.75), 3, 0.14)
			_tub(Vector3(-0.2, y, 0.9), 0.12, 0.2)
			_tub(Vector3(0.15, y, 1.1), 0.1, 0.16)
			_sacks(Vector3(-1.3, y, 1.2), 2)
			_top = y + 1.4 + 0.85
		2:
			var c := Vector3(0.1, y, -0.45)
			var w := 2.4
			var d := 1.8
			var h := 1.4
			_box(Vector3(w + 0.1, 0.15, d + 0.1), c, "stone")
			var g := c + Vector3(0, 0.15, 0)
			_walls(g, w, d, h, "plaster", [0.1], [-0.3, 0.35])
			_jdoor(g + Vector3(w / 2.0, 0, 0.2), 0.55, 1.05, Vector3.RIGHT)
			_window(g + Vector3(w / 2.0, 1.15, -0.5), Vector3.RIGHT, 0.3, 0.3)
			_window(g + Vector3(0.6, 1.15, d / 2.0), Vector3.BACK, 0.3, 0.3)
			_kirizuma(0.7, 1.0, 0.25, g.y + 1.1, Vector3(c.x + w / 2.0 + 0.25, 0, c.z + 0.2), true)
			_irimoya(w + 0.8, d + 0.8, 1.0, g.y + h, Vector3(c.x, 0, c.z))
			_cupola(Vector3(c.x - 0.1, g.y + h + 0.75, c.z))
			_channel(y, -2.0, 2.0, 1.25, 0.4)
			_box(Vector3(0.12, 1.1, 0.12), Vector3(-0.75, y, 0.48), "timber")
			_water_wheel_z(Vector3(-0.75, y + 0.72, 0.85), 0.68, 0.25)
			_bales(Vector3(0.85, y, 0.85), 3, 0.13)
			_tub(Vector3(1.6, y, 0.55), 0.1, 0.16)
			_top = g.y + h + 1.15
		3:
			_paving(Vector2(3.9, 3.9), Vector3(0, y, 0))
			# Ana bina (iki katlı).
			var c := Vector3(-0.2, y, -0.6)
			var w := 2.2
			var d := 1.9
			_box(Vector3(w + 0.1, 0.15, d + 0.1), c, "stone")
			var g := c + Vector3(0, 0.15, 0)
			_walls(g, w, d, 1.25, "plaster", [-0.4, 0.4], [-0.3, 0.3])
			_jdoor(g + Vector3(0.3, 0, d / 2.0), 0.55, 1.0, Vector3.BACK)
			_window(g + Vector3(-0.55, 1.0, d / 2.0), Vector3.BACK, 0.3, 0.3)
			_window(g + Vector3(w / 2.0, 1.0, -0.4), Vector3.RIGHT, 0.3, 0.3)
			_hip(w + 0.6, d + 0.6, 0.3, g.y + 1.25, Vector3(c.x, 0, c.z))
			var g2 := g + Vector3(0, 1.47, 0)
			_walls(g2, w - 0.3, d - 0.3, 0.9, "plaster", [-0.45, 0.0, 0.45], [-0.3, 0.3])
			for x: float in [-0.4, 0.4]:
				_window(g2 + Vector3(x, 0.68, (d - 0.3) / 2.0), Vector3.BACK, 0.28, 0.28)
			_window(g2 + Vector3((w - 0.3) / 2.0, 0.68, 0), Vector3.RIGHT, 0.28, 0.28)
			_irimoya(w + 0.45, d + 0.45, 0.85, g2.y + 0.9, Vector3(c.x, 0, c.z))
			# Solda (+z önü) beyaz ek ambar.
			var a := Vector3(-1.2, y, 0.75)
			_walls(a, 1.1, 1.0, 1.05, "plaster", [], [])
			_jdoor(a + Vector3(0, 0, 0.5), 0.45, 0.85, Vector3.BACK, "wood_dark")
			_kirizuma(1.45, 1.35, 0.5, y + 1.05, Vector3(a.x, 0, a.z), true)
			# +x yanında kanal ve çark.
			_box(Vector3(0.55, 0.1, 3.9), Vector3(1.6, y, 0), "stone")
			_box(Vector3(0.38, 0.04, 3.9), Vector3(1.6, y + 0.08, 0), "water")
			_box(Vector3(0.12, 1.05, 0.12), Vector3(1.05, y, -0.2), "timber")
			_water_wheel(Vector3(1.6, y + 0.72, -0.2), 0.66, 0.25)
			_cart(Vector3(0.3, y, 1.45), "sack")
			_bales(Vector3(-0.45, y, 1.5), 2, 0.13)
			_top = g2.y + 0.9 + 0.85


## Tahta havan ve tokmak.
func _usu(g: Vector3) -> void:
	_cylinder(g, 0.26, 0.45, "wood_light", 8)
	_cylinder(g + Vector3(0, 0.44, 0), 0.18, 0.02, "wood_dark", 8)
	var stick := _part(_model, Vector3(0.06, 0.8, 0.06), g + Vector3(0.25, 0.3, 0), _material("timber"))
	stick.rotation.z = 0.35
	_box(Vector3(0.12, 0.22, 0.12), g + Vector3(0.12, 0.42, 0), "timber")


## Ayakla çalışan tokmak (kara-usu): iki ayak üstünde x boyunca kol, ucunda tokmak, altında havan.
func _kara_usu(g: Vector3) -> void:
	for sz: float in [-0.15, 0.15]:
		_box(Vector3(0.07, 0.35, 0.07), g + Vector3(0, 0, sz), "timber")
	var arm := _part(_model, Vector3(1.3, 0.07, 0.09), g + Vector3(0, 0.32, 0), _material("timber"))
	arm.rotation.z = 0.12
	_box(Vector3(0.1, 0.35, 0.1), g + Vector3(-0.55, 0.12, 0), "wood_dark")
	_cylinder(g + Vector3(-0.55, 0, 0), 0.16, 0.2, "stone", 8)


## Sırtta küçük ışıklık (kemuridashi): kiremit çatılı küçük kutu.
func _cupola(g: Vector3) -> void:
	_box(Vector3(0.4, 0.3, 0.35), g, "timber")
	_hip(0.65, 0.6, 0.22, g.y + 0.3, Vector3(g.x, 0, g.z))
