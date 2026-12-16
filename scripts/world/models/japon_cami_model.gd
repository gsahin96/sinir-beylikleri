extends "res://scripts/world/models/japan_model.gd"
## Jinja (Japon İbadethane, Şinto tapınağı; referans assets/buildings/japon/cami_*.png). Aşamalar:
## 1 taş kaideli küçük ahşap ana tapınak (honden): irimoya çatıda çapraz chigi ve sırt kütükleri (katsuogi),
##   önünde kırmızı torii, taş fener, su teknesi;
## 2 daha büyük tapınak, öne uzanan çatılı giriş, korkuluklu engawa, torii, koruyucu taş köpekler (komainu), çatılı
##   arınma havuzu (chōzuya);
## 3 yüksek taş kaide üstünde kırmızı korkuluklu büyük tapınak (iki kat çatı), önde kırmızı kapı köşkü (rōmon),
##   chōzuya, çamlar, taş fenerler. Japon köyünün baskın binalarından (aşama 3 ~4,8 m).


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.15, y, -0.45)
			var w := 2.0
			var d := 1.8
			_box(Vector3(w + 0.5, 0.35, d + 0.5), c + Vector3(0.1, 0, 0.1), "stone")
			var g := c + Vector3(0, 0.35, 0)
			_engawa(g - Vector3(0, 0.08, 0), w, d, 0.08, 0.35, 0.0)
			_walls(g, w, d, 1.3, "wood", [-0.35, 0.35], [0.0])
			_jdoor(g + Vector3(0, 0, d / 2.0), 0.7, 1.0, Vector3.BACK, "wood_dark")
			_shoji(g + Vector3(w / 2.0, 1.0, -0.35), Vector3.RIGHT, 0.45, 0.55)
			_stairs(Vector3(c.x, y, c.z + d / 2.0 + 0.75), 0.7, 3, 0.117, Vector3.BACK)
			_shrine_roof(w + 0.9, d + 0.9, 1.0, g.y + 1.3, Vector3(c.x, 0, c.z), false)
			_torii(Vector3(-1.25, y, 1.15), 1.45, 0.95, true)
			_toro(Vector3(0.95, y, 1.45))
			_basin(Vector3(1.5, y, 0.6))
			_top = g.y + 1.3 + 1.0 + 0.35
		2:
			var c := Vector3(-0.1, y, -0.5)
			var w := 2.2
			var d := 1.9
			_box(Vector3(w + 0.55, 0.4, d + 0.55), c + Vector3(0.1, 0, 0.1), "stone")
			var g := c + Vector3(0, 0.4, 0)
			_engawa(g - Vector3(0, 0.08, 0), w, d, 0.08, 0.35, 0.0)
			_rail(Vector3(c.x + w / 2.0 + 0.32, g.y, c.z - d / 2.0), Vector3(c.x + w / 2.0 + 0.32, g.y, c.z + d / 2.0 + 0.3), 0.25)
			_walls(g, w, d, 1.35, "wood", [-0.4, 0.4], [-0.3, 0.3])
			_shoji(g + Vector3(-0.7, 1.05, d / 2.0), Vector3.BACK, 0.4, 0.6)
			_shoji(g + Vector3(0.7, 1.05, d / 2.0), Vector3.BACK, 0.4, 0.6)
			_jdoor(g + Vector3(0, 0, d / 2.0), 0.6, 1.05, Vector3.BACK, "wood_dark")
			_shoji(g + Vector3(w / 2.0, 1.05, -0.3), Vector3.RIGHT, 0.45, 0.6)
			_shrine_roof(w + 0.95, d + 0.95, 1.1, g.y + 1.35, Vector3(c.x, 0, c.z), false)
			# Öne uzanan çatılı giriş (kōhai).
			for sx: float in [-0.4, 0.4]:
				_box(Vector3(0.09, 1.25, 0.09), Vector3(c.x + sx, g.y, c.z + d / 2.0 + 0.55), "red")
			_kirizuma(1.2, 0.85, 0.35, g.y + 1.25, Vector3(c.x, 0, c.z + d / 2.0 + 0.45), true)
			_stairs(Vector3(c.x, y, c.z + d / 2.0 + 0.95), 0.7, 3, 0.133, Vector3.BACK)
			_torii(Vector3(-1.35, y, 1.25), 1.5, 0.9, true)
			_komainu(Vector3(-0.75, y, 1.6))
			_komainu(Vector3(0.7, y, 1.65))
			_chozuya(Vector3(1.45, y, 0.95))
			_toro(Vector3(-1.75, y, 0.25), 0.9)
			_top = g.y + 1.35 + 1.1 + 0.35
		3:
			var c := Vector3(0.0, y, -0.55)
			var w := 2.3
			var d := 2.0
			_ishigaki(c + Vector3(0.05, 0, 0.05), 3.0, 2.7, 2.8, 2.5, 0.7)
			var g := c + Vector3(0, 0.7, 0)
			_engawa(g - Vector3(0, 0.08, 0), w, d, 0.08, 0.3, 0.0)
			_box(Vector3(w + 0.35, 0.06, 0.06), g + Vector3(0.15, 0.3, d / 2.0 + 0.28), "red")
			_box(Vector3(0.06, 0.06, d + 0.35), g + Vector3(w / 2.0 + 0.28, 0.3, 0.15), "red")
			_walls(g, w, d, 1.35, "wood", [-0.4, 0.4], [-0.3, 0.3])
			for x: float in [-0.75, 0.75]:
				_shoji(g + Vector3(x, 1.05, d / 2.0), Vector3.BACK, 0.4, 0.6)
			_jdoor(g + Vector3(0, 0, d / 2.0), 0.6, 1.05, Vector3.BACK, "red")
			_shoji(g + Vector3(w / 2.0, 1.05, -0.35), Vector3.RIGHT, 0.45, 0.6)
			_shoji(g + Vector3(w / 2.0, 1.05, 0.4), Vector3.RIGHT, 0.45, 0.6)
			_hip(w + 0.85, d + 0.85, 0.4, g.y + 1.35, Vector3(c.x, 0, c.z))
			var g2 := g + Vector3(0, 1.57, 0)
			_walls(g2, 1.6, 1.3, 0.9, "wood", [], [])
			_box(Vector3(1.65, 0.1, 1.35), g2 + Vector3(0, 0.68, 0), "red")
			_shoji(g2 + Vector3(0, 0.62, 0.65), Vector3.BACK, 0.45, 0.4)
			_shrine_roof(2.4, 2.1, 1.1, g2.y + 0.9, Vector3(c.x, 0, c.z), true)
			_stairs(Vector3(c.x, y, c.z + d / 2.0 + 0.95), 0.75, 5, 0.14, Vector3.BACK)
			_romon(Vector3(-1.2, y, 1.35))
			_chozuya(Vector3(1.4, y, 1.35))
			_pine(Vector3(1.6, y, 0.25), 1.0)
			_pine(Vector3(-1.65, y, -0.4), 0.95)
			_toro(Vector3(-0.35, y, 1.7), 0.85)
			_toro(Vector3(0.45, y, 1.7), 0.85)
			_top = g2.y + 0.9 + 1.1 + 0.35


## Tapınak çatısı: irimoya (sırt z boyunca, alınlık +z'de) + uçlarda çapraz chigi, sırtta katsuogi kütükleri.
func _shrine_roof(w: float, d: float, rise: float, y: float, offset: Vector3, gold: bool) -> void:
	_irimoya(w, d, rise, y, offset, "gable", 2)
	var gz := _gable_offset(w, d, 2)
	var top := offset + Vector3(0, y + rise, 0)
	var mat := "gold" if gold else "wood_dark"
	for s: float in [-1.0, 1.0]:
		var e := top + Vector3(0, 0, s * gz)
		_beam(e + Vector3(-0.12, -0.1, 0), e + Vector3(0.18, 0.32, s * 0.05), 0.05, mat)
		_beam(e + Vector3(0.12, -0.1, 0), e + Vector3(-0.18, 0.32, s * 0.05), 0.05, mat)
	for k: float in [-0.5, 0.0, 0.5]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.045
		mesh.bottom_radius = 0.045
		mesh.height = 0.3
		mesh.radial_segments = 6
		mesh.rings = 1
		var log_part := _mesh(_model, mesh, top + Vector3(0, 0.06, k * gz), _material(mat))
		log_part.rotation.z = PI / 2.0


## Taş su teknesi ve kepçe.
func _basin(g: Vector3) -> void:
	_box(Vector3(0.45, 0.3, 0.3), g, "stone")
	_box(Vector3(0.35, 0.03, 0.2), g + Vector3(0, 0.28, 0), "water")


## Çatılı arınma havuzu (chōzuya): dört dikme, irimoya çatı, taş tekne.
func _chozuya(g: Vector3) -> void:
	for sx: float in [-0.28, 0.28]:
		for sz: float in [-0.25, 0.25]:
			_box(Vector3(0.07, 0.9, 0.07), g + Vector3(sx, 0, sz), "wood_dark")
	_basin(g)
	_irimoya(0.95, 0.85, 0.45, g.y + 0.9, Vector3(g.x, 0, g.z))


## Koruyucu taş köpek (komainu): kaide, oturan gövde, baş.
func _komainu(g: Vector3) -> void:
	_box(Vector3(0.24, 0.18, 0.24), g, "stone")
	_box(Vector3(0.16, 0.22, 0.2), g + Vector3(0, 0.18, 0), "stone")
	_box(Vector3(0.14, 0.13, 0.14), g + Vector3(0, 0.38, 0.04), "stone")


## Kırmızı kapı köşkü (rōmon): kırmızı dikmeler, kırmızı gövde, iki katlı kiremit çatı (+z'ye açılır).
func _romon(g: Vector3) -> void:
	_box(Vector3(1.1, 0.12, 0.8), g, "stone")
	var b := g + Vector3(0, 0.12, 0)
	for sx: float in [-0.45, 0.45]:
		for sz: float in [-0.28, 0.28]:
			_box(Vector3(0.1, 1.0, 0.1), b + Vector3(sx, 0, sz), "red")
	_box(Vector3(0.05, 0.85, 0.55), b + Vector3(-0.45, 0, 0), "red")
	_box(Vector3(1.0, 0.12, 0.65), b + Vector3(0, 0.9, 0), "red")
	_lantern(b + Vector3(0, 0.88, 0.32), 0.08)
	_hip(1.45, 1.05, 0.3, b.y + 1.02, Vector3(g.x, 0, g.z))
	_box(Vector3(0.75, 0.3, 0.45), b + Vector3(0, 1.17, 0), "red")
	_irimoya(1.25, 0.9, 0.5, b.y + 1.47, Vector3(g.x, 0, g.z))
