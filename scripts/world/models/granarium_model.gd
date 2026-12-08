extends RomanModel
## Granarium (Roma'da Tahıl Ambarı). Referans: assets/buildings/roma/ambar_1..3.png.
## Aşamalar: 1 taş ayaklar üstünde ahşap ambar, merdiven, çuvallar; 2 yükseltilmiş, payandalı, alınlıklı taş ambar,
## kırmızı kaide kuşağı, basamaklar; 3 kaide üstünde büyük ambar (altın kuşaklı alınlık, payandalar), rampa, arabalar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_raised(y)
		2:
			_build_stone(y)
		3:
			_build_granarium(y)


func _build_raised(y: float) -> void:
	var c := Vector3(-0.2, y, -0.45)
	var w := 1.4
	var d := 1.6
	var legs := 0.45
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.2, legs, 0.2), c + Vector3(sx * (w / 2.0 - 0.1), 0, sz * (d / 2.0 - 0.1)), "stone")
	_box(Vector3(w + 0.1, 0.08, d + 0.1), c + Vector3(0, legs, 0), "timber")
	var body := 1.0
	_box(Vector3(w, body, d), c + Vector3(0, legs + 0.08, 0), "timber")
	for x: float in [-0.45, 0.0, 0.45]:
		_box(Vector3(0.04, body, 0.03), c + Vector3(x, legs + 0.08, d / 2.0 + 0.01), "roof_dark")
	_door(c + Vector3(-0.3, legs + 0.08, d / 2.0), 0.35, 0.6, Vector3.BACK)
	_gable(w + 0.35, d + 0.35, 0.6, y + legs + 0.08 + body, Vector3(c.x, 0, c.z), true, "roof", "timber")
	# Merdiven.
	for i in 4:
		_box(Vector3(0.36, 0.04, 0.05), c + Vector3(-0.3, i * 0.13 + 0.05, d / 2.0 + 0.15 + (3 - i) * 0.08), "timber")
	_sacks(c + Vector3(0.75, 0, 0.75))
	_top = legs + 0.08 + body + 0.6


func _build_stone(y: float) -> void:
	_paving(Vector2(2.6, 3.4), Vector3(0.1, y, 0.1))
	var c := Vector3(0.1, y + 0.04, -0.35)
	var w := 1.9
	var d := 2.3
	var base := 0.3
	var h := 1.4
	_box(Vector3(w + 0.1, base, d + 0.1), c, "trim")
	_box(Vector3(w, h, d), c + Vector3(0, base, 0), "marble")
	for z: float in [-0.8, -0.27, 0.27, 0.8]:
		_box(Vector3(0.18, base + h * 0.75, 0.16), c + Vector3(w / 2.0 + 0.09, 0, z), "marble")
		_box(Vector3(0.05, 0.22, 0.08), c + Vector3(w / 2.0 + 0.01, base + h - 0.4, z + 0.27), "glass")
	_door(c + Vector3(0, base, d / 2.0), 0.5, 0.8, Vector3.BACK)
	_gable(w + 0.3, d + 0.3, 0.7, c.y + base + h, Vector3(c.x, 0, c.z), true, "roof", "marble")
	_steps(c + Vector3(0, -0.04, d / 2.0 + 0.5), 0.7, 3, base / 3.0 + 0.02, 0.16)
	_sacks(c + Vector3(-0.85, 0, d / 2.0 + 0.3), 4)
	_sacks(c + Vector3(0.65, 0, d / 2.0 + 0.4), 3)
	_top = 0.04 + base + h + 0.7


func _build_granarium(y: float) -> void:
	_paving(Vector2(4.0, 4.0), Vector3(0, y, 0))
	var py := y + 0.04
	var c := Vector3(0.0, py, -0.45)
	var w := 2.5
	var d := 2.4
	var podium := 0.35
	_box(Vector3(w + 0.4, podium, d + 0.4), c, "marble")
	var by := py + podium
	var h := 1.55
	_box(Vector3(w, 0.32, d), Vector3(c.x, by, c.z), "trim")
	_box(Vector3(w, h - 0.32, d), Vector3(c.x, by + 0.32, c.z), "marble")
	for x: float in [-1.0, -0.5, 0.5, 1.0]:
		_box(Vector3(0.14, h, 0.08), Vector3(c.x + x, by, c.z + d / 2.0 + 0.03), "marble")
	for z: float in [-0.9, -0.3, 0.3, 0.9]:
		_box(Vector3(0.08, h, 0.14), Vector3(c.x + w / 2.0 + 0.03, by, c.z + z), "marble")
		_box(Vector3(0.05, 0.28, 0.1), Vector3(c.x + w / 2.0 + 0.02, by + h - 0.45, c.z + z + 0.3), "glass")
	_door(Vector3(c.x, by, c.z + d / 2.0), 0.55, 0.95, Vector3.BACK)
	_box(Vector3(w + 0.1, 0.1, d + 0.1), Vector3(c.x, by + h, c.z), "trim")
	_box(Vector3(w + 0.12, 0.05, d + 0.12), Vector3(c.x, by + h + 0.1, c.z), "gold")
	_gable(w + 0.35, d + 0.35, 0.8, by + h + 0.15, Vector3(c.x, 0, c.z), true, "roof", "marble")
	# Önde rampa ve basamaklar.
	_steps(Vector3(c.x - 0.6, py, c.z + d / 2.0 + 0.2 + 0.55), 0.7, 3, podium / 3.0, 0.18)
	_box(Vector3(0.7, 0.06, 0.8), Vector3(c.x + 0.55, py + podium * 0.5, c.z + d / 2.0 + 0.55), "marble")
	_cart(Vector3(1.0, py, 1.35))
	_cart(Vector3(1.45, py, 0.4))
	_sacks(Vector3(-1.5, py, 1.25), 4)
	_sacks(Vector3(-0.6, py, 1.5), 2)
	_top = 0.04 + podium + h + 0.15 + 0.8
