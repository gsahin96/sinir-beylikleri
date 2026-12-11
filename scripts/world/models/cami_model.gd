extends OttomanModel
## Cami (Görkem'in isteği, 2026-12-11; geçici 3B model: Gemini'nin 3 aşamalı çizimi gelince 2B'ye geçer,
## GEMINI_PROMPTLARI §11). Aşamalar: 1 kubbeli küçük mescit, önünde son cemaat sundurması, ahşap minare;
## 2 tek kubbeli taş cami, önde üç küçük kubbeli revak, taş minare, şadırvan; 3 büyük kubbeli selatin camisi,
## yan yarım kubbeler, revaklı avlu duvarı, arkada iki minare, şadırvan ve serviler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.2, y, -0.4)
			_box(Vector3(1.5, 1.2, 1.5), c, "stone")
			_box(Vector3(1.6, 0.1, 1.6), c + Vector3(0, 1.2, 0), "lead")
			_drum_dome(c + Vector3(0, 1.3, 0), 0.6, 0.2)
			# Son cemaat yeri: direkli ahşap sundurma.
			_box(Vector3(1.5, 0.08, 0.6), c + Vector3(0, 0.95, 1.05), "roof")
			for x: float in [-0.65, 0.0, 0.65]:
				_box(Vector3(0.08, 0.95, 0.08), c + Vector3(x, 0, 1.3), "timber")
			_stone_door(c + Vector3(0, 0, 0.76), 0.36, 0.75, Vector3.BACK)
			_arch_window(c + Vector3(0.76, 0.45, 0.0), Vector3.RIGHT, 0.16, 0.36)
			# Ahşap minare (kuzeydoğu).
			var m := Vector3(0.95, y, -1.1)
			_box(Vector3(0.32, 2.0, 0.32), m, "timber")
			_box(Vector3(0.46, 0.08, 0.46), m + Vector3(0, 1.6, 0), "timber")
			_cone(m + Vector3(0, 2.0, 0), 0.26, 0.55, "roof", 4)
			_cypress(Vector3(-1.3, y, 1.1), 0.9)
			_top = y + 2.6
		2:
			var c := Vector3(-0.15, y, -0.5)
			_box(Vector3(2.1, 1.45, 2.0), c, "stone")
			_box(Vector3(2.2, 0.1, 2.1), c + Vector3(0, 1.45, 0), "lead")
			_drum_dome(c + Vector3(0, 1.55, 0), 0.9, 0.3)
			for x: float in [-0.55, 0.55]:
				_arch_window(c + Vector3(x, 0.5, 1.01), Vector3.BACK, 0.18, 0.42)
			_arch_window(c + Vector3(1.06, 0.5, 0.0), Vector3.RIGHT, 0.18, 0.42)
			# Önde üç küçük kubbeli revak.
			var porch := c + Vector3(0, 0, 1.4)
			_box(Vector3(2.1, 0.1, 0.8), porch + Vector3(0, 0.9, 0), "lead")
			for k in 3:
				var x := -0.7 + 0.7 * k
				_drum_dome(porch + Vector3(x, 1.0, 0), 0.26, 0.08)
			for k in 4:
				_cylinder(porch + Vector3(-1.0 + 0.667 * k, 0, 0.32), 0.07, 0.9, "stone", 6)
			_stone_door(c + Vector3(0, 0, 1.0), 0.42, 0.85, Vector3.BACK)
			_minaret(Vector3(1.35, y, -1.45), 3.2, 0.2, 1)
			_sadirvan(Vector3(1.1, y, 1.45), 0.32)
			_cypress(Vector3(-1.5, y, 1.5), 1.0)
			_top = y + 3.9
		3:
			# Revaklı avlu duvarı (+z yarısı).
			_wall_run(Vector3(-1.85, y, 0.6), Vector3(-1.85, y, 1.85), 0.55)
			_wall_run(Vector3(1.85, y, 0.6), Vector3(1.85, y, 1.85), 0.55)
			_wall_run(Vector3(-1.85, y, 1.85), Vector3(-0.35, y, 1.85), 0.55)
			_wall_run(Vector3(0.35, y, 1.85), Vector3(1.85, y, 1.85), 0.55)
			_box(Vector3(0.9, 1.0, 0.3), Vector3(0, y, 1.85), "stone")
			_box(Vector3(0.5, 0.75, 0.06), Vector3(0, y, 2.0), "stone_dark")
			_sadirvan(Vector3(0, y, 1.15), 0.34)
			# Ana kütle: büyük kubbe, yanlarda yarım kubbeler, köşelerde küçük kubbeler.
			var c := Vector3(0, y, -0.55)
			_box(Vector3(2.7, 1.6, 2.3), c, "stone")
			_box(Vector3(2.8, 0.1, 2.4), c + Vector3(0, 1.6, 0), "lead")
			_drum_dome(c + Vector3(0, 1.7, 0), 1.05, 0.35)
			for sx: float in [-1.0, 1.0]:
				_drum_dome(c + Vector3(sx * 1.0, 1.7, 0), 0.45, 0.12)
				for sz: float in [-1.0, 1.0]:
					_drum_dome(c + Vector3(sx * 1.05, 1.7, sz * 0.85), 0.24, 0.06)
			for x: float in [-0.85, 0.0, 0.85]:
				_arch_window(c + Vector3(x, 0.55, 1.16), Vector3.BACK, 0.2, 0.48)
			for z: float in [-0.6, 0.3]:
				_arch_window(c + Vector3(1.36, 0.55, z), Vector3.RIGHT, 0.2, 0.48)
			_stone_door(c + Vector3(0, 0, 1.16), 0.5, 1.0, Vector3.BACK)
			_minaret(Vector3(-1.7, y, -1.75), 4.2, 0.2, 2)
			_minaret(Vector3(1.7, y, -1.75), 4.2, 0.2, 2)
			_cypress(Vector3(-1.45, y, 1.35), 0.9)
			_cypress(Vector3(1.45, y, 1.35), 0.9)
			_top = y + 4.9


## Taş minare: gövde, `balconies` şerefe, kurşun külah ve alem.
func _minaret(g: Vector3, h: float, r: float, balconies: int) -> void:
	_cylinder(g, r * 1.3, 0.5, "stone_dark", 8)
	_cylinder(g, r, h, "stone", 8)
	for k in balconies:
		var at := h * (0.62 + 0.2 * k)
		_cylinder(g + Vector3(0, at, 0), r * 1.45, 0.1, "stone_dark", 8)
	_cone(g + Vector3(0, h, 0), r * 1.05, h * 0.3, "lead", 8)
	_cylinder(g + Vector3(0, h * 1.3, 0), 0.02, 0.16, "gold", 4)


## Şadırvan: sekizgen havuz, ince direkler, kurşun külah.
func _sadirvan(g: Vector3, r: float) -> void:
	_cylinder(g, r, 0.22, "stone", 8)
	_cylinder(g + Vector3(0, 0.2, 0), r * 0.82, 0.03, "water", 8)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		_box(Vector3(0.05, 0.55, 0.05), g + Vector3(cos(a), 0, sin(a)) * r * 0.85, "timber")
	_cone(g + Vector3(0, 0.75, 0), r * 1.2, 0.3, "lead", 8)
