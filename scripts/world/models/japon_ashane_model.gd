extends "res://scripts/world/models/japan_model.gd"
## Daidokoro (Japon Aşhanesi; 2026-12-16). Aşamalar: 1 kiremit sundurma altında kil ocak (kamado), kazan, odun,
## kova; 2 sıvalı mutfak (beşik dam, dumanlık), noren'li kapı, dışarıda kamado ve tezgâh; 3 büyük mutfak evi (irimoya,
## dumanlık çatı), engawa, iki kamado, sake fıçıları, asılı fenerler, taş fener.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_jshed(Vector3(-0.6, y, -0.7), 1.6, 1.2, 1.0, false, 0.45)
			_kamado(Vector3(-0.6, y, -0.8))
			_cauldron_hearth(Vector3(0.9, y, 0.6))
			_log_pile(Vector3(-0.8, y, 0.9), 0.8, 2)
			_tub(Vector3(0.9, y, -0.9), 0.14, 0.22)
			_top = y + 1.6
		2:
			var c := Vector3(-0.6, y, -1.0)
			_box(Vector3(2.3, 0.1, 1.4), c, "stone")
			_walls(c + Vector3(0, 0.1, 0), 2.2, 1.3, 1.2, "plaster", [-0.5, 0.5], [0.0])
			_kirizuma(2.6, 1.75, 0.7, y + 1.3, Vector3(c.x, 0, c.z))
			_kirizuma(0.7, 0.6, 0.22, y + 1.95, Vector3(c.x - 0.4, 0, c.z))   # dumanlık
			_smoke(Vector3(c.x - 0.4, y + 2.25, c.z), 0.8)
			_jdoor(c + Vector3(0.35, 0.1, 0.65), 0.6, 0.95, Vector3.BACK)
			_noren(c + Vector3(0.35, 1.1, 0.65), Vector3.BACK, 0.6, 0.28)
			_window(c + Vector3(-0.55, 1.05, 0.65), Vector3.BACK, 0.28, 0.24)
			_window(c + Vector3(1.1, 1.05, 0.0), Vector3.RIGHT, 0.28, 0.24)
			_kamado(Vector3(1.0, y, 0.7))
			_box(Vector3(0.9, 0.45, 0.4), Vector3(-0.6, y, 1.05), "wood_light")   # tezgâh
			_tub(Vector3(-1.4, y, 1.4), 0.16, 0.26)
			_top = y + 2.3
		3:
			var c := Vector3(-0.55, y, -1.1)
			_box(Vector3(2.7, 0.15, 1.5), c, "stone")
			var g := c + Vector3(0, 0.15, 0)
			_walls(g, 2.5, 1.2, 1.35, "plaster", [-0.6, 0.0, 0.6], [0.0])
			_engawa(g, 2.5, 1.2, 0.12, 0.3)
			_shoji(g + Vector3(-0.55, 1.1, 0.6), Vector3.BACK, 0.5, 0.8)
			_jdoor(g + Vector3(0.5, 0.12, 0.6), 0.6, 1.0, Vector3.BACK)
			_noren(g + Vector3(0.5, 1.15, 0.6), Vector3.BACK, 0.6, 0.3)
			_window(g + Vector3(1.25, 1.1, 0.0), Vector3.RIGHT, 0.3, 0.26)
			_irimoya(3.0, 1.85, 0.85, g.y + 1.35, Vector3(c.x, 0, c.z))
			_kirizuma(0.8, 0.6, 0.22, g.y + 2.25, Vector3(c.x - 0.5, 0, c.z))   # dumanlık
			_smoke(Vector3(c.x - 0.5, g.y + 2.55, c.z), 0.9)
			_lantern(g + Vector3(0.0, 1.3, 0.85))
			_lantern(g + Vector3(1.0, 1.3, 0.85))
			_kamado(Vector3(1.4, y, 0.35))
			_kamado(Vector3(1.4, y, 1.15))
			for p: Vector3 in [Vector3(-1.45, y, 1.0), Vector3(-1.1, y, 1.2), Vector3(-1.45, y, 1.45)]:
				_tub(p, 0.16, 0.3)   # sake fıçıları
			_toro(Vector3(0.35, y, 1.6), 0.9)
			_top = y + 2.75


## Kamado: kil sıvalı ocak, önünde korlu ağız, üstünde kazan.
func _kamado(g: Vector3) -> void:
	_box(Vector3(0.6, 0.45, 0.45), g, "clay")
	_box(Vector3(0.18, 0.16, 0.04), g + Vector3(0, 0.08, 0.23), "ember")
	_cylinder(g + Vector3(0, 0.45, 0), 0.17, 0.16, "iron", 8)
	_smoke(g + Vector3(0, 0.75, 0), 0.5)
