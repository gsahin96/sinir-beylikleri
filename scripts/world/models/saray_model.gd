extends OttomanModel
## Topkapı Sarayı (Görkem'in isteği, 2026-12-11; geçici 3B model: Gemini çizimi gelince 2B, GEMINI_PROMPTLARI §12).
## Aşamalar: 1 iki sekizgen kuleli Bâbüsselâm kapısı ve arkasında kubbeli köşk; 2 kubbeli Divan-ı Hümayun ve sivri
## külahlı Adalet Kulesi, avlu duvarı; 3 kubbeli harem ve mutfak bacaları dizisi, revaklı avlu, serviler.


func _build_stage(stage: int, y: float) -> void:
	# Bâbüsselâm: iki sekizgen kule, aralarında kapı (+z yüzü).
	var gate := Vector3(0.3, y, 1.45)
	var tower_h := 1.5 + 0.25 * stage
	for sx: float in [-1.0, 1.0]:
		var t := gate + Vector3(sx * 0.75, 0, 0)
		_cylinder(t, 0.34, tower_h, "stone", 8)
		_cylinder(t + Vector3(0, tower_h, 0), 0.38, 0.08, "stone_dark", 8)
		_cone(t + Vector3(0, tower_h + 0.08, 0), 0.38, 0.9, "lead", 8)
	_box(Vector3(1.2, 1.15, 0.5), gate, "stone")
	_box(Vector3(1.26, 0.08, 0.56), gate + Vector3(0, 1.15, 0), "lead")
	_box(Vector3(0.5, 0.75, 0.06), gate + Vector3(0, 0, 0.26), "door")
	_box(Vector3(0.7, 0.1, 0.04), gate + Vector3(0, 0.9, 0.27), "trim")
	match stage:
		1:
			var k := Vector3(-0.6, y, -0.6)
			_box(Vector3(1.4, 1.1, 1.4), k, "plaster")
			_box(Vector3(1.6, 0.1, 1.6), k + Vector3(0, 1.1, 0), "lead")
			_drum_dome(k + Vector3(0, 1.2, 0), 0.55, 0.15)
			_arch_window(k + Vector3(0, 0.35, 0.71), Vector3.BACK, 0.2, 0.45)
			_arch_window(k + Vector3(0.71, 0.35, 0), Vector3.RIGHT, 0.2, 0.45)
			_cypress(Vector3(1.4, y, -1.3), 1.0)
			_top = y + tower_h + 1.0
		2:
			_court_walls(y, 0.55)
			# Divan-ı Hümayun: üç kubbeli uzun yapı (kuzey), yanında Adalet Kulesi.
			var divan := Vector3(-0.2, y, -0.9)
			_box(Vector3(2.4, 1.15, 1.2), divan, "stone")
			_box(Vector3(2.5, 0.1, 1.3), divan + Vector3(0, 1.15, 0), "lead")
			for x: float in [-0.75, 0.0, 0.75]:
				_drum_dome(divan + Vector3(x, 1.25, 0), 0.36, 0.1)
				_arch_window(divan + Vector3(x, 0.35, 0.61), Vector3.BACK, 0.16, 0.42)
			_justice_tower(Vector3(-1.45, y, -1.45), 3.4)
			_cypress(Vector3(1.4, y, 0.1), 1.1)
			_top = y + 4.6
		3:
			_court_walls(y, 0.65)
			var divan := Vector3(-0.15, y, -0.85)
			_box(Vector3(2.6, 1.3, 1.3), divan, "stone")
			_box(Vector3(2.7, 0.1, 1.4), divan + Vector3(0, 1.3, 0), "lead")
			_drum_dome(divan + Vector3(0, 1.4, 0), 0.55, 0.2)
			for x: float in [-0.95, 0.95]:
				_drum_dome(divan + Vector3(x, 1.4, 0), 0.32, 0.08)
			for x: float in [-0.9, -0.3, 0.3, 0.9]:
				_arch_window(divan + Vector3(x, 0.4, 0.66), Vector3.BACK, 0.15, 0.45)
			# Revak (Divan'ın önü).
			_box(Vector3(2.6, 0.08, 0.5), divan + Vector3(0, 1.0, 0.9), "lead")
			for k in 6:
				_cylinder(divan + Vector3(-1.2 + 0.48 * k, 0, 1.1), 0.06, 1.0, "stone", 6)
			# Saray mutfakları: bacalar dizisi (doğu kanadı).
			for z: float in [-1.5, -0.9, -0.3, 0.3]:
				var c := Vector3(1.55, y, z)
				_box(Vector3(0.5, 0.9, 0.55), c, "stone")
				_drum_dome(c + Vector3(0, 0.9, 0), 0.2, 0.05)
				_capped_chimney(c + Vector3(0, 1.1, 0), 0.4, 0.6, 0.16)
			_justice_tower(Vector3(-1.5, y, -1.5), 4.0)
			_cypress(Vector3(-1.45, y, 0.6), 1.2)
			_cypress(Vector3(0.9, y, 0.55), 1.0)
			_top = y + 5.3


## Adalet Kulesi: kare taş gövde, sekizgen pencereli köşk ve uzun sivri kurşun külah.
func _justice_tower(g: Vector3, h: float) -> void:
	_box(Vector3(0.6, h, 0.6), g, "stone")
	_cylinder(g + Vector3(0, h, 0), 0.36, 0.55, "plaster", 8)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		_box(Vector3(0.1, 0.25, 0.1), g + Vector3(cos(a) * 0.34, h + 0.15, sin(a) * 0.34), "glass")
	_cylinder(g + Vector3(0, h + 0.55, 0), 0.4, 0.06, "stone_dark", 8)
	_cone(g + Vector3(0, h + 0.61, 0), 0.38, 1.1, "lead", 8)
	_cylinder(g + Vector3(0, h + 1.7, 0), 0.02, 0.18, "gold", 4)


## Avlu duvarı: kapının iki yanından arsa kenarı boyunca.
func _court_walls(y: float, h: float) -> void:
	_wall_run(Vector3(-1.9, y, 1.45), Vector3(-0.5, y, 1.45), h)
	_wall_run(Vector3(1.1, y, 1.45), Vector3(1.9, y, 1.45), h)
	_wall_run(Vector3(-1.9, y, 1.45), Vector3(-1.9, y, -0.2), h)
	_wall_run(Vector3(1.9, y, 1.45), Vector3(1.9, y, 0.7), h)
