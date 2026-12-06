extends BuildingModel
## Elçilik — low-poly. 1 badanalı küçük konuk evi + kapı önünde iki sancak, 2 taş zeminli iki katlı elçilik +
## kemerli kapı + alçak avlu duvarı + üç sancak, 3 kubbeli büyük elçilik + kemerli revak + yan kanat + sancak
## sırası + avluda çeşme. Sancakların farklı renkleri başka beyliklerle ilişkiyi anlatır.

## Sancak renkleri (palet anahtarları), sırayla.
const BANNER_COLORS: Array[String] = ["flag", "trim", "goods", "awning"]


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_box(Vector3(2.2, 0.2, 1.7), Vector3(-0.3, y, -0.6), "stone")
			_box(Vector3(2.0, 1.15, 1.5), Vector3(-0.3, y + 0.2, -0.6), "plaster")
			_timber_frame(2.0, 1.5, y + 0.2, 1.15, Vector3(-0.3, 0, -0.6))
			_door(Vector3(-0.3, y + 0.2, 0.15), 0.5, 0.85, Vector3.BACK)
			for x: float in [-0.95, 0.35]:
				_window(Vector3(x, y + 1.1, 0.17), Vector3.BACK, 0.28, 0.36)
			_window(Vector3(0.72, y + 1.1, -0.6), Vector3.RIGHT, 0.28, 0.36)
			_roof(2.4, 1.9, 0.6, y + 1.35, Vector3(-0.3, 0, -0.6))
			_banner(Vector3(-1.0, y, 1.0), 2.0, 0)
			_banner(Vector3(0.4, y, 1.0), 2.0, 1)
			_box(Vector3(0.8, 0.22, 0.28), Vector3(1.25, y, 0.6), "timber")  # bank
			_top = y + 2.0
		2:
			_box(Vector3(2.8, 1.25, 2.0), Vector3(-0.3, y, -0.6), "stone")
			_arch(Vector3(-0.3, y, 0.4), 0.7, 1.05, Vector3.BACK)
			for x: float in [-1.2, 0.6]:
				_window(Vector3(x, y + 1.0, 0.42), Vector3.BACK, 0.26, 0.34)
			_box(Vector3(2.95, 0.1, 2.15), Vector3(-0.3, y + 1.25, -0.6), "trim")
			_box(Vector3(2.8, 1.05, 2.0), Vector3(-0.3, y + 1.35, -0.6), "plaster")
			_timber_frame(2.8, 2.0, y + 1.35, 1.05, Vector3(-0.3, 0, -0.6))
			for x: float in [-1.2, -0.3, 0.6]:
				_window(Vector3(x, y + 2.2, 0.42), Vector3.BACK, 0.28, 0.38)
			for z: float in [-1.1, -0.1]:
				_window(Vector3(1.12, y + 2.2, z), Vector3.RIGHT, 0.28, 0.38)
			_roof(3.2, 2.4, 0.7, y + 2.4, Vector3(-0.3, 0, -0.6))
			# Alçak avlu duvarı, ortası açık.
			for x: float in [-1.35, 0.75]:
				_box(Vector3(0.9, 0.4, 0.18), Vector3(x, y, 1.65), "stone_dark")
			for i in 3:
				_banner(Vector3(-1.4 + i * 1.0, y, 1.1), 2.4, i)
			_top = y + 3.1
		3:
			# Ana bina, kubbe ve kasnak.
			_box(Vector3(2.6, 1.7, 2.2), Vector3(-0.5, y, -0.7), "stone")
			_box(Vector3(2.7, 0.1, 2.3), Vector3(-0.5, y + 1.7, -0.7), "trim")
			_cylinder(Vector3(-0.5, y + 1.8, -0.7), 0.85, 0.4, "plaster", 10)
			_dome(Vector3(-0.5, y + 2.2, -0.7), 0.85, "lead")
			_cylinder(Vector3(-0.5, y + 3.05, -0.7), 0.05, 0.35, "awning", 6)
			for z: float in [-1.3, -0.1]:
				_window(Vector3(0.82, y + 1.35, z), Vector3.RIGHT, 0.26, 0.5)
			# Kemerli revak (önde).
			_box(Vector3(2.6, 0.12, 0.8), Vector3(-0.5, y + 1.25, 0.8), "stone_dark")
			for x: float in [-1.7, -0.9, -0.1, 0.7]:
				_box(Vector3(0.16, 1.25, 0.16), Vector3(x, y, 1.12), "plaster")
			for x: float in [-1.3, -0.5, 0.3]:
				_arch(Vector3(x, y, 0.4), 0.5, 1.0, Vector3.BACK)
			_roof(2.8, 0.95, 0.3, y + 1.37, Vector3(-0.5, 0, 0.8), "roof_dark")
			# Yan kanat (arka sağ).
			_box(Vector3(1.0, 1.2, 1.4), Vector3(1.3, y, -1.1), "plaster")
			_timber_frame(1.0, 1.4, y, 1.2, Vector3(1.3, 0, -1.1))
			_window(Vector3(1.82, y + 0.95, -1.1), Vector3.RIGHT, 0.26, 0.34)
			_roof(1.2, 1.6, 0.45, y + 1.2, Vector3(1.3, 0, -1.1))
			# Ön kenarda sancak sırası, solunda çeşme.
			for i in 3:
				_banner(Vector3(0.2 + i * 0.6, y, 1.7), 2.6, i + 1)
			_cylinder(Vector3(-1.0, y, 1.6), 0.32, 0.22, "stone_dark", 10)
			_cylinder(Vector3(-1.0, y + 0.06, 1.6), 0.25, 0.18, "water", 10)
			_cylinder(Vector3(-1.0, y, 1.6), 0.06, 0.45, "stone", 6)
			_top = y + 3.4


## Direk + verilen renkte sancak (BANNER_COLORS sırasıyla); bayrak +x'e doğru uzanır.
func _banner(bottom: Vector3, height: float, color_index: int) -> void:
	var flag_size := Vector2(0.55, 0.38)
	_box(Vector3(0.06, height, 0.06), bottom, "timber")
	_box(Vector3(0.1, 0.08, 0.1), bottom + Vector3(0, height, 0), "awning")
	_box(Vector3(flag_size.x, flag_size.y, 0.04),
			bottom + Vector3(flag_size.x / 2.0 + 0.03, height - flag_size.y - 0.05, 0),
			BANNER_COLORS[color_index % BANNER_COLORS.size()])
