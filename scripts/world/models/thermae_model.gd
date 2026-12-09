extends RomanModel
## Thermae (Roma'da Hamam): yaralı askerlerin iyileştiği hamam. Referans: assets/buildings/roma/hamam_1..3.png.
## Aşamalar: 1 kiremit çatılı küçük hamam, sütunlu giriş, ocak ve bacası; 2 kubbeli sıcaklık, alınlıklı sütunlu giriş,
## yan tonozlu odalar, ocak, küçük havuz; 3 büyük orta kubbe ve iki küçük kubbe, sütunlu avlu ve açık havuz.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_bath(y)
		2:
			_build_domed(y)
		3:
			_build_thermae(y)


## Ocak (praefurnium): küçük taş blok, korlu ağız, baca.
func _furnace(g: Vector3, chimney: float = 0.8) -> void:
	_box(Vector3(0.5, 0.5, 0.5), g, "stone")
	_arch(g + Vector3(0, 0, 0.25), 0.22, 0.28, Vector3.BACK, "ember")
	_chimney(g + Vector3(0, 0.5, -0.05), chimney, 0.2)


## Davul üstünde kubbe.
func _drum_dome(g: Vector3, r: float, drum: float, material: String = "plaster") -> void:
	_cylinder(g, r, drum, material, 12)
	_dome(g + Vector3(0, drum, 0), r, "roof")


func _build_bath(y: float) -> void:
	var c := Vector3(-0.15, y, -0.4)
	_house(c, 1.7, 1.4, 1.0, false, "plaster", 0.42)
	_portico(Vector3(0.1, y, 0.75), 0.9, 0.45, 0.75, 2, 0.24, 0.06)
	_door(Vector3(0.1, y, 0.3), 0.32, 0.55, Vector3.BACK)
	_window(Vector3(0.71, y + 0.8, -0.4), Vector3.RIGHT, 0.22, 0.24)
	_furnace(Vector3(-1.2, y, 0.55), 0.7)
	_log_pile(Vector3(-1.2, y, 1.1), 0.5, 1)
	_top = 1.6


func _build_domed(y: float) -> void:
	# Orta blok ve büyük kubbe.
	var c := Vector3(-0.2, y, -0.5)
	_box(Vector3(1.5, 0.95, 1.5), c, "plaster")
	_drum_dome(c + Vector3(0, 0.95, 0), 0.62, 0.22)
	# Yan tonozlu odalar (sağ ve arka).
	_house(Vector3(1.05, y, -0.5), 0.9, 1.2, 0.7, false, "plaster", 0.32)
	_house(Vector3(-0.2, y, -1.5), 1.2, 0.5, 0.6, false, "plaster", 0.25)
	# Alınlıklı sütunlu giriş (+z).
	_portico(Vector3(-0.2, y, 0.75), 1.1, 0.5, 0.85, 4, 0.3, 0.06)
	_door(Vector3(-0.2, y, 0.26), 0.36, 0.6, Vector3.BACK)
	# Ocak ve küçük havuz.
	_furnace(Vector3(-1.4, y, 0.2), 0.9)
	_box(Vector3(0.7, 0.18, 0.5), Vector3(0.95, y, 0.8), "marble")
	_box(Vector3(0.58, 0.04, 0.38), Vector3(0.95, y + 0.15, 0.8), "water")
	_top = 2.05


func _build_thermae(y: float) -> void:
	_paving(Vector2(3.6, 3.6), Vector3(0, y, 0))
	# Ana yapı ve büyük orta kubbe.
	var c := Vector3(-0.55, y, -0.6)
	_box(Vector3(1.9, 1.05, 1.9), c, "marble")
	_drum_dome(c + Vector3(0, 1.05, 0), 0.75, 0.28, "marble")
	_box(Vector3(0.14, 0.2, 0.14), c + Vector3(0, 1.85, 0), "gold")
	# İki küçük kubbeli oda (sol ön ve sağ arka).
	_box(Vector3(0.9, 0.8, 0.9), Vector3(-1.2, y, 0.65), "marble")
	_drum_dome(Vector3(-1.2, y + 0.8, 0.65), 0.38, 0.12, "marble")
	_box(Vector3(0.9, 0.8, 0.9), Vector3(0.95, y, -1.2), "marble")
	_drum_dome(Vector3(0.95, y + 0.8, -1.2), 0.38, 0.12, "marble")
	# Ana girişte alınlık.
	_portico(Vector3(-0.55, y, 0.75), 0.9, 0.42, 0.85, 4, 0.28, 0.06)
	# Sütunlu avlu ve açık havuz (sağ ön).
	var pool := Vector3(0.85, y, 0.6)
	_box(Vector3(1.3, 0.12, 1.3), pool, "marble")
	_box(Vector3(1.0, 0.04, 1.0), pool + Vector3(0, 0.1, 0), "water")
	_colonnade(Vector3(0.15, y, 1.4), Vector3(1.6, y, 1.4), 5, 0.8, 0.06)
	_colonnade(Vector3(1.6, y, -0.2), Vector3(1.6, y, 1.4), 5, 0.8, 0.06)
	_box(Vector3(1.6, 0.1, 0.25), Vector3(0.88, y + 0.8, 1.4), "marble")
	_box(Vector3(0.25, 0.1, 1.7), Vector3(1.6, y + 0.8, 0.6), "marble")
	_furnace(Vector3(-1.5, y, -1.45), 1.0)
	_statue(Vector3(0.2, y, -0.1), 0.8)
	_top = 2.15
