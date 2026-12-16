extends "res://scripts/world/models/japan_model.gd"
## Bokujō (Japon Ağılı; 2026-12-16, medeniyete göre hayvancılık binaları). Aşamalar: 1 bambu çitli ağıl, saman damlı
## sundurma, koyunlar, saman; 2 tahta duvarlı, saman beşik damlı ahır (sürgü kapı +z'de), çitli ağıl, yalak, koyunlar
## ve öküz; 3 sıvalı çiftlik evi-ahır (kiremit irimoya), yanında saman sundurması, geniş ağıl, pirinç balyaları, çam.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_bamboo_pen(y, 1.75)
			_jshed(Vector3(-1.0, y, -1.0), 1.3, 1.0, 0.95, false, 0.45, "thatch")
			_hay_pile(Vector3(-1.0, y, -1.0), 0.3)
			for p: Vector3 in [Vector3(0.3, y, 0.5), Vector3(-0.4, y, 0.9), Vector3(0.9, y, -0.2), Vector3(0.2, y, -0.6)]:
				_sheep(p, 1.0 if p.x < 0.5 else -1.0)
			_tub(Vector3(1.2, y, -1.2), 0.14, 0.22)
			_top = y + 1.5
		2:
			var c := Vector3(-0.6, y, -1.0)
			_box(Vector3(2.3, 0.1, 1.4), c, "stone")
			_walls(c + Vector3(0, 0.1, 0), 2.2, 1.3, 1.15, "wood", [-0.5, 0.5], [0.0])
			_kirizuma(2.6, 1.75, 0.75, y + 1.25, Vector3(c.x, 0, c.z), false, "thatch")
			_jdoor(c + Vector3(0.35, 0.1, 0.65), 0.6, 0.9, Vector3.BACK, "wood_dark")
			_window(c + Vector3(-0.55, 1.0, 0.65), Vector3.BACK, 0.28, 0.24)
			_window(c + Vector3(1.1, 1.0, 0.0), Vector3.RIGHT, 0.28, 0.24)
			_bamboo_pen(y, 1.8)
			_water_trough(Vector3(1.05, y, -1.0))
			for p: Vector3 in [Vector3(0.2, y, 0.45), Vector3(-0.6, y, 0.95), Vector3(0.8, y, 0.95), Vector3(-1.2, y, 0.35),
					Vector3(0.2, y, 1.35)]:
				_sheep(p, 1.0 if p.x < 0.5 else -1.0)
			_cow(Vector3(1.0, y, 0.2), -1.0)
			_top = y + 2.0
		3:
			var c := Vector3(-0.45, y, -1.1)
			_box(Vector3(2.9, 0.15, 1.5), c, "stone")
			var g := c + Vector3(0, 0.15, 0)
			_walls(g, 2.8, 1.4, 1.3, "plaster", [-0.7, 0.0, 0.7], [0.0])
			_jdoor(g + Vector3(-0.35, 0, 0.7), 0.6, 1.0, Vector3.BACK, "wood_dark")
			_jdoor(g + Vector3(0.75, 0, 0.7), 0.6, 1.0, Vector3.BACK, "wood_dark")
			_window(g + Vector3(1.4, 1.05, 0.0), Vector3.RIGHT, 0.3, 0.26)
			_irimoya(3.25, 1.9, 0.95, g.y + 1.3, Vector3(c.x, 0, c.z))
			_lantern(g + Vector3(0.2, 1.25, 0.8))
			_jshed(Vector3(1.5, y, -1.4), 0.7, 0.8, 0.95, true, 0.35, "thatch")
			_bales(Vector3(1.5, y, -1.4), 3, 0.12)
			_bamboo_pen(y, 1.85, 0.0, 0.35)
			_water_trough(Vector3(-1.1, y, 0.65))
			for p: Vector3 in [Vector3(-0.3, y, 0.75), Vector3(0.4, y, 1.2), Vector3(-0.6, y, 1.5),
					Vector3(0.95, y, 1.55), Vector3(1.4, y, 0.95)]:
				_sheep(p, 1.0 if p.x < 0.3 else -1.0)
			_cow(Vector3(0.6, y, 0.55), 1.0)
			_cow(Vector3(-1.15, y, 1.4), 1.0)
			_pine(Vector3(1.7, y, 0.35), 1.0)
			_top = y + 2.6


## Bambu çitli ağıl: arsayı çevreler (`front` önden başlar), önde (+z) ortada kapı aralığı.
func _bamboo_pen(y: float, e: float, back: float = 0.0, front_from: float = -1.0) -> void:
	var z0 := -e + back if front_from < 0.0 else front_from
	_bamboo_fence(Vector3(-e, y, z0), Vector3(-e, y, e), 0.45)
	_bamboo_fence(Vector3(e, y, z0), Vector3(e, y, e), 0.45)
	if front_from < 0.0:
		_bamboo_fence(Vector3(-e, y, z0), Vector3(e, y, z0), 0.45)
	_bamboo_fence(Vector3(-e, y, e), Vector3(-0.45, y, e), 0.45)
	_bamboo_fence(Vector3(0.45, y, e), Vector3(e, y, e), 0.45)
