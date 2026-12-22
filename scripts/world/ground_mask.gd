class_name GroundMask
extends RefCounted
## Zemin shader'ının yol maskesi (gorseller.md §4.72): yol 1, dışarısı 0, kenarda `feather` m yumuşar. Kareye
## (merkez 0, yarı kenar `half_size` m) düzgün yayılır; +x sağ, +z aşağı.


## `roads`: her biri Array[Vector2] (x, z) kırık çizgi. Yalnızca yol parçalarının çevresindeki pikseller hesaplanır.
static func build(roads: Array, half_width: float, feather: float, half_size: float, pixels: int) -> Image:
	var data := PackedByteArray()
	data.resize(pixels * pixels)
	var step := 2.0 * half_size / pixels
	var reach := Vector2.ONE * (half_width + feather)
	for road: Array in roads:
		for k in road.size() - 1:
			var a: Vector2 = road[k]
			var b: Vector2 = road[k + 1]
			var from := ((a.min(b) - reach + Vector2.ONE * half_size) / step).floor().max(Vector2.ZERO)
			var to := ((a.max(b) + reach + Vector2.ONE * half_size) / step).ceil().min(Vector2.ONE * pixels)
			for y in range(int(from.y), int(to.y)):
				for x in range(int(from.x), int(to.x)):
					var p := Vector2(x + 0.5, y + 0.5) * step - Vector2.ONE * half_size
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
					var value := roundi(255.0 * clampf(1.0 - (d - half_width) / feather, 0.0, 1.0))
					data[y * pixels + x] = maxi(data[y * pixels + x], value)
	return Image.create_from_data(pixels, pixels, false, Image.FORMAT_R8, data)
