extends "res://scripts/world/models/building_model.gd"
## Feodal Japonya binalarının ortak temeli (2026-12-16; köyde 2B Gemini çizimlerinin yerine kodla kurulan low-poly
## modeller, çizimler assets/buildings/japon/ yalnızca referans): açık kum arsa, gri ishigaki taşı, beyaz sıva, koyu
## ahşap, koyu gri kiremit; parçalar: kalkık köşeli irimoya (kırma-beşik) çatı, sıvalı ya da ahşap duvar, shoji
## pencere (kâğıdı "glass": gece ışır), engawa (veranda), eğimli taş temel, taş fener (tōrō; ışığı "lamp"), asılı
## fener, noren perdesi, bambu çit, çam, bahçe taşları, pirinç balyası (tawara), sake fıçısı.
## Kamera +x ve +z yüzlerini görür: çizimin sol ön yüzü +z, sağ ön yüzü +x. Ölçek Osmanlı modelleriyle aynı (kat
## ~1,3–1,5 m, kapı ~1,05 m).

const JAPAN_PALETTE := {
	"plot": "#D9C59C",
	"stone": "#827C71",
	"stone_dark": "#6E685E",
	"plaster": "#EFEBE2",
	"timber": "#6A4A30",
	"wood_dark": "#3E2C22",
	"wood_light": "#9A7450",
	"gable": "#7A5638",
	"roof": "#3F4753",
	"roof_dark": "#2B3038",
	"door": "#4E3726",
	"glass": "#4A3B2E",
	"lamp": "#EFE5C6",
	"red": "#B23A2A",
	"gold": "#C9A24A",
	"tatami": "#C8BC82",
	"bamboo": "#9AA65E",
	"pine": "#3F6B45",
	"pine_dark": "#2F5538",
	"moss": "#5F8A48",
	"hay": "#D2B66E",
	"thatch": "#A68D55",
	"noren": "#2F4366",
	"flag": "#EDE6D6",
	"paving": "#B9B4A8",
	"water": "#5E9CC0",
	"brick": "#A85A3C",
	"earth": "#9C7A55",
	"blossom": "#E9A9BA",
	"sack": "#D9CBA5",
	"plank": "#B48A5C",
	"horse": "#7A4E2D",
	"iron": "#5C6270",
	"coal": "#2E2B2A",
	"ember": "#E07A2C",
	"clay": "#B0704A",
	"canvas": "#E9E1CC",
	"trim": "#2F4366",
}


func _init() -> void:
	for key: String in JAPAN_PALETTE:
		colors[key] = JAPAN_PALETTE[key]


## Arsa: açık kum; boş arsa biraz daha açık.
func _plot_color(level: int) -> Color:
	var plot_color := _color("plot")
	return plot_color if level > 0 else plot_color.lightened(0.08)


## Kafesli pencere (renji-mado, sıvalı duvarda): koyu çerçeve, koyu iç ("glass", gece ışır), iki açık dikey çubuk.
## `center` üst ortası.
func _window(center: Vector3, facing: Vector3, w: float = 0.3, h: float = 0.32) -> void:
	var on_z := facing == Vector3.BACK
	var frame := Vector3(w + 0.07, h + 0.07, 0.04) if on_z else Vector3(0.04, h + 0.07, w + 0.07)
	var inner := Vector3(w, h, 0.04) if on_z else Vector3(0.04, h, w)
	_box(frame, center + facing * 0.015 - Vector3(0, (h + 0.07) / 2.0, 0), "wood_dark")
	_box(inner, center + facing * 0.035 - Vector3(0, h / 2.0, 0), "glass")
	for k: float in [-0.17, 0.17]:
		var off := Vector3(k * w, 0, 0) if on_z else Vector3(0, 0, k * w)
		_box(Vector3(0.03, h, 0.03) if on_z else Vector3(0.03, h, 0.03), center + facing * 0.05 + off - Vector3(0, h, 0),
				"wood_light")


## Shoji (kâğıt sürgü panel, engawa'ya bakan duvarlarda): koyu çerçeve, kâğıt ("lamp", gece ışır), kafes kayıtları.
## `center` üst ortası.
func _shoji(center: Vector3, facing: Vector3, w: float = 0.5, h: float = 0.8) -> void:
	var on_z := facing == Vector3.BACK
	var frame := Vector3(w + 0.06, h + 0.06, 0.04) if on_z else Vector3(0.04, h + 0.06, w + 0.06)
	var paper := Vector3(w, h, 0.04) if on_z else Vector3(0.04, h, w)
	_box(frame, center + facing * 0.015 - Vector3(0, (h + 0.06) / 2.0, 0), "wood_dark")
	_box(paper, center + facing * 0.035 - Vector3(0, h / 2.0, 0), "lamp")
	_box(Vector3(0.025, h, 0.03) if on_z else Vector3(0.03, h, 0.025), center + facing * 0.05 - Vector3(0, h, 0),
			"wood_dark")
	for k: float in [0.35, 0.68]:
		_box(Vector3(w, 0.022, 0.03) if on_z else Vector3(0.03, 0.022, w), center + facing * 0.05 - Vector3(0, h * k, 0),
				"wood_dark")


## İki nokta arasında kare kesitli kiriş (çatı mahyaları, eğik payandalar). Noktalar model uzayında.
func _beam(a: Vector3, b: Vector3, t: float, material: String) -> void:
	var dir := b - a
	if dir.length() < 0.001:
		return
	var inst := _mesh(_model, _box_mesh_of(Vector3(t, t, dir.length())), (a + b) / 2.0, _material(material))
	var up := Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.RIGHT
	inst.basis = Basis.looking_at(dir, up)


## Sürgülü kapı: koyu ahşap kanat, çerçeve. `bottom` eşiğin ortası.
func _jdoor(bottom: Vector3, w: float, h: float, facing: Vector3, material: String = "door") -> void:
	var on_z := facing == Vector3.BACK
	_box(Vector3(w + 0.1, h + 0.06, 0.04) if on_z else Vector3(0.04, h + 0.06, w + 0.1), bottom + facing * 0.015,
			"wood_dark")
	_box(Vector3(w, h, 0.04) if on_z else Vector3(0.04, h, w), bottom + facing * 0.035, material)
	_box(Vector3(0.025, h, 0.03) if on_z else Vector3(0.03, h, 0.025), bottom + facing * 0.055, "wood_dark")


## Duvarlı gövde: `style` "plaster" (beyaz sıva, altta ahşap koshi kuşağı), "white" (beyaz sıva, üstte koyu kuşak;
## kale katları) veya "wood" (ahşap tahta). Köşe dikmeleri,
## üst kiriş; görünen yüzlerde (+z: xs, +x: zs) ara dikmeler. `c` taban ortası.
func _walls(c: Vector3, w: float, d: float, h: float, style: String = "plaster", xs: Array = [], zs: Array = []) -> void:
	if style == "wood":
		_box(Vector3(w, h, d), c, "timber")
	elif style == "white":
		_box(Vector3(w, h, d), c, "plaster")
		_box(Vector3(w + 0.03, h * 0.16, d + 0.03), c + Vector3(0, h * 0.84, 0), "wood_dark")
	else:
		_box(Vector3(w, h, d), c, "plaster")
		_box(Vector3(w + 0.03, h * 0.3, d + 0.03), c, "timber")
	var post := "wood_dark"
	var t := 0.09
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(t, h, t), c + Vector3(sx * (w / 2.0 - t / 2.0 + 0.02), 0, sz * (d / 2.0 - t / 2.0 + 0.02)), post)
	_box(Vector3(w + 0.06, 0.08, d + 0.06), c + Vector3(0, h - 0.08, 0), post)
	for x: float in xs:
		_box(Vector3(0.07, h, 0.03), c + Vector3(x, 0, d / 2.0 + 0.01), post)
	for z: float in zs:
		_box(Vector3(0.03, h, 0.07), c + Vector3(w / 2.0 + 0.01, 0, z), post)


## Eğimli taş temel (ishigaki): taban w0 × d0, tepe w1 × d1, yükseklik h; tepesinde koyu taş başlık.
func _ishigaki(c: Vector3, w0: float, d0: float, w1: float, d1: float, h: float, material: String = "stone") -> void:
	var a := [Vector3(-w0 / 2.0, 0, -d0 / 2.0), Vector3(w0 / 2.0, 0, -d0 / 2.0), Vector3(w0 / 2.0, 0, d0 / 2.0),
			Vector3(-w0 / 2.0, 0, d0 / 2.0)]
	var b := [Vector3(-w1 / 2.0, h, -d1 / 2.0), Vector3(w1 / 2.0, h, -d1 / 2.0), Vector3(w1 / 2.0, h, d1 / 2.0),
			Vector3(-w1 / 2.0, h, d1 / 2.0)]
	var tris: Array[PackedVector3Array] = []
	for i in 4:
		var j := (i + 1) % 4
		tris.append(PackedVector3Array([a[i], a[j], b[j]]))
		tris.append(PackedVector3Array([a[i], b[j], b[i]]))
	tris.append(PackedVector3Array([b[0], b[1], b[2]]))
	tris.append(PackedVector3Array([b[0], b[2], b[3]]))
	_mesh(_model, _tri_mesh(tris, Vector3(0, h * 0.5, 0), false), c, _material(material))
	_box(Vector3(w1 + 0.04, 0.06, d1 + 0.04), c + Vector3(0, h - 0.03, 0), "stone_dark")
	for t: float in [0.33, 0.66]:
		_box(Vector3(lerpf(w0, w1, t) + 0.015, 0.025, lerpf(d0, d1, t) + 0.015), c + Vector3(0, h * t, 0), "stone_dark")


## İrimoya çatı (alt kısmı dört yana eğimli, üstte üçgen ahşap alınlık), saçak köşeleri hafif kalkık. Taban w × d
## (saçak dahil), sırt yüksekliği `rise`, taban `y`. `gable_material` alınlık rengi. `ridge`: 0 kendiliğinden (çizimlerdeki
## gibi sırt z boyunca, alınlık kameraya bakan +z yüzünde; bina x'te belirgin uzunsa sırt x boyunca), 1 x, 2 z boyunca.
func _irimoya(w: float, d: float, rise: float, y: float, offset: Vector3 = Vector3.ZERO,
		gable_material: String = "gable", ridge: int = 0) -> void:
	var along_x := _ridge_along_x(w, d, ridge)
	var hw := (w if along_x else d) / 2.0
	var hd := (d if along_x else w) / 2.0
	var lift := minf(0.14, rise * 0.14)
	var h1 := rise * 0.45
	var gx := _gable_offset(w, d, ridge)
	var zh := hd * (1.0 - h1 / rise)
	var slopes: Array[PackedVector3Array] = []
	var gables: Array[PackedVector3Array] = []
	for sz: float in [-1.0, 1.0]:
		# Uzun yüz: sırt ortasından yelpaze.
		var r0 := Vector3(0, rise, 0)
		var ring := [Vector3(-hw, lift, sz * hd), Vector3(0, 0, sz * hd), Vector3(hw, lift, sz * hd),
				Vector3(gx, h1, sz * zh), Vector3(gx, rise, 0)]
		for i in ring.size() - 1:
			slopes.append(PackedVector3Array([r0, ring[i], ring[i + 1]]))
		slopes.append(PackedVector3Array([r0, Vector3(-gx, rise, 0), Vector3(-gx, h1, sz * zh)]))
		slopes.append(PackedVector3Array([r0, Vector3(-gx, h1, sz * zh), ring[0]]))
	for sx: float in [-1.0, 1.0]:
		# Uç yüzler (kırma) ve üçgen alınlık.
		var top := Vector3(sx * gx, h1, 0)
		var ring := [Vector3(sx * hw, lift, -hd), Vector3(sx * hw, 0, 0), Vector3(sx * hw, lift, hd),
				Vector3(sx * gx, h1, zh)]
		for i in ring.size() - 1:
			slopes.append(PackedVector3Array([top, ring[i], ring[i + 1]]))
		slopes.append(PackedVector3Array([top, Vector3(sx * gx, h1, -zh), ring[0]]))
		gables.append(PackedVector3Array([Vector3(sx * gx, h1, -zh), Vector3(sx * gx, h1, zh), Vector3(sx * gx, rise, 0)]))
	# Saçak altı.
	var under := [Vector3(-hw, lift, -hd), Vector3(0, 0, -hd), Vector3(hw, lift, -hd), Vector3(hw, 0, 0),
			Vector3(hw, lift, hd), Vector3(0, 0, hd), Vector3(-hw, lift, hd), Vector3(-hw, 0, 0)]
	for i in under.size():
		slopes.append(PackedVector3Array([Vector3(0, -0.001, 0), under[(i + 1) % under.size()], under[i]]))
	var center := Vector3(0, rise * 0.3, 0)
	var roof := _mesh(_model, _tri_mesh(slopes, center, false), offset + Vector3(0, y, 0), _material("roof"))
	var gab := _mesh(_model, _tri_mesh(gables, Vector3.ZERO, false), offset + Vector3(0, y, 0), _material(gable_material))
	if not along_x:
		roof.rotation.y = PI / 2.0
		gab.rotation.y = PI / 2.0
	# Kırma mahyaları ve alınlık kenarları (koyu), sırt kirişi, uçlarında onigawara; saçağın altında kalın ahşap kuşak.
	var turn := Basis.IDENTITY if along_x else Basis(Vector3.UP, PI / 2.0)
	var base := offset + Vector3(0, y, 0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_beam(base + turn * Vector3(sx * hw, lift + 0.03, sz * hd), base + turn * Vector3(sx * gx, h1 + 0.03, sz * zh),
					0.07, "roof_dark")
			_beam(base + turn * Vector3(sx * gx, h1 + 0.02, sz * zh), base + turn * Vector3(sx * gx, rise + 0.02, 0),
					0.06, "roof_dark")
	var ridge_size := Vector3(gx * 2.0 + 0.1, 0.09, 0.11) if along_x else Vector3(0.11, 0.09, gx * 2.0 + 0.1)
	_box(ridge_size, offset + Vector3(0, y + rise - 0.03, 0), "roof_dark")
	for s: float in [-1.0, 1.0]:
		var end := Vector3(s * gx, 0, 0) if along_x else Vector3(0, 0, s * gx)
		_box(Vector3(0.1, 0.15, 0.14) if along_x else Vector3(0.14, 0.15, 0.1), offset + end + Vector3(0, y + rise - 0.03, 0),
				"roof_dark")
	_box(Vector3(w * 0.86, 0.07, d * 0.86), offset + Vector3(0, y - 0.07, 0), "wood_dark")
	# Kiremit sıraları: uzun yamaçlarda saçaktan mahyaya, uçlardaki kırma yamaçlarda alınlığa kadar.
	if _roof_detail:
		var long_axis := Vector3.BACK if along_x else Vector3.RIGHT
		var end_axis := Vector3.RIGHT if along_x else Vector3.BACK
		for sgn: float in [-1.0, 1.0]:
			_roof_courses(long_axis * sgn, hd, rise, hw * 2.0, gx * 2.0, y, offset)
			_roof_courses(end_axis * sgn, hw - gx, h1, hd * 2.0, zh * 2.0, y, offset + end_axis * sgn * gx)


func _ridge_along_x(w: float, d: float, ridge: int) -> bool:
	return w > d * 1.3 if ridge == 0 else ridge == 1


## İrimoya alınlığının sırt ortasına uzaklığı (sırt boyunca).
func _gable_offset(w: float, d: float, ridge: int = 0) -> float:
	var along_x := _ridge_along_x(w, d, ridge)
	var hw := (w if along_x else d) / 2.0
	var hd := (d if along_x else w) / 2.0
	return maxf(hw - hd * 0.55, hw * 0.25)


## Yosemune (dört yana eğimli) çatı, kalın saçak kuşağıyla.
func _hip(w: float, d: float, rise: float, y: float, offset: Vector3 = Vector3.ZERO) -> void:
	_mesh(_model, _hip_roof_mesh(w, d, rise), offset + Vector3(0, y, 0), _material("roof"))
	var along_x := w >= d
	var r := absf(w - d) / 2.0
	var base := offset + Vector3(0, y + 0.03, 0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var top := Vector3(sx * r, rise, 0) if along_x else Vector3(0, rise, sz * r)
			_beam(base + Vector3(sx * w / 2.0, 0, sz * d / 2.0), base + top, 0.06, "roof_dark")
	if r > 0.01:
		_box(Vector3(r * 2.0 + 0.08, 0.08, 0.09) if along_x else Vector3(0.09, 0.08, r * 2.0 + 0.08),
				base + Vector3(0, rise - 0.06, 0), "roof_dark")
	if _roof_detail:
		var faces: Array[Vector3] = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]
		for face in faces:
			var eave_x := face.z != 0.0
			_roof_courses(face, (d if eave_x else w) / 2.0, rise, w if eave_x else d,
					r * 2.0 if eave_x == along_x else 0.0, y, offset)
	_box(Vector3(w * 0.86, 0.07, d * 0.86), offset + Vector3(0, y - 0.07, 0), "wood_dark")


## Kirizuma (beşik) çatı: kiremit yüzler, ahşap alınlık.
func _kirizuma(w: float, d: float, rise: float, y: float, offset: Vector3 = Vector3.ZERO, ridge_along_z: bool = false,
		material: String = "roof") -> void:
	_gable(w, d, rise, y, offset, ridge_along_z, material, "gable")
	var ridge := Vector3(0.1, 0.08, d) if ridge_along_z else Vector3(w, 0.08, 0.1)
	_box(ridge, offset + Vector3(0, y + rise - 0.03, 0), "roof_dark" if material == "roof" else "wood_dark")


## Engawa (veranda): döşeme +x ve +z yüzlerinde gövdenin dışına `reach` taşar; dış köşede dikmeler; önde basamak.
## `c` gövdenin taban ortası (döşeme bu yükseklikte, `floor_h` kalınlıkta), w × d gövde.
func _engawa(c: Vector3, w: float, d: float, floor_h: float, reach: float = 0.4, posts_h: float = 0.0) -> void:
	var fc := c + Vector3(reach / 2.0, 0, reach / 2.0)
	_box(Vector3(w + reach, floor_h, d + reach), fc, "wood_light")
	_box(Vector3(w + reach + 0.02, 0.04, d + reach + 0.02), fc + Vector3(0, floor_h - 0.04, 0), "timber")
	if posts_h > 0.0:
		var ex := c.x + w / 2.0 + reach - 0.05
		var ez := c.z + d / 2.0 + reach - 0.05
		for p: Vector3 in [Vector3(ex, 0, ez), Vector3(ex, 0, c.z - d / 2.0 + 0.05), Vector3(c.x - w / 2.0 + 0.05, 0, ez)]:
			_box(Vector3(0.08, floor_h + posts_h, 0.08), Vector3(p.x, c.y, p.z), "wood_dark")


## Taş fener (tōrō): kaide, sap, ışık kutusu ("lamp"), külah, tepelik. Yükseklik ~0,75 × `s`.
func _toro(g: Vector3, s: float = 1.0) -> void:
	_box(Vector3(0.24, 0.08, 0.24) * s, g, "stone")
	_cylinder(g + Vector3(0, 0.08, 0) * s, 0.05 * s, 0.3 * s, "stone", 6)
	_box(Vector3(0.2, 0.05, 0.2) * s, g + Vector3(0, 0.38, 0) * s, "stone")
	_box(Vector3(0.14, 0.13, 0.14) * s, g + Vector3(0, 0.43, 0) * s, "lamp")
	_pyramid(0.3 * s, 0.12 * s, g.y + 0.56 * s, Vector3(g.x, 0, g.z), "stone")
	_box(Vector3(0.05, 0.07, 0.05) * s, g + Vector3(0, 0.66, 0) * s, "stone_dark")


## Asılı kâğıt fener (chōchin): `at` asılma noktası.
func _lantern(at: Vector3, r: float = 0.08) -> void:
	_box(Vector3(0.02, 0.06, 0.02), at - Vector3(0, 0.06, 0), "wood_dark")
	_cylinder(at - Vector3(0, 0.06 + r * 2.2, 0), r, r * 2.2, "lamp", 6)
	_cylinder(at - Vector3(0, 0.06 + r * 2.2 + 0.025, 0), r * 0.7, 0.03, "wood_dark", 6)


## Noren: kapı üstünden sarkan çivit perde (üç parça). `top` üst ortası.
func _noren(top: Vector3, facing: Vector3, w: float = 0.6, h: float = 0.3) -> void:
	var on_z := facing == Vector3.BACK
	for i in 3:
		var off := (i - 1) * w / 3.0
		var p := top + facing * 0.08 + (Vector3(off, 0, 0) if on_z else Vector3(0, 0, off)) - Vector3(0, h, 0)
		_box(Vector3(w / 3.0 - 0.02, h, 0.02) if on_z else Vector3(0.02, h, w / 3.0 - 0.02), p, "noren")


## Bambu çit: `a`→`b` (zemin noktaları), dikmeler ve üç kuşak.
func _bamboo_fence(a: Vector3, b: Vector3, h: float = 0.5) -> void:
	var length := a.distance_to(b)
	var n := maxi(2, ceili(length / 0.5) + 1)
	for i in n:
		_box(Vector3(0.05, h, 0.05), a.lerp(b, i / float(n - 1)), "bamboo")
	var yaw := atan2(-(b.z - a.z), b.x - a.x)
	for k: float in [0.3, 0.6, 0.9]:
		var rail := _part(_model, Vector3(length, 0.035, 0.035), (a + b) / 2.0 + Vector3(0, h * k - 0.02, 0),
				_material("bamboo"))
		rail.rotation.y = yaw


## Sıvalı alçak duvar (tsuiji): taş temel, beyaz sıva, kiremit başlık (eksenlere paralel).
func _plaster_wall(a: Vector3, b: Vector3, h: float = 0.6, t: float = 0.16) -> void:
	var size := Vector3(absf(b.x - a.x) + t, 0, absf(b.z - a.z) + t)
	var mid := (a + b) / 2.0
	_box(Vector3(size.x + 0.04, h * 0.25, size.z + 0.04), mid, "stone")
	_box(Vector3(size.x, h * 0.75, size.z), mid + Vector3(0, h * 0.25, 0), "plaster")
	_box(Vector3(size.x + 0.12, 0.07, size.z + 0.12), mid + Vector3(0, h, 0), "roof")


## Çam (bonsai biçimli): eğik gövde, yassı yeşil katlar.
func _pine(g: Vector3, h: float = 1.2) -> void:
	_cylinder(g, 0.05 * h, h * 0.75, "wood_dark", 5)
	for t: Array in [[Vector3(0.12, 0.45, 0.05), 0.32], [Vector3(-0.1, 0.68, -0.04), 0.28], [Vector3(0.02, 0.9, 0.02), 0.22]]:
		var p: Vector3 = t[0]
		var r: float = t[1] * h
		var mesh := CylinderMesh.new()
		mesh.top_radius = r * 0.7
		mesh.bottom_radius = r
		mesh.height = 0.12 * h
		mesh.radial_segments = 7
		mesh.rings = 1
		_mesh(_model, mesh, g + p * h, _material("pine" if p.y < 0.8 else "pine_dark"))


## Kiraz ağacı (çiçekli).
func _cherry(g: Vector3, h: float = 1.2) -> void:
	_cylinder(g, 0.05 * h, h * 0.6, "wood_dark", 5)
	var mesh := SphereMesh.new()
	mesh.radius = 0.38 * h
	mesh.height = 0.5 * h
	mesh.radial_segments = 8
	mesh.rings = 3
	_mesh(_model, mesh, g + Vector3(0, h * 0.72, 0), _material("blossom"))


## Bahçe taşları (yassı, gri).
func _rocks(g: Vector3, s: float = 1.0) -> void:
	_mound(g, 0.16 * s, 0.12 * s, "stone")
	_mound(g + Vector3(0.18, 0, 0.1) * s, 0.1 * s, 0.08 * s, "stone_dark")


## Pirinç balyası (tawara) yığını: x boyunca yatan silindirler.
func _bales(g: Vector3, count: int = 3, r: float = 0.13) -> void:
	for i in count:
		var row := 0 if i < 2 or count < 3 else 1
		var p := g + Vector3(0, r + row * r * 1.7, (i % 2) * r * 2.1 - r if row == 0 else 0.0)
		var mesh := CylinderMesh.new()
		mesh.top_radius = r
		mesh.bottom_radius = r
		mesh.height = r * 2.6
		mesh.radial_segments = 7
		mesh.rings = 1
		var inst := _mesh(_model, mesh, p, _material("hay"))
		inst.rotation.z = PI / 2.0


## Ahşap kova/fıçı (sake fıçısı, ahşap küvet).
func _tub(g: Vector3, r: float = 0.14, h: float = 0.22) -> void:
	_cylinder(g, r, h, "wood_light", 8)
	_cylinder(g + Vector3(0, h * 0.3, 0), r + 0.008, 0.03, "wood_dark", 8)


## Uzun sancak (nobori): dikme ve dikey beyaz bez (+z'ye bakar).
func _nobori(g: Vector3, h: float = 1.5, material: String = "flag") -> void:
	_box(Vector3(0.04, h, 0.04), g, "wood_dark")
	_box(Vector3(0.24, 0.03, 0.03), g + Vector3(0.12, h - 0.06, 0), "wood_dark")
	_cloth(g + Vector3(0.13, h - 0.08 - 0.35, 0.03), Vector2(0.22, 0.7), material, true)


## Basamaklar (taş): `front` en alt basamağın ön ortası, `facing` yönünden binaya doğru yükselir.
func _stairs(front: Vector3, w: float, count: int, step_h: float, facing: Vector3, material: String = "stone") -> void:
	_steps(front, w, count, step_h, 0.14, facing, material)


## Ahşap merdiven (dış, tek kol): ayak `foot`, `facing` yönünden geriye yükselir, yükseklik h.
func _wood_stair(foot: Vector3, w: float, h: float, facing: Vector3) -> void:
	var n := maxi(3, roundi(h / 0.16))
	_steps(foot, w, n, h / n, 0.13, facing, "wood_light")


## Ahşap korkuluk (eksenlere paralel), engawa ve balkonlarda.
func _rail(a: Vector3, b: Vector3, h: float = 0.3) -> void:
	var length := a.distance_to(b)
	var n := maxi(2, ceili(length / 0.4) + 1)
	for i in n:
		_box(Vector3(0.04, h, 0.04), a.lerp(b, i / float(n - 1)), "wood_dark")
	_box(Vector3(absf(b.x - a.x) + 0.05, 0.04, absf(b.z - a.z) + 0.05), (a + b) / 2.0 + Vector3(0, h - 0.04, 0),
			"wood_dark")


## Kısa ahşap dikmeli açık sundurma, kiremit beşik çatı (`material` "roof" veya "thatch").
func _jshed(c: Vector3, w: float, d: float, h: float, ridge_along_z: bool = false, rise: float = 0.45,
		material: String = "roof") -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.09, h, 0.09), c + Vector3(sx * (w / 2.0 - 0.05), 0, sz * (d / 2.0 - 0.05)), "timber")
	_box(Vector3(w, 0.08, 0.08), c + Vector3(0, h - 0.08, d / 2.0 - 0.05), "timber")
	_box(Vector3(w, 0.08, 0.08), c + Vector3(0, h - 0.08, -d / 2.0 + 0.05), "timber")
	_box(Vector3(0.08, 0.08, d), c + Vector3(w / 2.0 - 0.05, h - 0.08, 0), "timber")
	_kirizuma(w + 0.35, d + 0.35, rise, c.y + h, Vector3(c.x, 0, c.z), ridge_along_z, material)
