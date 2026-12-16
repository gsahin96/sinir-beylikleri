extends RomanModel
## Roma köyünün meydan ve sokak dekorları (2026-12-16; visuals.json › roma:village_town.params.decor): heykelli
## mermer çeşme, keten tenteli tezgâh, amfora yığınları, tunç mangal (gece yanar), mermer sıra, alçak taş duvarlı bostan.


func _decor_well(_item: Dictionary) -> void:
	_cylinder(Vector3.ZERO, 0.55, 0.2, "marble", 12)
	_cylinder(Vector3(0, 0.14, 0), 0.47, 0.06, "water", 12)
	_statue(Vector3(0, 0.0, 0), 1.0)


func _decor_stall(_item: Dictionary) -> void:
	_box(Vector3(0.9, 0.4, 0.55), Vector3.ZERO, "timber")
	for p: Vector3 in [Vector3(-0.25, 0.4, 0), Vector3(0.0, 0.4, 0.05), Vector3(0.25, 0.4, -0.02)]:
		_amphora(p * Vector3(1, 0, 1) + Vector3(0, 0.4, 0))
	for sx: float in [-0.45, 0.45]:
		_box(Vector3(0.05, 0.95, 0.05), Vector3(sx, 0, -0.27), "timber")
	var awning := _part(_model, Vector3(1.05, 0.04, 0.85), Vector3(0, 0.95, 0.1), _material("canvas"))
	awning.rotation.x = 0.22


func _decor_barrels(_item: Dictionary) -> void:
	for p: Vector3 in [Vector3(-0.18, 0, 0), Vector3(0.12, 0, 0.08), Vector3(0, 0, -0.2), Vector3(0.28, 0, -0.18)]:
		_amphora(p)


func _decor_lamp(_item: Dictionary) -> void:
	for k in 3:
		var a := TAU * k / 3.0
		var leg := _part(_model, Vector3(0.04, 0.85, 0.04), Vector3(cos(a) * 0.12, 0, sin(a) * 0.12), _material("bronze"))
		leg.rotation = Vector3(sin(a) * 0.15, 0, -cos(a) * 0.15)
	_cylinder(Vector3(0, 0.8, 0), 0.17, 0.1, "bronze", 8)
	_cylinder(Vector3(0, 0.88, 0), 0.13, 0.06, "lamp", 8)
	_decor_light(Vector3(0, 1.05, 0))


func _decor_bench(_item: Dictionary) -> void:
	_box(Vector3(0.8, 0.08, 0.24), Vector3(0, 0.18, 0), "marble")
	for sx: float in [-0.3, 0.3]:
		_box(Vector3(0.12, 0.18, 0.2), Vector3(sx, 0, 0), "marble")


func _decor_fence_run(a: Vector3, b: Vector3) -> void:
	var size := Vector3(absf(b.x - a.x) + 0.12, 0.22, absf(b.z - a.z) + 0.12)
	_box(size, (a + b) / 2.0, "stone")
