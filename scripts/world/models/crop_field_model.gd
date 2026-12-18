extends FieldModel
## Tarla (Gemini arazi çizimlerine göre; Görkem'in isteği, 2026-12-12) — 0 çiçekli çayır, çalılar ve taşlar,
## 1 çitle çevrili sürülmüş küçük tarla, filiz sıraları, çapa, 2 toprak yollarla ayrılmış dört altın başak parseli,
## çitler ve korkuluk, 3 üç parsel + saman damlı ambar, saman yığınları, saman yüklü araba, fıçılar.

const PARCEL := Vector2(0.5, 0.44)


func _init() -> void:
	super()
	_plot_layer = "grass"   # arazinin üstü (§4.69)
	colors["plot"] = "#86AC56"
	colors["grass"] = "#9CC26A"


func _build_stage(stage: int, y: float) -> void:
	match stage:
		0:
			_meadow(y, 46, [])
			for i in 6:
				var p := _hex_spot(60 + i, y, 0.2)
				if p.x < 90.0:
					_cylinder(p, lerpf(0.2, 0.35, _rand(i, 9)), 0.012, "side_grass", 6)
			for i in 5:
				var p := _hex_spot(40 + i, y, 0.25)
				if p.x < 90.0:
					_bush(p, lerpf(0.9, 1.3, _rand(i, 8)), i)
			for i in 3:
				_rock(_hex_spot(50 + i, y, 0.3), 0.13, i)
			_top = 0.35
		1:
			var plot_c := Vector3(-0.3, y, -0.2)
			var half := Vector2(0.75, 0.62)
			_furrows(plot_c, half, "sprout")
			_fence(plot_c + Vector3(-half.x, 0, half.y + 0.08), plot_c + Vector3(half.x * 0.4, 0, half.y + 0.08), 0.26)
			_fence(plot_c + Vector3(half.x + 0.08, 0, -half.y), plot_c + Vector3(half.x + 0.08, 0, half.y * 0.2), 0.26)
			_hoe(Vector3(0.75, y, 0.5))
			_meadow(y, 14, [[plot_c, half.x + 0.15, half.y + 0.15]])
			for i in 4:
				var p := _hex_spot(40 + i, y, 0.25, [[plot_c, half.x + 0.2, half.y + 0.2]])
				if p.x < 90.0:
					_bush(p, 1.0, i)
			_top = 0.45
		2:
			_cross_paths(y)
			for q in 4:
				var c := _parcel_center(q, y)
				_parcel(c, PARCEL, q)
			_fence(_parcel_center(0, y) + Vector3(-PARCEL.x, 0, -PARCEL.y - 0.06),
					_parcel_center(0, y) + Vector3(PARCEL.x, 0, -PARCEL.y - 0.06), 0.24)
			_fence(_parcel_center(2, y) + Vector3(-PARCEL.x - 0.06, 0, -PARCEL.y),
					_parcel_center(2, y) + Vector3(-PARCEL.x - 0.06, 0, PARCEL.y), 0.24)
			_fence(_parcel_center(3, y) + Vector3(PARCEL.x + 0.06, 0, -PARCEL.y),
					_parcel_center(3, y) + Vector3(PARCEL.x + 0.06, 0, PARCEL.y), 0.24)
			_scarecrow(_parcel_center(1, y) + Vector3(0, 0.05, 0))
			_top = 0.95
		3:
			_cross_paths(y)
			for q: int in [0, 2, 3]:
				_parcel(_parcel_center(q, y), PARCEL, q)
			_fence(_parcel_center(2, y) + Vector3(-PARCEL.x - 0.06, 0, -PARCEL.y),
					_parcel_center(2, y) + Vector3(-PARCEL.x - 0.06, 0, PARCEL.y), 0.24)
			_fence(_parcel_center(3, y) + Vector3(-PARCEL.x, 0, PARCEL.y + 0.06),
					_parcel_center(3, y) + Vector3(PARCEL.x, 0, PARCEL.y + 0.06), 0.24)
			# Çiftlik avlusu (sağ arka): ambar, saman yığınları, araba, fıçılar.
			var yard := _parcel_center(1, y)
			_cylinder(yard, 0.62, 0.015, "dirt", 8)
			_barn(yard + Vector3(-0.1, 0, -0.15))
			_hay_pile(yard + Vector3(0.38, 0, 0.32), 0.2)
			_hay_pile(_parcel_center(0, y) + Vector3(-0.35, 0, PARCEL.y + 0.12), 0.18)
			_hay_cart(Vector3(0.15, y, 0.1))
			for p: Vector3 in [yard + Vector3(0.45, 0, -0.25), yard + Vector3(0.5, 0, -0.02)]:
				_barrel(p)
			_top = 1.05


func _parcel_center(q: int, y: float) -> Vector3:
	var sx := -1.0 if q % 2 == 0 else 1.0
	var sz := -1.0 if q < 2 else 1.0
	return Vector3(sx * (PARCEL.x + 0.12), y, sz * (PARCEL.y + 0.12))


## Parselleri ayıran artı biçimli toprak yollar.
func _cross_paths(y: float) -> void:
	var lim := _inner() * 0.9
	_path([Vector3(-lim, y, 0), Vector3(lim, y, 0)], 0.2)
	_path([Vector3(0, y, -lim * 1.05), Vector3(0, y, lim * 1.05)], 0.2)


## Altın başak parseli: toprak taban, x boyunca sıra sıra başak (iki ton), sıraların uçlarında başak demetleri.
func _parcel(c: Vector3, half: Vector2, q: int) -> void:
	_box(Vector3(half.x * 2.0, 0.03, half.y * 2.0), c, "soil_dark")
	var rows := 5
	var pitch := half.y * 2.0 / rows
	for r in rows:
		var z := -half.y + pitch * (r + 0.5)
		var h := 0.17 + 0.04 * _rand(q * 10 + r, 21)
		_box(Vector3(half.x * 2.0 - 0.06, h, pitch * 0.8), c + Vector3(0, 0.03, z), "wheat" if r % 2 == 0 else "wheat_dark")
		_box(Vector3(half.x * 2.0 - 0.1, 0.04, pitch * 0.5), c + Vector3(0, 0.03 + h, z), "hay")


## Sürülmüş tarla: koyu toprak, sıra sıra karık ve filiz.
func _furrows(c: Vector3, half: Vector2, crop: String) -> void:
	_box(Vector3(half.x * 2.0, 0.03, half.y * 2.0), c, "soil")
	var rows := 6
	var pitch := half.y * 2.0 / rows
	for r in rows:
		var z := -half.y + pitch * (r + 0.5)
		_box(Vector3(half.x * 2.0 - 0.08, 0.05, pitch * 0.45), c + Vector3(0, 0.03, z), "soil_dark")
		for k in 9:
			var x := -half.x + 0.1 + k * (half.x * 2.0 - 0.2) / 8.0 + (_rand(r * 10 + k, 23) - 0.5) * 0.04
			_cone(c + Vector3(x, 0.07, z), 0.035, 0.08, crop, 4)


## Çayır: ot öbekleri ve çiçekler.
func _meadow(y: float, count: int, clear: Array) -> void:
	for i in count:
		var p := _hex_spot(i, y, 0.1, clear)
		if p.x < 90.0:
			_tuft(p, i)


## Toprağa saplı çapa ve kürek.
func _hoe(g: Vector3) -> void:
	var handle := _part(_model, Vector3(0.03, 0.5, 0.03), g, _material("timber"))
	handle.rotation.z = 0.3
	_box(Vector3(0.14, 0.03, 0.06), g + Vector3(0.14, 0.45, 0), "iron")
	var spade := _part(_model, Vector3(0.03, 0.42, 0.03), g + Vector3(0.12, 0, 0.18), _material("timber"))
	spade.rotation.x = -0.25
	_box(Vector3(0.1, 0.12, 0.02), g + Vector3(0.12, 0.0, 0.2), "iron")


## Korkuluk: direk, kollar, gömlek, saman baş, şapka.
func _scarecrow(ground: Vector3) -> void:
	_box(Vector3(0.04, 0.6, 0.04), ground, "timber")
	_box(Vector3(0.38, 0.04, 0.04), ground + Vector3(0, 0.42, 0), "timber")
	_box(Vector3(0.16, 0.2, 0.09), ground + Vector3(0, 0.3, 0), "flag")
	_box(Vector3(0.1, 0.1, 0.1), ground + Vector3(0, 0.52, 0), "hay")
	_cylinder(ground + Vector3(0, 0.61, 0), 0.11, 0.02, "hay", 8)
	_cone(ground + Vector3(0, 0.62, 0), 0.07, 0.1, "hay", 6)


## Saman damlı ahşap ambar.
func _barn(c: Vector3) -> void:
	_box(Vector3(0.62, 0.36, 0.5), c, "log")
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 0.36, 0.52), c + Vector3(sx * 0.3, 0, 0), "timber")
	_box(Vector3(0.24, 0.28, 0.03), c + Vector3(0.05, 0, 0.25), "door")
	_box(Vector3(0.03, 0.12, 0.14), c + Vector3(0.31, 0.18, 0), "glass")
	_gable(0.78, 0.66, 0.34, c.y + 0.36, Vector3(c.x, 0, c.z), false, "thatch", "log")


## Saman yüklü el arabası.
func _hay_cart(g: Vector3) -> void:
	_box(Vector3(0.5, 0.05, 0.3), g + Vector3(0, 0.12, 0), "timber")
	_blob(g + Vector3(0, 0.22, 0), 0.2, "hay", 0.55)
	for sz: float in [-0.17, 0.17]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.11
		wheel.bottom_radius = 0.11
		wheel.height = 0.035
		wheel.radial_segments = 8
		var w := _mesh(_model, wheel, g + Vector3(0, 0.11, sz), _material("timber"))
		w.rotation.x = PI / 2.0
	for sz: float in [-0.08, 0.08]:
		_box(Vector3(0.4, 0.03, 0.03), g + Vector3(0.42, 0.14, sz), "timber")
