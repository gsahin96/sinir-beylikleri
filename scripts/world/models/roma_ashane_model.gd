extends RomanModel
## Culina (Roma Aşhanesi; 2026-12-16). Aşamalar: 1 kiremit sundurma altında tuğla fırın, ocakta kazan, amforalar;
## 2 sıvalı aşevi (thermopolium): sokağa bakan mermer tezgâh, içinde küpler, bacası tüter, fırın; 3 iki kanatlı büyük
## mutfak, sütunlu revak altında sofra ve sedirler, iki baca, fırın, kazanlar, servi.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_shed(Vector3(-0.6, y, -0.8), 1.6, 1.2, 1.0, false, 0.35)
			_kiln(Vector3(-0.6, y, -0.9), 0.4)
			_cauldron_hearth(Vector3(0.9, y, 0.6))
			_amphora(Vector3(-1.2, y, 0.9))
			_amphora(Vector3(-0.85, y, 1.1))
			_log_pile(Vector3(0.6, y, -1.3), 0.8, 2)
			_top = y + 1.5
		2:
			var c := Vector3(-0.6, y, -0.95)
			_house(c, 2.2, 1.5, 1.3, false, "plaster", 0.5)
			_box(Vector3(2.22, 0.14, 1.52), c + Vector3(0, 0.95, 0), "trim")   # kırmızı kuşak
			_chimney(Vector3(c.x - 0.6, y + 1.5, c.z - 0.3), 0.7, 0.26, "brick", 0.8)
			_arch(c + Vector3(-0.45, 0, 0.75), 0.6, 0.95, Vector3.BACK)
			_window(c + Vector3(1.11, 1.05, 0.0), Vector3.RIGHT, 0.22, 0.22)
			_counter(c + Vector3(0.45, 0, 1.05))
			_kiln(Vector3(1.15, y, 0.7), 0.36)
			_amphora(Vector3(-1.5, y, 1.4))
			_top = y + 2.3
		3:
			var c := Vector3(-0.7, y, -1.15)
			_house(c, 2.4, 1.3, 1.45, false, "plaster", 0.5)
			_box(Vector3(2.42, 0.14, 1.32), c + Vector3(0, 1.05, 0), "trim")
			var wing := Vector3(1.2, y, -0.65)
			_house(wing, 1.2, 2.3, 1.25, true, "plaster", 0.45)
			for dx: float in [-0.7, 0.4]:
				_chimney(Vector3(c.x + dx, y + 1.6, c.z - 0.3), 0.7, 0.26, "brick", 0.8)
			_arch(c + Vector3(-0.6, 0, 0.65), 0.6, 1.0, Vector3.BACK)
			_arch(wing + Vector3(0.6, 0, 0.5), 0.55, 0.9, Vector3.RIGHT)
			_window(wing + Vector3(0.61, 0.95, -0.5), Vector3.RIGHT, 0.2, 0.22)
			# Revak, sofra ve sedirler.
			_colonnade(Vector3(-1.75, y, 0.35), Vector3(0.35, y, 0.35), 4, 1.05, 0.06)
			_box(Vector3(2.4, 0.08, 0.95), Vector3(-0.7, y + 1.05, -0.1), "marble")
			_box(Vector3(1.4, 0.36, 0.42), Vector3(-0.75, y, 1.15), "timber")
			for sz: float in [0.72, 1.58]:
				_box(Vector3(1.3, 0.2, 0.18), Vector3(-0.75, y, sz), "timber")
			_kiln(Vector3(1.4, y, 1.35), 0.36)
			_cauldron_hearth(Vector3(0.55, y, 1.45))
			_amphora(Vector3(-1.7, y, 1.7))
			_cypress(Vector3(1.75, y, -1.75), 1.3)
			_top = y + 2.5


## Thermopolium tezgâhı (x boyunca): mermer kaplı tezgâh, üstünde gömülü küplerin ağızları.
func _counter(g: Vector3) -> void:
	_box(Vector3(1.2, 0.55, 0.36), g, "marble")
	_box(Vector3(1.26, 0.06, 0.42), g + Vector3(0, 0.55, 0), "stone_dark")
	for dx: float in [-0.35, 0.0, 0.35]:
		_cylinder(g + Vector3(dx, 0.58, 0), 0.09, 0.03, "amphora", 8)
