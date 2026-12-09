extends OttomanModel
## Kışla (çizim: art/gemini/bina_osm_kisla.jpg). Aşamalar: 1 çatkılı koğuş, sedir, iki ok hedefi, ateş halkası, asılı
## sancaklı direk; 2 kemer kapılı taş duvarlı avlu, ahşap gözetleme kulesi, arkada uzun taş koğuş, talim kazıkları,
## mızrak rafı, sancak; 3 mazgallı taş kale: köşe burçları, sancaklı kapı kulesi, arkada çatkılı iki katlı koğuş,
## sundurma, hedefler, raflar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_camp(y)
		2:
			_yard(y)
		3:
			_fort(y)


## Ok hedefi: üç ayaklı sehpada kırmızı-beyaz halkalı yuvarlak (+x'e bakar).
func _target(g: Vector3) -> void:
	for sz: float in [-1.0, 1.0]:
		var leg := _part(_model, Vector3(0.04, 0.6, 0.04), g + Vector3(-0.05, 0, sz * 0.14), _material("timber"))
		leg.rotation.x = sz * 0.25
	var disc := CylinderMesh.new()
	disc.top_radius = 0.2
	disc.bottom_radius = 0.2
	disc.height = 0.05
	disc.radial_segments = 10
	var face := _mesh(_model, disc, g + Vector3(0.0, 0.58, 0), _material("canvas"))
	face.rotation.z = PI / 2.0
	var ring := CylinderMesh.new()
	ring.top_radius = 0.12
	ring.bottom_radius = 0.12
	ring.height = 0.06
	ring.radial_segments = 10
	var mid := _mesh(_model, ring, g + Vector3(0.005, 0.58, 0), _material("flag"))
	mid.rotation.z = PI / 2.0


## Talim kazığı: direk + kollar.
func _dummy(g: Vector3) -> void:
	_box(Vector3(0.1, 0.85, 0.1), g, "timber")
	_box(Vector3(0.08, 0.06, 0.42), g + Vector3(0, 0.55, 0), "timber")
	_box(Vector3(0.14, 0.14, 0.14), g + Vector3(0, 0.85, 0), "plank")


## Asılı sancaklı direk (bez rüzgârda salınır).
func _banner_pole(g: Vector3, h: float) -> void:
	_box(Vector3(0.06, h, 0.06), g, "timber")
	_cone(g + Vector3(0, h, 0), 0.05, 0.14, "gold", 4)
	_box(Vector3(0.36, 0.04, 0.04), g + Vector3(0.16, h - 0.12, 0.03), "timber")
	_cloth(g + Vector3(0.16, h - 0.42, 0.04), Vector2(0.3, 0.55), "flag", true)


## Ahşap gözetleme kulesi: dört direk, çaprazlar, korkuluklu platform, kırma çatı.
func _watchtower(g: Vector3, h: float) -> void:
	var s := 0.38
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.09, h + 0.6, 0.09), g + Vector3(sx * s, 0, sz * s), "timber")
	for k: float in [0.3, 0.65]:
		_box(Vector3(s * 2.0, 0.06, 0.06), g + Vector3(0, h * k, s), "timber")
		_box(Vector3(0.06, 0.06, s * 2.0), g + Vector3(s, h * k, 0), "timber")
	_box(Vector3(s * 2.0 + 0.2, 0.08, s * 2.0 + 0.2), g + Vector3(0, h, 0), "plank")
	_box(Vector3(s * 2.0 + 0.2, 0.35, 0.05), g + Vector3(0, h + 0.08, s + 0.08), "plank")
	_box(Vector3(0.05, 0.35, s * 2.0 + 0.2), g + Vector3(s + 0.08, h + 0.08, 0), "plank")
	_roof(s * 2.0 + 0.45, s * 2.0 + 0.45, 0.4, g.y + h + 0.65, Vector3(g.x, 0, g.z))
	_ladder(g + Vector3(s + 0.45, 0, -0.1), h, 0.38)


## Kare taş burç: mazgallı, dar mazgal pencereli.
func _square_tower(g: Vector3, w: float, h: float) -> void:
	_box(Vector3(w, h, w), g, "stone")
	_box(Vector3(w + 0.08, 0.08, w + 0.08), g + Vector3(0, h, 0), "stone_dark")
	_merlons(g + Vector3(-w / 2.0, 0, w / 2.0), g + Vector3(w / 2.0, 0, w / 2.0), h + 0.08, "stone", 0.17, 0.32)
	_merlons(g + Vector3(w / 2.0, 0, -w / 2.0), g + Vector3(w / 2.0, 0, w / 2.0), h + 0.08, "stone", 0.17, 0.32)
	_merlons(g + Vector3(-w / 2.0, 0, -w / 2.0), g + Vector3(w / 2.0, 0, -w / 2.0), h + 0.08, "stone", 0.17, 0.32)
	_merlons(g + Vector3(-w / 2.0, 0, -w / 2.0), g + Vector3(-w / 2.0, 0, w / 2.0), h + 0.08, "stone", 0.17, 0.32)
	_box(Vector3(0.08, 0.28, 0.04), g + Vector3(0, h * 0.55, w / 2.0 + 0.01), "glass")
	_box(Vector3(0.04, 0.28, 0.08), g + Vector3(w / 2.0 + 0.01, h * 0.55, 0), "glass")


func _camp(y: float) -> void:
	var c := Vector3(-0.35, y, -0.55)
	var w := 2.3
	var d := 1.7
	var h := 1.3
	_box(Vector3(w + 0.1, 0.22, d + 0.1), c, "stone_dark")
	var wall := c + Vector3(0, 0.22, 0)
	_box(Vector3(w, h, d), wall, "plaster")
	_half_timber(wall, w, d, h, [-0.4, 0.45], [0.0])
	_door(wall + Vector3(0.25, 0, d / 2.0), 0.5, 0.95, Vector3.BACK)
	_window(wall + Vector3(-0.55, 1.05, d / 2.0), Vector3.BACK)
	_window(wall + Vector3(w / 2.0, 1.05, -0.3), Vector3.RIGHT)
	_roof(w + 0.55, d + 0.55, 0.85, wall.y + h, Vector3(c.x, 0, c.z))
	_bench(Vector3(-0.55, y, 0.6), true, 0.7)
	_target(Vector3(-1.55, y, 0.55))
	_target(Vector3(-1.2, y, 1.0))
	_cylinder(Vector3(-0.35, y, 1.25), 0.32, 0.06, "stone", 8)
	_cylinder(Vector3(-0.35, y + 0.04, 1.25), 0.2, 0.05, "coal", 8)
	_smoke(Vector3(-0.35, y + 0.2, 1.25), 0.5)
	_banner_pole(Vector3(1.4, y, -0.3), 2.2)
	_top = wall.y + h + 1.0


func _yard(y: float) -> void:
	# Arkada (−z) uzun taş koğuş.
	var c := Vector3(0.25, y, -1.0)
	var w := 2.9
	var d := 1.3
	var h := 1.25
	_box(Vector3(w, h, d), c, "stone")
	_roof(w + 0.4, d + 0.4, 0.7, y + h, Vector3(c.x, 0, c.z))
	_door(c + Vector3(-0.4, 0, d / 2.0), 0.45, 0.9, Vector3.BACK)
	for x: float in [-1.0, 0.3, 0.9]:
		_window(c + Vector3(x, 1.0, d / 2.0), Vector3.BACK, 0.18, 0.24)
	# Avlu duvarı; kemerli kapı +z yüzünde.
	var e := 1.82
	var wh := 0.75
	_wall_run(Vector3(-e, y, -e), Vector3(-e, y, e), wh)
	_wall_run(Vector3(e, y, -0.35), Vector3(e, y, e), wh)
	_wall_run(Vector3(-e, y, e), Vector3(-0.95, y, e), wh)
	_wall_run(Vector3(-0.05, y, e), Vector3(e, y, e), wh)
	_box(Vector3(1.0, 1.15, 0.3), Vector3(-0.5, y, e), "stone")
	_stone_door(Vector3(-0.5, y, e + 0.15), 0.5, 0.9, Vector3.BACK)
	_watchtower(Vector3(-1.3, y, -1.2), 1.5)
	_dummy(Vector3(-0.6, y, -0.1))
	_dummy(Vector3(0.2, y, 0.1))
	_spear_rack(Vector3(1.1, y, 0.75), 4, 0.6)
	_banner_pole(Vector3(0.55, y, 1.1), 1.8)
	_top = y + h + 1.6


func _fort(y: float) -> void:
	var e := 1.72
	var wh := 1.05
	var t := 0.3
	# Arkada iki katlı çatkılı koğuş (−z).
	var c := Vector3(0.1, y, -0.95)
	var w := 2.4
	var d := 1.2
	_box(Vector3(w, 1.05, d), c, "stone")
	var up := c + Vector3(0, 1.05, 0.08)
	_box(Vector3(w + 0.06, 0.08, d + 0.16), up, "timber")
	_box(Vector3(w, 1.0, d + 0.16), up + Vector3(0, 0.08, 0), "plaster")
	_half_timber(up + Vector3(0, 0.08, 0), w, d + 0.16, 1.0, [-0.6, 0.0, 0.6], [])
	for x: float in [-0.9, -0.3, 0.3, 0.9]:
		_window(up + Vector3(x, 0.88, (d + 0.16) / 2.0 + 0.0), Vector3.BACK, 0.18, 0.26)
	_railing(Vector3(-1.1, up.y, (d + 0.16) / 2.0 + up.z + 0.2), Vector3(1.1, up.y, (d + 0.16) / 2.0 + up.z + 0.2), 0.32)
	_roof(w + 0.45, d + 0.6, 0.75, up.y + 1.08, Vector3(c.x, 0, c.z + 0.08))
	# Yan sundurma.
	_shed(Vector3(-1.1, y, -0.15), 0.8, 0.7, 0.75, true, 0.2)
	# Mazgallı sur ve köşe burçları.
	_crenel_wall(Vector3(-e, y, -e), Vector3(-e, y, e), wh, t)
	_crenel_wall(Vector3(e, y, -e), Vector3(e, y, e), wh, t)
	_crenel_wall(Vector3(-e, y, -e), Vector3(e, y, -e), wh, t)
	_crenel_wall(Vector3(-e, y, e), Vector3(-0.85, y, e), wh, t)
	_crenel_wall(Vector3(0.0, y, e), Vector3(e, y, e), wh, t)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_square_tower(Vector3(corner.x * e, y, corner.y * e), 0.62, 1.55)
	# Kapı kulesi (+z), iki yanında sancak.
	var gate := Vector3(-0.42, y, e)
	_square_tower(gate, 0.9, 1.7)
	_stone_door(gate + Vector3(0, 0, 0.45), 0.45, 0.85, Vector3.BACK)
	for sx: float in [-1.0, 1.0]:
		_cloth(gate + Vector3(sx * 0.32, 1.05, 0.48), Vector2(0.16, 0.42), "flag", true)
	_target(Vector3(0.8, y, 0.1))
	_target(Vector3(1.15, y, 0.45))
	_dummy(Vector3(-0.5, y, 0.35))
	_spear_rack(Vector3(0.5, y, 0.95), 4, 0.6)
	_flag(Vector3(e, y + 1.6, -e), 0.9, Vector2(0.45, 0.3))
	_top = up.y + 1.9
