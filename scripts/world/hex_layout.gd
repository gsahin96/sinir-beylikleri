class_name HexLayout
extends RefCounted
## Sivri tepeli (pointy-top) altıgen ızgara hesapları. Saf fonksiyonlar.
## Eksenel koordinat (q, r); dünyada x sağa, z ekranda aşağı yönü karşılar
## (village_layout ile aynı eşleme).

const RING_DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]


## Tek bir halkanın altıgenleri, prototipteki sırayla (sol alttan başlar).
static func ring(radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if radius <= 0:
		result.append(Vector2i.ZERO)
		return result
	var hex := Vector2i(-radius, radius)
	for direction in RING_DIRECTIONS:
		for _step in radius:
			result.append(hex)
			hex += direction
	return result


## 1..rings halkalarının altıgenleri art arda (merkez hariç). Alan sırası bu sıradır.
static func rings(count: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for r in range(1, count + 1):
		result.append_array(ring(r))
	return result


## Eksenel koordinatın dünya konumu (x, z). `cell_radius`: merkezler arası ölçekte köşe yarıçapı.
static func to_world(hex: Vector2i, cell_radius: float) -> Vector2:
	return Vector2(cell_radius * sqrt(3.0) * (hex.x + hex.y / 2.0), cell_radius * 1.5 * hex.y)


## İki altıgen arasındaki adım sayısı.
static func distance(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	return floori((absi(d.x) + absi(d.y) + absi(d.x + d.y)) / 2.0)
