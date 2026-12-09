extends RomanModel
## Bibliotheca (Roma'da Medrese): araştırmanın yapıldığı kütüphane ve okul. Referans:
## assets/buildings/roma/medrese_1..3.png. Aşamalar: 1 sütunlu girişli küçük okuma salonu, içinde tomar rafları;
## 2 iki katı da sütunlu kütüphane, avlu duvarı, çeşme, serviler; 3 Efes'teki Celsus Kütüphanesi'nden esinli anıtsal
## cephe: iki kat çift sütunlar, nişlerde heykeller, geniş merdiven, yanda revaklı avlu ve çeşme.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_reading_hall(y)
		2:
			_build_library(y)
		3:
			_build_celsus(y)


## Tomar rafı (duvara yaslı, x boyunca): koyu çerçeve, gözlerde krem tomarlar.
func _scroll_shelf(g: Vector3, w: float = 0.5) -> void:
	_box(Vector3(w, 0.6, 0.12), g, "door")
	for row in 3:
		for k in 3:
			_box(Vector3(w / 4.0, 0.08, 0.06), g + Vector3(-w / 3.0 + k * w / 3.0, 0.08 + row * 0.18, 0.05), "marble")


## Bir katın cephesi: `count` çift sütun, aralarında nişte heykel; `front` katın zemin ortası (+z yüzü).
func _paired_storey(front: Vector3, w: float, h: float, count: int, statues: bool) -> void:
	_box(Vector3(w, 0.08, 0.4), front + Vector3(0, 0, -0.1), "marble")
	for i in count:
		var x := -w / 2.0 + (i + 0.5) * w / count
		for dx: float in [-0.09, 0.09]:
			_column(front + Vector3(x + dx, 0.08, 0.05), h, 0.055)
		if statues and i < count - 1:
			var nx := x + w / count / 2.0
			_arch(front + Vector3(nx, 0.2, -0.2), 0.24, h * 0.7, Vector3.BACK, "stone_dark")
			_box(Vector3(0.1, h * 0.45, 0.08), front + Vector3(nx, 0.25, -0.12), "marble")
			_box(Vector3(0.08, 0.08, 0.08), front + Vector3(nx, 0.25 + h * 0.45, -0.12), "marble")
	_box(Vector3(w + 0.1, 0.12, 0.45), front + Vector3(0, 0.08 + h, -0.1), "marble")


func _build_reading_hall(y: float) -> void:
	var c := Vector3(0, y, -0.55)
	_house(c, 1.6, 1.5, 1.0, true, "plaster", 0.45)
	_portico(Vector3(0, y, 0.6), 1.0, 0.45, 0.8, 2, 0.3, 0.07)
	# Açık kapıdan görünen raflar.
	_box(Vector3(0.5, 0.65, 0.04), Vector3(0, y, 0.21), "glass")
	_scroll_shelf(Vector3(0, y, 0.12), 0.44)
	_window(Vector3(0.81, y + 0.8, -0.55), Vector3.RIGHT, 0.22, 0.28)
	_cypress(Vector3(-1.2, y, 0.6), 1.1)
	_top = 1.55


func _build_library(y: float) -> void:
	_paving(Vector2(3.4, 3.4), Vector3(0, y, 0))
	# İki katlı kütüphane, her katta sütunlar.
	var c := Vector3(-0.35, y, -0.75)
	_box(Vector3(2.0, 1.7, 1.3), c, "marble")
	_box(Vector3(2.05, 0.1, 1.35), c + Vector3(0, 0.85, 0), "stone")
	_gable(2.2, 1.5, 0.45, y + 1.7, Vector3(c.x, 0, c.z), false, "roof", "marble")
	_colonnade(Vector3(c.x - 0.85, y, c.z + 0.75), Vector3(c.x + 0.85, y, c.z + 0.75), 5, 0.8, 0.06)
	_colonnade(Vector3(c.x - 0.85, y + 0.9, c.z + 0.75), Vector3(c.x + 0.85, y + 0.9, c.z + 0.75), 5, 0.75, 0.05)
	_box(Vector3(2.0, 0.08, 0.3), Vector3(c.x, y + 0.82, c.z + 0.75), "marble")
	_door(Vector3(c.x, y, c.z + 0.65), 0.36, 0.6, Vector3.BACK)
	for x: float in [-0.75, -0.35, 0.05]:
		_window(Vector3(c.x + 0.4 + x, y + 1.55, c.z + 0.65), Vector3.BACK, 0.16, 0.26)
	# Avlu duvarı, çeşme, serviler.
	_box(Vector3(0.14, 0.4, 1.7), Vector3(1.55, y, 0.6), "marble")
	_box(Vector3(1.3, 0.4, 0.14), Vector3(0.95, y, 1.5), "marble")
	_fountain(Vector3(0.7, y, 0.65), 0.32)
	_cypress(Vector3(1.2, y, -0.6), 1.3)
	_cypress(Vector3(-1.4, y, 0.9), 1.1)
	_top = 2.25


func _build_celsus(y: float) -> void:
	_paving(Vector2(3.7, 3.7), Vector3(0, y, 0))
	# Arkadaki yapı gövdesi ve çatısı.
	var c := Vector3(-0.3, y, -0.9)
	_box(Vector3(2.4, 2.0, 1.3), c, "marble")
	_gable(2.5, 1.45, 0.4, y + 2.0, Vector3(c.x, 0, c.z), false, "roof", "marble")
	# Anıtsal iki katlı cephe (+z), kaide ve geniş merdiven.
	var front := Vector3(c.x, y + 0.3, c.z + 0.85)
	_box(Vector3(2.6, 0.3, 0.6), Vector3(c.x, y, c.z + 0.75), "marble")
	_paired_storey(front, 2.4, 0.85, 4, true)
	_paired_storey(front + Vector3(0, 0.98, 0), 2.4, 0.72, 4, false)
	# Üst katta çift sütunların üstünde küçük alınlıklar.
	for x: float in [-0.9, 0.9]:
		_gable(0.5, 0.36, 0.18, front.y + 0.98 + 0.84, Vector3(c.x + x, 0, front.z - 0.08), true, "marble", "marble")
	_door(Vector3(c.x, y + 0.38, front.z - 0.25), 0.36, 0.62, Vector3.BACK)
	_steps(Vector3(c.x, y, front.z + 0.75), 2.0, 3, 0.1, 0.18)
	# Yanda revaklı avlu, çeşme, servi.
	_colonnade(Vector3(1.6, y, -1.0), Vector3(1.6, y, 1.4), 6, 0.85, 0.06)
	_box(Vector3(0.3, 0.1, 2.5), Vector3(1.6, y + 0.85, 0.2), "marble")
	_gable(0.5, 2.6, 0.18, y + 0.95, Vector3(1.6, 0, 0.2), true, "roof", "marble")
	_fountain(Vector3(1.0, y, 1.25), 0.3)
	_cypress(Vector3(-1.55, y, 1.35), 1.2)
	_statue(Vector3(-1.2, y, 1.4), 0.8)
	_top = 2.45
