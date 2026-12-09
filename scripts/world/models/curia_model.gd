extends RomanModel
## Curia (Roma'da Elçilik): diplomasi ve ittifak meclisi. Referans: assets/buildings/roma/elcilik_1..3.png.
## Aşamalar: 1 kiremit beşik çatılı küçük salon, sütunlu giriş, kapıda iki sancak; 2 sütunlu revaklı ve alınlıklı
## mermer meclis, alçak avlu duvarı, üç sancak; 3 tunç kapılı büyük meclis, geniş merdiven, yan kanat, renkli sancak
## sırası ve çeşme.

const BANNER_COLORS := ["flag", "purple", "gold", "flag", "purple"]


## Renkli sancak: `_banner` ile aynı biçim, bezi verilen renkte.
func _color_banner(g: Vector3, color: String, height: float = 1.0) -> void:
	_box(Vector3(0.05, height, 0.05), g, "timber")
	_box(Vector3(0.09, 0.09, 0.09), g + Vector3(0, height, 0), "gold")
	_box(Vector3(0.32, 0.05, 0.05), g + Vector3(0, height - 0.1, 0.03), "timber")
	_box(Vector3(0.28, 0.42, 0.03), g + Vector3(0, height - 0.54, 0.05), color)


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_hall(y)
		2:
			_build_curia(y)
		3:
			_build_grand(y)


func _build_hall(y: float) -> void:
	var c := Vector3(0, y, -0.55)
	_house(c, 1.6, 1.5, 1.0, true, "plaster", 0.42)
	_portico(Vector3(0, y, 0.6), 0.9, 0.4, 0.75, 2, 0.26, 0.06)
	_door(Vector3(0, y, 0.21), 0.36, 0.6, Vector3.BACK)
	_window(Vector3(0.81, y + 0.8, -0.55), Vector3.RIGHT, 0.22, 0.26)
	_banner(Vector3(-0.75, y, 0.85), 1.0)
	_banner(Vector3(0.75, y, 0.85), 1.0)
	_top = 1.55


func _build_curia(y: float) -> void:
	_paving(Vector2(3.4, 3.4), Vector3(0, y, 0))
	# Kaide üstünde mermer meclis, önde dört sütunlu alınlıklı revak.
	var c := Vector3(0, y, -0.6)
	_box(Vector3(1.9, 0.2, 2.0), c + Vector3(0, 0, 0.2), "marble")
	_box(Vector3(1.6, 1.15, 1.4), c + Vector3(0, 0.2, -0.1), "marble")
	_gable(1.8, 1.6, 0.45, y + 1.35, Vector3(c.x, 0, c.z - 0.1), true, "roof", "marble")
	_portico(Vector3(0, y + 0.2, 0.55), 1.6, 0.55, 1.0, 4, 0.42, 0.07)
	_door(Vector3(0, y + 0.2, 0.0), 0.4, 0.7, Vector3.BACK)
	_steps(Vector3(0, y, 0.95), 1.2, 2, 0.1, 0.18)
	# Alçak avlu duvarı (önde, kapı açıklığı).
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(1.05, 0.35, 0.16), Vector3(sx * 1.15, y, 1.55), "marble")
		_box(Vector3(0.16, 0.35, 1.4), Vector3(sx * 1.62, y, 0.9), "marble")
	_banner(Vector3(-1.2, y, 1.2), 1.1)
	_banner(Vector3(1.2, y, 1.2), 1.1)
	_banner(Vector3(1.25, y, 0.1), 1.1)
	_cypress(Vector3(-1.35, y, -1.2), 1.2)
	_top = 2.0


func _build_grand(y: float) -> void:
	_paving(Vector2(3.7, 3.7), Vector3(0, y, 0))
	# Yüksek kaide, büyük meclis, altı sütunlu revak, tunç kapılar.
	var c := Vector3(-0.15, y, -0.75)
	_box(Vector3(2.3, 0.3, 2.1), c + Vector3(0, 0, 0.3), "marble")
	_box(Vector3(2.0, 1.35, 1.5), c + Vector3(0, 0.3, -0.05), "marble")
	_gable(2.2, 1.7, 0.5, y + 1.65, Vector3(c.x, 0, c.z - 0.05), true, "roof", "marble")
	_portico(Vector3(c.x, y + 0.3, 0.6), 2.1, 0.6, 1.15, 6, 0.48, 0.075)
	_box(Vector3(0.6, 0.85, 0.06), Vector3(c.x, y + 0.3, 0.02), "bronze_door")
	_box(Vector3(0.03, 0.85, 0.07), Vector3(c.x, y + 0.3, 0.03), "gold")
	_steps(Vector3(c.x, y, 1.2), 1.8, 3, 0.1, 0.18)
	# Yan kanat (sağ).
	_house(Vector3(1.35, y, -0.85), 0.8, 1.3, 1.0, true, "marble", 0.36)
	_window(Vector3(1.76, y + 0.8, -0.85), Vector3.RIGHT, 0.2, 0.28)
	# Renkli sancak sırası ve çeşme.
	for i in 5:
		_color_banner(Vector3(-1.6 + i * 0.4, y, 1.65), BANNER_COLORS[i], 1.15)
	_color_banner(Vector3(1.65, y, 0.2), "gold", 1.15)
	_color_banner(Vector3(1.65, y, 0.7), "flag", 1.15)
	_fountain(Vector3(1.05, y, 1.15), 0.3)
	_top = 2.25
