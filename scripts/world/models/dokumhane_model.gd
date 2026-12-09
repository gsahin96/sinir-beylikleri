extends OttomanModel
## Dökümhane (çizim: art/gemini/bina_osm_dokumhane.jpg). Aşamalar: 1 kiremit çatılı açık ocak: korlu taş ocak ve
## başlıklı baca, körük, kütükte örs, su teknesi, kova, kömür yığını; 2 kiremit çatılı taş dökümhane, önde korlu kemerli
## ocak ağzı, başlıklı baca, yanında ahşap sundurma ve alet rafı, örs, odun, demir külçe yığınları; 3 yüksek taş fırın
## kulesi ve tuğla baca (tüter), kemerleri korlu büyük döküm salonu, ahşap sundurma, örsler, kalıp tekneleri, külçe
## rafları.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			# Açık ocak sundurması.
			var c := Vector3(-0.4, y, -0.55)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.1, 1.25, 0.1), c + Vector3(sx * 0.95, 0, sz * 0.7), "timber")
			_gable(2.25, 1.75, 0.55, y + 1.25, Vector3(c.x, 0, c.z), false, "roof", "timber")
			_hearth(c + Vector3(-0.25, 0, -0.15))
			_bellows(c + Vector3(0.55, 0, -0.1))
			_anvil(Vector3(0.45, y, 0.55))
			_box(Vector3(0.6, 0.3, 0.32), Vector3(-1.05, y, 0.6), "stone")
			_box(Vector3(0.5, 0.04, 0.22), Vector3(-1.05, y + 0.27, 0.6), "water")
			_cylinder(Vector3(-0.4, y, 0.95), 0.14, 0.2, "timber", 8)
			_mound(Vector3(1.2, y, -0.15), 0.35, 0.22, "coal")
			_top = y + 2.3
		2:
			var c := Vector3(-0.45, y, -0.55)
			var w := 1.9
			var d := 1.9
			var h := 1.4
			_box(Vector3(w, h, d), c, "stone")
			_gable(w + 0.3, d + 0.3, 0.75, y + h, Vector3(c.x, 0, c.z), true, "roof", "stone")
			_box(Vector3(0.95, 1.05, 0.15), c + Vector3(-0.2, 0, d / 2.0), "stone_dark")
			_arch(c + Vector3(-0.2, 0, d / 2.0 + 0.08), 0.62, 0.85, Vector3.BACK, "ember")
			_window(c + Vector3(w / 2.0, 1.05, -0.4), Vector3.RIGHT, 0.2, 0.26)
			_capped_chimney(Vector3(c.x - 0.55, y + h + 0.1, c.z - 0.3), 0.9, 1.3, 0.34)
			_smoke(c + Vector3(-0.2, 1.0, d / 2.0 + 0.2), 0.4)
			# Yan sundurma (+x), altında tezgâh.
			_shed(Vector3(1.05, y, -0.35), 0.95, 1.5, 1.15, true, 0.2)
			_box(Vector3(0.5, 0.35, 0.6), Vector3(1.1, y, -0.35), "timber")
			_anvil(Vector3(-0.3, y, 1.0))
			_spear_rack(Vector3(0.6, y, 0.75), 3, 0.5)
			_log_pile(Vector3(-1.35, y, 0.85), 0.7, 2)
			_ingots(Vector3(0.3, y, 1.45))
			_ingots(Vector3(0.9, y, 1.3))
			_top = y + h + 1.9
		3:
			# Yüksek fırın kulesi (batı) ve tuğla baca.
			var f := Vector3(-1.2, y, -0.25)
			_frustum(f, 0.62, 0.42, 1.9, "stone", 6)
			_box(Vector3(0.36, 0.95, 0.36), f + Vector3(0, 1.9, 0), "brick")
			_box(Vector3(0.44, 0.08, 0.44), f + Vector3(0, 2.85, 0), "stone_dark")
			_smoke(f + Vector3(0, 3.05, 0), 1.8)
			_arch(f + Vector3(0, 0, 0.56), 0.42, 0.6, Vector3.BACK, "ember")
			_arch(f + Vector3(0.56, 0, 0), 0.34, 0.5, Vector3.RIGHT, "ember")
			_bellows(f + Vector3(0.75, 0, 0.45))
			# Döküm salonu.
			var c := Vector3(0.45, y, -0.7)
			var w := 2.0
			var d := 1.7
			var h := 1.45
			_box(Vector3(w, h, d), c, "stone")
			_gable(w + 0.3, d + 0.3, 0.8, y + h, Vector3(c.x, 0, c.z), true, "roof", "stone")
			for x: float in [-0.5, 0.45]:
				_arch(c + Vector3(x, 0, d / 2.0), 0.6, 1.05, Vector3.BACK, "ember")
			_box(Vector3(0.5, 0.15, 0.12), Vector3(-0.55, y + 1.2, -0.6), "iron")
			_shed(Vector3(1.55, y, 0.35), 0.75, 1.3, 1.05, true, 0.2)
			_log_pile(Vector3(1.55, y, 0.35), 0.6, 2)
			# Avluda örsler, kalıp tekneleri, külçe rafları.
			_anvil(Vector3(-0.15, y, 0.6))
			_anvil(Vector3(0.55, y, 0.35))
			_box(Vector3(0.55, 0.22, 0.3), Vector3(-0.7, y, 1.05), "iron")
			_box(Vector3(0.45, 0.22, 0.3), Vector3(0.85, y, 0.75), "iron")
			for p: Vector3 in [Vector3(-0.05, y, 1.4), Vector3(0.85, y, 1.45)]:
				_box(Vector3(0.6, 0.5, 0.25), p, "timber")
				_ingots(p + Vector3(0, 0.5, 0))
			_top = y + 3.2


## Taş ocak: korlu ağız, üstünde başlıklı baca (tüter).
func _hearth(g: Vector3) -> void:
	_box(Vector3(0.9, 0.55, 0.7), g, "stone")
	_box(Vector3(0.6, 0.08, 0.45), g + Vector3(0, 0.55, 0.08), "ember")
	_box(Vector3(0.5, 0.4, 0.45), g + Vector3(0, 0.55, -0.12), "stone")
	_frustum(g + Vector3(0, 0.95, -0.12), 0.24, 0.17, 0.95, "stone", 4)
	_smoke(g + Vector3(0, 2.0, -0.12), 0.9)


## Körük: ahşap gövde + deri torba.
func _bellows(g: Vector3) -> void:
	var body := _part(_model, Vector3(0.5, 0.12, 0.3), g + Vector3(0, 0.45, 0), _material("timber"))
	body.rotation.z = 0.35
	var bag := _part(_model, Vector3(0.36, 0.1, 0.26), g + Vector3(0.02, 0.57, 0), _material("horse"))
	bag.rotation.z = 0.35
	_box(Vector3(0.08, 0.45, 0.08), g, "timber")
