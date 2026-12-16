extends "res://scripts/world/models/viking_model.gd"
## Eldhús (Viking Aşhanesi; 2026-12-16). Aşamalar: 1 açık ocak, üç ayak üstünde kazan, örgü rüzgârlık, odun istifi;
## 2 saman damlı tahta mutfak (damdaki baca deliğinden duman), dışarıda ocak, sofra; 3 padavra damlı büyük mutfak evi,
## kil fırın, ocakta kazan, çevirme şişi, uzun sofra ve sıralar, fıçılar, fener direkleri.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_cauldron_hearth(Vector3(0.3, y, 0.3))
			_wattle(Vector3(-1.4, y, -0.8), Vector3(0.9, y, -0.8), 0.6)
			_woodpile(Vector3(-0.8, y, -1.3), 0.8)
			_box(Vector3(0.9, 0.35, 0.35), Vector3(-0.9, y, 0.6), "wood")   # tezgâh
			_tub(Vector3(1.2, y, -0.4), 0.18, 0.22)
			_top = y + 1.2
		2:
			var c := Vector3(-0.6, y, -1.0)
			var top := _hall(c, 2.2, 1.4, 1.0, false, "thatch", 1.0, 0.2)
			_v_door(c + Vector3(0.35, 0.2, 0.7), 0.55, 0.8, Vector3.BACK)
			_window(c + Vector3(1.1, 0.95, 0.0), Vector3.RIGHT)
			_smoke(Vector3(c.x - 0.3, top + 0.05, c.z), 0.8)   # damdaki baca deliği
			_cauldron_hearth(Vector3(1.0, y, 0.8))
			_table(Vector3(-0.6, y, 1.0), 1.1)
			_woodpile(Vector3(1.2, y, -1.4), 0.7)
			_top = top
		3:
			var c := Vector3(-0.5, y, -1.1)
			var top := _hall(c, 2.6, 1.4, 1.15, false, "shingle", 1.1, 0.3)
			_v_door(c + Vector3(-0.5, 0.3, 0.7), 0.6, 0.9, Vector3.BACK)
			_window(c + Vector3(0.55, 1.2, 0.7), Vector3.BACK)
			_window(c + Vector3(1.3, 1.2, 0.0), Vector3.RIGHT)
			_wall_lamp(c + Vector3(0.1, 0.95, 0.71), Vector3.BACK)
			_smoke(Vector3(c.x - 0.4, top + 0.05, c.z), 0.8)
			_clay_kiln(Vector3(1.35, y, -0.55), 0.38)
			_cauldron_hearth(Vector3(1.25, y, 0.75))
			# Çevirme şişi: iki çatal direk ve şiş.
			for z: float in [1.2, 1.75]:
				_box(Vector3(0.06, 0.6, 0.06), Vector3(0.55, y, z), "wood_dark")
			_box(Vector3(0.05, 0.05, 0.7), Vector3(0.55, y + 0.55, 1.47), "iron")
			_box(Vector3(0.2, 0.16, 0.3), Vector3(0.55, y + 0.47, 1.47), "hide")
			_table(Vector3(-0.8, y, 0.95), 1.4)
			_goods(Vector3(-1.5, y, 1.5))
			_torch(Vector3(1.65, y, 1.65), 0.9)
			_top = top


## Uzun sofra ve iki yanında sıralar (x boyunca).
func _table(g: Vector3, length: float) -> void:
	_box(Vector3(length, 0.4, 0.4), g, "plank")
	for sz: float in [-0.38, 0.38]:
		_box(Vector3(length - 0.1, 0.22, 0.16), g + Vector3(0, 0, sz), "wood")
