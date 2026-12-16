extends "res://scripts/world/models/viking_model.gd"
## Smidja (Dökümhane; çizim assets/buildings/viking/dokumhane_*.png). Aşamalar: 1 çimen damlı açık sundurmada taş
## ocak (kor, duman), kütük üstünde örs, körük, su teknesi, odun; 2 taş alt kuşaklı demirci evi, çimen damda baca
## çatısı, yan yüzde korlu ocak ağzı, örs, kömür yığını, demir çubuklar; 3 taş ve çatkılı büyük demirhane, ejder
## başlı çimen dam ve yükseltilmiş havalandırma, yanında konik taş eritme fırını (tüter), tezgâh, aletler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.35, y, -0.35)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.12, 1.3, 0.12), c + Vector3(sx * 1.05, 0, sz * 0.95), "wood_dark")
			var top := _v_roof(2.3, 2.1, 0.9, y + 1.3, Vector3(c.x, 0, c.z), false, "turf")
			_forge(c + Vector3(-0.3, 0, -0.2), 0.7)
			_anvil(c + Vector3(0.55, 0, 0.35))
			_tub(Vector3(-1.4, y, 1.0), 0.18, 0.22)
			_woodpile(Vector3(-0.5, y, 1.45), 0.7)
			_box(Vector3(0.36, 0.08, 0.36), Vector3(1.3, y, 1.2), "coal")
			_top = top
		2:
			var c := Vector3(-0.3, y, -0.4)
			_box(Vector3(2.6, 0.7, 2.3), c, "stone")
			var top := _hall(c + Vector3(0, 0.7, 0), 2.6, 2.3, 0.8, false, "turf", 1.35, 0.0)
			# Mahyadaki baca çatısı (havalandırma).
			_box(Vector3(0.55, 0.35, 0.5), Vector3(c.x - 0.3, y + 2.65, c.z), "wood")
			_v_roof(0.65, 0.6, 0.25, y + 3.0, Vector3(c.x - 0.3, 0, c.z), false, "turf")
			_smoke(Vector3(c.x - 0.3, y + 3.3, c.z), 0.8)
			_arch(c + Vector3(1.3, 0.2, 0.35), 0.6, 0.7, Vector3.RIGHT, "ember")
			_v_door(c + Vector3(-0.3, 0, 1.15), 0.55, 1.0, Vector3.BACK)
			_window(c + Vector3(0.55, 1.25, 1.15), Vector3.BACK)
			_anvil(Vector3(1.5, y, 1.0))
			_mound(Vector3(0.3, y, 1.45), 0.3, 0.15, "coal")
			_ingots(Vector3(-1.2, y, 1.4))
			_tub(Vector3(1.55, y, -0.4), 0.2, 0.25)
			_top = top
		3:
			var c := Vector3(-0.5, y, -0.45)
			_box(Vector3(2.6, 0.9, 2.5), c, "stone")
			var top := _hall(c + Vector3(0, 0.9, 0), 2.6, 2.5, 0.95, true, "turf", 1.6, 0.0, true)
			_box(Vector3(0.6, 0.4, 0.6), Vector3(c.x, y + 3.15, c.z - 0.4), "wood")
			_v_roof(0.7, 0.7, 0.3, y + 3.55, Vector3(c.x, 0, c.z - 0.4), true, "turf")
			_smoke(Vector3(c.x, y + 3.9, c.z - 0.4), 0.9)
			# Çatkı süsü üst katta (+x).
			for z: float in [-0.7, 0.0, 0.7]:
				var brace := _part(_model, Vector3(0.03, 0.9, 0.06), c + Vector3(1.31, 1.35, z), _material("wood_dark"))
				brace.rotation.x = 0.55
			_arch(c + Vector3(0.3, 0.15, 1.25), 0.75, 0.8, Vector3.BACK, "ember")
			_v_door(c + Vector3(-0.6, 0, 1.25), 0.5, 0.95, Vector3.BACK)
			_window(c + Vector3(1.3, 1.45, -0.5), Vector3.RIGHT)
			# Konik eritme fırını.
			var f := Vector3(1.35, y, -0.8)
			_cylinder(f, 0.48, 0.3, "stone", 10)
			var cone := CylinderMesh.new()
			cone.top_radius = 0.16
			cone.bottom_radius = 0.42
			cone.height = 1.35
			cone.radial_segments = 10
			cone.rings = 1
			_mesh(_model, cone, f + Vector3(0, 0.3 + 0.675, 0), _material("clay"))
			_arch(f + Vector3(0, 0, 0.42), 0.26, 0.32, Vector3.BACK, "ember")
			_smoke(f + Vector3(0, 1.75, 0), 1.0)
			_anvil(Vector3(0.6, y, 1.4))
			_box(Vector3(0.9, 0.45, 0.35), Vector3(-1.3, y, 1.5), "plank")
			_mound(Vector3(1.45, y, 0.6), 0.3, 0.16, "coal")
			_ingots(Vector3(1.4, y, 1.35))
			_torch(Vector3(-0.3, y, 1.65))
			_top = maxf(top, y + 4.2)
