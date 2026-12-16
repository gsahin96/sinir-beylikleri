extends OttomanModel
## Aşhane (geçici low-poly model, 2026-12-16: Gemini çizimleri gelene kadar; her medeniyette aynı). Aşamalar:
## 1 sundurma altında ocak ve kazan, odun yığını; 2 bacası tüten mutfak, dışarıda kazan, tezgâh; 3 iki bacalı büyük
## mutfak, fırın, kazanlar, uzun sofra. Ocaklar kameranın gördüğü +x / +z tarafında.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_shed(Vector3(-0.6, y, -0.7), 1.6, 1.3, 1.0, false, 0.4)
			_hearth(Vector3(0.6, y, 0.6))
			_log_pile(Vector3(-0.9, y, 0.9), 0.9, 2)
			_top = y + 1.6
		2:
			var c := Vector3(-0.7, y, -0.9)
			_box(Vector3(2.0, 1.3, 1.5), c, "plaster")
			_roof(2.4, 1.9, 0.8, y + 1.3, Vector3(c.x, 0, c.z))
			_capped_chimney(Vector3(c.x - 0.5, y + 1.5, c.z - 0.3), 0.9, 0.8, 0.28)
			_arch(c + Vector3(0.3, 0, 0.75), 0.7, 0.95, Vector3.BACK)
			_hearth(Vector3(0.9, y, 0.7))
			_box(Vector3(0.9, 0.45, 0.4), Vector3(-0.6, y, 1.1), "timber")   # tezgâh
			_log_pile(Vector3(1.0, y, -0.8), 0.8, 2)
			_top = y + 2.3
		3:
			var c := Vector3(-0.8, y, -1.0)
			_box(Vector3(2.3, 1.6, 1.6), c, "stone")
			_roof(2.7, 2.0, 0.9, y + 1.6, Vector3(c.x, 0, c.z))
			for dx: float in [-0.7, 0.4]:
				_capped_chimney(Vector3(c.x + dx, y + 1.8, c.z - 0.3), 0.9, 0.8, 0.26)
			_arch(c + Vector3(0.3, 0, 0.8), 0.8, 1.1, Vector3.BACK)
			_kiln(Vector3(1.2, y, -0.7), 0.42)   # fırın
			_hearth(Vector3(1.1, y, 0.6))
			_hearth(Vector3(0.2, y, 1.3))
			_box(Vector3(1.3, 0.42, 0.45), Vector3(-0.8, y, 1.2), "timber")   # sofra
			_top = y + 2.9


## Ocak: taş halka, kor, üç ayak üstünde kazan.
func _hearth(g: Vector3) -> void:
	_cylinder(g, 0.32, 0.14, "stone_dark", 10)
	_cylinder(g + Vector3(0, 0.12, 0), 0.2, 0.04, "ember", 8)
	for k in 3:
		var a := TAU * k / 3.0
		_box(Vector3(0.04, 0.55, 0.04), g + Vector3(cos(a) * 0.25, 0, sin(a) * 0.25), "iron")
	_cylinder(g + Vector3(0, 0.3, 0), 0.22, 0.26, "iron", 10)
	_smoke(g + Vector3(0, 0.7, 0), 0.6)
