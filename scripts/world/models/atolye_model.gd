extends OttomanModel
## Kuşatma Atölyesi (geçici low-poly model, Görkem'in kararı 2026-12-14: Gemini çizimleri gelene kadar; istemler
## docs/GEMINI_PROMPTLARI.md §20). Aşamalar: 1 açık ahşap sundurma, kütük yığını, yarım kalmış koçbaşı;
## 2 kiremit çatılı taş atölye, ocak bacası, çatılı koçbaşı, tahta istifi, yedek tekerlek; 3 iki atölyeli avlu,
## sancak, koçbaşı ve kollu mancınık. Makineler kameranın gördüğü +x / +z tarafında.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_shed(Vector3(-0.7, y, -0.8), 2.0, 1.5, 1.2, false, 0.45)
			_log_pile(Vector3(-0.8, y, -0.75), 1.4, 2)
			_ram(Vector3(0.55, y, 0.85), false)
			_planks(Vector3(1.3, y, -0.6), 0.8, 3)
			_box(Vector3(0.5, 0.45, 0.3), Vector3(-1.35, y, 0.65), "timber")   # tezgâh
			_top = y + 1.8
		2:
			var c := Vector3(-0.6, y, -0.85)
			var w := 2.2
			var d := 1.7
			var h := 1.4
			_box(Vector3(w, h, d), c, "stone")
			_roof(w + 0.4, d + 0.4, 0.85, y + h, Vector3(c.x, 0, c.z))
			_capped_chimney(Vector3(c.x - 0.6, y + h + 0.2, c.z - 0.35), 0.8, 0.8, 0.28)
			_arch(c + Vector3(0.25, 0, d / 2.0), 0.9, 1.05, Vector3.BACK)
			_window(c + Vector3(w / 2.0, 0.9, 0.0), Vector3.RIGHT)
			_ram(Vector3(0.65, y, 0.95), true)
			_wheel(Vector3(1.55, y, -0.35), Vector3.RIGHT, 0.26)
			_planks(Vector3(-1.2, y, 0.95), 0.9, 4)
			_anvil(Vector3(1.4, y, -1.25))
			_top = y + h + 1.3
		3:
			var e := 1.85
			# Arkada iki atölye (L biçimi).
			var c := Vector3(-0.75, y, -1.0)
			_box(Vector3(2.1, 1.6, 1.5), c, "stone")
			_roof(2.5, 1.9, 0.9, y + 1.6, Vector3(c.x, 0, c.z))
			_capped_chimney(Vector3(c.x - 0.6, y + 1.8, c.z - 0.3), 0.9, 0.9, 0.28)
			_arch(c + Vector3(0.3, 0, 0.75), 0.9, 1.15, Vector3.BACK)
			var c2 := Vector3(-1.25, y, 0.45)
			_box(Vector3(1.1, 1.2, 1.3), c2, "stone")
			_roof(1.45, 1.6, 0.6, y + 1.2, Vector3(c2.x, 0, c2.z))
			_arch(c2 + Vector3(0.55, 0, 0.1), 0.6, 0.85, Vector3.RIGHT)
			# Avlu duvarı (önde alçak, kapı +x).
			_wall_run(Vector3(-e, y, e), Vector3(e, y, e), 0.45)
			_wall_run(Vector3(e, y, -e), Vector3(e, y, -0.3), 0.45)
			_wall_run(Vector3(e, y, 0.6), Vector3(e, y, e), 0.45)
			_flag(Vector3(e - 0.1, y + 0.45, e - 0.1), 1.3, Vector2(0.55, 0.36))
			_catapult(Vector3(0.9, y, 0.0))
			_ram(Vector3(0.45, y, 1.15), true)
			_log_pile(Vector3(-1.2, y, 1.45), 0.9, 2)
			_top = y + 2.8
