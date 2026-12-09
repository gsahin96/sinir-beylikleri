extends OttomanModel
## Sığınak (çizim: art/gemini/bina_osm_siginak.jpg). Aşamalar: 1 çimenli küçük toprak höyük, eğik ahşap kapak, ahşap
## korkuluk, sandık; 2 büyük höyük, taş kenarlı inen merdiven ve ahşap kapı, tahta istinat çiti, tepede taş havalandırma,
## sandık ve fıçı; 3 taş kaplı sığınak: köşe payandaları, kemerli çift kanatlı kapı, döşeli ön avlu, tepede toprak,
## iki havalandırma bacası ve sancak, sandıklar, fıçılar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_mound(Vector3(-0.2, y, -0.3), 1.45, 0.75, "earth")
			_mound(Vector3(-0.3, y + 0.08, -0.4), 1.2, 0.72, "grass")
			var hatch := _part(_model, Vector3(0.75, 0.06, 0.7), Vector3(0.15, y + 0.28, 0.98), _material("plank"))
			hatch.rotation.x = -0.75
			for x: float in [-0.12, 0.12, 0.36]:
				var slat := _part(_model, Vector3(0.04, 0.03, 0.7), Vector3(x, y + 0.31, 0.98), _material("timber"))
				slat.rotation.x = -0.75
			_fence(Vector3(-1.15, y, 0.85), Vector3(-0.45, y, 1.1), 0.4)
			_fence(Vector3(0.75, y, 1.1), Vector3(1.25, y, 0.6), 0.4)
			_crates([Vector3(1.1, y, 1.35)], 0.3, "plank")
			_top = y + 1.2
		2:
			_mound(Vector3(-0.25, y, -0.35), 1.85, 1.05, "earth")
			_mound(Vector3(-0.4, y + 0.15, -0.5), 1.45, 1.0, "grass")
			# Taş kenarlı inen merdiven (+z) ve ahşap kapı.
			for sx: float in [-1.0, 1.0]:
				_box(Vector3(0.16, 0.55, 0.75), Vector3(0.15 + sx * 0.42, y, 1.42), "stone")
			_box(Vector3(0.7, 0.04, 0.75), Vector3(0.15, y, 1.42), "stone_dark")
			_box(Vector3(1.0, 1.0, 0.24), Vector3(0.15, y, 0.98), "stone")
			_door(Vector3(0.15, y, 1.1), 0.5, 0.8, Vector3.BACK)
			_box(Vector3(0.24, 0.5, 0.24), Vector3(-0.55, y + 0.95, -0.6), "stone")
			_box(Vector3(0.3, 0.06, 0.3), Vector3(-0.55, y + 1.45, -0.6), "stone_dark")
			# Tahta istinat çiti.
			_box(Vector3(0.06, 0.5, 1.6), Vector3(1.45, y, -0.2), "plank")
			_box(Vector3(1.1, 0.5, 0.06), Vector3(1.0, y, 0.62), "plank")
			_crates([Vector3(0.95, y, 1.45), Vector3(1.3, y, 1.55)], 0.3, "plank")
			_barrel(Vector3(1.4, y, 1.05))
			_top = y + 1.6
		3:
			_court(Vector2(1.8, 1.1), Vector3(0.15, y, 1.35))
			var c := Vector3(-0.1, y, -0.35)
			var w := 3.0
			var d := 2.6
			var h := 1.2
			_box(Vector3(w, h, d), c, "stone")
			_box(Vector3(w + 0.08, 0.1, d + 0.08), c + Vector3(0, h, 0), "stone_dark")
			_mound(Vector3(c.x, y + h, c.z), 1.25, 0.55, "earth")
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var p := c + Vector3(sx * w / 2.0, 0, sz * d / 2.0)
					_box(Vector3(0.36, h + 0.15, 0.36), p, "stone")
					_box(Vector3(0.42, 0.1, 0.42), p + Vector3(0, h + 0.15, 0), "stone_dark")
			# Kemerli çift kanatlı kapı (+z) ve taş kemer.
			_box(Vector3(1.2, 1.35, 0.2), c + Vector3(0.15, 0, d / 2.0), "stone")
			_stone_door(c + Vector3(0.15, 0, d / 2.0 + 0.1), 0.7, 1.05, Vector3.BACK)
			_box(Vector3(0.03, 0.85, 0.04), c + Vector3(0.15, 0, d / 2.0 + 0.13), "iron")
			_capped_chimney(Vector3(c.x - 0.6, y + h + 0.25, c.z - 0.3), 0.4, 0.0, 0.24)
			_capped_chimney(Vector3(c.x + 0.7, y + h + 0.2, c.z + 0.2), 0.35, 0.0, 0.24)
			_flag(Vector3(c.x, y + h + 0.5, c.z - 0.5), 1.0, Vector2(0.45, 0.32))
			_crates([Vector3(-1.0, y, 1.35), Vector3(-0.68, y, 1.35), Vector3(-0.84, y + 0.26, 1.35)], 0.32, "plank")
			_barrel(Vector3(1.15, y, 1.45))
			_barrel(Vector3(0.95, y, 1.15))
			_top = y + h + 1.4
