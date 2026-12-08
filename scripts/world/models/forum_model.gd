extends RomanModel
## Forum (Roma'da Merkez Konak). Referans: assets/buildings/roma/konak_1..3.png.
## Aşamalar: 1 avlulu küçük villa (domus), 2 alınlıklı sütunlu bazilika + yan kanat + heykelli meydan,
## 3 kaide üstünde tapınak, iki yanda sütunlu revaklar, heykel ve sancaklar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_villa(y)
		2:
			_build_basilica(y)
		3:
			_build_grand_forum(y)


## Aşama 1: aşı boyalı ev, kiremit çatı, sütunlu giriş sundurması; sağda alçak duvarlı avlu, havuz, servi.
func _build_villa(y: float) -> void:
	var house := Vector3(-0.55, y, -0.55)
	_box(Vector3(2.3, 0.15, 1.9), house, "stone")
	var hy := y + 0.15
	var wall_h := 1.2
	_box(Vector3(2.2, wall_h, 1.8), Vector3(house.x, hy, house.z), "plaster")
	_door(Vector3(house.x + 0.35, hy, house.z + 0.9), 0.4, 0.75, Vector3.BACK)
	_window(Vector3(house.x - 0.55, hy + 0.95, house.z + 0.9), Vector3.BACK, 0.2, 0.22)
	_window(Vector3(house.x + 1.1, hy + 0.95, house.z - 0.3), Vector3.RIGHT, 0.2, 0.22)
	_window(Vector3(house.x + 1.1, hy + 0.95, house.z + 0.4), Vector3.RIGHT, 0.2, 0.22)
	_gable(2.5, 2.1, 0.65, hy + wall_h, Vector3(house.x, 0, house.z), false, "roof", "plaster")
	# Giriş sundurması: iki sütun ve küçük alınlıklı çatı (önde, kapının solunda).
	var porch := Vector3(house.x - 0.45, hy, house.z + 1.25)
	_box(Vector3(0.9, 0.06, 0.7), Vector3(porch.x, hy - 0.06, porch.z - 0.05), "marble")
	for dx: float in [-0.32, 0.32]:
		_column(Vector3(porch.x + dx, hy, porch.z + 0.2), 0.8, 0.06)
	_gable(0.95, 0.8, 0.3, hy + 0.8, Vector3(porch.x, 0, porch.z), true, "roof", "marble")
	# Avlu: alçak duvar, havuz, servi.
	var court := Vector3(1.15, y, 0.55)
	_box(Vector3(1.5, 0.04, 2.6), court, "grass")
	_box(Vector3(0.12, 0.4, 2.6), Vector3(court.x + 0.7, y, court.z), "plaster")
	_box(Vector3(1.5, 0.4, 0.12), Vector3(court.x, y, court.z + 1.25), "plaster")
	_box(Vector3(0.75, 0.08, 0.6), Vector3(court.x - 0.05, y + 0.04, court.z + 0.35), "marble")
	_box(Vector3(0.6, 0.06, 0.45), Vector3(court.x - 0.05, y + 0.08, court.z + 0.35), "water")
	_cypress(Vector3(court.x + 0.35, y, court.z - 0.75), 1.3)
	_top = hy + wall_h + 0.65


## Aşama 2: mermer bazilika (kırmızı kaide kuşağı, önde altı sütunlu revak, alınlıklı çatı), sağda alçak kanat,
## önde döşeli meydan ve kaide üstünde heykel.
func _build_basilica(y: float) -> void:
	_paving(Vector2(4.0, 1.3), Vector3(0, y, 1.35))
	var hall := Vector3(-0.25, y, -0.45)
	var w := 2.2
	var d := 2.2
	var wall_h := 1.55
	_box(Vector3(w + 0.2, 0.18, d + 0.9), Vector3(hall.x, y, hall.z + 0.35), "marble")
	var hy := y + 0.18
	_box(Vector3(w, wall_h, d), Vector3(hall.x, hy, hall.z), "marble")
	_box(Vector3(w + 0.02, 0.3, d + 0.02), Vector3(hall.x, hy, hall.z), "trim")
	_door(Vector3(hall.x, hy, hall.z + d / 2.0), 0.5, 0.95, Vector3.BACK)
	for z: float in [-0.6, 0.0, 0.6]:
		_window(Vector3(hall.x + w / 2.0, hy + 1.25, hall.z + z), Vector3.RIGHT, 0.14, 0.28)
	# Revak: önde altı sütun.
	var front := hall.z + d / 2.0 + 0.62
	_colonnade(Vector3(hall.x - w / 2.0 + 0.12, hy, front), Vector3(hall.x + w / 2.0 - 0.12, hy, front), 6, wall_h, 0.085)
	_box(Vector3(w + 0.1, 0.14, 0.8), Vector3(hall.x, hy + wall_h, front - 0.32), "marble")
	_gable(w + 0.3, d + 1.0, 0.75, hy + wall_h + 0.14, Vector3(hall.x, 0, hall.z + 0.35), true, "roof", "marble")
	_steps(Vector3(hall.x, y, front + 0.4), 1.2, 2, 0.09, 0.16)
	# Yan kanat (sağda, alçak, kırmızı kaideli).
	var wing := Vector3(1.35, y, -0.75)
	_box(Vector3(0.8, 0.95, 1.6), wing, "marble")
	_box(Vector3(0.82, 0.25, 1.62), wing, "trim")
	_window(Vector3(wing.x + 0.4, y + 0.75, wing.z + 0.3), Vector3.RIGHT, 0.14, 0.24)
	_window(Vector3(wing.x + 0.4, y + 0.75, wing.z - 0.3), Vector3.RIGHT, 0.14, 0.24)
	_gable(1.0, 1.8, 0.4, y + 0.95, Vector3(wing.x, 0, wing.z), true, "roof", "marble")
	_statue(Vector3(-1.45, y + 0.04, 1.3))
	_top = hy + wall_h + 0.14 + 0.75


## Aşama 3: yüksek kaide üstünde tapınak (altı sütun, altın süslü alınlık), önde geniş merdiven, iki yanda
## kiremit çatılı sütunlu revaklar, meydanda heykel ve iki sancak.
func _build_grand_forum(y: float) -> void:
	_paving(Vector2(4.0, 4.0), Vector3(0, y, 0))
	var py := y + 0.04
	# Kaide (podium) ve tapınak.
	var temple := Vector3(0.0, py, -0.55)
	var podium_h := 0.42
	_box(Vector3(2.1, podium_h, 2.6), Vector3(temple.x, py, temple.z), "marble")
	_box(Vector3(2.12, 0.08, 2.62), Vector3(temple.x, py + podium_h - 0.08, temple.z), "stone")
	var ty := py + podium_h
	var cella_d := 1.5
	var col_h := 1.45
	_box(Vector3(1.6, col_h, cella_d), Vector3(temple.x, ty, temple.z - 0.5), "marble")
	_door(Vector3(temple.x, ty, temple.z - 0.5 + cella_d / 2.0), 0.45, 1.0, Vector3.BACK)
	var front := temple.z + 1.15
	_colonnade(Vector3(temple.x - 0.85, ty, front), Vector3(temple.x + 0.85, ty, front), 6, col_h, 0.085)
	_colonnade(Vector3(temple.x + 0.85, ty, front - 0.6), Vector3(temple.x + 0.85, ty, front - 0.6), 1, col_h, 0.085)
	_colonnade(Vector3(temple.x - 0.85, ty, front - 0.6), Vector3(temple.x - 0.85, ty, front - 0.6), 1, col_h, 0.085)
	var ey := ty + col_h
	_box(Vector3(1.95, 0.1, 2.5), Vector3(temple.x, ey, temple.z), "marble")
	_box(Vector3(1.97, 0.1, 2.52), Vector3(temple.x, ey + 0.1, temple.z), "trim")
	_box(Vector3(1.99, 0.05, 2.54), Vector3(temple.x, ey + 0.2, temple.z), "gold")
	_gable(2.15, 2.7, 0.75, ey + 0.25, Vector3(temple.x, 0, temple.z), true, "roof", "marble")
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.12, 0.16, 0.12), Vector3(temple.x + sx * 1.0, ey + 0.25, temple.z + 1.3), "gold")
	_box(Vector3(0.14, 0.18, 0.14), Vector3(temple.x, ey + 1.0, temple.z + 1.3), "gold")
	_steps(Vector3(temple.x, py, temple.z + 1.3 + 0.75), 1.3, 4, podium_h / 4.0, 0.18)
	# Yan revaklar: arka duvar + sütun dizisi + sırtı z boyunca kiremit çatı.
	for sx: float in [-1.0, 1.0]:
		var wall_x := sx * 1.85
		var col_x := sx * 1.38
		_box(Vector3(0.14, 1.1, 3.6), Vector3(wall_x, py, 0.0), "marble")
		_box(Vector3(0.16, 0.22, 3.62), Vector3(wall_x, py, 0.0), "trim")
		_colonnade(Vector3(col_x, py, -1.6), Vector3(col_x, py, 1.6), 6, 1.1, 0.07)
		_box(Vector3(0.66, 0.08, 3.7), Vector3((wall_x + col_x) / 2.0, py + 1.1, 0.0), "marble")
		_gable(0.8, 3.8, 0.3, py + 1.18, Vector3((wall_x + col_x) / 2.0, 0, 0.0), true, "roof", "marble")
	_statue(Vector3(0.0, py, 1.55), 1.1)
	_banner(Vector3(-0.75, py, 1.55))
	_banner(Vector3(0.75, py, 1.55))
	_top = ey + 0.25 + 0.75 + 0.1
