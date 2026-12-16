extends "res://scripts/world/models/viking_model.gd"
## Fjós (Viking Ağılı; 2026-12-16, medeniyete göre hayvancılık binaları). Aşamalar: 1 örgü çitli ağıl, çimen damlı
## küçük barınak, koyunlar, saman; 2 çimen damlı tahta ahır (kapı +z'de), örgü çitli ağıl, yalak, koyunlar ve öküz;
## 3 taş temelli saman damlı uzun ahır, yanında samanlık sundurması, geniş ağıl, koyun sürüsü, öküzler, run taşı.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_wattle_pen(y, 1.75)
			var c := Vector3(-1.0, y, -1.0)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.1, 0.85, 0.1), c + Vector3(sx * 0.6, 0, sz * 0.45), "wood_dark")
			_box(Vector3(1.3, 0.85, 0.08), c + Vector3(0, 0, -0.5), "wood")
			_v_roof(1.4, 1.1, 0.7, y + 0.85, Vector3(c.x, 0, c.z), false, "turf")
			_hay_pile(c + Vector3(0, 0, 0.05), 0.3)
			for p: Vector3 in [Vector3(0.3, y, 0.5), Vector3(-0.4, y, 0.9), Vector3(0.9, y, -0.2), Vector3(0.2, y, -0.6)]:
				_sheep(p, 1.0 if p.x < 0.5 else -1.0)
			_top = y + 1.6
		2:
			var c := Vector3(-0.6, y, -1.0)
			var top := _hall(c, 2.3, 1.4, 1.0, false, "turf", 0.95, 0.2)
			_v_door(c + Vector3(0.35, 0.2, 0.7), 0.55, 0.8, Vector3.BACK)
			_window(c + Vector3(1.15, 0.95, 0.0), Vector3.RIGHT)
			_wattle_pen(y, 1.8)
			_tub(Vector3(1.2, y, -1.0), 0.22, 0.22)
			for p: Vector3 in [Vector3(0.2, y, 0.45), Vector3(-0.6, y, 0.95), Vector3(0.8, y, 0.95), Vector3(-1.2, y, 0.35),
					Vector3(0.2, y, 1.35)]:
				_sheep(p, 1.0 if p.x < 0.5 else -1.0)
			_cow(Vector3(1.0, y, 0.2), -1.0)
			_top = top
		3:
			var c := Vector3(-0.45, y, -1.05)
			var top := _hall(c, 2.8, 1.5, 1.1, false, "thatch", 1.2, 0.3, true)
			_v_door(c + Vector3(-0.5, 0.3, 0.75), 0.6, 0.85, Vector3.BACK)
			_box(Vector3(0.55, 0.5, 0.06), c + Vector3(0.7, 0.75, 0.76), "door")   # yem kapağı
			_window(c + Vector3(1.4, 1.15, 0.0), Vector3.RIGHT)
			_wall_lamp(c + Vector3(0.05, 0.85, 0.76), Vector3.BACK)
			# Sağ arkada samanlık sundurması.
			var shed := Vector3(1.45, y, -1.35)
			for sz: float in [-1.0, 1.0]:
				_box(Vector3(0.1, 1.0, 0.1), shed + Vector3(0.3, 0, sz * 0.35), "wood_dark")
			_v_roof(0.8, 1.0, 0.5, y + 1.0, Vector3(shed.x, 0, shed.z), true, "turf")
			_hay_pile(shed + Vector3(-0.05, 0, 0), 0.3)
			_wattle_pen(y, 1.85, -0.15)
			_tub(Vector3(-1.4, y, 0.2), 0.22, 0.22)
			_rune_stone(Vector3(1.55, y, 0.2), 0.55, Vector3.BACK)
			for p: Vector3 in [Vector3(-0.3, y, 0.5), Vector3(-1.2, y, 0.95), Vector3(0.4, y, 0.95), Vector3(-0.5, y, 1.4),
					Vector3(0.95, y, 1.45), Vector3(1.4, y, 0.95)]:
				_sheep(p, 1.0 if p.x < 0.3 else -1.0)
			_cow(Vector3(0.6, y, 0.3), 1.0)
			_cow(Vector3(-1.1, y, 1.5), 1.0)
			_top = top


## Örgü çitli ağıl: arsayı çevreler, önde (+z) ortada kapı aralığı. `back` arka çitin kaydırması.
func _wattle_pen(y: float, e: float, back: float = 0.0) -> void:
	_wattle(Vector3(-e, y, -e + back), Vector3(e, y, -e + back), 0.4)
	_wattle(Vector3(-e, y, -e + back), Vector3(-e, y, e), 0.4)
	_wattle(Vector3(e, y, -e + back), Vector3(e, y, e), 0.4)
	_wattle(Vector3(-e, y, e), Vector3(-0.45, y, e), 0.4)
	_wattle(Vector3(0.45, y, e), Vector3(e, y, e), 0.4)
