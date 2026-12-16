extends "res://scripts/world/models/japan_model.gd"
## Japon köyünün meydan ve sokak dekorları (2026-12-16; visuals.json › japon:village_town.params.decor): damlı ahşap
## kuyu (ido), noren'li tezgâh, sake fıçıları ve pirinç balyaları, taş fenerler (gece yanar), kırmızı örtülü sıra,
## bambu çitli bostan.


func _decor_well(_item: Dictionary) -> void:
	_box(Vector3(0.6, 0.36, 0.6), Vector3.ZERO, "timber")
	_box(Vector3(0.48, 0.03, 0.48), Vector3(0, 0.34, 0), "water")
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.07, 0.75, 0.07), Vector3(sx * 0.32, 0.3, 0), "wood_dark")
	_kirizuma(0.95, 0.7, 0.25, 1.05, Vector3.ZERO)
	_tub(Vector3(0.42, 0, 0.32), 0.11, 0.16)
	_toro(Vector3(-0.42, 0, 0.36), 0.85)


func _decor_stall(_item: Dictionary) -> void:
	_box(Vector3(0.9, 0.42, 0.55), Vector3.ZERO, "wood_light")
	for p: Vector3 in [Vector3(-0.25, 0.42, 0), Vector3(0.05, 0.42, 0.05)]:
		_tub(p, 0.1, 0.14)
	for sx: float in [-0.45, 0.45]:
		for sz: float in [-0.27, 0.27]:
			_box(Vector3(0.05, 0.95, 0.05), Vector3(sx, 0, sz), "timber")
	_kirizuma(1.15, 0.85, 0.22, 0.95, Vector3.ZERO)
	_noren(Vector3(0, 0.9, 0.27), Vector3.BACK, 0.8, 0.22)


func _decor_barrels(_item: Dictionary) -> void:
	for p: Vector3 in [Vector3(-0.18, 0, 0), Vector3(0.16, 0, 0.06), Vector3(0, 0, -0.24)]:
		_tub(p, 0.15, 0.3)
	_bales(Vector3(0.1, 0, 0.35), 2, 0.11)


func _decor_hay(_item: Dictionary) -> void:
	_bales(Vector3(0, 0, 0), 3, 0.13)
	_bales(Vector3(0, 0.22, 0), 2, 0.13)


func _decor_lamp(_item: Dictionary) -> void:
	_toro(Vector3.ZERO, 1.3)
	_decor_light(Vector3(0, 0.65, 0))


func _decor_bench(_item: Dictionary) -> void:
	_box(Vector3(0.8, 0.06, 0.3), Vector3(0, 0.24, 0), "wood_light")
	_box(Vector3(0.82, 0.02, 0.32), Vector3(0, 0.3, 0), "red")
	for sx: float in [-0.32, 0.32]:
		_box(Vector3(0.06, 0.24, 0.26), Vector3(sx, 0, 0), "timber")


func _decor_fence_run(a: Vector3, b: Vector3) -> void:
	_bamboo_fence(a, b, 0.38)
