extends OttomanModel
## Tahıl Ambarı (çizim: art/gemini/bina_osm_ambar.jpg). Aşamalar: 1 dört direk üstünde taş tablalı küçük serender,
## merdiven, çuvallar; 2 uzun direkler üstünde korkuluklu balkonlu büyük serender, merdiven, altında çuvallar; 3 kırma
## çatılı iki katlı taş ambar + yanında serender, taş döşeli avlu, çuvallı el arabası, fıçı ve sandıklar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_serender(Vector3(-0.2, y, -0.3), 1.6, 1.5, 0.85, 1.05)
			_ladder(Vector3(1.3, y, 0.15), 0.95, 0.5)
			_sacks(Vector3(1.2, y, 1.0), 3)
			_top = y + 2.9
		2:
			_serender(Vector3(-0.35, y, -0.35), 2.3, 2.0, 1.05, 1.2)
			# Önde (+x) korkuluklu balkon.
			var deck_y := y + 1.05
			_box(Vector3(0.6, 0.08, 2.0), Vector3(1.1, deck_y, -0.35), "plank")
			for z: float in [-1.25, 0.55]:
				_box(Vector3(0.1, 1.05, 0.1), Vector3(1.35, y, z), "timber")
			_railing(Vector3(1.38, deck_y + 0.08, -1.3), Vector3(1.38, deck_y + 0.08, 0.6))
			_ladder(Vector3(1.85, y, -0.1), 1.1, 0.45)
			_sacks(Vector3(-0.35, y, 0.95), 4)
			_sacks(Vector3(0.45, y, 0.95), 3)
			_top = y + 3.3
		3:
			_court(Vector2(3.8, 3.8), Vector3(0, y, 0))
			var c := Vector3(-0.85, y, -0.75)
			var w := 1.9
			var d := 2.0
			var h := 2.3
			_box(Vector3(w, h, d), c, "stone")
			_box(Vector3(w + 0.05, 0.08, d + 0.05), c + Vector3(0, 1.25, 0), "stone_dark")
			_stone_door(c + Vector3(0.2, 0, d / 2.0), 0.55, 1.0, Vector3.BACK)
			for x: float in [-0.5, 0.45]:
				_box(Vector3(0.12, 0.22, 0.04), c + Vector3(x, 1.65, d / 2.0 + 0.01), "glass")
			_box(Vector3(0.04, 0.22, 0.12), c + Vector3(w / 2.0 + 0.01, 1.65, -0.4), "glass")
			_roof(w + 0.5, d + 0.5, 0.95, y + h, Vector3(c.x, 0, c.z))
			_capped_chimney(Vector3(c.x - 0.45, y + h + 0.3, c.z - 0.4), 0.75, 0.6)
			_serender(Vector3(0.85, y, -0.35), 1.5, 1.5, 0.95, 1.05)
			_ladder(Vector3(0.0, y, 0.6), 0.95, -0.5)
			_cart(Vector3(0.95, y, 1.3), "sack")
			_barrel(Vector3(-1.5, y, 0.75))
			_barrel(Vector3(-1.2, y, 0.95))
			_sacks(Vector3(-0.55, y, 0.9), 2)
			_crates([Vector3(1.55, y, 0.4), Vector3(1.55, y, 0.75)], 0.3, "plank")
			_top = y + h + 1.2


## Serender: dört (ve ara) ahşap direk, tepelerinde yassı yuvarlak taş tablalar (fareler çıkamasın), tahta döşeme,
## çatkılı tahta gövde, +x yüzünde kapı, geniş saçaklı kırma çatı. `c` taban ortası.
func _serender(c: Vector3, w: float, d: float, post_h: float, body_h: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := c + Vector3(sx * (w / 2.0 - 0.15), 0, sz * (d / 2.0 - 0.15))
			_box(Vector3(0.14, post_h - 0.06, 0.14), p, "timber")
			_cylinder(p + Vector3(0, post_h - 0.08, 0), 0.17, 0.08, "stone", 8)
	var floor := c + Vector3(0, post_h, 0)
	_box(Vector3(w, 0.1, d), floor, "timber")
	var body := floor + Vector3(0, 0.1, 0)
	_box(Vector3(w - 0.1, body_h, d - 0.1), body, "plank")
	_half_timber(body, w - 0.1, d - 0.1, body_h, [-w / 4.0, w / 4.0], [-d / 4.0])
	_door(body + Vector3((w - 0.1) / 2.0, 0, 0.1), 0.45, body_h * 0.75, Vector3.RIGHT)
	_roof(w + 0.55, d + 0.55, 0.75, body.y + body_h, Vector3(c.x, 0, c.z))
