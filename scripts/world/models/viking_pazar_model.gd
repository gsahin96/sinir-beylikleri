extends "res://scripts/world/models/viking_model.gd"
## Kaupang (Pazar; çizim assets/buildings/viking/pazar_*.png). Aşamalar: 1 bez tenteli üç tezgâh, balık kurutma
## sehpaları, fıçı ve çuvallar; 2 tahta yol boyunca çimen damlı küçük dükkânlar, ortada açık tezgâh, sandıklar; 3
## padavra damlı tüccar evi, çevresinde dükkânlar, kıyıya çekilmiş küçük tekne, çit, fıçı ve balya yığınları.


## Bez tenteli tezgâh: masa, mallar, dört direk, düz bez dam.
func _v_stall(c: Vector3, w: float = 0.9, d: float = 0.6, goods: String = "hay") -> void:
	_box(Vector3(w, 0.38, d), c, "plank")
	_box(Vector3(w - 0.12, 0.08, d - 0.12), c + Vector3(0, 0.38, 0), goods)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.05, 0.95, 0.05), c + Vector3(sx * w / 2.0, 0, sz * d / 2.0), "wood_dark")
	var cloth := _part(_model, Vector3(w + 0.16, 0.04, d + 0.2), c + Vector3(0, 0.95, 0), _material("canvas"))
	cloth.rotation.x = 0.12


## Balık kurutma sehpası: iki A ayak, kiriş, asılı balıklar.
func _fish_rack(g: Vector3) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := _part(_model, Vector3(0.04, 0.75, 0.04), g + Vector3(sx * 0.3, 0, sz * 0.1), _material("wood_dark"))
			leg.rotation.x = -sz * 0.25
	_box(Vector3(0.7, 0.04, 0.04), g + Vector3(0, 0.7, 0), "wood_dark")
	for i in 4:
		_box(Vector3(0.06, 0.24, 0.03), g + Vector3(-0.22 + i * 0.15, 0.44, 0), "iron")


## Küçük dükkân: çimen damlı tahta kulübe, önü açık tezgâhlı (+z'ye bakar).
func _booth(c: Vector3, w: float, d: float, roof: String = "turf") -> float:
	var top := _hall(c, w, d, 0.85, true, roof, 0.75, 0.0)
	_box(Vector3(w * 0.75, 0.32, 0.25), c + Vector3(0, 0, d / 2.0 + 0.12), "plank")
	_box(Vector3(w * 0.6, 0.06, 0.18), c + Vector3(0, 0.32, d / 2.0 + 0.12), "goods")
	return top


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_v_stall(Vector3(-1.1, y, -1.1), 1.0, 0.7, "hay")
			_v_stall(Vector3(0.3, y, -1.25), 1.0, 0.7, "clay")
			_v_stall(Vector3(1.2, y, 0.0), 0.7, 0.9, "goods")
			_fish_rack(Vector3(-0.6, y, 0.45))
			_fish_rack(Vector3(0.35, y, 0.85))
			_tub(Vector3(-0.1, y, 1.4), 0.2, 0.2)
			_barrel(Vector3(-1.5, y, 0.6))
			_sacks(Vector3(1.45, y, 1.3), 3)
			_torch(Vector3(-1.4, y, 1.4))
			_top = y + 1.2
		2:
			_box(Vector3(0.9, 0.05, 3.7), Vector3(0.0, y, 0.0), "plank")
			_booth(Vector3(-1.2, y, -1.1), 1.0, 0.9)
			_booth(Vector3(-1.2, y, 0.25), 1.0, 0.9)
			_booth(Vector3(1.2, y, -1.2), 1.0, 0.9)
			_booth(Vector3(1.25, y, 0.5), 0.9, 0.9)
			_v_stall(Vector3(0.0, y, 1.3), 0.8, 0.6, "hay")
			_goods(Vector3(-1.4, y, 1.25))
			_crates([Vector3(0.9, y, 1.55), Vector3(1.3, y, 1.55)], 0.28, "plank")
			_fish_rack(Vector3(0.0, y, -1.5))
			_torch(Vector3(0.6, y, 0.0))
			_top = y + 1.7
		3:
			var top := _hall(Vector3(-0.3, y, -1.0), 2.0, 1.6, 1.25, true, "shingle", 1.3, 0.2)
			_v_door(Vector3(-0.3, y + 0.2, -0.2), 0.55, 0.95, Vector3.BACK)
			_window(Vector3(0.7, y + 1.15, -1.0), Vector3.RIGHT)
			_booth(Vector3(-1.45, y, 0.35), 0.85, 0.8)
			_booth(Vector3(1.35, y, -1.3), 0.85, 0.8, "shingle")
			_booth(Vector3(1.35, y, -0.1), 0.85, 0.8)
			_longship(Vector3(0.1, y, 1.2), 1.9, true)
			_box(Vector3(1.0, 0.3, 0.6), Vector3(-0.2, y, 0.3), "hay")
			_barrel(Vector3(0.45, y, 0.3))
			_barrel(Vector3(0.7, y, 0.45))
			_goods(Vector3(1.3, y, 0.95))
			_wattle(Vector3(-1.9, y, 1.9), Vector3(1.9, y, 1.9), 0.32)
			_torch(Vector3(-0.9, y, 0.95))
			_torch(Vector3(0.95, y, -0.7))
			_top = top
