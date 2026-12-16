extends OttomanModel
## Tabakhane (geçici low-poly model, 2026-12-16: Gemini çizimleri gelene kadar; her medeniyette aynı). Aşamalar:
## 1 açık sundurma, gerili deriler, iki tabaklama küpü; 2 sıvalı atölye, deri kurutma çerçeveleri, küpler;
## 3 taş atölye ve avlu, sıra sıra çerçeveler, küpler, deri balyaları. Deriler kameranın gördüğü +x / +z tarafında.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_shed(Vector3(-0.8, y, -0.8), 1.8, 1.4, 1.1, false, 0.4)
			_hide_frame(Vector3(0.7, y, 0.6))
			_vat(Vector3(-0.9, y, 0.9))
			_vat(Vector3(0.2, y, 1.25))
			_top = y + 1.7
		2:
			var c := Vector3(-0.7, y, -0.9)
			_box(Vector3(2.0, 1.3, 1.5), c, "plaster")
			_timber_frame(2.0, 1.5, y, 1.3, Vector3(c.x, 0, c.z))
			_roof(2.4, 1.9, 0.8, y + 1.3, Vector3(c.x, 0, c.z))
			_arch(c + Vector3(0.3, 0, 0.75), 0.7, 0.95, Vector3.BACK)
			_hide_frame(Vector3(1.1, y, 0.2))
			_hide_frame(Vector3(1.1, y, 1.1))
			_vat(Vector3(-0.9, y, 1.0))
			_vat(Vector3(0.0, y, 1.3))
			_top = y + 2.2
		3:
			var c := Vector3(-0.8, y, -1.0)
			_box(Vector3(2.2, 1.6, 1.6), c, "stone")
			_roof(2.6, 2.0, 0.9, y + 1.6, Vector3(c.x, 0, c.z))
			_capped_chimney(Vector3(c.x - 0.6, y + 1.8, c.z - 0.3), 0.8, 0.8, 0.26)
			_arch(c + Vector3(0.3, 0, 0.8), 0.8, 1.1, Vector3.BACK)
			_window(c + Vector3(1.1, 0.95, 0.0), Vector3.RIGHT)
			for p: Vector3 in [Vector3(1.2, y, -0.5), Vector3(1.2, y, 0.4), Vector3(1.2, y, 1.3)]:
				_hide_frame(p)
			for p: Vector3 in [Vector3(-1.2, y, 1.0), Vector3(-0.4, y, 1.4), Vector3(0.35, y, 1.0)]:
				_vat(p)
			_crates([Vector3(-1.5, y, 0.2)], 0.35, "horse")
			_top = y + 2.8
