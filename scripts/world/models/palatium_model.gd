extends RomanModel
## Palatium (Roma'da Saray; geçici 3B model: Gemini çizimi gelince 2B, GEMINI_PROMPTLARI §12). Aşamalar: 1 sütunlu
## girişli villa ve peristil avlu; 2 iki katlı saray, alınlıklı taht salonu, revaklı avlu, heykel; 3 büyük saray:
## yüksek kaide üstünde taht salonu, iki katlı kanatlar, sütunlu peristil, havuz, heykeller ve sancaklar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_paving(Vector2(3.4, 3.4), Vector3(0, y, 0))
			_house(Vector3(-0.4, y, -0.6), 2.2, 1.6, 1.0, false, "plaster", 0.4)
			_portico(Vector3(-0.4, y, 0.55), 1.4, 0.5, 0.85, 4, 0.3, 0.06)
			_door(Vector3(-0.4, y, 0.21), 0.36, 0.62, Vector3.BACK)
			_box(Vector3(0.9, 0.05, 0.7), Vector3(1.2, y, 0.9), "water")
			_cypress(Vector3(1.45, y, -1.3), 1.1)
			_statue(Vector3(1.2, y, 1.6), 0.8)
			_top = y + 1.7
		2:
			_paving(Vector2(3.6, 3.6), Vector3(0, y, 0))
			_house(Vector3(-0.2, y, -0.9), 2.8, 1.4, 1.6, false, "plaster", 0.45)
			_box(Vector3(1.3, 0.25, 1.0), Vector3(-0.2, y, 0.3), "marble")
			_box(Vector3(1.1, 1.3, 0.8), Vector3(-0.2, y + 0.25, 0.2), "marble")
			_gable(1.3, 1.0, 0.35, y + 1.55, Vector3(-0.2, 0, 0.2), true, "roof", "marble")
			_colonnade(Vector3(-0.7, y + 0.25, 0.75), Vector3(0.3, y + 0.25, 0.75), 4, 1.3, 0.07)
			_steps(Vector3(-0.2, y, 0.95), 1.0, 2, 0.12, 0.16)
			_colonnade(Vector3(1.45, y, -0.6), Vector3(1.45, y, 1.4), 4, 1.0, 0.07)
			_box(Vector3(0.32, 0.12, 2.3), Vector3(1.45, y + 1.0, 0.4), "marble")   # revak kirişi
			_box(Vector3(0.5, 0.06, 2.4), Vector3(1.45, y + 1.12, 0.4), "roof")
			_statue(Vector3(-1.5, y, 1.5), 0.9)
			_banner(Vector3(1.0, y, 1.6), 1.2)
			_top = y + 2.4
		3:
			_paving(Vector2(3.8, 3.8), Vector3(0, y, 0))
			# İki katlı kanatlar (kuzey ve batı).
			_house(Vector3(0.2, y, -1.35), 3.2, 1.0, 1.9, false, "plaster", 0.45)
			_house(Vector3(-1.4, y, 0.2), 0.9, 2.2, 1.6, true, "plaster", 0.4)
			# Kaide üstünde taht salonu.
			var hall := Vector3(0.35, y, 0.0)
			_box(Vector3(1.6, 0.4, 1.9), hall, "marble")
			_box(Vector3(1.3, 1.5, 1.2), hall + Vector3(0, 0.4, -0.2), "marble")
			_gable(1.5, 1.8, 0.45, y + 1.9, Vector3(hall.x, 0, hall.z), true, "roof", "marble")
			_colonnade(hall + Vector3(-0.6, 0.4, 0.8), hall + Vector3(0.6, 0.4, 0.8), 4, 1.5, 0.08)
			_door(hall + Vector3(0, 0.4, 0.41), 0.42, 0.8, Vector3.BACK)
			_steps(Vector3(0.35, y, 1.05), 1.4, 3, 0.13, 0.16)
			_box(Vector3(0.8, 0.05, 0.6), Vector3(-0.6, y, 1.4), "water")
			_statue(Vector3(1.55, y, 1.55), 0.95)
			_statue(Vector3(-1.55, y, 1.55), 0.95)
			_banner(Vector3(1.6, y, 0.4), 1.4)
			_cypress(Vector3(1.65, y, -0.5), 1.3)
			_top = y + 2.8
