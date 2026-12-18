extends FieldModel
## Ormanlık (Gemini arazi çizimlerine göre; Görkem'in isteği, 2026-12-12) — 0 sık karışık orman (çam, yaprak
## döken ağaç, çalı, kaya, devrik kütük), 1 orman içinde açıklık: kütükler, testere tezgâhı, küçük kütük yığını,
## 2 arkada orman, toprak yol, kütük ev, kütük yığınları, 3 kerestelik: açık sundurmada tahtalar, kütük ev, vinç,
## tahta istifleri, kütüklü araba; ağaçlar arka kenarda.


func _init() -> void:
	super()
	_plot_layer = "ground"   # arazinin üstü (§4.69)
	colors["plot"] = "#6F9A52"
	colors["grass"] = "#86B064"


func _build_stage(stage: int, y: float) -> void:
	match stage:
		0:
			_forest(y, 34, [], 0.12)
			for i in 3:
				_rock(_hex_spot(60 + i, y, 0.3), 0.16, i)
			_log(Vector3(0.55, y, 0.85), 0.8, 0.07, 0.5)
			_top = 1.45
		1:
			var clearing := [[Vector3(0.45, y, 0.55), 0.85, 0.75]]
			_forest(y, 18, clearing, 0.15)
			_cylinder(Vector3(0.45, y, 0.55), 0.78, 0.015, "dirt", 10)
			for p: Vector3 in [Vector3(0.0, y, 0.35), Vector3(0.75, y, 0.15), Vector3(0.85, y, 0.9), Vector3(0.2, y, 1.0)]:
				_stump(p)
			_sawhorse(Vector3(0.45, y, 0.55), 0.4)
			_log_stack(Vector3(1.0, y, 0.45), 0.6, 2, 1.2)
			_box(Vector3(0.025, 0.2, 0.025), Vector3(0.0, y + 0.14, 0.35), "iron")   # kütüğe saplı balta
			_top = 1.4
		2:
			# Arkada orman, önde açıklık; yol ön köşeden eve.
			var yard := [[Vector3(0.35, y, 0.45), 1.15, 1.0]]
			_forest(y, 14, yard, 0.15)
			_cylinder(Vector3(0.3, y, 0.4), 1.05, 0.015, "dirt", 12)
			_path([Vector3(0.9, y, 1.35), Vector3(0.45, y, 0.7), Vector3(-0.1, y, 0.2)], 0.28, "dirt_dark")
			_cabin(Vector3(-0.25, y, -0.15), 0.85, 0.65, 0.42)
			_log_stack(Vector3(0.8, y, 0.05), 0.55, 3, 0.0)
			_log_stack(Vector3(-0.2, y, 0.9), 0.6, 2, 1.57)
			_log_stack(Vector3(1.0, y, 0.75), 0.5, 2, 0.8)
			_sawhorse(Vector3(0.35, y, 0.4), 0.0)
			for p: Vector3 in [Vector3(1.15, y, -0.25), Vector3(0.5, y, 1.05)]:
				_stump(p)
			_top = 1.35
		3:
			# Kerestelik: arka kenarda ağaçlar, ortada geniş toprak meydan.
			_cylinder(Vector3(0.1, y, 0.15), _inner() * 0.92, 0.015, "dirt", 6)
			for i in 9:
				var a := deg_to_rad(-40.0 + 22.0 * i) + PI
				var p := Vector3(sin(a), 0, cos(a)) * (_inner() * 0.82) + Vector3(0, y, 0)
				if _in_hex(p, 0.12):
					_pine(p, lerpf(0.8, 1.05, _rand(i, 3)), i % 2 == 0)
			# Açık sundurma, altında tahtalar.
			var shed := Vector3(-0.55, y, 0.15)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.07, 0.55, 0.07), shed + Vector3(sx * 0.38, 0, sz * 0.5), "timber")
			_gable(0.95, 1.2, 0.28, y + 0.55, Vector3(shed.x, 0, shed.z), true, "shingle", "timber")
			_plank_stack(shed + Vector3(0, 0, -0.18), 0.6, 4, 1.57)
			_plank_stack(shed + Vector3(0, 0, 0.25), 0.6, 3, 1.57)
			_cabin(Vector3(0.65, y, -0.6), 0.75, 0.6, 0.42, true)
			_crane(Vector3(0.25, y, 0.25))
			_plank_stack(Vector3(0.95, y, 0.35), 0.6, 4, 0.0)
			_plank_stack(Vector3(0.35, y, 1.0), 0.6, 3, 1.57)
			_log_stack(Vector3(-0.35, y, 1.0), 0.65, 3, 0.0)
			_log_cart(Vector3(0.95, y, 0.95))
			_stump(Vector3(-0.1, y, -0.45))
			_top = 1.3


## Orman: `count` ağaç (çoğu çam, arkada daha sık), aralarda çalı ve ot; `clear` kutularından [merkez, yarı x,
## yarı z] kaçınır.
func _forest(y: float, count: int, clear: Array, margin: float) -> void:
	for i in count:
		var p := _hex_spot(i, y, margin, clear)
		if p.x > 90.0:
			continue
		# Önde (kameraya yakın) ağaçlar biraz küçük; arkadakiler görüşü kapatmaz.
		var front := clampf((p.x + p.z) / (_inner() * 2.0), -1.0, 1.0)
		var scale := lerpf(0.85, 1.15, _rand(i, 4)) * lerpf(1.05, 0.85, (front + 1.0) / 2.0)
		if _rand(i, 5) < 0.62:
			_pine(p, scale, _rand(i, 6) < 0.4)
		else:
			_broadleaf(p, scale * 0.95, i)
	for i in 7:
		var p := _hex_spot(30 + i, y, 0.15, clear)
		if p.x < 90.0:
			_bush(p, lerpf(0.8, 1.2, _rand(i, 7)), i)
	for i in 10:
		var p := _hex_spot(45 + i, y, 0.1, clear)
		if p.x < 90.0:
			_tuft(p, i)


## A biçimli kereste vinci: iki ayak, kiriş, sarkan halat ve kütük.
func _crane(g: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		var leg := _part(_model, Vector3(0.06, 1.05, 0.06), g + Vector3(s * 0.22, 0, 0), _material("timber"))
		leg.rotation.z = -s * 0.2
	_box(Vector3(0.08, 0.08, 0.95), g + Vector3(0, 0.95, 0.25), "timber")
	_box(Vector3(0.015, 0.45, 0.015), g + Vector3(0, 0.5, 0.65), "rope")
	_log(Vector3(g.x, g.y + 0.36, g.z + 0.65), 0.7, 0.075, 0.0)


## Kütük yüklü dört tekerlekli araba.
func _log_cart(g: Vector3) -> void:
	_box(Vector3(0.75, 0.06, 0.38), g + Vector3(0, 0.14, 0), "timber")
	for sx: float in [-0.25, 0.25]:
		for sz: float in [-0.2, 0.2]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.1
			wheel.bottom_radius = 0.1
			wheel.height = 0.04
			wheel.radial_segments = 8
			var w := _mesh(_model, wheel, g + Vector3(sx, 0.1, sz), _material("timber"))
			w.rotation.x = PI / 2.0
	for k in 3:
		_log(g + Vector3(0, 0.2 + (0.13 if k == 2 else 0.0), (k - 1) * 0.12 if k < 2 else 0.0), 0.8, 0.065, 0.0)
