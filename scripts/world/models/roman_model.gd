class_name RomanModel
extends BuildingModel
## Roma binalarının ortak temeli (medeniyetler, CLAUDE.md §4.35): Roma paleti ve Roma'ya özgü parçalar
## (alınlıklı beşik çatı, sütun dizisi, merdiven, heykel, sancak, çadır, amfora). Biçimler Gemini'nin referans
## çizimlerinden (art/gemini/bina_roma_*.png; arayüzdeki resimler assets/buildings/roma/).

const ROMAN_COLORS := {
	"plaster": "#D9A65A",      # aşı boyalı sıva
	"marble": "#E8DFC8",       # mermer / traverten
	"stone": "#C8B48A",
	"stone_dark": "#8F7F66",
	"paving": "#D8CBA8",
	"roof": "#B5532E",         # kiremit
	"roof_dark": "#8E3F22",
	"brick": "#A0472F",
	"trim": "#9B1B1B",         # Roma kırmızısı kuşak
	"flag": "#9B1B1B",
	"gold": "#C9A227",
	"bronze": "#8C6A3A",
	"timber": "#6B4A2E",
	"door": "#5A3A24",
	"glass": "#3A3026",
	"cypress": "#3E5B3A",
	"water": "#4F8FB8",
	"canvas": "#D9A85A",
	"amphora": "#B0603A",
	"sack": "#D6C7A1",
	"plank": "#B98A55",        # biçilmiş tahta
	"clay": "#9C5A3C",         # kil yığını
	"coal": "#2E2B2A",
	"purple": "#5E3A7A",
	"bronze_door": "#7A5A2E",
}


func _init() -> void:
	for key: String in ROMAN_COLORS:
		colors[key] = ROMAN_COLORS[key]


## Kaide üstünde tunç heykel.
func _statue(ground: Vector3, scale: float = 1.0) -> void:
	_box(Vector3(0.34, 0.32, 0.34) * scale, ground, "marble")
	var y := ground.y + 0.32 * scale
	_box(Vector3(0.12, 0.3, 0.12) * scale, Vector3(ground.x, y, ground.z), "bronze")
	_box(Vector3(0.22, 0.32, 0.14) * scale, Vector3(ground.x, y + 0.3 * scale, ground.z), "bronze")
	_box(Vector3(0.13, 0.13, 0.13) * scale, Vector3(ground.x, y + 0.62 * scale, ground.z), "bronze")
	_box(Vector3(0.05, 0.28, 0.05) * scale, Vector3(ground.x + 0.14 * scale, y + 0.46 * scale, ground.z), "bronze")


## Dikey Roma sancağı (vexillum): direk, altın uç, kırmızı bez.
func _banner(ground: Vector3, height: float = 1.1) -> void:
	_box(Vector3(0.05, height, 0.05), ground, "timber")
	_box(Vector3(0.09, 0.09, 0.09), ground + Vector3(0, height, 0), "gold")
	_box(Vector3(0.36, 0.05, 0.05), ground + Vector3(0, height - 0.12, 0.03), "timber")
	_box(Vector3(0.32, 0.46, 0.03), ground + Vector3(0, height - 0.6, 0.05), "flag")
	_box(Vector3(0.32, 0.05, 0.035), ground + Vector3(0, height - 0.63, 0.05), "gold")


## Çadır: üçgen kesitli, sırt x boyunca.
func _tent(ground: Vector3, w: float, d: float, h: float) -> void:
	_gable(w, d, h, ground.y + 0.0, Vector3(ground.x, 0, ground.z), false, "canvas", "canvas")
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, h, 0.05), ground + Vector3(sx * (w / 2.0 + 0.02), 0, 0), "timber")


## Amfora (küp): gövde + boyun.
func _amphora(ground: Vector3) -> void:
	_cylinder(ground, 0.1, 0.22, "amphora", 6)
	_cone(ground + Vector3(0, 0.22, 0), 0.1, 0.1, "amphora", 6)
	_cylinder(ground + Vector3(0, 0.28, 0), 0.035, 0.08, "amphora", 6)


## Servi ağacı.
func _cypress(ground: Vector3, height: float = 1.4) -> void:
	_cylinder(ground, 0.05, 0.2, "timber", 5)
	_cone(ground + Vector3(0, 0.15, 0), 0.22, height, "cypress", 6)


## Döşeli zemin (avlu, meydan).
func _paving(size: Vector2, center: Vector3) -> void:
	_box(Vector3(size.x, 0.04, size.y), center, "paving")


## Piramit çatı (kare kule külahı): taban w × w, tepe `rise` yukarıda.
func _pyramid(w: float, rise: float, y: float, offset: Vector3, material: String = "roof") -> void:
	var h := w / 2.0
	var top := Vector3(0, rise, 0)
	var c := [Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h), Vector3(-h, 0, h)]
	var tris: Array[PackedVector3Array] = []
	for i in 4:
		tris.append(PackedVector3Array([c[i], c[(i + 1) % 4], top]))
	_mesh(_model, _tri_mesh(tris, Vector3(0, rise * 0.3, 0), true), offset + Vector3(0, y, 0), _material(material))


## Mazgallı duvar: `from`→`to` (zemin noktaları) arasında kutu duvar + üstünde dişler.
func _crenel_wall(from: Vector3, to: Vector3, h: float, t: float, material: String = "stone") -> void:
	var length := from.distance_to(to)
	var yaw := atan2(-(to.z - from.z), to.x - from.x)
	var wall := _part(_model, Vector3(length, h, t), (from + to) / 2.0, _material(material))
	wall.rotation.y = yaw
	_merlons(from + Vector3(0, 0, 0), to, from.y + h, material, 0.18, 0.36)


## Tuğla yığını (paletli).
func _bricks(ground: Vector3) -> void:
	_box(Vector3(0.42, 0.06, 0.42), ground, "timber")
	_box(Vector3(0.36, 0.24, 0.36), ground + Vector3(0, 0.06, 0), "brick")


## Demir külçe yığını.
func _ingots(ground: Vector3) -> void:
	for i in 3:
		_box(Vector3(0.36, 0.07, 0.12), ground + Vector3(0, i * 0.07, (i % 2) * 0.06 - 0.06), "iron")


## Tahıl çuvalları.
func _sacks(ground: Vector3, count: int = 3) -> void:
	for i in count:
		var p := ground + Vector3((i % 2) * 0.24 - 0.12, floori(i / 2.0) * 0.14, (i % 2) * 0.05)
		_box(Vector3(0.22, 0.14, 0.3), p, "sack")


## İki tekerlekli el arabası (yüklü).
func _cart(ground: Vector3, load_material: String = "canvas") -> void:
	_box(Vector3(0.7, 0.08, 0.45), ground + Vector3(0, 0.18, 0), "timber")
	_box(Vector3(0.55, 0.16, 0.4), ground + Vector3(0, 0.26, 0), load_material)
	for sz: float in [-1.0, 1.0]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.17
		wheel.bottom_radius = 0.17
		wheel.height = 0.05
		wheel.radial_segments = 8
		var w := _mesh(_model, wheel, ground + Vector3(0, 0.17, sz * 0.25), _material("timber"))
		w.rotation.x = PI / 2.0
	_box(Vector3(0.6, 0.04, 0.04), ground + Vector3(0.6, 0.2, 0.12), "timber")
	_box(Vector3(0.6, 0.04, 0.04), ground + Vector3(0.6, 0.2, -0.12), "timber")


## Sıvalı (veya taş) duvarlı, beşik çatılı basit Roma yapısı: taban merkezi `c`, w × d, duvar yüksekliği h.
func _house(c: Vector3, w: float, d: float, h: float, ridge_along_z: bool = false, wall: String = "plaster",
		rise: float = 0.45) -> void:
	_box(Vector3(w, h, d), c, wall)
	_gable(w + 0.2, d + 0.2, rise, c.y + h, Vector3(c.x, 0, c.z), ridge_along_z, "roof", wall)


## Ahşap direkler üstünde kiremit çatılı açık sundurma.
func _shed(c: Vector3, w: float, d: float, h: float, ridge_along_z: bool = false, rise: float = 0.4) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.1, h, 0.1), c + Vector3(sx * (w / 2.0 - 0.05), 0, sz * (d / 2.0 - 0.05)), "timber")
	_box(Vector3(w, 0.08, 0.1), c + Vector3(0, h - 0.08, d / 2.0 - 0.05), "timber")
	_box(Vector3(w, 0.08, 0.1), c + Vector3(0, h - 0.08, -d / 2.0 + 0.05), "timber")
	_gable(w + 0.25, d + 0.25, rise, c.y + h, Vector3(c.x, 0, c.z), ridge_along_z, "roof", "timber")


## Pazar tezgâhı: masa, mallar, dört direk ve kırmızı-krem çizgili, öne eğik tente.
func _stall(c: Vector3, w: float = 0.9, d: float = 0.6) -> void:
	_box(Vector3(w, 0.4, d), c, "timber")
	_box(Vector3(w - 0.1, 0.1, d - 0.1), c + Vector3(0, 0.4, 0), "goods")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.05, 0.95, 0.05), c + Vector3(sx * w / 2.0, 0, sz * d / 2.0), "timber")
	var stripes := 5
	for i in stripes:
		var x := -w / 2.0 + (i + 0.5) * w / stripes
		var part := _part(_model, Vector3(w / stripes + 0.01, 0.04, d + 0.25), c + Vector3(x, 0.98, 0.06),
				_material("trim" if i % 2 == 0 else "marble"))
		part.rotation.x = 0.25


## Kubbeli tuğla fırın, önünde korlu kemerli ağız (+z'ye bakar).
func _kiln(g: Vector3, r: float = 0.45) -> void:
	_cylinder(g, r, 0.12, "brick", 10)
	_dome(g + Vector3(0, 0.12, 0), r, "brick")
	_arch(g + Vector3(0, 0, r - 0.06), r * 0.6, r * 0.7, Vector3.BACK, "ember")


## Kare tuğla baca.
func _chimney(g: Vector3, h: float, w: float = 0.3, material: String = "brick") -> void:
	_box(Vector3(w, h, w), g, material)
	_box(Vector3(w + 0.06, 0.08, w + 0.06), g + Vector3(0, h, 0), "stone_dark")


## Kütük üstünde örs.
func _anvil(g: Vector3) -> void:
	_box(Vector3(0.18, 0.22, 0.18), g, "timber")
	_box(Vector3(0.34, 0.1, 0.14), g + Vector3(0, 0.22, 0), "iron")


## Mızrak rafı (x boyunca): iki ayak, kiriş, demir uçlu mızraklar.
func _spear_rack(g: Vector3, count: int = 4, w: float = 0.8) -> void:
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.06, 0.6, 0.08), g + Vector3(sx * w / 2.0, 0, 0), "timber")
	_box(Vector3(w + 0.06, 0.06, 0.08), g + Vector3(0, 0.5, 0), "timber")
	for i in count:
		var x := -w / 2.0 + (i + 0.5) * w / count
		_box(Vector3(0.03, 1.05, 0.03), g + Vector3(x, 0, 0.06), "timber")
		_cone(g + Vector3(x, 1.05, 0.06), 0.035, 0.14, "iron", 4)


## Kırmızı dikdörtgen Roma kalkanı (scutum), altın göbekli; `center` kalkanın ortası, `facing` BACK (+z) veya RIGHT (+x).
func _scutum(center: Vector3, facing: Vector3 = Vector3.BACK, s: float = 1.0) -> void:
	var size := Vector3(0.28, 0.4, 0.04) * s if facing == Vector3.BACK else Vector3(0.04, 0.4, 0.28) * s
	_box(size, center - Vector3(0, size.y / 2.0, 0) + facing * 0.02, "trim")
	_box(Vector3(0.08, 0.08, 0.08) * s, center - Vector3(0, 0.04 * s, 0) + facing * 0.04, "gold")


## Yuvarlak havuzlu çeşme.
func _fountain(g: Vector3, r: float = 0.35) -> void:
	_cylinder(g, r, 0.14, "marble", 10)
	_cylinder(g + Vector3(0, 0.1, 0), r - 0.05, 0.05, "water", 10)
	_cylinder(g, 0.06, 0.45, "marble", 6)
	_cylinder(g + Vector3(0, 0.45, 0), 0.13, 0.05, "marble", 8)


## Ahşap çit: `a`→`b` (zemin noktaları), dikmeler ve iki kuşak.
func _fence(a: Vector3, b: Vector3, h: float = 0.42) -> void:
	var length := a.distance_to(b)
	var n := maxi(2, ceili(length / 0.45) + 1)
	for i in n:
		_box(Vector3(0.06, h, 0.06), a.lerp(b, i / float(n - 1)), "timber")
	var yaw := atan2(-(b.z - a.z), b.x - a.x)
	for k: float in [0.45, 0.85]:
		var rail := _part(_model, Vector3(length, 0.05, 0.04), (a + b) / 2.0 + Vector3(0, h * k - 0.025, 0),
				_material("timber"))
		rail.rotation.y = yaw


## Saman yığını.
func _hay_pile(g: Vector3, r: float = 0.35) -> void:
	_mound(g, r, r * 0.8, "hay")


## Tahta yığını (x boyunca).
func _planks(g: Vector3, length: float = 0.8, rows: int = 4) -> void:
	for i in rows:
		_box(Vector3(length, 0.05, 0.42), g + Vector3(0, i * 0.055, 0), "plank" if i % 2 == 0 else "timber")


## Sütunlu giriş ve alınlık: `front` sütun dizisinin zemin ortası (+z yüzünde); derinlik d binaya (−z) doğru.
func _portico(front: Vector3, w: float, d: float, h: float, count: int, rise: float = 0.4,
		radius: float = 0.08) -> void:
	_box(Vector3(w + 0.1, 0.08, d + 0.1), front + Vector3(0, 0, -d / 2.0), "marble")
	var base := front + Vector3(0, 0.08, 0)
	var inset := radius * 1.6
	_colonnade(base + Vector3(-w / 2.0 + inset, 0, 0), base + Vector3(w / 2.0 - inset, 0, 0), count, h, radius)
	_box(Vector3(w + 0.1, 0.14, d + 0.1), front + Vector3(0, 0.08 + h, -d / 2.0), "marble")
	_gable(w + 0.2, d + 0.2, rise, front.y + 0.08 + h + 0.14, Vector3(front.x, 0, front.z - d / 2.0), true, "roof",
			"marble")


## Avluyu çevreleyen dört kanat (kare halka): dış kenar `outer`, kanat derinliği `depth`, duvar yüksekliği h.
## Önde (+z) ortada `gate` genişliğinde geçit bırakır.
func _ring_wings(c: Vector3, outer: float, depth: float, h: float, wall: String = "plaster", gate: float = 0.0) -> void:
	var half := outer / 2.0
	var inner := outer - 2.0 * depth
	_house(c + Vector3(0, 0, -half + depth / 2.0), outer, depth, h, false, wall, 0.32)
	if gate <= 0.0:
		_house(c + Vector3(0, 0, half - depth / 2.0), outer, depth, h, false, wall, 0.32)
	else:
		var part := (outer - gate) / 2.0
		for sx: float in [-1.0, 1.0]:
			_house(c + Vector3(sx * (gate / 2.0 + part / 2.0), 0, half - depth / 2.0), part, depth, h, false, wall, 0.32)
	for sx: float in [-1.0, 1.0]:
		_house(c + Vector3(sx * (half - depth / 2.0), 0, 0), depth, inner, h, true, wall, 0.32)


## z ekseni etrafında dönen su çarkı (düzlemi +z yüzüne paralel; kameradan yüzü görünür).
func _water_wheel_z(hub: Vector3, radius: float, width: float) -> void:
	var pivot := _spinner(hub, Vector3.BACK, -0.8)
	for i in 8:
		var spoke := Node3D.new()
		spoke.rotation.z = TAU * i / 8.0
		pivot.add_child(spoke)
		_part(spoke, Vector3(0.05, radius, 0.05), Vector3(0, 0, 0), _material("timber"))
		_part(spoke, Vector3(0.28, 0.08, width), Vector3(0, radius - 0.04, 0), _material("timber"))
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.12
	hub_mesh.bottom_radius = 0.12
	hub_mesh.height = width + 0.2
	hub_mesh.radial_segments = 6
	var hub_instance := _mesh(pivot, hub_mesh, Vector3.ZERO, _material("timber"))
	hub_instance.rotation.x = PI / 2.0


## Taş kenarlı su kanalı (x boyunca): `from_x`..`to_x`, z = `z`.
func _channel(y: float, from_x: float, to_x: float, z: float, w: float = 0.34) -> void:
	var length := to_x - from_x
	var cx := (from_x + to_x) / 2.0
	_box(Vector3(length, 0.1, w + 0.16), Vector3(cx, y, z), "stone")
	_box(Vector3(length, 0.04, w), Vector3(cx, y + 0.08, z), "water")


## Fıçı.
func _barrel(g: Vector3) -> void:
	_cylinder(g, 0.13, 0.3, "timber", 8)
	_cylinder(g + Vector3(0, 0.08, 0), 0.135, 0.04, "iron", 8)
	_cylinder(g + Vector3(0, 0.2, 0), 0.135, 0.04, "iron", 8)
