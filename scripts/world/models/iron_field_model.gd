extends FieldModel
## Demir Madeni (Gemini arazi çizimlerine göre; Görkem'in isteği, 2026-12-12) — 0 kayalık tepe, birkaç çam ve ot,
## 1 kaya tepesinde ahşap çerçeveli maden ağzı, ray, cevherli araba, sandıklar, 2 toprak renkli basamaklı tepe, iki
## ağız, iskele, raylar, arabalar ve cevher yığınları, 3 büyük maden: arkada kayalık ve iki ağız, kuyu kulesi, ev,
## kesişen raylar, çok sayıda cevher yığını ve merdiven.


func _init() -> void:
	super()
	_plot_layer = "rock"   # arazinin üstü (§4.69)
	colors["plot"] = "#8E8470"
	colors["side_soil"] = "#6F6656"
	colors["side_soil_dark"] = "#585145"
	colors["side_rock"] = "#4E4840"
	colors["side_stone"] = "#8E897E"
	colors["side_grass"] = "#7C8A58"
	colors["rock"] = "#8A8378"
	colors["rock_dark"] = "#5F5A52"
	colors["grass"] = "#8A9A5C"


func _build_stage(stage: int, y: float) -> void:
	_ground_detail(y, stage)
	match stage:
		0:
			_hill(Vector3(-0.25, y, -0.3), 0.95, 1.0, "")
			for i in 6:
				var p := _hex_spot(10 + i, y, 0.25, [[Vector3(-0.25, y, -0.3), 0.8, 0.8]])
				if p.x < 90.0:
					_crag(p, lerpf(0.1, 0.2, _rand(i, 7)), i)
			for p: Vector3 in [Vector3(0.75, y, -0.55), Vector3(-1.0, y, 0.45)]:
				_pine(p, 0.6)
			for i in 8:
				var p := _hex_spot(30 + i, y, 0.15, [[Vector3(-0.25, y, -0.3), 0.9, 0.9]])
				if p.x < 90.0:
					_tuft(p, i)
			_top = 1.05
		1:
			var hill := Vector3(-0.3, y, -0.45)
			_hill(hill, 1.0, 1.0, "")
			_entrance(Vector3(-0.25, y, 0.25), 0.0)
			_rails([Vector3(-0.25, y, 0.35), Vector3(-0.2, y, 0.8), Vector3(0.25, y, 1.15)])
			_ore_cart(Vector3(-0.21, y, 0.72), 0.0)
			_ore_heap(Vector3(0.55, y, 0.55), 0.24)
			_crate_pile(Vector3(0.75, y, 0.0))
			_pick(Vector3(0.35, y, 0.15))
			for i in 4:
				var p := _hex_spot(20 + i, y, 0.25, [[hill, 1.0, 1.0], [Vector3(0, y, 0.7), 0.5, 0.6]])
				if p.x < 90.0:
					_crag(p, 0.12, i)
			_top = 1.05
		2:
			var hill := Vector3(-0.35, y, -0.45)
			_hill(hill, 1.05, 1.0, "earth_hill")
			_terraces(hill)
			_entrance(Vector3(-0.35, y, 0.28), 0.0)
			_entrance(Vector3(0.35, y, -0.3), 1.57)
			_rails([Vector3(-0.35, y, 0.38), Vector3(-0.3, y, 0.85), Vector3(0.35, y, 1.15)])
			_rails([Vector3(0.45, y, -0.28), Vector3(0.9, y, -0.15), Vector3(1.15, y, 0.3)])
			_ore_cart(Vector3(-0.31, y, 0.75), 0.0)
			_ore_cart(Vector3(0.95, y, -0.12), 1.3)
			for p: Vector3 in [Vector3(0.55, y, 0.55), Vector3(0.95, y, 0.75), Vector3(0.15, y, 0.6)]:
				_ore_heap(p, 0.2)
			_crate_pile(Vector3(-0.85, y, 0.75))
			_top = 1.05
		3:
			var hill := Vector3(-0.5, y, -0.6)
			_hill(hill, 0.95, 1.1, "")
			_entrance(Vector3(-0.55, y, 0.05), 0.0)
			_entrance(Vector3(0.1, y, -0.65), 1.57)
			_headframe(Vector3(0.75, y, -0.6))
			_house(Vector3(1.0, y, 0.25))
			_rails([Vector3(-0.55, y, 0.15), Vector3(-0.5, y, 0.6), Vector3(0.1, y, 0.65), Vector3(0.45, y, 1.15)])
			_rails([Vector3(0.2, y, -0.6), Vector3(0.25, y, 0.0), Vector3(0.1, y, 0.65)])
			_ore_cart(Vector3(-0.51, y, 0.5), 0.0)
			_ore_cart(Vector3(0.24, y, -0.15), 0.0)
			for p: Vector3 in [Vector3(-0.15, y, 1.0), Vector3(0.6, y, 0.6), Vector3(-0.95, y, 0.55), Vector3(0.45, y, 0.2)]:
				_ore_heap(p, 0.22)
			_stairs(Vector3(-0.15, y, -0.2))
			_crate_pile(Vector3(0.95, y, 0.85))
			_top = 1.4


## Kayalık tepe: büyükten küçüğe faset kayalar üst üste (`tint` boşsa kaya renkleri, değilse toprak renginde).
func _hill(c: Vector3, radius: float, height: float, tint: String) -> void:
	var count := 14
	for k in count:
		var t := k / float(count - 1)
		var a := TAU * _rand(k, 71)
		var r := radius * (1.0 - t) * 0.75 * sqrt(_rand(k, 72))
		var p := c + Vector3(sin(a) * r, height * t * 0.6, cos(a) * r * 0.85)
		var size := radius * lerpf(0.5, 0.2, t)
		_crag(p, size, k, tint if not tint.is_empty() and k % 3 != 2 else "")
	for k in 3:
		_tuft(c + Vector3(sin(k * 2.1) * radius * 0.8, 0, cos(k * 2.1) * radius * 0.7), k)


## Toprak tepeye kazılmış ahşap kenarlı basamaklar.
func _terraces(c: Vector3) -> void:
	for k in 2:
		var p := c + Vector3(0.35 + k * 0.1, 0.18 + k * 0.22, 0.3 - k * 0.2)
		_box(Vector3(0.6, 0.05, 0.3), p, "plank")
		for s: float in [-0.28, 0.28]:
			_box(Vector3(0.04, 0.18, 0.04), p + Vector3(s, -0.18, 0.13), "timber")


## Maden ağzı (`yaw` 0: +z'ye bakar): kaya önünde koyu açıklık, iki dikme, başlık, payandalar.
func _entrance(g: Vector3, yaw: float) -> void:
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(dir.z, 0, -dir.x)
	_crag(g - dir * 0.18 + Vector3(0, 0.15, 0), 0.32, 7)
	var hole := _part(_model, Vector3(0.36, 0.38, 0.16), g + dir * 0.02, _material("coal"))
	hole.rotation.y = yaw
	for s: float in [-0.2, 0.2]:
		_box(Vector3(0.06, 0.44, 0.06), g + side * s + dir * 0.08, "timber")
	var lintel := _part(_model, Vector3(0.52, 0.07, 0.08), g + Vector3(0, 0.42, 0) + dir * 0.08, _material("timber"))
	lintel.rotation.y = yaw
	for s: float in [-0.26, 0.26]:
		var brace := _part(_model, Vector3(0.04, 0.3, 0.04), g + side * s * 1.1 + dir * 0.14, _material("timber"))
		brace.rotation = Vector3(0, yaw, -s * 1.2)


## Kırık çizgi boyunca raylar ve traversler.
func _rails(points: Array) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var length := a.distance_to(b)
		var dir := (b - a).normalized()
		var yaw := atan2(-dir.z, dir.x)
		var side := Vector3(-dir.z, 0, dir.x) * 0.08
		for s: float in [-1.0, 1.0]:
			var rail := _part(_model, Vector3(length + 0.04, 0.025, 0.025), (a + b) / 2.0 + side * s + Vector3(0, 0.02, 0),
					_material("iron"))
			rail.rotation.y = yaw
		var count := maxi(2, floori(length / 0.13))
		for k in count:
			var sleeper := _part(_model, Vector3(0.04, 0.02, 0.24), a.lerp(b, (k + 0.5) / count), _material("timber"))
			sleeper.rotation.y = yaw


## Cevherli maden arabası (`yaw`).
func _ore_cart(g: Vector3, yaw: float) -> void:
	var body := _part(_model, Vector3(0.22, 0.14, 0.28), g + Vector3(0, 0.07, 0), _material("timber"))
	body.rotation.y = yaw
	_blob(g + Vector3(0, 0.22, 0), 0.11, "ore", 0.6, 5)
	_box(Vector3(0.05, 0.05, 0.05), g + Vector3(0.03, 0.27, 0.02), "ore_shine")
	for sx: float in [-0.08, 0.08]:
		for sz: float in [-0.1, 0.1]:
			var off := Vector3(sx, 0, sz).rotated(Vector3.UP, yaw)
			_box(Vector3(0.06, 0.06, 0.03), g + off, "iron")


## Cevher yığını: koyu faset parçalar ve parlak birkaç taş.
func _ore_heap(g: Vector3, r: float) -> void:
	_blob(g + Vector3(0, r * 0.25, 0), r, "ore", 0.55, 6)
	for k in 3:
		var a := TAU * k / 3.0 + _rand(k, 31)
		_crag(g + Vector3(sin(a) * r * 0.8, r * 0.1, cos(a) * r * 0.8), r * 0.35, k + 11, "ore")
	_box(Vector3(0.05, 0.05, 0.05), g + Vector3(0.02, r * 0.5, 0.03), "ore_shine")
	_box(Vector3(0.04, 0.04, 0.04), g + Vector3(-r * 0.4, r * 0.25, r * 0.3), "ore_shine")


## Sandık yığını.
func _crate_pile(g: Vector3) -> void:
	_box(Vector3(0.2, 0.18, 0.2), g, "plank")
	_box(Vector3(0.2, 0.18, 0.2), g + Vector3(0.23, 0, 0.05), "log")
	_box(Vector3(0.18, 0.16, 0.18), g + Vector3(0.1, 0.18, 0.02), "plank")


## Toprağa dayalı kazma.
func _pick(g: Vector3) -> void:
	var handle := _part(_model, Vector3(0.03, 0.4, 0.03), g, _material("timber"))
	handle.rotation.z = 0.35
	_box(Vector3(0.22, 0.03, 0.03), g + Vector3(0.12, 0.36, 0), "iron")


## Ahşap kuyu kulesi: dört eğik ayak, çaprazlar, üstte makara.
func _headframe(g: Vector3) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := _part(_model, Vector3(0.05, 1.15, 0.05), g + Vector3(sx * 0.2, 0, sz * 0.2), _material("timber"))
			leg.rotation = Vector3(-sz * 0.08, 0, sx * 0.08)
	for level: float in [0.35, 0.75]:
		_box(Vector3(0.4, 0.04, 0.04), g + Vector3(0, level, 0.18), "timber")
		_box(Vector3(0.04, 0.04, 0.4), g + Vector3(0.18, level, 0), "timber")
	_box(Vector3(0.36, 0.05, 0.36), g + Vector3(0, 1.1, 0), "plank")
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.16
	wheel.bottom_radius = 0.16
	wheel.height = 0.04
	wheel.radial_segments = 10
	var w := _mesh(_model, wheel, g + Vector3(0, 1.3, 0), _material("iron"))
	w.rotation.x = PI / 2.0
	_box(Vector3(0.012, 1.0, 0.012), g + Vector3(0.16, 0.3, 0), "rope")


## Madenci evi: taş alt kat, ahşap üst kat, kiremit çatı.
func _house(c: Vector3) -> void:
	_box(Vector3(0.55, 0.22, 0.45), c, "stone")
	_box(Vector3(0.58, 0.22, 0.48), c + Vector3(0, 0.22, 0), "log")
	_box(Vector3(0.14, 0.18, 0.03), c + Vector3(0.1, 0, 0.23), "door")
	_box(Vector3(0.03, 0.1, 0.12), c + Vector3(0.29, 0.28, 0), "glass")
	_gable(0.7, 0.6, 0.28, c.y + 0.44, Vector3(c.x, 0, c.z), false, "roof", "log")


## Kayaya dayalı ahşap merdiven ve iskele.
func _stairs(g: Vector3) -> void:
	for k in 5:
		_box(Vector3(0.3, 0.035, 0.12), g + Vector3(-k * 0.04, k * 0.1, -k * 0.09), "plank")
	for s: float in [-0.15, 0.15]:
		var rail := _part(_model, Vector3(0.03, 0.6, 0.03), g + Vector3(s, 0, 0.0), _material("timber"))
		rail.rotation.x = 0.7


## Kayalık zemin: toprak ve çakıl lekeleri, küçük taşlar, ot öbekleri (aşama ilerledikçe daha çok toprak).
func _ground_detail(y: float, stage: int) -> void:
	for i in 5 + stage:
		var p := _hex_spot(70 + i, y, 0.3)
		if p.x < 90.0:
			_cylinder(p, lerpf(0.22, 0.4, _rand(i, 73)), 0.012, "dirt_dark" if i % 2 == 0 else "side_soil", 9)
	for i in 10:
		var p := _hex_spot(85 + i, y, 0.12)
		if p.x < 90.0:
			_crag(p, lerpf(0.04, 0.08, _rand(i, 74)), i + 40, "rock" if i % 2 else "side_stone")
	if stage < 2:
		for i in 6:
			var p := _hex_spot(100 + i, y, 0.12)
			if p.x < 90.0:
				_tuft(p, i)

