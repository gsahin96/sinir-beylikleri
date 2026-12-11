extends RomanModel
## Templum (Roma'da Cami; geçici 3B model: Gemini'nin 3 aşamalı çizimi gelince 2B'ye geçer, GEMINI_PROMPTLARI §11).
## Aşamalar: 1 alçak kaide üstünde iki sütunlu küçük tapınakçık ve sunak; 2 merdivenli kaide üstünde önü dört sütunlu
## alınlıklı tapınak, sunak, servi; 3 dört yanı sütunlu büyük tapınak, geniş merdiven, heykeller ve serviler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(0, y, -0.3)
			_box(Vector3(1.4, 0.25, 1.7), c, "marble")
			_box(Vector3(1.1, 0.9, 1.0), c + Vector3(0, 0.25, -0.25), "marble")
			_gable(1.3, 1.6, 0.32, y + 1.15, Vector3(c.x, 0, c.z), true, "roof", "marble")
			for x: float in [-0.4, 0.4]:
				_column(c + Vector3(x, 0.25, 0.55), 0.9, 0.07)
			_door(c + Vector3(0, 0.25, 0.26), 0.3, 0.55, Vector3.BACK)
			_altar(Vector3(0, y, 1.3))
			_cypress(Vector3(-1.3, y, 1.1), 1.0)
			_top = y + 1.7
		2:
			_paving(Vector2(3.4, 3.4), Vector3(0, y, 0))
			var c := Vector3(0, y, -0.5)
			_box(Vector3(1.9, 0.35, 2.7), c, "marble")
			_box(Vector3(1.5, 1.2, 1.6), c + Vector3(0, 0.35, -0.45), "marble")
			_gable(1.8, 2.6, 0.45, y + 1.55, Vector3(c.x, 0, c.z), true, "roof", "marble")
			_colonnade(c + Vector3(-0.75, 0.35, 1.15), c + Vector3(0.75, 0.35, 1.15), 4, 1.2, 0.08)
			_door(c + Vector3(0, 0.35, 0.36), 0.4, 0.75, Vector3.BACK)
			_steps(Vector3(0, y, 0.95), 1.3, 3, 0.1, 0.16)
			_altar(Vector3(0, y, 1.5))
			_cypress(Vector3(-1.4, y, 1.3), 1.2)
			_cypress(Vector3(1.4, y, -1.4), 1.2)
			_top = y + 2.2
		3:
			_paving(Vector2(3.8, 3.8), Vector3(0, y, 0))
			var c := Vector3(0, y, -0.35)
			_box(Vector3(2.6, 0.45, 3.0), c, "marble")
			_box(Vector3(1.5, 1.4, 1.9), c + Vector3(0, 0.45, -0.1), "marble")
			_gable(2.5, 3.0, 0.55, y + 1.85, Vector3(c.x, 0, c.z), true, "roof", "marble")
			var top := 0.45
			_colonnade(c + Vector3(-1.1, top, 1.3), c + Vector3(1.1, top, 1.3), 6, 1.4, 0.08)
			_colonnade(c + Vector3(-1.1, top, -1.3), c + Vector3(1.1, top, -1.3), 6, 1.4, 0.08)
			_colonnade(c + Vector3(-1.1, top, -0.85), c + Vector3(-1.1, top, 0.85), 4, 1.4, 0.08)
			_colonnade(c + Vector3(1.1, top, -0.85), c + Vector3(1.1, top, 0.85), 4, 1.4, 0.08)
			_door(c + Vector3(0, top, 0.86), 0.45, 0.85, Vector3.BACK)
			_steps(Vector3(0, y, 1.25), 2.0, 4, 0.11, 0.16)
			_statue(Vector3(-1.35, y, 1.55), 0.9)
			_statue(Vector3(1.35, y, 1.55), 0.9)
			_cypress(Vector3(-1.6, y, -1.6), 1.3)
			_cypress(Vector3(1.6, y, -1.6), 1.3)
			_top = y + 2.6


## Sunak: kaide üstünde taş blok, üstünde kor.
func _altar(g: Vector3) -> void:
	_box(Vector3(0.5, 0.12, 0.4), g, "marble")
	_box(Vector3(0.36, 0.32, 0.28), g + Vector3(0, 0.12, 0), "marble")
	_box(Vector3(0.22, 0.05, 0.16), g + Vector3(0, 0.44, 0), "ember")
