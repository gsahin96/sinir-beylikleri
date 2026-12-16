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
			_trough(Vector3(0.9, y, -1.05))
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
			_trough(Vector3(1.1, y, -1.25))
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


## Koyun: yün gövde, koyu baş ve bacaklar (`facing` +1 başı +x'e).
func _sheep(g: Vector3, facing: float = 1.0) -> void:
	_box(Vector3(0.36, 0.22, 0.24), g + Vector3(0, 0.14, 0), "plaster")
	for sx: float in [-0.11, 0.11]:
		for sz: float in [-0.07, 0.07]:
			_box(Vector3(0.04, 0.14, 0.04), g + Vector3(sx, 0, sz), "stone_dark")
	_box(Vector3(0.13, 0.12, 0.12), g + Vector3(facing * 0.22, 0.24, 0), "stone_dark")


## İnek: kahverengi gövde, beyaz alın, küçük boynuzlar.
func _cow(g: Vector3, facing: float = 1.0) -> void:
	_box(Vector3(0.7, 0.34, 0.3), g + Vector3(0, 0.32, 0), "horse")
	for sx: float in [-0.26, 0.26]:
		for sz: float in [-0.1, 0.1]:
			_box(Vector3(0.07, 0.32, 0.07), g + Vector3(sx, 0, sz), "horse")
	_box(Vector3(0.24, 0.2, 0.2), g + Vector3(facing * 0.43, 0.48, 0), "horse")
	_box(Vector3(0.02, 0.1, 0.12), g + Vector3(facing * 0.55, 0.52, 0), "plaster")
	for sz: float in [-0.09, 0.09]:
		_box(Vector3(0.03, 0.09, 0.03), g + Vector3(facing * 0.43, 0.68, sz), "plaster")
	_box(Vector3(0.04, 0.24, 0.04), g + Vector3(-facing * 0.36, 0.22, 0), "timber")   # kuyruk


## Su yalağı (x boyunca).
func _trough(g: Vector3) -> void:
	_box(Vector3(0.8, 0.22, 0.3), g, "timber")
	_box(Vector3(0.7, 0.03, 0.2), g + Vector3(0, 0.2, 0), "water")
