extends OttomanModel
## Merkez Konak (çizim: art/gemini/bina_osm_konak.jpg). Aşamalar (visuals.json › params.stage):
## 1 taş temelli, çatkılı tek katlı ev, sedir ve küp; 2 taş zemin kat + çıkmalı çatkılı üst kat, yan cumba, iki baca,
## arkada alçak taş duvar; 3 üç katlı konak: kemerli pencereli taş zemin kat, iki çatkılı kat, İznik mavisi kuşak, kendi
## çatılı cumba, üç baca, kemer kapılı avlu duvarı, kuyu, servi ve bayrak.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_small_house(y)
		2:
			_two_story(y)
		3:
			_grand(y)


func _small_house(y: float) -> void:
	var c := Vector3(-0.3, y, -0.25)
	var w := 2.5
	var d := 2.3
	_box(Vector3(w + 0.14, 0.3, d + 0.14), c, "stone_dark")
	var wall := c + Vector3(0, 0.3, 0)
	var h := 1.45
	_box(Vector3(w, h, d), wall, "plaster")
	_half_timber(wall, w, d, h, [-0.15], [-0.25])
	_door(wall + Vector3(w / 2.0, 0, 0.45), 0.55, 1.05, Vector3.RIGHT)
	_window(wall + Vector3(w / 2.0, 1.15, -0.65), Vector3.RIGHT)
	_window(wall + Vector3(-0.7, 1.15, d / 2.0), Vector3.BACK)
	_window(wall + Vector3(0.45, 1.15, d / 2.0), Vector3.BACK)
	_steps(Vector3(c.x + w / 2.0 + 0.3, y, c.z + 0.45), 0.6, 2, 0.13, 0.15, Vector3.RIGHT, "stone")
	var roof_y := wall.y + h
	_roof(w + 0.6, d + 0.6, 1.0, roof_y, Vector3(c.x, 0, c.z))
	_capped_chimney(Vector3(c.x - 0.2, roof_y + 0.3, c.z - 0.45), 0.85)
	_bench(Vector3(1.45, y, 0.95), false, 0.7)
	_amphora(Vector3(1.25, y, 1.55))
	_top = roof_y + 1.35


func _two_story(y: float) -> void:
	var c := Vector3(-0.25, y, -0.25)
	var w := 2.7
	var d := 2.5
	var h0 := 1.35
	_box(Vector3(w, h0, d), c, "stone")
	_stone_door(c + Vector3(w / 2.0, 0, 0.35), 0.6, 1.05, Vector3.RIGHT)
	_window(c + Vector3(w / 2.0, 0.95, -0.6), Vector3.RIGHT, 0.22, 0.3)
	_window(c + Vector3(-0.6, 0.95, d / 2.0), Vector3.BACK, 0.22, 0.3)
	_window(c + Vector3(0.45, 0.95, d / 2.0), Vector3.BACK, 0.22, 0.3)
	# Üst kat +z ve +x yönüne 0.25 m taşar (çıkma), altında payandalar.
	var up := c + Vector3(0.12, h0, 0.12)
	var uw := w + 0.25
	var ud := d + 0.25
	_box(Vector3(uw + 0.08, 0.1, ud + 0.08), up, "timber")
	_brackets(up.y, Vector3.BACK, c.z + d / 2.0, [c.x - 0.9, c.x + 0.2, c.x + 1.15])
	_brackets(up.y, Vector3.RIGHT, c.x + w / 2.0, [c.z - 0.8, c.z + 0.5])
	var floor := up + Vector3(0, 0.1, 0)
	var h1 := 1.3
	_box(Vector3(uw, h1, ud), floor, "plaster")
	_half_timber(floor, uw, ud, h1, [-0.1, 0.75], [-0.35])
	for x: float in [-1.0, -0.5, 0.35, 1.1]:
		_window(floor + Vector3(x, 1.05, ud / 2.0), Vector3.BACK)
	for z: float in [-0.85, 0.2]:
		_window(floor + Vector3(uw / 2.0, 1.05, z), Vector3.RIGHT)
	# Sağ yüzde (+x) cumba: kendi kırma çatısıyla ana çatıya bağlanır.
	var bay := floor + Vector3(uw / 2.0 + 0.2, 0, 0.75)
	_box(Vector3(0.4, h1, 0.9), bay, "plaster")
	_timber_frame(0.4, 0.9, bay.y, h1, Vector3(bay.x, 0, bay.z))
	_window(bay + Vector3(0.2, 1.05, 0.0), Vector3.RIGHT, 0.22, 0.34)
	_brackets(bay.y, Vector3.RIGHT, bay.x - 0.2, [bay.z - 0.3, bay.z + 0.3])
	var roof_y := floor.y + h1
	_roof(uw + 0.7, ud + 0.7, 1.05, roof_y, Vector3(floor.x, 0, floor.z))
	_roof(0.9, 1.3, 0.55, roof_y, Vector3(bay.x + 0.15, 0, bay.z))
	_capped_chimney(Vector3(floor.x - 0.55, roof_y + 0.35, floor.z - 0.5), 0.95)
	_capped_chimney(Vector3(floor.x + 0.6, roof_y + 0.3, floor.z - 0.75), 0.85, 0.7)
	# Arkada alçak taş duvar.
	_wall_run(Vector3(1.55, y, -1.2), Vector3(1.55, y, -0.35), 0.45)
	_top = roof_y + 1.45


func _grand(y: float) -> void:
	var c := Vector3(-0.75, y, -0.4)
	var w := 2.45
	var d := 2.6
	var h0 := 1.3
	_box(Vector3(w + 0.1, 0.12, d + 0.1), c, "stone_dark")
	var g := c + Vector3(0, 0.12, 0)
	_box(Vector3(w, h0, d), g, "stone")
	_stone_door(g + Vector3(w / 2.0, 0, 0.3), 0.55, 1.0, Vector3.RIGHT)
	_arch_window(g + Vector3(w / 2.0, 0.45, -0.65), Vector3.RIGHT)
	for x: float in [-0.75, 0.35]:
		_arch_window(g + Vector3(x, 0.45, d / 2.0), Vector3.BACK)
	# İki çatkılı kat, her biri hafif taşar.
	var floor := g + Vector3(0, h0, 0)
	var fw := w
	var fd := d
	for level in 2:
		floor += Vector3(0.08, 0, 0.08)
		fw += 0.16
		fd += 0.16
		_box(Vector3(fw + 0.06, 0.09, fd + 0.06), floor, "timber")
		_brackets(floor.y, Vector3.BACK, floor.z + fd / 2.0 - 0.16, [floor.x - 0.95, floor.x + 0.05, floor.x + 1.05])
		_brackets(floor.y, Vector3.RIGHT, floor.x + fw / 2.0 - 0.16, [floor.z - 0.9, floor.z + 0.6])
		floor += Vector3(0, 0.09, 0)
		var h := 1.15
		_box(Vector3(fw, h, fd), floor, "plaster")
		_half_timber(floor, fw, fd, h, [-0.45, 0.45], [-0.3])
		for x: float in [-1.05, -0.65, 0.2, 0.65, 1.1]:
			_window(floor + Vector3(x, 0.95, fd / 2.0), Vector3.BACK, 0.2, 0.32)
		for z: float in [-1.05, -0.6]:
			_window(floor + Vector3(fw / 2.0, 0.95, z), Vector3.RIGHT, 0.2, 0.32)
		floor += Vector3(0, h, 0)
	# Saçak altında İznik mavisi çini kuşağı.
	_box(Vector3(fw + 0.03, 0.14, fd + 0.03), floor - Vector3(0, 0.22, 0), "trim")
	# Sağ yüzde iki katlık cumba, kendi kırma çatısıyla.
	var bay := Vector3(floor.x + fw / 2.0 + 0.22, floor.y - 1.24, floor.z + 0.45)
	_box(Vector3(0.44, 1.24, 1.0), bay, "plaster")
	_timber_frame(0.44, 1.0, bay.y, 1.24, Vector3(bay.x, 0, bay.z))
	_box(Vector3(0.46, 0.12, 1.02), bay + Vector3(0, 0.9, 0), "trim")
	for z: float in [-0.25, 0.25]:
		_window(bay + Vector3(0.22, 0.8, z), Vector3.RIGHT, 0.18, 0.34)
	_brackets(bay.y, Vector3.RIGHT, bay.x - 0.22, [bay.z - 0.35, bay.z + 0.35])
	_roof(fw + 0.7, fd + 0.7, 1.15, floor.y, Vector3(floor.x, 0, floor.z))
	_roof(0.95, 1.4, 0.6, floor.y, Vector3(bay.x + 0.15, 0, bay.z))
	_capped_chimney(Vector3(floor.x - 0.8, floor.y + 0.35, floor.z - 0.3), 1.0)
	_capped_chimney(Vector3(floor.x + 0.25, floor.y + 0.4, floor.z - 0.85), 1.0, 0.7)
	_capped_chimney(Vector3(floor.x + 0.95, floor.y + 0.3, floor.z - 0.1), 0.85, 0.5)
	# Avlu: +x yüzünün önünde taş döşeli, kemer kapılı alçak duvar; kuyu, servi, bayrak.
	_court(Vector2(1.3, 3.3), Vector3(1.25, y, 0.1))
	_wall_run(Vector3(1.85, y, -1.5), Vector3(1.85, y, -0.05), 0.55)
	_wall_run(Vector3(1.85, y, 0.75), Vector3(1.85, y, 1.75), 0.55)
	_wall_run(Vector3(0.6, y, 1.75), Vector3(1.85, y, 1.75), 0.55)
	_box(Vector3(0.22, 0.95, 0.22), Vector3(1.85, y, -0.05), "stone")
	_box(Vector3(0.22, 0.95, 0.22), Vector3(1.85, y, 0.75), "stone")
	_box(Vector3(0.2, 0.18, 1.02), Vector3(1.85, y + 0.85, 0.35), "stone")
	_arch(Vector3(1.86, y, 0.35), 0.55, 0.85, Vector3.RIGHT, "door")
	_well(Vector3(1.3, y, -1.05))
	_cypress(Vector3(0.95, y, 1.35), 1.3)
	_flag(Vector3(1.75, y, -1.6), 2.6, Vector2(0.6, 0.4))
	_top = floor.y + 1.55
