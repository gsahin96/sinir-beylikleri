extends BuildingModel
## Ahır — low-poly (stil denemesi). 1 önü açık ahşap ahır + saman + bir at,
## 2 uzun ahır + çitli padok + iki at, 3 taş ahır + samanlık + büyük padok + üç at.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_stable(Vector3(-0.2, y, -0.8), 2.4, 1.4, 1.2, "timber")
			_crates([Vector3(1.3, y, -0.9), Vector3(1.3, y + 0.25, -0.9)], 0.4, "hay")
			_horse(Vector3(0.2, y, 0.9))
			_top = y + 1.2 + 0.55
		2:
			_stable(Vector3(-0.3, y, -1.0), 3.0, 1.3, 1.25, "timber")
			_fence(Vector3(-1.6, y, 0.1), Vector3(1.6, y, 1.6))
			_horse(Vector3(-0.6, y, 0.8))
			_horse(Vector3(0.7, y, 1.1), -1.0)
			_crates([Vector3(1.4, y, -1.1)], 0.45, "hay")
			_top = y + 1.25 + 0.55
		3:
			_stable(Vector3(-0.5, y, -1.0), 2.6, 1.4, 1.4, "stone")
			# Samanlık (üst kat) ve saman balyaları.
			_box(Vector3(1.1, 1.9, 1.4), Vector3(1.3, y, -1.0), "plaster")
			_timber_frame(1.1, 1.4, y, 1.9, Vector3(1.3, 0, -1.0))
			_box(Vector3(0.5, 0.5, 0.06), Vector3(1.3, y + 1.2, -0.28), "hay")
			_roof(1.4, 1.7, 0.55, y + 1.9, Vector3(1.3, 0, -1.0))
			_fence(Vector3(-1.75, y, 0.0), Vector3(1.75, y, 1.75))
			_horse(Vector3(-1.0, y, 0.6))
			_horse(Vector3(0.3, y, 1.2), -1.0)
			_horse(Vector3(1.0, y, 0.55))
			_top = y + 1.9 + 0.55


## Önü açık ahır: arka ve yan duvarlar, önde direkler, bölmeler, kırma çatı.
func _stable(center: Vector3, w: float, d: float, h: float, wall: String) -> void:
	_box(Vector3(w, h, 0.12), center + Vector3(0, 0, -d / 2.0), wall)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.12, h, d), center + Vector3(sx * (w / 2.0 - 0.06), 0, 0), wall)
	var stalls := maxi(2, floori(w / 0.8))
	for i in range(1, stalls):
		var x := -w / 2.0 + w * i / stalls
		_box(Vector3(0.06, h * 0.55, d * 0.8), center + Vector3(x, 0, -0.05), "timber")
		_box(Vector3(0.1, h, 0.1), center + Vector3(x, 0, d / 2.0 - 0.05), "timber")
	_box(Vector3(w - 0.2, 0.08, d - 0.2), center + Vector3(0, 0, 0), "hay")
	_roof(w + 0.4, d + 0.45, 0.55, center.y + h, Vector3(center.x, 0, center.z))


## Çitli padok: iki köşe arasında dikdörtgen çit (ön yüzde geçit).
func _fence(from: Vector3, to: Vector3) -> void:
	var corners := [Vector3(from.x, from.y, from.z), Vector3(to.x, from.y, from.z), Vector3(to.x, from.y, to.z),
			Vector3(from.x, from.y, to.z)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var length := a.distance_to(b)
		var count := maxi(2, floori(length / 0.6))
		for j in count + 1:
			if i == 2 and j == floori(count / 2.0):
				continue  # geçit
			_box(Vector3(0.08, 0.6, 0.08), a.lerp(b, float(j) / count), "timber")
		var mid := (a + b) / 2.0
		var size := Vector3(length, 0.05, 0.05) if absf(b.x - a.x) > 0.01 else Vector3(0.05, 0.05, length)
		for rail_y: float in [0.25, 0.5]:
			_box(size, mid + Vector3(0, rail_y, 0), "timber")
