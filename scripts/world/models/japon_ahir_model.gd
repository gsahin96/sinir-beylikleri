extends "res://scripts/world/models/japan_model.gd"
## Umaya (Japon Ahır; referans assets/buildings/japon/ahir_*.png). Aşamalar:
## 1 önü açık küçük ahşap ahır, yarısı saman yarısı kiremit dam, içinde at, saman yığını, kısa çit;
## 2 uzun ahır: saman ve kiremit damlı iki bölüm, yemlikler, çitli padok, bağlama direkleri, eyer;
## 3 iki katlı büyük ahır evi (kiremit irimoya), yanında küçük saman sundurması, geniş padokta üç at, saman balyaları.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.35, y, -0.45)
			var w := 2.0
			var d := 1.6
			var h := 1.4
			_stable_box(c, w, d, h)
			_gable(w + 0.4, d + 0.4, 0.75, y + h, Vector3(c.x, 0, c.z), false, "roof", "gable")
			_box(Vector3(w + 0.4, 0.06, 0.5), Vector3(c.x, y + h + 0.32, c.z - 0.25), "thatch")   # sırtta saman örtü
			_horse(Vector3(c.x - 0.2, y, c.z + 0.3), 1.0)
			_hay_pile(Vector3(1.25, y, -0.6), 0.35)
			_fence(Vector3(1.0, y, 0.6), Vector3(1.75, y, 0.6), 0.5)
			_bucket_row(Vector3(0.2, y, 0.85))
			_top = y + h + 0.75
		2:
			var c := Vector3(-0.3, y, -0.95)
			var w := 3.2
			var d := 1.5
			var h := 1.35
			_box(Vector3(w + 0.1, 0.1, d + 0.1), c, "stone")
			_stable_box(c + Vector3(0, 0.1, 0), w, d, h)
			_gable(w * 0.5 + 0.25, d + 0.5, 0.75, y + 0.1 + h, Vector3(c.x - w * 0.25, 0, c.z), false, "roof", "gable")
			_gable(w * 0.5 + 0.25, d + 0.5, 0.75, y + 0.1 + h, Vector3(c.x + w * 0.25, 0, c.z), false, "thatch", "gable")
			_horse(Vector3(c.x - 0.6, y + 0.1, c.z + 0.3), 1.0)
			_paddock(Vector3(-1.4, y, 0.15), Vector3(1.85, y, 1.85))
			for x: float in [0.0, 0.6]:
				_box(Vector3(0.08, 0.7, 0.08), Vector3(x, y, 0.9), "timber")
			_box(Vector3(0.35, 0.15, 0.25), Vector3(0.6, y + 0.5, 0.9), "earth")   # eyer
			_hay_pile(Vector3(1.4, y, -0.35), 0.35)
			_horse(Vector3(0.9, y, 1.2), -1.0)
			_top = y + 0.1 + h + 0.75
		3:
			var c := Vector3(-0.4, y, -0.85)
			var w := 2.9
			var d := 1.6
			_box(Vector3(w + 0.1, 0.15, d + 0.1), c, "stone")
			var g := c + Vector3(0, 0.15, 0)
			_walls(g, w, d, 1.3, "plaster", [-0.6, 0.0, 0.6], [0.0])
			for x: float in [-0.9, 0.3]:
				_jdoor(g + Vector3(x, 0, d / 2.0), 0.55, 1.0, Vector3.BACK, "wood_dark")
			_window(g + Vector3(-0.3, 1.05, d / 2.0), Vector3.BACK, 0.3, 0.26)
			_window(g + Vector3(0.95, 1.05, d / 2.0), Vector3.BACK, 0.3, 0.26)
			_window(g + Vector3(w / 2.0, 1.05, 0.0), Vector3.RIGHT, 0.3, 0.26)
			_hip(w + 0.45, d + 0.6, 0.32, g.y + 1.3, Vector3(c.x, 0, c.z))
			var g2 := g + Vector3(0, 1.52, 0)
			_walls(g2, w - 0.6, d - 0.3, 0.85, "plaster", [-0.45, 0.0, 0.45], [-0.3, 0.3])
			for x: float in [-0.6, 0.0, 0.6]:
				_window(g2 + Vector3(x, 0.65, (d - 0.3) / 2.0), Vector3.BACK, 0.28, 0.24)
			_irimoya(w - 0.1, d + 0.45, 0.85, g2.y + 0.85, Vector3(c.x, 0, c.z))
			_jshed(Vector3(1.5, y, -0.85), 0.75, 1.1, 1.0, true, 0.35)
			_bales(Vector3(1.5, y, -0.85), 3, 0.13)
			_paddock(Vector3(-1.85, y, 0.3), Vector3(1.85, y, 1.85))
			_horse(Vector3(-0.9, y, 1.0), 1.0)
			_horse(Vector3(0.35, y, 1.45), -1.0)
			_horse(Vector3(1.1, y, 0.75), 1.0)
			_hay_pile(Vector3(1.4, y, 1.45), 0.25)
			_lantern(Vector3(c.x + 0.3 + 0.0, g.y + 1.2, c.z + d / 2.0 + 0.3), 0.07)
			_top = g2.y + 0.85 + 0.85


## Önü (+z) açık ahşap ahır gövdesi: arka ve yan duvarlar, ön dikmeler, ara bölme.
func _stable_box(c: Vector3, w: float, d: float, h: float) -> void:
	_box(Vector3(w, h, 0.08), c + Vector3(0, 0, -d / 2.0), "timber")
	_box(Vector3(0.08, h, d), c + Vector3(-w / 2.0, 0, 0), "timber")
	_box(Vector3(0.08, h, d), c + Vector3(w / 2.0, 0, 0), "timber")
	_box(Vector3(w, 0.03, d), c, "hay")
	var n := maxi(2, roundi(w / 0.8))
	for i in n + 1:
		_box(Vector3(0.1, h, 0.1), c + Vector3(-w / 2.0 + i * w / n, 0, d / 2.0 - 0.05), "wood_dark")
	_box(Vector3(w + 0.06, 0.1, 0.1), c + Vector3(0, h - 0.1, d / 2.0 - 0.05), "wood_dark")
	_box(Vector3(w, 0.06, 0.06), c + Vector3(0, 0.55, d / 2.0 - 0.05), "timber")   # bölme kuşağı
	_box(Vector3(w * 0.8, 0.25, 0.25), c + Vector3(0, 0.45, -d / 2.0 + 0.2), "wood_light")   # yemlik


## Çitli padok (eksenlere paralel dikdörtgen; ön (+x) tarafta kapı aralığı).
func _paddock(a: Vector3, b: Vector3) -> void:
	_fence(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), 0.45)
	_fence(Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), 0.45)
	_fence(Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, (a.z + b.z) / 2.0 - 0.25), 0.45)
	_fence(Vector3(b.x, a.y, (a.z + b.z) / 2.0 + 0.25), Vector3(b.x, a.y, b.z), 0.45)


## Kova sırası.
func _bucket_row(g: Vector3) -> void:
	_tub(g, 0.1, 0.16)
	_tub(g + Vector3(0.25, 0, 0.05), 0.1, 0.16)
