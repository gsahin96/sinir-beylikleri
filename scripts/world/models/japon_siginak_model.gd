extends "res://scripts/world/models/japan_model.gd"
## Kakushi-gura (Japon Sığınak; referans assets/buildings/japon/siginak_*.png). Küçük bina. Aşamalar:
## 1 çimenli toprak höyük, önünde (+z) ahşap çerçeveli kalın kapı, taşlar, bambu çit, fıçı;
## 2 daha büyük höyük, taş örgülü giriş ve üstünde küçük kiremit saçak, basamak, tepede taş fener;
## 3 eğimli ishigaki taş blok, demir çivili büyük kapı ve mazgal pencereler; üstünde çimen, küçük türbe (hokora), çam.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_mound(Vector3(-0.3, y, -0.3), 1.55, 1.0, "moss")
			_portal(Vector3(-0.3, y, 0.95), 0.95, 0.85, "timber")
			_rocks(Vector3(-1.2, y, 0.9))
			_rocks(Vector3(0.6, y, 1.45), 0.8)
			_bamboo_fence(Vector3(1.0, y, 0.6), Vector3(1.75, y, -0.6), 0.5)
			_barrel(Vector3(0.9, y, 1.2))
			_top = y + 1.05
		2:
			_mound(Vector3(-0.2, y, -0.25), 1.75, 1.1, "moss")
			_box(Vector3(1.4, 0.95, 0.6), Vector3(-0.2, y, 1.15), "stone")
			_box(Vector3(1.45, 0.05, 0.62), Vector3(-0.2, y + 0.33, 1.15), "stone_dark")
			_jdoor(Vector3(-0.2, y, 1.45), 0.55, 0.8, Vector3.BACK, "door")
			_kirizuma(1.55, 0.95, 0.35, y + 0.95, Vector3(-0.2, 0, 1.2), true)
			_stairs(Vector3(-0.2, y, 1.75), 0.6, 1, 0.08, Vector3.BACK)
			_toro(Vector3(0.45, y + 0.85, -0.7), 0.8)
			_rocks(Vector3(-0.9, y + 0.62, -0.2), 1.2)
			_rocks(Vector3(0.6, y + 0.66, 0.2), 1.0)
			_box(Vector3(0.45, 0.4, 0.5), Vector3(-1.1, y, 1.05), "stone")
			_box(Vector3(0.45, 0.4, 0.5), Vector3(0.7, y, 1.05), "stone")
			_rocks(Vector3(-1.4, y, 0.95))
			_rocks(Vector3(1.1, y, 0.95))
			_bamboo_fence(Vector3(0.9, y, 0.5), Vector3(1.65, y, -0.3), 0.45)
			_top = y + 1.45
		3:
			var c := Vector3(-0.15, y, -0.15)
			var bh := 0.85
			_ishigaki(c, 3.3, 3.3, 2.75, 2.75, bh)
			_box(Vector3(2.68, 0.08, 2.68), c + Vector3(0, bh, 0), "moss")
			_jdoor(c + Vector3(0, 0, 1.6), 0.75, 0.62, Vector3.BACK, "wood_dark")
			for sx: float in [-0.22, 0.22]:
				_box(Vector3(0.05, 0.05, 0.03), c + Vector3(sx, 0.38, 1.66), "iron")
			_stairs(Vector3(0, y, 1.85), 0.9, 1, 0.08, Vector3.BACK)
			for x: float in [-0.95, 0.95]:
				_window(c + Vector3(x, 0.62, 1.53), Vector3.BACK, 0.18, 0.14)
			for z: float in [-0.5, 0.5]:
				_window(c + Vector3(1.53, 0.62, z), Vector3.RIGHT, 0.18, 0.14)
			var top := c + Vector3(0, bh + 0.08, 0)
			_hokora(top + Vector3(0.35, 0, -0.45))
			_pine(top + Vector3(-0.7, 0, -0.5), 0.6)
			_toro(top + Vector3(-0.4, 0, 0.6), 0.65)
			_top = top.y + 0.7


## Höyüğe gömülü ahşap kapı: kalın çerçeve, iki kanat, üstte kiriş (+z'ye bakar).
func _portal(g: Vector3, w: float, h: float, material: String) -> void:
	_box(Vector3(w + 0.2, h + 0.15, 0.5), g + Vector3(0, 0, -0.25), material)
	_box(Vector3(w + 0.45, 0.16, 0.18), g + Vector3(0, h, 0), "wood_dark")
	_box(Vector3(w, h, 0.05), g + Vector3(0, 0, 0.01), "door")
	_box(Vector3(0.03, h, 0.03), g + Vector3(0, 0, 0.05), "wood_dark")
	for hy: float in [0.25, 0.6]:
		_box(Vector3(w * 0.8, 0.04, 0.03), g + Vector3(0, h * hy, 0.05), "iron")


## Küçük türbe (hokora): taş kaide, ahşap gövde, kiremit çatı.
func _hokora(g: Vector3) -> void:
	_box(Vector3(0.5, 0.12, 0.5), g, "stone")
	_box(Vector3(0.36, 0.32, 0.32), g + Vector3(0, 0.12, 0), "timber")
	_shoji(g + Vector3(0, 0.38, 0.16), Vector3.BACK, 0.18, 0.2)
	_kirizuma(0.6, 0.55, 0.25, g.y + 0.44, Vector3(g.x, 0, g.z), true)
