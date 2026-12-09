extends OttomanModel
## Ahır (çizim: art/gemini/bina_osm_ahir.jpg). Aşamalar: 1 kiremit çatılı açık ahşap ahır, tahta bölmeler, bir at,
## yerde saman, kısa çit; 2 taş temelli çatkılı ahır, kapı, yanında çitli padok, iki at, su yalakları, saman balyaları;
## 3 kemer kapılı uzun taş ahır, üstte korkuluklu açık samanlık, büyük padok, üç at, el arabası, yalak, sancak.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.35, y, -0.75)
			for sx: float in [-1.0, 0.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.1, 1.2, 0.1), c + Vector3(sx * 1.05, 0, sz * 0.65), "timber")
			_box(Vector3(2.2, 0.75, 0.05), c + Vector3(0, 0, -0.68), "plank")
			_box(Vector3(0.05, 0.75, 1.3), c + Vector3(-1.08, 0, 0), "plank")
			_box(Vector3(0.05, 0.75, 1.3), c + Vector3(0.0, 0, 0), "plank")
			_roof(2.55, 1.75, 0.7, y + 1.2, Vector3(c.x, 0, c.z))
			_horse(c + Vector3(0.5, 0, 0.0), 1.0)
			_hay_pile(c + Vector3(-0.55, 0, 0.35), 0.4)
			_box(Vector3(1.0, 0.04, 0.6), c + Vector3(-0.3, 0, 0.95), "hay")
			_fence(Vector3(1.05, y, -0.1), Vector3(1.05, y, 0.75))
			_fence(Vector3(-1.5, y, 0.1), Vector3(-1.5, y, 0.75))
			_top = y + 2.0
		2:
			var c := Vector3(-0.7, y, -1.0)
			var w := 2.4
			var d := 1.3
			_box(Vector3(w, 0.55, d), c, "stone")
			_box(Vector3(w, 0.8, d), c + Vector3(0, 0.55, 0), "plaster")
			_half_timber(c + Vector3(0, 0.55, 0), w, d, 0.8, [-0.6, 0.6], [])
			_door(c + Vector3(-0.15, 0, d / 2.0), 0.5, 1.05, Vector3.BACK)
			for x: float in [-0.75, 0.6]:
				_box(Vector3(0.3, 0.25, 0.04), c + Vector3(x, 0.85, d / 2.0 + 0.01), "coal")
			_roof(w + 0.5, d + 0.5, 0.75, y + 1.35, Vector3(c.x, 0, c.z))
			# Padok (+x), iki at, yalak, balyalar.
			_fence(Vector3(0.65, y, -0.55), Vector3(1.85, y, -0.55))
			_fence(Vector3(1.85, y, -0.55), Vector3(1.85, y, 1.4))
			_fence(Vector3(0.35, y, 1.4), Vector3(1.85, y, 1.4))
			_horse(Vector3(1.15, y, 0.85), -1.0)
			_horse(Vector3(1.3, y, 0.0), 1.0)
			_trough(Vector3(-0.9, y, 0.95), true)
			_trough(Vector3(0.9, y, -0.25), true)
			_box(Vector3(0.45, 0.28, 0.3), Vector3(-1.5, y, 0.5), "hay")
			_box(Vector3(0.45, 0.28, 0.3), Vector3(1.25, y, -0.85), "hay")
			_box(Vector3(0.45, 0.28, 0.3), Vector3(1.25, y + 0.28, -0.85), "hay")
			_top = y + 2.2
		3:
			var c := Vector3(-0.45, y, -1.05)
			var w := 3.0
			var d := 1.4
			_box(Vector3(w, 1.15, d), c, "stone")
			for x: float in [-0.8, 0.2, 1.1]:
				_stone_door(c + Vector3(x, 0, d / 2.0), 0.5, 0.95, Vector3.BACK)
			_box(Vector3(w + 0.1, 0.08, d + 0.1), c + Vector3(0, 1.15, 0), "timber")
			# Açık samanlık: direkler, korkuluk, saman.
			var loft := c + Vector3(0, 1.23, 0)
			for x: float in [-1.45, -0.5, 0.5, 1.45]:
				_box(Vector3(0.09, 0.7, 0.09), loft + Vector3(x, 0, d / 2.0 - 0.05), "timber")
			_box(Vector3(w - 0.1, 0.6, d - 0.4), loft + Vector3(0, 0, -0.15), "plaster")
			_railing(loft + Vector3(-1.45, 0, d / 2.0), loft + Vector3(1.45, 0, d / 2.0), 0.32)
			for x: float in [-1.0, 0.0, 1.0]:
				_box(Vector3(0.45, 0.25, 0.3), loft + Vector3(x, 0, 0.3), "hay")
			_roof(w + 0.5, d + 0.6, 0.8, loft.y + 0.7, Vector3(c.x, 0, c.z))
			# Büyük padok.
			_fence(Vector3(0.45, y, -0.25), Vector3(1.9, y, -0.25))
			_fence(Vector3(1.9, y, -0.25), Vector3(1.9, y, 1.9))
			_fence(Vector3(-0.6, y, 1.9), Vector3(1.9, y, 1.9))
			_fence(Vector3(-0.6, y, 0.55), Vector3(-0.6, y, 1.9))
			_horse(Vector3(1.3, y, 0.15), -1.0)
			_horse(Vector3(0.6, y, 0.95), 1.0)
			_horse(Vector3(1.2, y, 1.45), -1.0)
			_trough(Vector3(1.55, y, 0.75), false)
			_box(Vector3(0.45, 0.28, 0.3), Vector3(0.0, y, 0.45), "hay")
			_cart(Vector3(-1.4, y, 0.35), "hay")
			_cloth(Vector3(1.55, y + 1.5, -0.7), Vector2(0.28, 0.5), "flag", true)
			_box(Vector3(0.05, 1.9, 0.05), Vector3(1.4, y, -0.7), "timber")
			_box(Vector3(0.34, 0.04, 0.04), Vector3(1.55, y + 1.78, -0.7), "timber")
			_top = loft.y + 1.6


## Su yalağı: ahşap tekne içinde su. `along_x` ise x boyunca.
func _trough(g: Vector3, along_x: bool) -> void:
	var size := Vector3(0.6, 0.22, 0.26) if along_x else Vector3(0.26, 0.22, 0.6)
	_box(size, g, "timber")
	_box(size - Vector3(0.08, 0.04, 0.08), g + Vector3(0, 0.03, 0), "water")
