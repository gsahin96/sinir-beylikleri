extends "res://scripts/world/models/japan_model.gd"
## Sentō (Japon Hamam; referans assets/buildings/japon/hamam_*.png). Aşamalar:
## 1 küçük ahşap hamam evi, kiremit beşik çatı, yanında tüten taş ocak (kamado), önünde ahşap döşek ve küvetler;
## 2 taş kaideli hamam: kiremit irimoya çatı, iki tüten baca, bambu çitli açık küvet, taş fener, çam, odun istifi;
## 3 iki katlı büyük sentō (kırmızı korkuluklar), tuğla baca, kayalarla çevrili açık havuz (onsen), kiraz ve çam
##   ağaçları, sıvalı bahçe duvarı, bambu çit, taş fenerler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.4, y, -0.55)
			_walls(c, 1.8, 1.5, 1.35, "wood", [0.0], [0.0])
			_jdoor(c + Vector3(0.9, 0, 0.3), 0.45, 1.0, Vector3.RIGHT)
			_window(c + Vector3(0.9, 1.05, -0.4), Vector3.RIGHT, 0.26, 0.24)
			_window(c + Vector3(0.3, 1.05, 0.75), Vector3.BACK, 0.3, 0.24)
			_kirizuma(2.3, 2.0, 0.85, y + 1.35, Vector3(c.x, 0, c.z), false)
			_kamado(Vector3(-0.85, y, 0.6))
			_box(Vector3(1.3, 0.12, 1.1), Vector3(0.95, y, 0.8), "wood_light")   # döşek
			_tub(Vector3(0.75, y + 0.12, 0.7), 0.28, 0.3)
			_tub(Vector3(1.3, y + 0.12, 1.15), 0.14, 0.18)
			_log_pile(Vector3(-1.4, y, -0.2), 0.6, 1)
			_top = y + 1.35 + 0.85
		2:
			var c := Vector3(-0.3, y, -0.45)
			var w := 2.4
			var d := 1.9
			_box(Vector3(w + 0.3, 0.25, d + 0.3), c, "stone")
			var g := c + Vector3(0, 0.25, 0)
			_walls(g, w, d, 1.3, "plaster", [-0.4, 0.4], [-0.3, 0.3])
			_jdoor(g + Vector3(0.2, 0, d / 2.0), 0.6, 1.0, Vector3.BACK)
			_noren(g + Vector3(0.2, 1.05, d / 2.0), Vector3.BACK, 0.65, 0.3)
			_shoji(g + Vector3(-0.75, 1.0, d / 2.0), Vector3.BACK, 0.45, 0.55)
			_shoji(g + Vector3(w / 2.0, 1.0, 0.0), Vector3.RIGHT, 0.55, 0.55)
			_stairs(Vector3(0.2 + c.x, y, c.z + d / 2.0 + 0.4), 0.7, 2, 0.12, Vector3.BACK)
			_irimoya(w + 0.85, d + 0.85, 1.0, g.y + 1.3, Vector3(c.x, 0, c.z), "gable")
			_chimney(Vector3(c.x - 0.7, g.y + 1.5, c.z - 0.5), 0.8, 0.26, "brick", 1.0)
			_chimney(Vector3(c.x - 0.15, g.y + 1.55, c.z - 0.55), 0.75, 0.26, "brick", 0.8)
			# +x önünde bambu çitli açık küvet.
			_box(Vector3(1.0, 0.05, 1.0), Vector3(1.4, y, 0.95), "stone")
			_tub(Vector3(1.4, y + 0.05, 0.95), 0.32, 0.32)
			_cylinder(Vector3(1.4, y + 0.3, 0.95), 0.29, 0.03, "water", 8)
			_smoke(Vector3(1.4, y + 0.45, 0.95), 0.4)
			_bamboo_fence(Vector3(1.9, y, 0.35), Vector3(1.9, y, 1.9), 0.75)
			_bamboo_fence(Vector3(0.85, y, 1.9), Vector3(1.9, y, 1.9), 0.75)
			_toro(Vector3(-1.5, y, 1.5))
			_pine(Vector3(-1.6, y, 0.6), 0.9)
			_log_pile(Vector3(-0.35, y, 1.55), 0.7, 1)
			_top = g.y + 1.3 + 1.0
		3:
			var c := Vector3(-0.45, y, -0.65)
			var w := 2.3
			var d := 1.9
			_box(Vector3(w + 0.3, 0.25, d + 0.3), c, "stone")
			var g := c + Vector3(0, 0.25, 0)
			_engawa(g - Vector3(0, 0.08, 0), w, d, 0.08, 0.3, 0.0)
			_walls(g, w, d, 1.25, "plaster", [-0.4, 0.4], [-0.3, 0.3])
			_jdoor(g + Vector3(0.1, 0, d / 2.0), 0.6, 1.0, Vector3.BACK)
			_noren(g + Vector3(0.1, 1.0, d / 2.0), Vector3.BACK, 0.65, 0.3)
			_shoji(g + Vector3(-0.75, 1.0, d / 2.0), Vector3.BACK, 0.45, 0.55)
			_shoji(g + Vector3(w / 2.0, 1.0, -0.3), Vector3.RIGHT, 0.55, 0.55)
			_hip(w + 0.8, d + 0.8, 0.35, g.y + 1.25, Vector3(c.x + 0.05, 0, c.z + 0.05))
			var g2 := g + Vector3(0, 1.47, 0)
			_walls(g2, w - 0.3, d - 0.3, 0.95, "plaster", [-0.45, 0.0, 0.45], [-0.3, 0.3])
			_rail(Vector3(c.x - (w - 0.3) / 2.0, g2.y, c.z + d / 2.0 - 0.05), Vector3(c.x + (w - 0.3) / 2.0 + 0.1, g2.y,
					c.z + d / 2.0 - 0.05), 0.28)
			_red_rail(g2, w - 0.3, d - 0.3)
			for x: float in [-0.4, 0.4]:
				_shoji(g2 + Vector3(x, 0.78, (d - 0.3) / 2.0), Vector3.BACK, 0.35, 0.45)
			_shoji(g2 + Vector3((w - 0.3) / 2.0, 0.78, 0.0), Vector3.RIGHT, 0.4, 0.45)
			_irimoya(w + 0.5, d + 0.5, 0.9, g2.y + 0.95, Vector3(c.x, 0, c.z))
			_chimney(Vector3(c.x - 0.6, g2.y + 0.95 + 0.2, c.z - 0.5), 0.9, 0.26, "brick", 1.0)
			# Açık havuz (onsen) ve kayalar, ağaçlar.
			_onsen(Vector3(1.15, y, -0.6))
			_cherry(Vector3(1.5, y, 0.6), 1.1)
			_cherry(Vector3(-1.6, y, 1.4), 0.9)
			_pine(Vector3(0.6, y, 1.55), 0.85)
			_plaster_wall(Vector3(-1.85, y, 1.85), Vector3(0.1, y, 1.85), 0.55)
			_bamboo_fence(Vector3(1.85, y, -1.85), Vector3(1.85, y, 0.1), 0.75)
			_toro(Vector3(0.35, y, 0.7))
			_toro(Vector3(-1.75, y, 0.55))
			_top = g2.y + 0.95 + 0.9


## Taş ocak (kamado): korlu ağız, tüten kısa baca.
func _kamado(g: Vector3) -> void:
	_box(Vector3(0.6, 0.5, 0.5), g, "stone")
	_box(Vector3(0.25, 0.2, 0.04), g + Vector3(0, 0.1, 0.25), "ember")
	_box(Vector3(0.2, 0.55, 0.2), g + Vector3(-0.1, 0.5, -0.1), "stone_dark")
	_smoke(g + Vector3(-0.1, 1.1, -0.1), 0.8)


## Üst katın çevresinde kırmızı korkuluk (görünen +z ve +x yüzleri).
func _red_rail(g: Vector3, w: float, d: float) -> void:
	_box(Vector3(w + 0.3, 0.05, 0.05), g + Vector3(0, 0.3, d / 2.0 + 0.15), "red")
	_box(Vector3(0.05, 0.05, d + 0.3), g + Vector3(w / 2.0 + 0.15, 0.3, 0), "red")
	_box(Vector3(w + 0.3, 0.05, 0.3), g + Vector3(0, -0.02, d / 2.0), "wood_light")
	_box(Vector3(0.3, 0.05, d + 0.3), g + Vector3(w / 2.0, -0.02, 0), "wood_light")
	for k: float in [-0.5, 0.0, 0.5]:
		_box(Vector3(0.04, 0.3, 0.04), g + Vector3(k * w, 0, d / 2.0 + 0.15), "red")
		_box(Vector3(0.04, 0.3, 0.04), g + Vector3(w / 2.0 + 0.15, 0, k * d), "red")


## Kayalarla çevrili açık havuz, buhar.
func _onsen(g: Vector3) -> void:
	_cylinder(g, 0.62, 0.06, "stone_dark", 10)
	_cylinder(g + Vector3(0, 0.02, 0), 0.52, 0.05, "water", 10)
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		_mound(g + Vector3(cos(a), 0, sin(a)) * 0.6, 0.14, 0.13, "stone")
	_smoke(g + Vector3(0, 0.2, 0), 0.5)
