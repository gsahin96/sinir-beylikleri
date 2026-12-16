extends "res://scripts/world/models/viking_model.gd"
## Hof (İbadethane; çizim assets/buildings/viking/cami_*.png; köyün baskın yapılarından). Aşamalar: 1 çimenli arsada
## örgü çitle çevrili kutsal alan: taş sekide saman damlı dört direkli gölgelik altında oyma tanrı direği, run taşı;
## 2 taş temelli padavra damlı tapınak evi, basamaklar, taş sunak, run taşı, patika; 3 kat kat damlı ahşap tapınak
## (stave): çevre damı, iki kat yükselen dam, ejder başları, tepede kuleli sivri külah, çit.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_lawn(y)
			var c := Vector3(-0.2, y, -0.3)
			_box(Vector3(1.5, 0.2, 1.5), c, "stone")
			_box(Vector3(1.2, 0.12, 1.2), c + Vector3(0, 0.2, 0), "stone_dark")
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.12, 1.55, 0.12), c + Vector3(sx * 0.62, 0.2, sz * 0.62), "wood_dark")
			var top := _v_roof(1.4, 1.4, 0.8, y + 1.75, Vector3(c.x, 0, c.z), true, "thatch")
			# Oyma tanrı direği.
			_box(Vector3(0.24, 1.15, 0.24), c + Vector3(0, 0.32, 0), "wood")
			_box(Vector3(0.28, 0.26, 0.28), c + Vector3(0, 1.35, 0), "wood_dark")
			_box(Vector3(0.2, 0.05, 0.05), c + Vector3(0, 1.4, 0.14), "gold")
			_steps(Vector3(c.x, y, c.z + 1.0), 0.6, 2, 0.1, 0.13, Vector3.BACK, "stone")
			var ring := 12
			for i in ring:
				var a0 := TAU * i / ring
				var a1 := TAU * (i + 1) / ring
				if i == 3:
					continue   # giriş aralığı (+z önü)
				var r := 1.75
				_wattle(Vector3(cos(a0) * r, y, sin(a0) * r), Vector3(cos(a1) * r, y, sin(a1) * r), 0.36)
			_rune_stone(Vector3(1.05, y, 0.9), 0.6, Vector3.BACK)
			_torch(Vector3(0.75, y, 0.55), 0.85)
			_torch(Vector3(-0.35, y, 1.1), 0.85)
			_top = top
		2:
			_lawn(y)
			var c := Vector3(-0.25, y, -0.5)
			var top := _hall(c, 2.3, 2.6, 1.4, true, "shingle", 1.9, 0.35)
			_v_door(c + Vector3(0, 0.35, 1.3), 0.6, 1.05, Vector3.BACK)
			_steps(Vector3(c.x, y, c.z + 1.65), 0.9, 3, 0.11, 0.14, Vector3.BACK, "stone")
			_window(c + Vector3(1.15, 1.4, -0.5), Vector3.RIGHT)
			_window(c + Vector3(1.15, 1.4, 0.5), Vector3.RIGHT)
			_box(Vector3(0.7, 0.4, 0.4), Vector3(0.85, y, 1.4), "stone")
			_box(Vector3(0.78, 0.06, 0.48), Vector3(0.85, y + 0.4, 1.4), "stone_dark")
			_rune_stone(Vector3(1.45, y, 0.35), 0.8, Vector3.RIGHT)
			_box(Vector3(0.5, 0.025, 1.0), Vector3(-0.25, y, 1.6), "earth")
			_torch(Vector3(-0.85, y, 1.35))
			_top = top
		3:
			_lawn(y)
			var c := Vector3(-0.1, y, -0.15)
			# Çevre damı (svalgang), ana gövde, iki kat yükselen dam ve kule.
			_box(Vector3(3.0, 0.2, 3.0), c, "stone")
			_plank_walls(c + Vector3(0, 0.2, 0), 2.6, 2.6, 0.85)
			_pyramid_skirt(c + Vector3(0, 1.05, 0), 3.2, 0.5)
			_plank_walls(c + Vector3(0, 1.05, 0), 1.9, 1.9, 0.8)
			_v_roof(2.2, 2.2, 0.55, y + 1.85, Vector3(c.x, 0, c.z), true, "shingle", true)
			_v_roof(2.2, 2.2, 0.55, y + 1.85, Vector3(c.x, 0, c.z), false, "shingle", true)
			_plank_walls(c + Vector3(0, 2.1, 0), 1.1, 1.1, 0.75)
			_v_roof(1.4, 1.4, 0.55, y + 2.85, Vector3(c.x, 0, c.z), true, "shingle", true)
			_v_roof(1.4, 1.4, 0.55, y + 2.85, Vector3(c.x, 0, c.z), false, "shingle", true)
			_box(Vector3(0.45, 0.5, 0.45), c + Vector3(0, 3.25, 0), "wood")
			_pyramid(0.6, 1.3, y + 3.75, Vector3(c.x, 0, c.z), "shingle")
			_box(Vector3(0.06, 0.35, 0.06), c + Vector3(0, 5.0, 0), "gold")
			# Giriş revakı (+z) ve kapı.
			_box(Vector3(0.9, 0.12, 0.5), c + Vector3(0, 0.2, 1.5), "plank")
			for sx: float in [-1.0, 1.0]:
				_box(Vector3(0.1, 0.9, 0.1), c + Vector3(sx * 0.4, 0.2, 1.65), "rune")
			_v_roof(0.95, 0.6, 0.45, y + 1.1, Vector3(c.x, 0, c.z + 1.55), true, "shingle")
			_v_door(c + Vector3(0, 0.2, 1.3), 0.5, 0.8, Vector3.BACK)
			_window(c + Vector3(0.95, 1.65, 0.0), Vector3.RIGHT, 0.18, 0.2)
			_window(c + Vector3(0.0, 1.65, 0.95), Vector3.BACK, 0.18, 0.2)
			_window(c + Vector3(1.3, 0.85, -0.6), Vector3.RIGHT)
			_fence(Vector3(-1.9, y, 1.9), Vector3(-0.5, y, 1.9), 0.4)
			_fence(Vector3(0.5, y, 1.9), Vector3(1.9, y, 1.9), 0.4)
			_fence(Vector3(1.9, y, 1.9), Vector3(1.9, y, -1.9), 0.4)
			_torch(Vector3(-0.55, y, 1.75), 0.8)
			_torch(Vector3(0.55, y, 1.75), 0.8)
			_top = y + 5.4


## Çevre damı: kare tabanlı, dört yana alçak eğimli etek (ortası açık değil; gövdeyle örtülür). `c` etek tabanı.
func _pyramid_skirt(c: Vector3, w: float, rise: float) -> void:
	_roof(w, w, rise, c.y - rise * 0.5, Vector3(c.x, 0, c.z), "shingle")
