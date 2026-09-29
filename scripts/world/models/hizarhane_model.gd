extends BuildingModel
## Hızarhane — low-poly (stil denemesi) (en fazla seviye 5). 1 açık sundurma altında tezgâhta kütük,
## 2 büyük sundurma + tahta yığınları, 3 su çarklı hızar binası + kanal + kütük ve tahta yığınları.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_shed(Vector3(-0.2, y, -0.4), 2.2, 1.6, 1.2)
			_sawhorse(Vector3(-0.2, y, -0.4))
			_log_pile(Vector3(0.3, y, 1.2), 1.4, 2)
			_top = y + 1.2 + 0.5
		2:
			_shed(Vector3(-0.2, y, -0.5), 2.9, 1.9, 1.35)
			_sawhorse(Vector3(-0.5, y, -0.5))
			_planks(Vector3(0.9, y, -0.5), 3)
			_log_pile(Vector3(0.0, y, 1.3), 1.7, 3)
			_top = y + 1.35 + 0.55
		3:
			_box(Vector3(2.4, 1.5, 2.0), Vector3(-0.5, y, -0.7), "plaster")
			_timber_frame(2.4, 2.0, y, 1.5, Vector3(-0.5, 0, -0.7))
			_door(Vector3(-0.5, y, 0.3), 0.8, 1.1, Vector3.BACK)
			_window(Vector3(0.7, y + 1.2, -1.0), Vector3.RIGHT, 0.3, 0.3)
			_roof(2.8, 2.4, 0.7, y + 1.5, Vector3(-0.5, 0, -0.7))
			# Kanal ve su çarkı (binanın sağında, +x).
			_box(Vector3(0.9, 0.1, 3.6), Vector3(1.3, y, -0.2), "water")
			_box(Vector3(0.06, 0.25, 3.6), Vector3(0.85, y, -0.2), "stone_dark")
			_box(Vector3(0.06, 0.25, 3.6), Vector3(1.75, y, -0.2), "stone_dark")
			_water_wheel(Vector3(1.3, y + 0.75, -0.7), 0.7, 0.35)
			_planks(Vector3(-1.2, y, 1.2), 3)
			_log_pile(Vector3(0.0, y, 1.35), 1.4, 2)
			_top = y + 1.5 + 0.7


## Önü açık sundurma: dört direk, arka ahşap duvar, kırma çatı.
func _shed(center: Vector3, w: float, d: float, h: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.1, h, 0.1), center + Vector3(sx * (w / 2.0 - 0.05), 0, sz * (d / 2.0 - 0.05)), "timber")
	_box(Vector3(w, h, 0.08), center + Vector3(0, 0, -d / 2.0), "timber")
	_roof(w + 0.4, d + 0.4, 0.5, center.y + h, Vector3(center.x, 0, center.z))


## Tezgâh (iki sehpa) üstünde biçilen kütük.
func _sawhorse(center: Vector3) -> void:
	for sx: float in [-0.5, 0.5]:
		_box(Vector3(0.08, 0.5, 0.5), center + Vector3(sx, 0, 0), "timber")
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.16
	mesh.bottom_radius = 0.16
	mesh.height = 1.5
	mesh.radial_segments = 6
	var log_instance := _mesh(_model, mesh, center + Vector3(0, 0.66, 0), _material("timber"))
	log_instance.rotation.z = PI / 2.0
	_box(Vector3(0.04, 0.5, 0.4), center + Vector3(0.1, 0.55, 0), "iron")  # hızar


## Tahta yığını.
func _planks(ground: Vector3, layers: int) -> void:
	for i in layers:
		_box(Vector3(0.9, 0.08, 0.6), ground + Vector3(0, i * 0.09, 0), "hay" if i % 2 == 0 else "timber")
