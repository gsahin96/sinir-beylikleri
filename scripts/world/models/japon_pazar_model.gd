extends "res://scripts/world/models/japan_model.gd"
## Ichiba (Japon Pazar; referans assets/buildings/japon/pazar_*.png). Aşamalar:
## 1 hasır üstünde iki tezgâh: biri çivit-beyaz çizgili, biri krem tenteli; çömlekler, çuvallar, sandıklar;
## 2 iki katlı dükkân evi (machiya): altta açık dükkân, noren, mallar; üstte kafesli pencereler, saçak, irimoya çatı;
## 3 L biçimli iki dükkân evi, taş döşeli önlük, tezgâhlar, el arabası, fıçılar, taş fener.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_box(Vector3(1.5, 0.02, 1.2), Vector3(-0.9, y, -0.5), "tatami")
			_box(Vector3(1.5, 0.02, 1.2), Vector3(0.9, y, 0.3), "tatami")
			_market_stall(Vector3(-0.9, y, -0.5), true)
			_market_stall(Vector3(0.9, y, 0.3), false)
			_crates([Vector3(-1.5, y, 0.55), Vector3(1.55, y, -0.75)], 0.3, "timber")
			_sacks(Vector3(-0.3, y, 0.75), 3)
			_pots(Vector3(0.2, y, 1.4))
			_top = y + 1.45
		2:
			var c := Vector3(-0.25, y, -0.45)
			_shop_house(c, 2.6, 1.9, true)
			_box(Vector3(0.6, 0.25, 0.25), Vector3(-1.2, y, 1.25), "timber")   # sedir
			_crates([Vector3(1.4, y, 1.1)], 0.3, "timber")
			_pots(Vector3(0.75, y, 1.3))
			_toro(Vector3(1.65, y, 0.2))
			_top = y + 0.12 + 1.2 + 0.22 + 0.95 + 0.85
		3:
			_paving(Vector2(3.9, 3.9), Vector3(0, y, 0))
			_shop_house(Vector3(-0.6, y, -0.8), 2.0, 1.6, true)
			_shop_house(Vector3(1.0, y, 0.2), 1.2, 2.0, false)
			_stall_small(Vector3(-0.9, y, 1.2))
			_cart(Vector3(0.0, y, 1.45), "sack")
			_barrel(Vector3(1.55, y, 1.65))
			_barrel(Vector3(1.25, y, 1.7))
			_toro(Vector3(-1.7, y, 0.6))
			_top = y + 0.12 + 1.2 + 0.22 + 0.95 + 0.85


## Tezgâh: dört dikme, masa ve mallar, öne eğik tente (çivit-beyaz çizgili ya da krem).
func _market_stall(c: Vector3, striped: bool) -> void:
	var w := 1.3
	var d := 0.8
	_box(Vector3(w, 0.45, d * 0.7), c + Vector3(0, 0, -0.08), "timber")
	_crates([c + Vector3(-0.35, 0.45, -0.08)], 0.22, "sack")
	_pots(c + Vector3(0.25, 0.45, -0.1))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.06, 1.25 if sz < 0 else 1.05, 0.06), c + Vector3(sx * w / 2.0, 0, sz * d / 2.0), "timber")
	var stripes := 6 if striped else 1
	for i in stripes:
		var x := -w / 2.0 + (i + 0.5) * w / stripes
		var mat := ("noren" if i % 2 == 0 else "plaster") if striped else "canvas"
		var part := _part(_model, Vector3(w / stripes + 0.01, 0.04, d + 0.3), c + Vector3(x, 1.12, 0.03), _material(mat))
		part.rotation.x = 0.28
	_box(Vector3(w + 0.1, 0.18, 0.03), c + Vector3(0, 0.88, d / 2.0 + 0.17), "noren" if striped else "canvas")


## Küçük tezgâh (tentesiz).
func _stall_small(c: Vector3) -> void:
	_box(Vector3(0.9, 0.4, 0.5), c, "timber")
	_sacks(c + Vector3(-0.15, 0.4, 0), 2)
	_pots(c + Vector3(0.25, 0.4, 0))


## Çömlek ve kova öbeği.
func _pots(g: Vector3) -> void:
	_cylinder(g, 0.09, 0.16, "clay", 7)
	_cylinder(g + Vector3(0.18, 0, 0.05), 0.07, 0.12, "stone", 7)
	_tub(g + Vector3(0.05, 0, 0.2), 0.09, 0.12)


## Dükkân evi: altta önü açık dükkân (mallar, noren), üstte kafesli pencereli sıvalı kat, arada saçak; irimoya çatı.
## `front_z` ise dükkân +z'ye, değilse +x'e açılır.
func _shop_house(c: Vector3, w: float, d: float, front_z: bool) -> void:
	_box(Vector3(w + 0.1, 0.12, d + 0.1), c, "stone")
	var g := c + Vector3(0, 0.12, 0)
	var h := 1.2
	_walls(g, w, d, h, "wood", [], [])
	var facing := Vector3.BACK if front_z else Vector3.RIGHT
	var along := Vector3.RIGHT if front_z else Vector3.BACK
	var span := w if front_z else d
	var face := g + facing * ((d if front_z else w) / 2.0)
	# Dükkân ağzı: açık iç (koyu), tezgâh ve mallar, noren.
	_box(Vector3(span * 0.7, 0.95, 0.05) if front_z else Vector3(0.05, 0.95, span * 0.7), face + along * (-span * 0.1)
			+ facing * 0.01, "wood_dark")
	_box(Vector3(span * 0.6, 0.35, 0.3) if front_z else Vector3(0.3, 0.35, span * 0.6), face + along * (-span * 0.1)
			+ facing * 0.18, "timber")
	_crates([face + along * (-span * 0.3) + facing * 0.18 + Vector3(0, 0.35, 0),
			face + along * (span * 0.05) + facing * 0.18 + Vector3(0, 0.35, 0)], 0.18, "goods")
	_pots(face + along * (-span * 0.15) + facing * 0.2 + Vector3(0, 0.35, 0))
	_noren(face + along * (-span * 0.1) + Vector3(0, 1.0, 0), facing, span * 0.7, 0.25)
	_shoji(face + along * (span * 0.38) + Vector3(0, 1.0, 0), facing, span * 0.18, 0.85)
	var side := Vector3.RIGHT if front_z else Vector3.BACK
	var side_face := g + side * ((w if front_z else d) / 2.0)
	_shoji(side_face + Vector3(0, 1.0, 0), side, 0.45, 0.6)
	_hip(w + 0.6, d + 0.6, 0.3, g.y + h, Vector3(c.x, 0, c.z))
	_lantern(face + along * (span * 0.25) + facing * 0.32 + Vector3(0, 1.15, 0), 0.07)
	var g2 := g + Vector3(0, h + 0.22, 0)
	_walls(g2, w - 0.1, d - 0.1, 0.95, "plaster", [-0.45, 0.0, 0.45], [-0.3, 0.3])
	for k: float in [-0.25, 0.25]:
		_window(g2 + facing * ((d if front_z else w) / 2.0 - 0.05) + along * (k * span) + Vector3(0, 0.7, 0), facing, 0.45, 0.3)
	_window(g2 + side * ((w if front_z else d) / 2.0 - 0.05) + Vector3(0, 0.7, 0), side, 0.4, 0.3)
	_irimoya(w + 0.55, d + 0.55, 0.85, g2.y + 0.95, Vector3(c.x, 0, c.z))
