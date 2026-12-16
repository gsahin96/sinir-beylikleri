extends "res://scripts/world/models/viking_model.gd"
## Runahus (Medrese; çizim assets/buildings/viking/medrese_*.png). Aşamalar: 1 çimen damlı küçük tahta ev, run taşı,
## oyma tezgâhı ve yatık taş; 2 sundurmalı padavra damlı salon, sırayla üç run taşı, taş blokları; 3 kat kat damlı,
## ejder başlı, kırmızı oymalı sütunlu revaklı run evi, yükseltilmiş orta dam, run taşları, alçak taş duvar.


## Oyma tezgâhı.
func _bench_v(g: Vector3) -> void:
	_box(Vector3(0.6, 0.06, 0.3), g + Vector3(0, 0.36, 0), "plank")
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.06, 0.36, 0.24), g + Vector3(sx * 0.24, 0, 0), "wood_dark")


## Oymalı kırmızı direkli revak (+z yüzünün önünde): `c` revakın ortası (zemin), `w` genişlik.
func _porch(c: Vector3, w: float, d: float, h: float) -> void:
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.14, h, 0.14), c + Vector3(sx * (w / 2.0 - 0.08), 0, d / 2.0 - 0.08), "rune")
		_box(Vector3(0.18, 0.08, 0.18), c + Vector3(sx * (w / 2.0 - 0.08), h - 0.08, d / 2.0 - 0.08), "gold")
	_v_roof(w, d, w * 0.45, c.y + h, Vector3(c.x, 0, c.z), true, "shingle")
	_box(Vector3(w, 0.1, 0.06), c + Vector3(0, h - 0.05, d / 2.0 + 0.02), "rune")


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.4, y, -0.45)
			var top := _hall(c, 2.4, 1.9, 1.15, false, "turf", 1.2, 0.25)
			_v_door(c + Vector3(0.4, 0.25, 0.95), 0.5, 0.9, Vector3.BACK)
			_window(c + Vector3(-0.5, 1.2, 0.95), Vector3.BACK)
			_window(c + Vector3(1.2, 1.2, -0.2), Vector3.RIGHT)
			_rune_stone(Vector3(1.4, y, 0.4), 0.85, Vector3.RIGHT)
			_bench_v(Vector3(0.6, y, 1.2))
			var slab := _part(_model, Vector3(0.65, 0.12, 0.35), Vector3(-0.6, y, 1.3), _material("stone"))
			slab.rotation.y = 0.4
			_box(Vector3(0.3, 0.02, 0.05), Vector3(-0.6, y + 0.12, 1.3), "rune")
			_wall_lamp(c + Vector3(0.85, 0.85, 0.95), Vector3.BACK)
			_top = top
		2:
			var c := Vector3(-0.35, y, -0.55)
			var top := _hall(c, 2.6, 2.3, 1.35, true, "shingle", 1.75, 0.0)
			_porch(Vector3(c.x, y, c.z + 1.5), 1.2, 0.7, 1.0)
			_v_door(c + Vector3(0, 0, 1.15), 0.55, 0.95, Vector3.BACK)
			_window(c + Vector3(1.3, 1.05, -0.5), Vector3.RIGHT)
			_window(c + Vector3(1.3, 1.05, 0.4), Vector3.RIGHT)
			for i in 3:
				_rune_stone(Vector3(1.55, y, -0.6 + i * 0.75), 0.8, Vector3.RIGHT)
			_box(Vector3(0.3, 0.2, 0.3), Vector3(-1.4, y, 1.3), "stone")
			_box(Vector3(0.3, 0.2, 0.3), Vector3(-1.05, y, 1.5), "stone")
			_torch(Vector3(0.75, y, 1.5))
			_top = top
		3:
			var c := Vector3(-0.3, y, -0.5)
			# Alt kat ve etrafında alçak çevre damı (sval), üstte yükseltilmiş orta salon.
			_box(Vector3(2.7, 0.25, 2.5), c, "stone")
			_plank_walls(c + Vector3(0, 0.25, 0), 2.5, 2.3, 1.0)
			_v_roof(2.7, 2.5, 0.55, y + 1.25, Vector3(c.x, 0, c.z), true, "shingle")
			var top := _hall(c + Vector3(0, 1.4, 0), 1.6, 1.5, 0.8, true, "shingle", 1.25, 0.0, true)
			_v_roof(1.0, 0.7, 0.55, y + 2.05, Vector3(c.x + 1.0, 0, c.z), false, "shingle")
			_porch(Vector3(c.x, y, c.z + 1.6), 1.3, 0.8, 1.1)
			_v_door(c + Vector3(0, 0.25, 1.15), 0.55, 0.95, Vector3.BACK)
			_box(Vector3(0.04, 0.6, 2.0), c + Vector3(1.26, 0.45, 0), "rune")
			_window(c + Vector3(0.82, 2.0, 0.0), Vector3.RIGHT, 0.2, 0.18)
			_window(c + Vector3(0.0, 2.0, 0.76), Vector3.BACK, 0.2, 0.18)
			_window(c + Vector3(1.27, 0.95, -0.6), Vector3.RIGHT)
			_rune_stone(Vector3(1.3, y, 1.4), 0.85, Vector3.BACK)
			for p: Vector3 in [Vector3(0.75, y, 1.6), Vector3(1.6, y, 0.85), Vector3(1.65, y, 0.2)]:
				_rune_stone(p, 0.45, Vector3.BACK)
			_stone_run(Vector3(-1.85, y, 1.85), Vector3(0.05, y, 1.85), 0.3, 0.25)
			_stone_run(Vector3(1.85, y, -1.85), Vector3(1.85, y, -0.5), 0.3, 0.25)
			_torch(Vector3(-0.95, y, 1.55))
			_top = top
