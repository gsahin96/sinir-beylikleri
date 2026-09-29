extends FieldModel
## Tarla — 0 çayırda filiz ve çiçek öbekleri, 1 sürülmüş küçük tarla + yeşil filiz sıraları,
## 2 altın başaklı sıralar + korkuluk, 3 bütün alan başak + saman yığınları + küçük ambar.


func _build_stage(stage: int, y: float) -> void:
	colors["plot"] = "#8FAE63"
	var safe := _safe()
	match stage:
		0:
			for i in 7:
				var p := _spot(i, y, 0.2, safe)
				_box(Vector3(0.12, 0.08, 0.12), p, "sprout")
				if i % 3 == 0:
					_box(Vector3(0.05, 0.1, 0.05), p + Vector3(0.1, 0, 0.05), "wheat")
			_top = 0.15
		1:
			_rows(Vector3(-0.15, y, 0.0), 0.95, 4, "sprout", 0.1)
			_scarecrow(Vector3(0.95, y, 0.6))
			_top = 0.9
		2:
			_rows(Vector3(-0.1, y, 0.0), safe, 6, "wheat", 0.22)
			_scarecrow(Vector3(0.2, y, 0.15))
			_top = 0.95
		3:
			_rows(Vector3(-0.25, y, 0.1), safe, 7, "wheat", 0.3)
			for p: Vector3 in [Vector3(0.95, y, 0.55), Vector3(0.7, y, 1.0)]:
				_cone(p, 0.22, 0.4, "hay", 7)
			_hut(Vector3(1.0, y, -0.5), 0.55, 0.5, 0.45)
			_top = 1.0


## Sürülmüş toprak ve ekin sıraları; dairesel alanda (yarıçap `radius`) z boyunca `count` sıra.
func _rows(center: Vector3, radius: float, count: int, crop: String, height: float) -> void:
	_disc(center, radius, 0.03, "soil", 12)
	var spacing := radius * 2.0 / count
	for i in count:
		var z := -radius + spacing * (i + 0.5)
		var half := sqrt(maxf(0.0, radius * radius - z * z)) * 0.9
		if half < 0.1:
			continue
		_box(Vector3(half * 2.0, 0.04, spacing * 0.45), center + Vector3(0, 0.03, z), "soil_dark")
		_box(Vector3(half * 2.0 - 0.1, height, spacing * 0.35), center + Vector3(0, 0.05, z), crop)


## Korkuluk: direk, kollar, şapka.
func _scarecrow(ground: Vector3) -> void:
	_box(Vector3(0.05, 0.75, 0.05), ground, "timber")
	_box(Vector3(0.45, 0.05, 0.05), ground + Vector3(0, 0.52, 0), "timber")
	_box(Vector3(0.18, 0.22, 0.1), ground + Vector3(0, 0.4, 0), "flag")
	_box(Vector3(0.12, 0.12, 0.12), ground + Vector3(0, 0.66, 0), "hay")
	_cone(ground + Vector3(0, 0.78, 0), 0.13, 0.12, "hay", 6)
