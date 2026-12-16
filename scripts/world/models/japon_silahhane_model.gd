extends "res://scripts/world/models/japan_model.gd"
## Bugu-gura (Japon Silahhane; referans assets/buildings/japon/silahhane_*.png). Aşamalar:
## 1 kiremit çatılı küçük açık sundurma, mızrak ve yay rafları, kütük üstünde örs;
## 2 taş kaideli silah evi: ahşap-sıva salon, yanında korlu ocaklı demirci sundurması, sancaklar, zırh, raflar, sandık;
## 3 ishigaki üstünde iki katlı beyaz silah deposu, köşede gözetleme kulesi, kiremit başlıklı sıvalı avlu duvarı ve
##   çatılı kapı, avluda raflar ve zırhlar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.3, y, -0.5)
			_box(Vector3(1.8, 1.3, 0.08), c + Vector3(0, 0, -0.7), "timber")
			_box(Vector3(0.08, 1.3, 1.4), c + Vector3(-0.9, 0, 0), "timber")
			_jshed(c, 1.8, 1.4, 1.3, true, 0.6)
			_spear_rack(c + Vector3(-0.1, 0, -0.5), 4, 0.9)
			_bow_rack(c + Vector3(-0.75, 0, 0.1))
			_anvil(Vector3(0.65, y, 0.55))
			_box(Vector3(0.4, 0.25, 0.3), Vector3(-0.2, y, 0.65), "wood_dark")   # sandık
			_top = y + 1.3 + 0.6
		2:
			var c := Vector3(-0.35, y, -0.5)
			var w := 2.5
			var d := 1.8
			_ishigaki(c + Vector3(0.1, 0, 0.1), 3.2, 2.6, 3.0, 2.4, 0.35)
			var g := c + Vector3(0, 0.35, 0)
			_walls(g, w, d, 1.3, "plaster", [-0.45, 0.45], [-0.3, 0.3])
			_jdoor(g + Vector3(-0.3, 0, d / 2.0), 0.6, 1.0, Vector3.BACK)
			_window(g + Vector3(0.6, 1.05, d / 2.0), Vector3.BACK, 0.4, 0.3)
			_window(g + Vector3(w / 2.0, 1.05, -0.35), Vector3.RIGHT, 0.4, 0.3)
			_irimoya(w + 0.75, d + 0.85, 1.0, g.y + 1.3, Vector3(c.x, 0, c.z))
			_stairs(Vector3(c.x - 0.3, y, c.z + 1.7), 0.7, 3, 0.117, Vector3.BACK)
			# +x önünde demirci sundurması.
			_jshed(Vector3(1.3, g.y, 0.55), 1.0, 1.0, 1.0, true, 0.35)
			_box(Vector3(0.45, 0.4, 0.35), Vector3(1.4, g.y, 0.35), "stone")
			_box(Vector3(0.22, 0.15, 0.04), Vector3(1.4, g.y + 0.12, 0.53), "ember")
			_smoke(Vector3(1.4, g.y + 1.5, 0.35), 0.5)
			_nobori(Vector3(-1.75, g.y, 0.75), 1.5)
			_nobori(Vector3(0.75, g.y, 1.45), 1.5)
			_armor(Vector3(0.3, g.y, 1.2))
			_spear_rack(Vector3(-0.8, g.y, 1.4), 3, 0.5)
			_box(Vector3(0.4, 0.25, 0.3), Vector3(1.55, g.y, 1.4), "wood_dark")
			_top = g.y + 1.3 + 1.0
		3:
			var g := y
			# Avlu duvarı: arkada ve solda yüksek, önde (+z) çatılı kapı.
			_box(Vector3(4.0, 0.3, 4.0), Vector3(0, g, 0), "stone")
			g += 0.3
			_plaster_wall(Vector3(-1.8, g, 1.75), Vector3(-0.55, g, 1.75), 0.7)
			_plaster_wall(Vector3(0.45, g, 1.75), Vector3(1.8, g, 1.75), 0.7)
			_plaster_wall(Vector3(1.8, g, -0.1), Vector3(1.8, g, 1.75), 0.7)
			_gate(Vector3(-0.05, g, 1.75))
			# Ana depo: ishigaki üstünde iki kat.
			var c := Vector3(-0.6, g, -0.75)
			_ishigaki(c, 2.6, 2.2, 2.3, 1.9, 0.6)
			var b := c + Vector3(0, 0.6, 0)
			_walls(b, 2.0, 1.6, 1.15, "white", [-0.35, 0.35], [0.0])
			for x: float in [-0.55, 0.55]:
				_window(b + Vector3(x, 0.9, 0.8), Vector3.BACK, 0.3, 0.26)
			_window(b + Vector3(1.0, 0.9, -0.35), Vector3.RIGHT, 0.3, 0.26)
			_hip(2.7, 2.3, 0.35, b.y + 1.15, Vector3(c.x, 0, c.z))
			_kirizuma(0.8, 0.45, 0.3, b.y + 1.2, Vector3(c.x, 0, c.z + 1.0))
			var b2 := b + Vector3(0, 1.37, 0)
			_walls(b2, 1.5, 1.2, 0.85, "white", [], [])
			_window(b2 + Vector3(0, 0.65, 0.6), Vector3.BACK, 0.4, 0.26)
			_window(b2 + Vector3(0.75, 0.65, 0), Vector3.RIGHT, 0.3, 0.26)
			_irimoya(2.1, 1.8, 0.75, b2.y + 0.85, Vector3(c.x, 0, c.z))
			_stairs(Vector3(c.x + 0.4, g, c.z + 1.45), 0.55, 4, 0.15, Vector3.BACK)
			_tower(Vector3(1.3, g, -1.3))
			_spear_rack(Vector3(0.85, g, 0.5), 3, 0.5)
			_armor(Vector3(1.3, g, 1.15))
			_armor(Vector3(-1.45, g, 1.0))
			_crates([Vector3(-1.4, g, 0.35), Vector3(-1.1, g, 0.35)], 0.28, "wood_dark")
			_top = b2.y + 0.85 + 0.75


## Yay rafı: iki dikme, kiriş, dikine yaylar (x boyunca).
func _bow_rack(g: Vector3) -> void:
	for sz: float in [-0.25, 0.25]:
		_box(Vector3(0.05, 0.9, 0.05), g + Vector3(0, 0, sz), "timber")
	_box(Vector3(0.05, 0.05, 0.6), g + Vector3(0, 0.85, 0), "timber")
	for z: float in [-0.15, 0.0, 0.15]:
		_box(Vector3(0.03, 1.0, 0.025), g + Vector3(0.05, 0.0, z), "wood_dark")


## Zırh sehpası: ayak, koyu gövde, omuzluklar, miğfer.
func _armor(g: Vector3) -> void:
	_box(Vector3(0.25, 0.06, 0.25), g, "timber")
	_box(Vector3(0.05, 0.5, 0.05), g + Vector3(0, 0.06, 0), "timber")
	_box(Vector3(0.26, 0.32, 0.18), g + Vector3(0, 0.45, 0), "wood_dark")
	_box(Vector3(0.36, 0.06, 0.2), g + Vector3(0, 0.72, 0), "red")
	_cylinder(g + Vector3(0, 0.78, 0), 0.09, 0.08, "iron", 7)
	_box(Vector3(0.05, 0.08, 0.02), g + Vector3(0, 0.86, 0.05), "gold")


## Çatılı avlu kapısı (+z'ye açılır).
func _gate(g: Vector3) -> void:
	for sx: float in [-0.45, 0.45]:
		_box(Vector3(0.12, 1.1, 0.12), g + Vector3(sx, 0, 0), "wood_dark")
	_box(Vector3(0.8, 0.95, 0.05), g + Vector3(0, 0, -0.03), "door")
	_kirizuma(1.4, 0.5, 0.35, g.y + 1.1, Vector3(g.x, 0, g.z), false)


## Köşe gözetleme kulesi (yagura): taş kaide, iki katlı beyaz kule, kiremit çatılar.
func _tower(g: Vector3) -> void:
	_box(Vector3(0.95, 0.4, 0.95), g, "stone")
	_walls(g + Vector3(0, 0.4, 0), 0.75, 0.75, 1.0, "white", [], [])
	_window(g + Vector3(0, 1.2, 0.375), Vector3.BACK, 0.24, 0.2)
	_window(g + Vector3(0.375, 1.2, 0), Vector3.RIGHT, 0.24, 0.2)
	_hip(1.1, 1.1, 0.25, g.y + 1.4, Vector3(g.x, 0, g.z))
	_walls(g + Vector3(0, 1.55, 0), 0.55, 0.55, 0.6, "white", [], [])
	_irimoya(0.95, 0.85, 0.5, g.y + 2.15, Vector3(g.x, 0, g.z))
