extends RomanModel
## Macellum (Roma'da Pazar). Referans: assets/buildings/roma/pazar_1..3.png.
## Aşamalar: 1 çizgili tenteli iki tezgâh, sandıklar ve küpler; 2 kiremit damlı kanatlarla çevrili kare avlu, kemerli
## dükkân ağızları, ortada tezgâh; 3 dışı sütunlu büyük avlu, ortada kubbeli yuvarlak köşk (tholos) ve çeşme.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_stalls(y)
		2:
			_build_court(y)
		3:
			_build_macellum(y)


func _build_stalls(y: float) -> void:
	_stall(Vector3(-0.75, y, -0.55))
	_stall(Vector3(0.75, y, -0.55))
	_box(Vector3(0.9, 0.36, 0.45), Vector3(0.1, y, 0.85), "timber")
	_crates([Vector3(-1.3, y, 0.5), Vector3(1.35, y, 0.45)], 0.3, "timber")
	_amphora(Vector3(-0.2, y, 0.85))
	_amphora(Vector3(0.35, y, 0.85))
	_sacks(Vector3(-0.9, y, 1.15), 2)
	_top = 1.15


## Kanatların avluya bakan yüzlerinde kemerli dükkân ağızları ve öndeki kemerli giriş.
func _shop_arches(y: float, half: float, h: float) -> void:
	for x: float in [-0.95, 0.95]:
		_arch(Vector3(x, y, half), 0.42, h * 0.75, Vector3.BACK, "door")
	for z: float in [-0.7, 0.4]:
		_arch(Vector3(half, y, z), 0.42, h * 0.75, Vector3.RIGHT, "door")


func _build_court(y: float) -> void:
	var outer := 3.3
	var h := 0.85
	_paving(Vector2(outer, outer), Vector3(0, y, 0))
	_ring_wings(Vector3(0, y, 0), outer, 0.8, h, "plaster", 0.7)
	_shop_arches(y, outer / 2.0, h)
	_stall(Vector3(0, y, -0.05), 0.7, 0.5)
	_amphora(Vector3(-0.35, y, 0.45))
	_top = h + 0.32


func _build_macellum(y: float) -> void:
	var outer := 3.3
	var h := 0.95
	_paving(Vector2(3.7, 3.7), Vector3(0, y, 0))
	_ring_wings(Vector3(0, y, 0), outer, 0.75, h, "marble", 0.7)
	_shop_arches(y, outer / 2.0, h)
	# Ön yüzde sütun dizisi (geçidin iki yanında).
	var front := outer / 2.0 + 0.14
	_colonnade(Vector3(-1.6, y, front), Vector3(-0.45, y, front), 4, h, 0.07)
	_colonnade(Vector3(0.45, y, front), Vector3(1.6, y, front), 4, h, 0.07)
	_box(Vector3(outer + 0.1, 0.1, 0.22), Vector3(0, y + h, front), "marble")
	# Ortada tholos: basamaklı yuvarlak kaide, sütun halkası, kubbe; içinde çeşme.
	_cylinder(Vector3(0, y, 0), 0.62, 0.12, "marble", 12)
	for i in 6:
		var a := TAU * i / 6.0
		_column(Vector3(cos(a) * 0.48, y + 0.12, sin(a) * 0.48), 0.85, 0.06)
	_cylinder(Vector3(0, y + 0.97, 0), 0.6, 0.1, "marble", 12)
	_dome(Vector3(0, y + 1.07, 0), 0.6, "roof")
	_box(Vector3(0.1, 0.18, 0.1), Vector3(0, y + 1.65, 0), "gold")
	_fountain(Vector3(0, y + 0.12, 0), 0.26)
	_top = 1.85
