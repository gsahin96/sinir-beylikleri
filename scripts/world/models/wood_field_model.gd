extends FieldModel
## Ormanlık — 0 seyrek ağaçlar, 1 daha çok ağaç + kütükler + küçük kütük yığını,
## 2 sık orman + oduncu kulübesi + kütük yığını + balta kütüğü, 3 sık yaşlı orman + kamp (kulübe, yığınlar, hızar sehpası).


func _build_stage(stage: int, y: float) -> void:
	colors["plot"] = "#6F9A5A"
	var safe := _safe()
	var trees: int = [3, 6, 9, 11][stage]
	var camp := Vector3(0.1, y, 0.35)
	var clearing: float = [0.0, 0.5, 0.95, 1.05][stage]
	for i in trees:
		var p := _spot(i, y, 0.2, safe, camp, clearing)
		_tree(p, lerpf(0.8, 1.25 if stage == 3 else 1.1, _rand(i, 3)), i % 3 == 0)
	_top = 1.25 if stage == 3 else 1.1
	match stage:
		1:
			for i in 2:
				_stump(_spot(20 + i, y, 0.1, 0.6))
			_log_pile(camp + Vector3(0, 0, 0.1), 0.7, 1)
		2:
			_hut(camp + Vector3(-0.2, 0, -0.1), 0.8, 0.65, 0.55)
			_log_pile(camp + Vector3(0.55, 0, 0.45), 0.7, 2)
			_stump(camp + Vector3(-0.55, 0, 0.55))
			_box(Vector3(0.03, 0.22, 0.03), camp + Vector3(-0.55, 0.14, 0.55), "iron")  # balta
			for i in 2:
				_stump(_spot(30 + i, y, 0.9, safe))
		3:
			_hut(camp + Vector3(-0.35, 0, -0.2), 0.9, 0.7, 0.6)
			_log_pile(camp + Vector3(0.45, 0, 0.5), 0.8, 3)
			_log_pile(camp + Vector3(0.55, 0, -0.35), 0.7, 2)
			for sx: float in [-0.25, 0.25]:
				_box(Vector3(0.05, 0.25, 0.25), camp + Vector3(-0.5 + sx, 0, 0.62), "timber")
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.09
			mesh.bottom_radius = 0.09
			mesh.height = 0.8
			mesh.radial_segments = 6
			var saw_log := _mesh(_model, mesh, camp + Vector3(-0.5, 0.33, 0.62), _material("timber"))
			saw_log.rotation.z = PI / 2.0
			for i in 3:
				_stump(_spot(40 + i, y, 0.9, safe))
