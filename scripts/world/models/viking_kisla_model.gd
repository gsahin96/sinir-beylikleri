extends "res://scripts/world/models/viking_model.gd"
## Herskali (Kışla; çizim assets/buildings/viking/kisla_*.png). Aşamalar: 1 saman damlı küçük koğuş, talim kütükleri,
## kalkanlı silah askısı; 2 örgü çitle çevrili avlu, saman damlı koğuş, nişan tahtası, talim kütükleri, kapı; 3 kazık
## çitle çevrili, ejder başlı, kalkan sıralı padavra damlı büyük koğuş, arka köşede gözetleme kulesi, kapı.


## Talim kütüğü: kısa direk, kol çıtası.
func _training_post(g: Vector3) -> void:
	_cylinder(g, 0.08, 0.7, "wood", 6)
	_box(Vector3(0.4, 0.06, 0.06), g + Vector3(0, 0.5, 0), "wood_dark")


## Nişan tahtası: ayaklı yuvarlak hedef (+z'ye bakar).
func _target(g: Vector3) -> void:
	for sx: float in [-1.0, 1.0]:
		var leg := _part(_model, Vector3(0.05, 0.75, 0.05), g + Vector3(sx * 0.18, 0, -0.08), _material("wood_dark"))
		leg.rotation.z = sx * 0.2
	var r := 0.3
	for layer: Array in [[r, "hay", 0.0], [r * 0.66, "shield_red", 0.015], [r * 0.33, "shield_white", 0.03]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = float(layer[0])
		mesh.bottom_radius = float(layer[0])
		mesh.height = 0.06
		mesh.radial_segments = 12
		mesh.rings = 1
		var disc := _mesh(_model, mesh, g + Vector3(0, 0.62, float(layer[2])), _material(layer[1]))
		disc.rotation.x = PI / 2.0


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			var c := Vector3(-0.45, y, -0.45)
			var top := _hall(c, 2.6, 2.0, 1.2, false, "thatch", 1.3, 0.22)
			var wall := c + Vector3(0, 0.22, 0)
			_v_door(wall + Vector3(-0.4, 0, 1.0), 0.55, 0.95, Vector3.BACK)
			_window(wall + Vector3(0.6, 1.0, 1.0), Vector3.BACK)
			_window(wall + Vector3(1.3, 1.0, 0.0), Vector3.RIGHT)
			_training_post(Vector3(0.2, y, 1.3))
			_training_post(Vector3(-0.6, y, 1.5))
			_weapon_rack(Vector3(1.4, y, 0.6), false)
			_torch(Vector3(0.6, y, 0.85))
			_top = top
		2:
			var c := Vector3(-0.45, y, -0.65)
			var top := _hall(c, 2.8, 2.1, 1.3, false, "thatch", 1.4, 0.22)
			var wall := c + Vector3(0, 0.22, 0)
			_v_door(wall + Vector3(-0.3, 0, 1.05), 0.6, 1.0, Vector3.BACK)
			_window(wall + Vector3(0.75, 1.05, 1.05), Vector3.BACK)
			_window(wall + Vector3(1.4, 1.05, 0.0), Vector3.RIGHT)
			var e := 1.85
			_wattle(Vector3(-e, y, e), Vector3(-0.3, y, e), 0.4)
			_wattle(Vector3(0.5, y, e), Vector3(e, y, e), 0.4)
			_wattle(Vector3(e, y, e), Vector3(e, y, -e), 0.4)
			_wattle(Vector3(-e, y, e), Vector3(-e, y, 0.5), 0.4)
			# Kapı: iki dikme ve üst kiriş.
			for x: float in [-0.35, 0.55]:
				_box(Vector3(0.1, 0.95, 0.1), Vector3(x, y, e), "wood_dark")
			_box(Vector3(1.1, 0.1, 0.12), Vector3(0.1, y + 0.9, e), "wood_dark")
			_target(Vector3(1.2, y, 0.7))
			_training_post(Vector3(-0.8, y, 1.1))
			_training_post(Vector3(0.1, y, 1.0))
			_torch(Vector3(0.7, y, 1.6))
			_top = top
		3:
			var c := Vector3(-0.35, y, -0.55)
			var top := _hall(c, 2.7, 2.2, 1.5, true, "shingle", 1.85, 0.3, true)
			var wall := c + Vector3(0, 0.3, 0)
			_v_door(wall + Vector3(0, 0, 1.1), 0.65, 1.1, Vector3.BACK)
			_shield_row(wall + Vector3(-0.95, 1.5, 1.12), wall + Vector3(0.95, 1.5, 1.12), 4, Vector3.BACK, 0.15)
			_shield_row(wall + Vector3(1.37, 1.1, -0.8), wall + Vector3(1.37, 1.1, 0.8), 3, Vector3.RIGHT, 0.15)
			_window(wall + Vector3(1.35, 0.7, 0.0), Vector3.RIGHT)
			_watch_tower(Vector3(1.25, y, -1.25), 1.9, 0.8)
			var e := 1.88
			_palisade(Vector3(-e, y, e), Vector3(-0.45, y, e), 0.95)
			_palisade(Vector3(0.55, y, e), Vector3(e, y, e), 0.95)
			_palisade(Vector3(e, y, e), Vector3(e, y, -0.6), 0.95)
			_palisade(Vector3(-e, y, e - 0.2), Vector3(-e, y, -e), 0.95)
			_palisade(Vector3(-e, y, -e), Vector3(0.6, y, -e), 0.95)
			# Kapı evi: iki kalın direk, üstte kiriş, sancak.
			for x: float in [-0.5, 0.6]:
				_cylinder(Vector3(x, y, e), 0.11, 1.35, "wood_dark", 6)
			_box(Vector3(1.35, 0.14, 0.2), Vector3(0.05, y + 1.25, e), "wood_dark")
			_torch(Vector3(-0.75, y, 1.6))
			_torch(Vector3(0.85, y, 1.6))
			_top = maxf(top, y + 3.3)
