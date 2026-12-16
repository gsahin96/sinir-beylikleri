extends RomanModel
## Ballistarium (Roma Kuşatma Atölyesi; 2026-12-16, medeniyete göre). Aşamalar: 1 keten tenteli tezgâh, kütükler,
## yarım koçbaşı; 2 sıvalı atölye (beşik çatı), çatılı koçbaşı, tahta istifi, sancak; 3 taş avlulu iki atölye,
## kızıl kuşaklı ana yapı, mancınık (onager), koçbaşı, kalkanlar, sancak.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_tent(Vector3(-0.7, y, -0.9), 2.0, 1.3, 1.1)
			_log_pile(Vector3(-0.8, y, -0.9), 1.4, 2)
			_ram(Vector3(0.55, y, 0.85), false)
			_planks(Vector3(1.3, y, -0.6), 0.8, 3)
			_amphora(Vector3(-1.4, y, 0.8))
			_top = y + 1.6
		2:
			var c := Vector3(-0.6, y, -0.9)
			_house(c, 2.3, 1.6, 1.4, false, "plaster", 0.55)
			_box(Vector3(2.32, 0.12, 1.62), c + Vector3(0, 1.05, 0), "trim")
			_arch(c + Vector3(0.25, 0, 0.8), 0.85, 1.05, Vector3.BACK, "door")
			_window(c + Vector3(1.16, 1.0, 0.0), Vector3.RIGHT, 0.22, 0.22)
			_ram(Vector3(0.65, y, 0.95), true)
			_wheel(Vector3(1.55, y, -0.35), Vector3.RIGHT, 0.26)
			_planks(Vector3(-1.2, y, 0.95), 0.9, 4)
			_banner(Vector3(-1.65, y, 1.55), 1.1)
			_top = y + 2.2
		3:
			var e := 1.85
			var c := Vector3(-0.75, y, -1.05)
			_box(Vector3(2.3, 0.2, 1.6), c, "stone")
			_house(c + Vector3(0, 0.2, 0), 2.2, 1.5, 1.5, false, "plaster", 0.55)
			_box(Vector3(2.22, 0.12, 1.52), c + Vector3(0, 1.3, 0), "trim")
			_arch(c + Vector3(0.3, 0.2, 0.76), 0.85, 1.1, Vector3.BACK, "door")
			_scutum(c + Vector3(-0.55, 1.15, 0.76), Vector3.BACK)
			var c2 := Vector3(-1.3, y, 0.5)
			_house(c2, 1.0, 1.2, 1.15, true, "plaster", 0.4)
			_arch(c2 + Vector3(0.5, 0, 0.1), 0.55, 0.85, Vector3.RIGHT, "door")
			# Avlu duvarı: alçak taş, kızıl kuşak, kapı +x.
			for seg: Array in [[Vector3(-e, y, e), Vector3(e, y, e)], [Vector3(e, y, -e), Vector3(e, y, -0.3)],
					[Vector3(e, y, 0.6), Vector3(e, y, e)]]:
				var a: Vector3 = seg[0]
				var b: Vector3 = seg[1]
				var size := Vector3(absf(b.x - a.x) + 0.18, 0.45, absf(b.z - a.z) + 0.18)
				_box(size, (a + b) / 2.0, "stone")
				_box(size + Vector3(0.02, -0.39, 0.02), (a + b) / 2.0 + Vector3(0, 0.45, 0), "trim")
			_catapult(Vector3(0.9, y, 0.0))
			_ram(Vector3(0.45, y, 1.15), true)
			_banner(Vector3(e - 0.15, y + 0.45, e - 0.15), 1.2)
			_top = y + 2.6
