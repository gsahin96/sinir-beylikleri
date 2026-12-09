extends RomanModel
## Figlina (Roma'da Kiremithane): tuğla ve kiremit atölyesi. Referans: assets/buildings/roma/kiremithane_1..3.png.
## Aşamalar: 1 korlu kubbeli kil fırını, odunluk sundurması, kil yığını, tuğlalar; 2 bacalı kare taş fırın, raflı
## kurutma sundurması, tuğla yığınları; 3 iki kubbeli fırın ve yüksek tuğla baca, uzun kurutma sundurması, kiremit
## yığınları ve küpler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_kiln(y)
		2:
			_build_works(y)
		3:
			_build_figlina(y)


## Kurutma rafı: üç kat tahta, üstlerinde tuğla/kiremit sıraları (x boyunca).
func _drying_rack(g: Vector3, w: float = 0.9, material: String = "brick") -> void:
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 0.75, 0.3), g + Vector3(sx * w / 2.0, 0, 0), "timber")
	for i in 3:
		var shelf_y := 0.12 + i * 0.24
		_box(Vector3(w, 0.03, 0.3), g + Vector3(0, shelf_y, 0), "timber")
		for k in 4:
			_box(Vector3(w / 5.0, 0.06, 0.2), g + Vector3(-w / 2.0 + (k + 0.6) * w / 4.4, shelf_y + 0.03, 0), material)


## Kiremit yığını (kırmızı, kiremit renginde).
func _tiles(g: Vector3) -> void:
	_box(Vector3(0.42, 0.06, 0.42), g, "timber")
	_box(Vector3(0.36, 0.22, 0.36), g + Vector3(0, 0.06, 0), "roof")


func _build_kiln(y: float) -> void:
	_kiln(Vector3(-0.45, y, -0.25), 0.62)
	_shed(Vector3(0.75, y, -0.7), 0.9, 1.0, 0.9, true, 0.3)
	_log_pile(Vector3(0.75, y, -0.75), 0.7, 2)
	_mound(Vector3(1.15, y, 0.6), 0.4, 0.3, "clay")
	_bricks(Vector3(-0.6, y, 1.0))
	_bricks(Vector3(0.1, y, 1.15))
	_box(Vector3(0.3, 0.05, 0.12), Vector3(0.5, y, 0.95), "brick")
	_top = 1.25


func _build_works(y: float) -> void:
	# Kare taş fırın, korlu ağız, baca.
	var kiln := Vector3(-0.75, y, -0.45)
	_box(Vector3(1.15, 0.3, 1.05), kiln, "stone")
	_box(Vector3(1.1, 0.6, 1.0), kiln + Vector3(0, 0.3, 0), "brick")
	_box(Vector3(1.2, 0.08, 1.1), kiln + Vector3(0, 0.9, 0), "stone_dark")
	_arch(kiln + Vector3(0, 0, 0.5), 0.36, 0.45, Vector3.BACK, "ember")
	_chimney(kiln + Vector3(0, 0.98, -0.1), 0.5, 0.3)
	# Kurutma sundurması ve rafları.
	_shed(Vector3(0.75, y, -0.4), 1.2, 1.5, 1.05, true, 0.35)
	_drying_rack(Vector3(0.75, y, -0.85), 0.95)
	_drying_rack(Vector3(0.75, y, -0.15), 0.95)
	# Yığınlar ve su teknesi.
	_bricks(Vector3(-0.3, y, 0.85))
	_bricks(Vector3(0.25, y, 1.15))
	_bricks(Vector3(0.75, y, 0.75))
	_box(Vector3(0.6, 0.22, 0.3), Vector3(-1.1, y, 0.9), "stone")
	_box(Vector3(0.5, 0.04, 0.2), Vector3(-1.1, y + 0.2, 0.9), "water")
	_top = 1.5


func _build_figlina(y: float) -> void:
	# İki kubbeli fırın, aralarında yüksek baca.
	_kiln(Vector3(-0.95, y, -0.6), 0.6)
	_kiln(Vector3(0.1, y, -0.95), 0.5)
	_chimney(Vector3(-0.35, y, -1.25), 1.9, 0.34)
	# Uzun kurutma sundurması (sağda).
	_shed(Vector3(1.05, y, -0.6), 1.0, 1.6, 1.0, true, 0.32)
	_drying_rack(Vector3(1.05, y, -1.05), 0.8, "roof")
	_drying_rack(Vector3(1.05, y, -0.3), 0.8)
	# Kiremit ve tuğla yığınları, küpler, tezgâh.
	for p: Vector3 in [Vector3(-1.2, y, 0.65), Vector3(-0.65, y, 0.95), Vector3(-0.1, y, 1.25)]:
		_tiles(p)
	_bricks(Vector3(-0.15, y, 0.5))
	_bricks(Vector3(0.4, y, 0.95))
	for p: Vector3 in [Vector3(1.3, y, 1.2), Vector3(1.55, y, 1.0), Vector3(1.0, y, 1.35)]:
		_amphora(p)
	_box(Vector3(0.6, 0.35, 0.3), Vector3(-0.5, y, 0.2), "timber")
	_top = 2.0
