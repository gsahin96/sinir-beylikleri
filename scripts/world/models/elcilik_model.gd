extends OttomanModel
## Elçilik (çizim: art/gemini/bina_osm_elcilik.jpg). Aşamalar: 1 badanalı tek katlı konuk evi, kapının iki yanında
## kırmızı ve mavi sancak, sedir; 2 taş zemin kat + çıkmalı çatkılı üst kat, payandalar, alçak avlu duvarı, üç renkli
## sancak, sedir; 3 kubbeli elçilik kanadı ve küçük kubbeli revak, arkada cumbalı konak kanadı, şadırvanlı avlu,
## serviler, kemer kapılı avlu duvarı, beş renkli sancak.

const BANNERS := ["flag", "trim", "goods", "awning", "purple"]


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.35, y, -0.4)
			_box(Vector3(2.5, 0.18, 2.1), c, "stone_dark")
			var wall := c + Vector3(0, 0.18, 0)
			_box(Vector3(2.4, 1.3, 2.0), wall, "plaster")
			_timber_frame(2.4, 2.0, wall.y, 1.3, Vector3(c.x, 0, c.z))
			_door(wall + Vector3(0.35, 0, 1.0), 0.5, 0.95, Vector3.BACK)
			_window(wall + Vector3(-0.55, 1.05, 1.0), Vector3.BACK)
			_window(wall + Vector3(1.2, 1.05, -0.35), Vector3.RIGHT)
			_steps(Vector3(c.x + 0.35, y, c.z + 1.25), 0.6, 1, 0.12, 0.2, Vector3.BACK, "stone")
			_roof(2.95, 2.55, 0.9, wall.y + 1.3, Vector3(c.x, 0, c.z))
			_banner_pole(Vector3(-0.45, y, 0.95), 1.45, "flag")
			_banner_pole(Vector3(0.85, y, 0.95), 1.45, "trim")
			_bench(Vector3(1.35, y, 1.05), true, 0.6)
			_top = y + 2.6
		2:
			var c := Vector3(-0.5, y, -0.55)
			var w := 2.2
			var d := 2.0
			_box(Vector3(w, 1.2, d), c, "stone")
			_stone_door(c + Vector3(0.35, 0, d / 2.0), 0.5, 0.9, Vector3.BACK)
			_window(c + Vector3(-0.5, 0.85, d / 2.0), Vector3.BACK, 0.2, 0.26)
			_steps(Vector3(c.x + 0.35, y, c.z + d / 2.0 + 0.2), 0.6, 1, 0.1, 0.2, Vector3.BACK, "stone")
			var up := c + Vector3(0.12, 1.2, 0.12)
			_box(Vector3(w + 0.32, 0.09, d + 0.32), up, "timber")
			_brackets(up.y, Vector3.BACK, c.z + d / 2.0, [c.x - 0.8, c.x + 0.1, c.x + 0.95])
			_brackets(up.y, Vector3.RIGHT, c.x + w / 2.0, [c.z - 0.6, c.z + 0.6])
			var floor := up + Vector3(0, 0.09, 0)
			_box(Vector3(w + 0.25, 1.15, d + 0.25), floor, "plaster")
			_half_timber(floor, w + 0.25, d + 0.25, 1.15, [-0.45, 0.45], [-0.3, 0.4])
			for x: float in [-0.8, -0.2, 0.75]:
				_window(floor + Vector3(x, 0.95, (d + 0.25) / 2.0), Vector3.BACK, 0.22, 0.32)
			for z: float in [-0.7, 0.05]:
				_window(floor + Vector3((w + 0.25) / 2.0, 0.95, z), Vector3.RIGHT, 0.22, 0.32)
			_roof(w + 0.9, d + 0.9, 1.0, floor.y + 1.15, Vector3(floor.x, 0, floor.z))
			# Alçak avlu duvarı ve sancaklar.
			_wall_run(Vector3(-1.85, y, 1.65), Vector3(-0.3, y, 1.65), 0.42)
			_wall_run(Vector3(0.45, y, 1.65), Vector3(1.85, y, 1.65), 0.42)
			_wall_run(Vector3(1.85, y, -1.6), Vector3(1.85, y, 1.65), 0.42)
			for i in 3:
				_banner_pole(Vector3(1.0 + i * 0.3, y, 0.55 - i * 0.35), 1.6, BANNERS[i])
			_bench(Vector3(0.9, y, 1.1), true, 0.6)
			_top = floor.y + 2.3
		3:
			# Arkada (−z, +x) cumbalı konak kanadı.
			var k := Vector3(0.55, y, -0.95)
			_box(Vector3(2.4, 1.0, 1.4), k, "stone")
			_box(Vector3(2.5, 0.08, 1.5), k + Vector3(0, 1.0, 0), "timber")
			_box(Vector3(2.5, 1.0, 1.5), k + Vector3(0, 1.08, 0), "plaster")
			_half_timber(k + Vector3(0, 1.08, 0), 2.5, 1.5, 1.0, [-0.6, 0.6], [0.0])
			for x: float in [-0.35, 0.75]:
				var bay := k + Vector3(x, 1.08, 0.88)
				_box(Vector3(0.6, 0.85, 0.28), bay, "plaster")
				_box(Vector3(0.62, 0.1, 0.3), bay + Vector3(0, 0.85, 0), "timber")
				_window(bay + Vector3(0, 0.7, 0.14), Vector3.BACK, 0.4, 0.3)
			_roof(2.9, 2.0, 0.95, k.y + 2.08, Vector3(k.x, 0, k.z))
			# Önde kubbeli elçilik kanadı (−x) ve revak.
			var dhall := Vector3(-1.0, y, -0.2)
			_box(Vector3(1.5, 1.4, 1.5), dhall, "stone")
			_box(Vector3(1.6, 0.1, 1.6), dhall + Vector3(0, 1.4, 0), "lead")
			_drum_dome(dhall + Vector3(0, 1.5, 0), 0.62, 0.22)
			for z: float in [-0.35, 0.35]:
				_arch_window(dhall + Vector3(0.76, 0.55, z), Vector3.RIGHT, 0.18, 0.38)
			_arch_window(dhall + Vector3(-0.3, 0.55, 0.76), Vector3.BACK, 0.18, 0.38)
			var portico := Vector3(-0.05, y, 0.25)
			for x: float in [-0.25, 0.3, 0.85]:
				_box(Vector3(0.12, 0.85, 0.12), portico + Vector3(x, 0, 0.0), "stone")
			_box(Vector3(1.25, 0.2, 0.45), portico + Vector3(0.3, 0.85, -0.15), "stone")
			for x: float in [0.0, 0.6]:
				_drum_dome(portico + Vector3(x, 1.05, -0.15), 0.2, 0.06)
			# Avlu: şadırvan, serviler, duvar, kemer kapı, sancak sırası.
			_court(Vector2(2.4, 1.4), Vector3(0.6, y, 1.0))
			_fountain(Vector3(0.55, y, 1.0), 0.3)
			_cypress(Vector3(-1.7, y, 1.2), 1.1)
			_cypress(Vector3(-1.75, y, 0.5), 1.0)
			_wall_run(Vector3(-1.85, y, 1.8), Vector3(-0.6, y, 1.8), 0.5)
			_wall_run(Vector3(0.2, y, 1.8), Vector3(1.85, y, 1.8), 0.5)
			_wall_run(Vector3(1.85, y, -0.2), Vector3(1.85, y, 1.8), 0.5)
			_box(Vector3(0.95, 1.0, 0.25), Vector3(-0.2, y, 1.8), "stone")
			_stone_door(Vector3(-0.2, y, 1.93), 0.45, 0.8, Vector3.BACK)
			for i in 5:
				_banner_pole(Vector3(0.45 + i * 0.28, y, 1.55), 1.5, BANNERS[i])
			_bench(Vector3(1.45, y, 0.35), false, 0.6)
			_top = k.y + 3.1


## Asılı sancaklı direk (bez rüzgârda salınır).
func _banner_pole(g: Vector3, h: float, material: String) -> void:
	_box(Vector3(0.05, h, 0.05), g, "timber")
	_cone(g + Vector3(0, h, 0), 0.04, 0.12, "gold", 4)
	_box(Vector3(0.3, 0.035, 0.035), g + Vector3(0.12, h - 0.1, 0.03), "timber")
	_cloth(g + Vector3(0.12, h - 0.4, 0.04), Vector2(0.24, 0.5), material, true)
