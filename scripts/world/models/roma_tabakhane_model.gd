extends RomanModel
## Coriaria (Roma Tabakhanesi; 2026-12-16). Aşamalar: 1 keten tente altında tabaklama küpleri, gerili deriler, amfora;
## 2 sıvalı atölye (beşik çatı), önünde taş tabaklama havuzları, deri çerçeveleri; 3 sütunlu revaklı taş atölye,
## sıra sıra havuzlar, kurutma çerçeveleri, amfora yığını, deri balyaları.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_tent(Vector3(-0.6, y, -0.8), 1.8, 1.2, 1.0)
			_vat(Vector3(-1.0, y, -0.8))
			_vat(Vector3(-0.2, y, -0.8))
			_hide_frame(Vector3(1.0, y, 0.3))
			_hide_frame(Vector3(1.0, y, -0.9))
			_amphora(Vector3(-1.2, y, 0.9))
			_amphora(Vector3(-0.85, y, 1.15))
			_top = y + 1.6
		2:
			var c := Vector3(-0.6, y, -1.0)
			_house(c, 2.2, 1.4, 1.25, false, "plaster", 0.5)
			_arch(c + Vector3(0.3, 0, 0.7), 0.6, 0.9, Vector3.BACK)
			_window(c + Vector3(-0.6, 1.0, 0.71), Vector3.BACK, 0.22, 0.22)
			_window(c + Vector3(1.11, 1.0, 0.0), Vector3.RIGHT, 0.22, 0.22)
			_pits(Vector3(-0.7, y, 0.75), 2)
			_hide_frame(Vector3(1.2, y, 0.0))
			_hide_frame(Vector3(1.2, y, 1.0))
			_amphora(Vector3(-1.5, y, 1.55))
			_top = y + 1.85
		3:
			var c := Vector3(-0.5, y, -1.05)
			_box(Vector3(2.7, 0.25, 1.5), c, "stone")
			_house(c + Vector3(0, 0.25, 0), 2.6, 1.4, 1.35, false, "plaster", 0.5)
			_portico(c + Vector3(0, 0, 1.25), 2.0, 0.5, 1.1, 4, 0.3, 0.06)
			_arch(c + Vector3(0.0, 0.25, 0.71), 0.6, 0.95, Vector3.BACK)
			_window(c + Vector3(1.31, 1.25, 0.0), Vector3.RIGHT, 0.22, 0.24)
			_pits(Vector3(-0.9, y, 0.9), 3)
			for z: float in [-0.6, 0.35, 1.3]:
				_hide_frame(Vector3(1.4, y, z))
			_amphora(Vector3(-1.6, y, 1.6))
			_amphora(Vector3(-1.25, y, 1.7))
			_crates([Vector3(0.6, y, 1.6)], 0.32, "hide")
			_top = y + 2.25


## Tabaklama havuzları: taş kenarlı dikdörtgen çukurlar (x boyunca `count` tane), içinde koyu sıvı.
func _pits(g: Vector3, count: int) -> void:
	for i in count:
		var p := g + Vector3(i * 0.62, 0, 0)
		_box(Vector3(0.56, 0.18, 0.56), p, "stone")
		_box(Vector3(0.44, 0.02, 0.44), p + Vector3(0, 0.17, 0), "earth")
