extends OttomanModel
## Ağıl (geçici low-poly model, 2026-12-16: Gemini çizimleri gelene kadar; her medeniyette aynı). Aşamalar:
## 1 çitle çevrili açık ağıl, saman yığını, birkaç koyun; 2 ahşap barınaklı ağıl, yalak, koyunlar ve bir inek;
## 3 kiremit çatılı taş ahır-ağıl, geniş çit, yalak, saman, koyun sürüsü ve inekler. Hayvanlar kameranın gördüğü
## +x / +z tarafında.


func _build_stage(stage: int, y: float) -> void:
	var e := 1.75
	match stage:
		1:
			_pen(y, e, 0.4)
			_hay_pile(Vector3(-1.2, y, -1.15), 0.4)
			_sheep(Vector3(0.3, y, 0.5), 1.0)
			_sheep(Vector3(-0.4, y, 0.9), -1.0)
			_sheep(Vector3(0.9, y, -0.2), 1.0)
			_sheep(Vector3(-0.2, y, -0.4), 1.0)
			_top = y + 1.0
		2:
			_shed(Vector3(-0.95, y, -1.0), 1.6, 1.2, 1.0, false, 0.4)
			_pen(y, e, 0.45)
			_water_trough(Vector3(0.9, y, -1.05))
			_hay_pile(Vector3(-1.35, y, 0.35), 0.35)
			for p: Vector3 in [Vector3(0.2, y, 0.4), Vector3(-0.5, y, 0.95), Vector3(0.85, y, 0.9), Vector3(0.95, y, 0.05),
					Vector3(-0.1, y, 1.3)]:
				_sheep(p, 1.0 if p.x < 0.6 else -1.0)
			_cow(Vector3(0.2, y, -0.45), 1.0)
			_top = y + 1.7
		3:
			var c := Vector3(-0.85, y, -1.05)
			_box(Vector3(1.9, 1.2, 1.4), c, "stone")
			_roof(2.3, 1.8, 0.7, y + 1.2, Vector3(c.x, 0, c.z))
			_arch(c + Vector3(0.3, 0, 0.7), 0.7, 0.9, Vector3.BACK)
			_window(c + Vector3(0.95, 0.75, 0.0), Vector3.RIGHT)
			_pen(y, e + 0.1, 0.5)
			_water_trough(Vector3(1.1, y, -1.25))
			_hay_pile(Vector3(-1.45, y, 0.45), 0.4)
			_hay_pile(Vector3(-1.5, y, 1.1), 0.3)
			for p: Vector3 in [Vector3(0.1, y, 0.35), Vector3(-0.55, y, 0.9), Vector3(0.7, y, 0.85), Vector3(1.2, y, 0.3),
					Vector3(-0.05, y, 1.35), Vector3(0.6, y, 1.45), Vector3(1.35, y, 1.2)]:
				_sheep(p, 1.0 if p.x < 0.6 else -1.0)
			_cow(Vector3(0.45, y, -0.4), 1.0)
			_cow(Vector3(1.25, y, -0.55), -1.0)
			_top = y + 2.2


## Arsayı çevreleyen çit; önde (+x) kapı aralığı.
func _pen(y: float, e: float, h: float) -> void:
	_fence(Vector3(-e, y, e), Vector3(e, y, e), h)
	_fence(Vector3(-e, y, -e), Vector3(-e, y, e), h)
	_fence(Vector3(-e, y, -e), Vector3(e, y, -e), h)
	_fence(Vector3(e, y, -e), Vector3(e, y, -0.35), h)
	_fence(Vector3(e, y, 0.45), Vector3(e, y, e), h)
