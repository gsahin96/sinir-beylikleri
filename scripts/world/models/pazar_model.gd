extends OttomanModel
## Pazar (çizim: art/gemini/bina_osm_pazar.jpg). Aşamalar: 1 kırmızı, beyaz ve çizgili tenteli üç açık tezgâh, meyve
## sepetleri, sandık ve fıçılar; 2 arasta: kiremit çatılı kemerli taş dükkânlar, ortada kurşun kubbe, önde tenteler,
## asılı halılar, sepetler; 3 bedesten: kare taş çarşı, ortada büyük ve köşelerde dört küçük kurşun kubbe, kemerli
## kapılar, iki yanda tenteli tezgâhlar, çeşme yalağı.

const PRODUCE := ["flag", "goods", "awning", "brick"]


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_open_market(y)
		2:
			_arasta(y)
		3:
			_bedesten(y)


## Tenteli tezgâh: dört direk, tezgâh ve üstünde mal sepetleri, eğik tente (`striped` ise iki renkli şeritli).
## `facing` tezgâhın önü: BACK (+z) veya RIGHT (+x).
func _market_stall(c: Vector3, awning: String, striped: bool = false, facing: Vector3 = Vector3.BACK,
		w: float = 0.95, d: float = 0.6) -> void:
	var along_x := facing == Vector3.BACK
	var size := Vector3(w, 0.42, d) if along_x else Vector3(d, 0.42, w)
	_box(size, c, "timber")
	for i in 3:
		var off := (i - 1) * w / 3.2
		var p := c + (Vector3(off, 0.42, 0.05) if along_x else Vector3(0.05, 0.42, off))
		_cylinder(p, 0.11, 0.08, "plank", 6)
		_dome(p + Vector3(0, 0.07, 0), 0.09, PRODUCE[i % PRODUCE.size()])
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var corner := Vector3(sx * size.x / 2.0, 0, sz * size.z / 2.0)
			_box(Vector3(0.05, 1.0 + (0.12 if (sz < 0 if along_x else sx < 0) else 0.0), 0.05), c + corner, "timber")
	var stripes := 5 if striped else 1
	for i in stripes:
		var t := -0.5 + (i + 0.5) / stripes
		var piece: MeshInstance3D
		if along_x:
			piece = _part(_model, Vector3(w / stripes + 0.01, 0.04, d + 0.2), c + Vector3(t * w, 1.02, 0.05),
					_material(awning if i % 2 == 0 else "canvas"))
			piece.rotation.x = 0.22
		else:
			piece = _part(_model, Vector3(d + 0.2, 0.04, w / stripes + 0.01), c + Vector3(0.05, 1.02, t * w),
					_material(awning if i % 2 == 0 else "canvas"))
			piece.rotation.z = -0.22


## Sepet (mal dolu).
func _basket(g: Vector3, goods: String) -> void:
	_cylinder(g, 0.13, 0.14, "plank", 7)
	_dome(g + Vector3(0, 0.12, 0), 0.11, goods)


## Duvara asılı halı (+z veya +x yüzüne).
func _carpet(center: Vector3, facing: Vector3) -> void:
	var size := Vector3(0.36, 0.5, 0.03) if facing == Vector3.BACK else Vector3(0.03, 0.5, 0.36)
	_box(size, center + facing * 0.02, "flag")
	_box(size * Vector3(0.6, 0.6, 1.0) + Vector3(0, 0, 0.005) if facing == Vector3.BACK
			else size * Vector3(1.0, 0.6, 0.6) + Vector3(0.005, 0, 0), center + facing * 0.03 + Vector3(0, 0.1, 0),
			"awning")


func _open_market(y: float) -> void:
	_market_stall(Vector3(-1.15, y, -0.55), "flag")
	_market_stall(Vector3(0.0, y, -1.05), "canvas")
	_market_stall(Vector3(1.0, y, -0.2), "timber", true, Vector3.RIGHT)
	_crates([Vector3(-1.5, y, 0.35), Vector3(-1.15, y, 0.4)], 0.32, "plank")
	_crates([Vector3(-0.1, y, 1.3), Vector3(0.28, y, 1.35)], 0.34, "plank")
	_barrel(Vector3(0.75, y, -1.25))
	_barrel(Vector3(1.25, y, 1.2))
	_basket(Vector3(0.35, y, 0.35), "goods")
	_basket(Vector3(-0.5, y, 0.6), "flag")
	_top = y + 1.6


func _arasta(y: float) -> void:
	var c := Vector3(-0.35, y, -0.45)
	var w := 2.5
	var d := 2.2
	var h := 1.2
	_box(Vector3(w, h, d), c, "stone")
	# Kiremit çatılı iki kanat ve ortada kasnaklı kurşun kubbe.
	_gable(w + 0.3, 1.0, 0.55, y + h, Vector3(c.x, 0, c.z + 0.65), false, "roof", "stone")
	_gable(1.0, d + 0.3, 0.55, y + h, Vector3(c.x + 0.75, 0, c.z), true, "roof", "stone")
	_gable(1.0, d + 0.3, 0.55, y + h, Vector3(c.x - 0.75, 0, c.z), true, "roof", "stone")
	_drum_dome(Vector3(c.x, y + h, c.z - 0.2), 0.55, 0.35)
	# Kemerli dükkân ağızları, önlerinde tente ve mallar.
	for x: float in [-0.75, 0.0, 0.75]:
		_arch(c + Vector3(x, 0, d / 2.0), 0.5, 0.95, Vector3.BACK, "glass")
		var awn := _part(_model, Vector3(0.6, 0.04, 0.45), c + Vector3(x, 0.85, d / 2.0 + 0.2),
				_material("canvas" if x != 0.0 else "awning"))
		awn.rotation.x = 0.35
	for z: float in [-0.45, 0.45]:
		_arch(c + Vector3(w / 2.0, 0, z), 0.5, 0.95, Vector3.RIGHT, "glass")
	_carpet(c + Vector3(w / 2.0, 0.55, 0.0), Vector3.RIGHT)
	_carpet(c + Vector3(-0.38, 0.5, d / 2.0), Vector3.BACK)
	_market_stall(Vector3(-1.45, y, 1.15), "flag", false, Vector3.BACK, 0.7, 0.45)
	_box(Vector3(0.7, 0.3, 0.45), Vector3(0.0, y, 1.3), "timber")
	_basket(Vector3(-0.15, y + 0.3, 1.3), "goods")
	_basket(Vector3(0.15, y + 0.3, 1.3), "awning")
	_basket(Vector3(1.4, y, 1.05), "brick")
	_basket(Vector3(1.6, y, 0.75), "goods")
	_top = y + h + 1.1


func _bedesten(y: float) -> void:
	var c := Vector3(-0.2, y, -0.25)
	var w := 2.9
	var d := 2.9
	var h := 1.55
	_box(Vector3(w + 0.1, 0.12, d + 0.1), c, "stone_dark")
	_box(Vector3(w, h, d), c + Vector3(0, 0.12, 0), "stone")
	var top_y := y + 0.12 + h
	_box(Vector3(w + 0.1, 0.12, d + 0.1), Vector3(c.x, top_y, c.z), "stone_dark")
	_box(Vector3(w - 0.4, 0.15, d - 0.4), Vector3(c.x, top_y + 0.12, c.z), "lead")
	_drum_dome(Vector3(c.x, top_y + 0.12, c.z), 0.7, 0.35)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_drum_dome(Vector3(c.x + sx * 0.88, top_y + 0.12, c.z + sz * 0.88), 0.36, 0.18)
	# Kemerli kapılar (+z, +x) ve yanlarında pencereler.
	for face: Vector3 in [Vector3.BACK, Vector3.RIGHT]:
		var at := c + Vector3(0, 0.12, 0) + face * (w / 2.0)
		_box(Vector3(0.95, 1.3, 0.06) if face == Vector3.BACK else Vector3(0.06, 1.3, 0.95), at + face * 0.02,
				"stone_dark")
		_arch(at + face * 0.05, 0.62, 1.1, face, "iron")
		for s: float in [-0.95, 0.95]:
			var side := Vector3(s, 0, 0) if face == Vector3.BACK else Vector3(0, 0, s)
			_arch_window(at + side + Vector3(0, 0.75, 0), face, 0.2, 0.4)
	_carpet(c + Vector3(-0.55, 0.45, d / 2.0), Vector3.BACK)
	# Yanlarda tenteli tezgâhlar, önde çeşme yalağı.
	_market_stall(Vector3(c.x - 0.95, y, c.z + d / 2.0 + 0.42), "flag", false, Vector3.BACK, 0.65, 0.4)
	_market_stall(Vector3(c.x + w / 2.0 + 0.4, y, c.z - 0.95), "awning", true, Vector3.RIGHT, 0.65, 0.4)
	_market_stall(Vector3(c.x + 0.95, y, c.z + d / 2.0 + 0.42), "awning", true, Vector3.BACK, 0.65, 0.4)
	_box(Vector3(0.6, 0.28, 0.32), Vector3(c.x + w / 2.0 + 0.32, y, c.z + 0.95), "stone")
	_box(Vector3(0.5, 0.04, 0.22), Vector3(c.x + w / 2.0 + 0.32, y + 0.26, c.z + 0.95), "water")
	_box(Vector3(0.6, 0.5, 0.1), Vector3(c.x + w / 2.0 + 0.32, y, c.z + 1.08), "stone")
	_amphora(Vector3(1.75, y, 1.7))
	_top = top_y + 1.3
