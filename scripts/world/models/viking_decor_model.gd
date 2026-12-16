extends "res://scripts/world/models/viking_model.gd"
## Viking köyünün meydan ve sokak dekorları (2026-12-16; visuals.json › viking:village_town.params.decor): çimen
## damlı taş kuyu, deri ve kalkan tezgâhı, meşaleler (gece yanar), kütük sıra, örgü çitli bostan, run taşı.


func _decor_well(_item: Dictionary) -> void:
	_cylinder(Vector3.ZERO, 0.32, 0.34, "stone", 8)
	_cylinder(Vector3(0, 0.32, 0), 0.24, 0.03, "water", 8)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.07, 0.7, 0.07), Vector3(sx * 0.3, 0.3, 0), "wood_dark")
	_box(Vector3(0.66, 0.06, 0.06), Vector3(0, 0.98, 0), "wood_dark")
	_v_roof(0.8, 0.6, 0.3, 1.0, Vector3.ZERO, false, "turf")
	_rune_stone(Vector3(0.45, 0, 0.3), 0.55, Vector3.BACK)


func _decor_stall(_item: Dictionary) -> void:
	_box(Vector3(0.9, 0.4, 0.5), Vector3.ZERO, "wood")
	_box(Vector3(0.8, 0.06, 0.4), Vector3(0, 0.4, 0), "sack")
	for sx: float in [-0.45, 0.45]:
		_box(Vector3(0.07, 1.0, 0.07), Vector3(sx, 0, -0.22), "wood_dark")
	_box(Vector3(1.0, 0.06, 0.06), Vector3(0, 0.95, -0.22), "wood_dark")
	for x: float in [-0.25, 0.2]:
		_box(Vector3(0.32, 0.45, 0.03), Vector3(x, 0.45, -0.2), "hide")
	_shield(Vector3(0.62, 0.35, 0.05), Vector3.BACK, 0.16, "shield_red")


func _decor_lamp(_item: Dictionary) -> void:
	_torch(Vector3.ZERO, 1.0)
	_decor_light(Vector3(0, 1.05, 0))


func _decor_bench(_item: Dictionary) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.1
	mesh.bottom_radius = 0.1
	mesh.height = 0.8
	mesh.radial_segments = 6
	var log := _mesh(_model, mesh, Vector3(0, 0.2, 0), _material("timber"))
	log.rotation.z = PI / 2.0
	for sx: float in [-0.28, 0.28]:
		_box(Vector3(0.12, 0.12, 0.16), Vector3(sx, 0, 0), "stone")


func _decor_fence_run(a: Vector3, b: Vector3) -> void:
	_wattle(a, b, 0.34)
