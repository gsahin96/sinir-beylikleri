extends RomanModel
## Ovile (Roma Ağılı; 2026-12-16, medeniyete göre hayvancılık binaları). Aşamalar: 1 kuru taş duvarlı ağıl, kiremit
## damlı sundurma, koyunlar, saman, amfora; 2 sıvalı ahır (beşik çatı), taş duvarlı ağıl, yalak, koyunlar ve öküz;
## 3 villa rustica çiftliği: iki kanatlı ahır ve samanlık, kanatlar arasında sütunlu revak, geniş ağıl, servi.
## Kapılar +z yüzünde (köyde bina sokağa döner; arka yüzler BuildingModel'de süslenir).


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_dry_wall_pen(y, 1.75, 0.38)
			_shed(Vector3(-0.9, y, -1.0), 1.6, 1.1, 0.95, false, 0.35)
			_hay_pile(Vector3(-0.9, y, -1.0), 0.35)
			for p: Vector3 in [Vector3(0.3, y, 0.45), Vector3(-0.5, y, 0.8), Vector3(0.9, y, -0.25), Vector3(0.1, y, 1.2)]:
				_sheep(p, 1.0 if p.x < 0.5 else -1.0)
			_amphora(Vector3(1.3, y, -1.3))
			_top = y + 1.45
		2:
			var c := Vector3(-0.6, y, -1.0)
			_house(c, 2.3, 1.4, 1.15, false, "plaster", 0.5)
			_box(Vector3(2.32, 0.22, 1.42), c, "stone")   # taş etek
			_arch(c + Vector3(0.35, 0, 0.7), 0.6, 0.85, Vector3.BACK)
			_window(c + Vector3(-0.55, 0.95, 0.71), Vector3.BACK, 0.22, 0.22)
			_window(c + Vector3(1.15, 0.95, 0.0), Vector3.RIGHT, 0.22, 0.22)
			_dry_wall_pen(y, 1.8, 0.42)
			_water_trough(Vector3(1.05, y, -0.95))
			for p: Vector3 in [Vector3(0.2, y, 0.45), Vector3(-0.6, y, 0.95), Vector3(0.8, y, 0.95), Vector3(-1.2, y, 0.35),
					Vector3(0.2, y, 1.35)]:
				_sheep(p, 1.0 if p.x < 0.5 else -1.0)
			_cow(Vector3(1.0, y, 0.2), -1.0)
			_amphora(Vector3(-1.45, y, 1.4))
			_top = y + 1.75
		3:
			_paving(Vector2(3.8, 1.2), Vector3(0, y, -0.9))
			var left := Vector3(-1.2, y, -1.05)
			_house(left, 1.4, 1.6, 1.3, true, "plaster", 0.45)
			_box(Vector3(1.42, 0.25, 1.62), left, "stone")
			_arch(left + Vector3(0, 0, 0.8), 0.6, 0.95, Vector3.BACK)
			_window(left + Vector3(0.71, 1.05, -0.3), Vector3.RIGHT, 0.2, 0.22)
			var right := Vector3(1.15, y, -1.15)
			_house(right, 1.5, 1.4, 1.5, true, "plaster", 0.45)
			_box(Vector3(1.52, 0.25, 1.42), right, "stone")
			_box(Vector3(0.6, 0.5, 0.06), right + Vector3(0, 0.85, 0.71), "door")   # samanlık kapağı
			_arch(right + Vector3(0, 0, 0.7), 0.55, 0.75, Vector3.BACK)
			_window(right + Vector3(0.76, 1.1, 0.0), Vector3.RIGHT, 0.2, 0.22)
			# Kanatlar arasında revak: sütunlar ve kiremit sundurma.
			_colonnade(Vector3(-0.35, y, -0.45), Vector3(0.3, y, -0.45), 2, 1.05, 0.06)
			_box(Vector3(0.9, 0.08, 0.9), Vector3(-0.02, y + 1.05, -0.85), "marble")
			_gable(1.0, 1.0, 0.3, y + 1.13, Vector3(-0.02, 0, -0.85), false, "roof", "plaster")
			_dry_wall_pen(y, 1.85, 0.45, -0.1)
			_water_trough(Vector3(-1.0, y, 0.15))
			_hay_pile(Vector3(1.45, y, 0.15), 0.3)
			for p: Vector3 in [Vector3(-0.3, y, 0.5), Vector3(-1.2, y, 0.95), Vector3(0.4, y, 0.95), Vector3(-0.5, y, 1.4),
					Vector3(0.95, y, 1.45), Vector3(1.4, y, 0.9)]:
				_sheep(p, 1.0 if p.x < 0.3 else -1.0)
			_cow(Vector3(0.45, y, 0.3), 1.0)
			_cow(Vector3(-1.2, y, 1.45), 1.0)
			_cypress(Vector3(1.75, y, -1.75), 1.5)
			_top = y + 2.05


## Kuru taş duvarlı ağıl: arsayı çevreler, önde (+z) ortada kapı aralığı. `back` arka duvarın z'si (−e'den kaydırma).
func _dry_wall_pen(y: float, e: float, h: float, back: float = 0.0) -> void:
	var t := 0.16
	_box(Vector3(2.0 * e, h, t), Vector3(0, y, -e + back), "stone")
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(t, h, 2.0 * e - back), Vector3(sx * e, y, back / 2.0), "stone")
		_box(Vector3(e - 0.45, h, t), Vector3(sx * (e + 0.45) / 2.0, y, e), "stone")
		_box(Vector3(0.24, h + 0.12, 0.24), Vector3(sx * 0.45, y, e), "stone_dark")   # kapı ayakları
