extends "res://scripts/world/models/building_model.gd"
## Viking binalarının ortak temeli (2026-12-16; köyde 2B Gemini çizimlerinin yerine low-poly 3B, çizimler
## `assets/buildings/viking/` yalnızca referans). Palet çizimlerden: açık kum arsa, kahverengi tahta duvar, koyu ahşap
## dikme ve alınlık tahtaları, gri taş temel, çimen / saman / padavra damlar, kırmızı-mavi-beyaz kalkanlar.
## Parçalar: dik beşik çatılı tahta salon (`_hall`; çapraz alınlık tahtaları, isteğe bağlı ejder başları), çatı
## (`_v_roof`), tahta kapı ve küçük pencere (gece ışır), duvar kalkanları, kazık çit, örgü çit, run taşı, uzun gemi,
## gözetleme kulesi, fener direği, kil fırını, ocak, ahşap tekne.
## Kamera +x ve +z yüzlerini görür: çizimin sol ön yüzü +z, sağ ön yüzü +x. Ölçek Osmanlı modelleriyle aynı (kat
## ~1,3–1,6 m, kapı ~1 m).

const VIKING_COLORS := {
	"plot": "#CDBB94",
	"wood": "#85603F",
	"wood_dark": "#56392A",
	"timber": "#5E3F27",
	"plank": "#A47A4E",
	"plaster": "#DCCDA8",
	"door": "#4A3020",
	"stone": "#A09A8E",
	"stone_dark": "#7A756B",
	"turf": "#587639",
	"turf_dark": "#4A6531",
	"thatch": "#BE9C58",
	"thatch_dark": "#97793F",
	"shingle": "#6E4C36",
	"shingle_dark": "#523727",
	"roof_dark": "#45301F",
	"glass": "#2E2A24",
	"shield_red": "#A8352D",
	"shield_blue": "#2F5E9E",
	"shield_white": "#E2D9C2",
	"gold": "#C9A227",
	"iron": "#5F6670",
	"rune": "#A8352D",
	"water": "#5E9CC0",
	"hay": "#D9B95B",
	"flag": "#A8352D",
	"canvas": "#E4DCC6",
	"earth": "#8F7A55",
	"soil_dark": "#5E4A34",
	"grass": "#7FA06A",
	"wattle": "#8A6A45",
	"clay": "#B4704A",
	"sack": "#D8CBA6",
	"coal": "#2E2B2A",
	"ember": "#E07A2C",
	"horse": "#8A5A34",
	"lamp": "#F0C878",
}

## Çatı türlerinin "koyu" eşleri (sıralar, mahya).
const ROOF_DARK := {"turf": "turf_dark", "thatch": "thatch_dark", "shingle": "shingle_dark"}


func _init() -> void:
	for key: String in VIKING_COLORS:
		colors[key] = VIKING_COLORS[key]


func _plot_color(level: int) -> Color:
	var plot_color := _color("plot")
	return plot_color if level > 0 else plot_color.lightened(0.08)


# --- Salon ve çatı ---

## Tahta salon: isteğe bağlı taş temel (`stone_h`), tahta duvarlar (görünen yüzlerde tahta derzleri, köşe dikmeleri),
## dik beşik çatı. `c` tabanın ortası (y = zemin), `w` x boyu, `d` z boyu; `along_z` ise mahya z boyunca (alınlıklar
## ±z'de). Çatının tepesinin y'sini döndürür. `dragons`: mahya uçlarında ejder başı.
func _hall(c: Vector3, w: float, d: float, h: float, along_z: bool, roof: String = "turf", rise: float = -1.0,
		stone_h: float = 0.25, dragons: bool = false) -> float:
	var y := c.y
	if stone_h > 0.0:
		_box(Vector3(w + 0.08, stone_h, d + 0.08), Vector3(c.x, y, c.z), "stone")
		y += stone_h
	_plank_walls(Vector3(c.x, y, c.z), w, d, h)
	var span := w if along_z else d
	if rise < 0.0:
		rise = span * 0.62
	return _v_roof(w, d, rise, y + h, Vector3(c.x, 0, c.z), along_z, roof, dragons)


## Tahta duvarlı gövde: kutu + görünen (+x, +z) yüzlerde dikey derzler + köşe dikmeleri + alt kuşak.
func _plank_walls(c: Vector3, w: float, d: float, h: float, material: String = "wood") -> void:
	_box(Vector3(w, h, d), c, material)
	var step := 0.42
	var nx := maxi(1, floori(w / step))
	for i in nx:
		var x := -w / 2.0 + (i + 0.5) * w / nx
		_box(Vector3(0.025, h, 0.02), c + Vector3(x, 0, d / 2.0 + 0.005), "wood_dark")
	var nz := maxi(1, floori(d / step))
	for i in nz:
		var z := -d / 2.0 + (i + 0.5) * d / nz
		_box(Vector3(0.02, h, 0.025), c + Vector3(w / 2.0 + 0.005, 0, z), "wood_dark")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.11, h, 0.11), c + Vector3(sx * (w / 2.0 - 0.03), 0, sz * (d / 2.0 - 0.03)), "wood_dark")
	_box(Vector3(w + 0.04, 0.08, d + 0.04), c + Vector3(0, h - 0.08, 0), "wood_dark")


## Dik beşik çatı: duvar tepesi `y`; saçak her yana taşar ve biraz aşağı iner. Alınlık üçgenleri duvar hizasında
## tahta, alınlık tahtaları mahyanın üstünde çaprazlanır (Viking çatısı), padavra ve samanda sıralar, mahya kuşağı.
## `roof`: "turf" | "thatch" | "shingle". Tepenin y'sini döndürür.
func _v_roof(w: float, d: float, rise: float, y: float, offset: Vector3, along_z: bool, roof: String = "turf",
		dragons: bool = false) -> float:
	var pivot := Node3D.new()
	pivot.position = offset + Vector3(0, y, 0)
	if not along_z:
		pivot.rotation.y = PI / 2.0
	_model.add_child(pivot)
	# Yerel çerçevede mahya z boyunca: yerel yarım genişlik `hw` (x), yarım uzunluk `hd` (z).
	var hw := (w if along_z else d) / 2.0
	var hd := (d if along_z else w) / 2.0
	var ov := 0.22
	var ovz := 0.18
	var drop := ov * rise / hw
	var ex := hw + ov
	var ez := hd + ovz
	# Saçak yerel y = −drop; mahya y = rise.
	var e0 := Vector3(-ex, -drop, -ez)
	var e1 := Vector3(-ex, -drop, ez)
	var e2 := Vector3(ex, -drop, ez)
	var e3 := Vector3(ex, -drop, -ez)
	var r0 := Vector3(0, rise, -ez)
	var r1 := Vector3(0, rise, ez)
	var slopes: Array[PackedVector3Array] = [PackedVector3Array([e0, e1, r1]), PackedVector3Array([e0, r1, r0]),
			PackedVector3Array([e2, e3, r0]), PackedVector3Array([e2, r0, r1])]
	var thick := 0.07 if roof == "shingle" else 0.12
	_mesh(pivot, _tri_mesh(slopes, Vector3(0, rise * 0.3, 0), false), Vector3.ZERO, _roof_material(roof))
	# Saçağın kalınlığı: yamaçların biraz altında koyu ikinci kat (yandan kalın dam görünür).
	var under := pivot.get_child(pivot.get_child_count() - 1) as MeshInstance3D
	_mesh(pivot, under.mesh, Vector3(0, -thick, 0), _material(ROOF_DARK.get(roof, "roof_dark")))
	# Alınlık üçgenleri (duvar hizasında, tahta).
	var gables: Array[PackedVector3Array] = []
	for sz: float in [-1.0, 1.0]:
		gables.append(PackedVector3Array([Vector3(-hw, 0, sz * hd), Vector3(hw, 0, sz * hd), Vector3(0, rise, sz * hd)]))
	_mesh(pivot, _tri_mesh(gables, Vector3(0, rise * 0.3, 0), false), Vector3.ZERO, _material("wood"))
	# Görünen alınlıkta (yerel +z: döndürülünce dünyada +x) dikey tahta derzleri ve yatay kiriş.
	var seams := maxi(2, floori(hw * 2.0 / 0.42))
	for i in seams:
		var x := -hw + (i + 0.5) * hw * 2.0 / seams
		var sh := rise * (1.0 - absf(x) / hw)
		if sh > 0.1:
			_part(pivot, Vector3(0.025, sh, 0.02), Vector3(x, 0, hd + 0.006), _material("wood_dark"))
	_part(pivot, Vector3(hw * 2.0, 0.07, 0.03), Vector3(0, 0.0, hd + 0.01), _material("wood_dark"))
	# Sıralar (padavra ve saman) ya da çimen öbekleri.
	var slope_len := Vector2(ex, rise + drop).length()
	var tilt := atan2(rise + drop, ex)
	var courses := 5 if roof == "shingle" else 3
	for side: float in [-1.0, 1.0]:
		for k in courses:
			var t := (k + 0.6) / (courses + 0.4)
			var p := Vector3(side * ex * (1.0 - t), -drop + (rise + drop) * t, 0)
			var n := Vector3(side * sin(tilt), cos(tilt), 0) * 0.012
			var strip := _part(pivot, Vector3(slope_len * 0.05, 0.03, ez * 2.0 + 0.02), p + n - Vector3(0, 0.015, 0),
					_material(ROOF_DARK.get(roof, "roof_dark")))
			strip.rotation.z = -side * tilt
	# Mahya kuşağı.
	_part(pivot, Vector3(0.16, 0.1, ez * 2.0 + 0.04), Vector3(0, rise - 0.05, 0), _material(ROOF_DARK.get(roof, "roof_dark")))
	if roof == "thatch":
		# Saman mahyasında çapraz çubuklar.
		var pins := maxi(2, floori(ez * 2.0 / 0.5))
		for i in pins:
			var z := -ez + (i + 0.5) * ez * 2.0 / pins
			for side: float in [-1.0, 1.0]:
				var pin := _part(pivot, Vector3(0.04, 0.4, 0.04), Vector3(0, rise - 0.12, z), _material("wood_dark"))
				pin.rotation.z = side * 0.6
	# Çapraz alınlık tahtaları (iki uçta), mahyanın üstünde X yapar.
	var ext := 0.32
	var length := slope_len + ext
	for sz: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			var a := Vector3(side * ex, -drop, sz * (ez + 0.02))
			var u := Vector3(-side * ex, rise + drop, 0).normalized()
			var mid := a + u * length / 2.0
			var board := _part(pivot, Vector3(0.1, length, 0.06), mid - Vector3(0, length / 2.0, 0), _material("wood_dark"))
			board.rotation.z = side * atan2(ex, rise + drop)
		if dragons:
			_dragon_head(pivot, Vector3(0, rise + 0.15, sz * (ez + 0.05)), sz)
	return y + rise + ext * 0.75 + (0.35 if dragons else 0.0)


func _roof_material(roof: String) -> StandardMaterial3D:
	var mat := _material(roof)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


## Ejder başı: mahyanın ucunda dışa ve yukarı kıvrılan boyun ve baş (koyu ahşap). `sz` yönü (+1 / −1, yerel z).
func _dragon_head(parent: Node3D, at: Vector3, sz: float, material: String = "wood_dark") -> void:
	var neck := _part(parent, Vector3(0.1, 0.42, 0.1), at, _material(material))
	neck.rotation.x = sz * 0.45
	var head := _part(parent, Vector3(0.11, 0.12, 0.26), at + Vector3(0, 0.34, sz * 0.22), _material(material))
	head.rotation.x = -sz * 0.25
	_part(parent, Vector3(0.04, 0.12, 0.06), at + Vector3(0, 0.44, sz * 0.12), _material(material))


## Eğik dış payandalar (Trelleborg salonu): uzun duvar boyunca dışa yaslanan direkler. `c` gövdenin taban ortası;
## `face` BACK (+z yüzü, x boyunca) ya da RIGHT (+x yüzü, z boyunca); `at` duvarın yüzü.
func _buttresses(base_y: float, h: float, face: Vector3, at: float, positions: Array) -> void:
	for p: float in positions:
		var g := Vector3(p, base_y, at + 0.32) if face == Vector3.BACK else Vector3(at + 0.32, base_y, p)
		var post := _part(_model, Vector3(0.09, h * 1.05, 0.09), g, _material("wood_dark"))
		if face == Vector3.BACK:
			post.rotation.x = -0.28
		else:
			post.rotation.z = 0.28


# --- Kapı, pencere, ışık ---

## Tahta kapı: koyu çerçeve (iki dikme + lento) ve kanat; `bottom` eşiğin ortası.
func _v_door(bottom: Vector3, w: float, h: float, facing: Vector3) -> void:
	var side := Vector3(1, 0, 0) if facing == Vector3.BACK else Vector3(0, 0, 1)
	var post := Vector3(0.09, h + 0.08, 0.09)
	for s: float in [-1.0, 1.0]:
		_box(post, bottom + side * s * (w / 2.0 + 0.04) + facing * 0.03, "wood_dark")
	var lintel := Vector3(w + 0.26, 0.1, 0.1) if facing == Vector3.BACK else Vector3(0.1, 0.1, w + 0.26)
	_box(lintel, bottom + Vector3(0, h, 0) + facing * 0.03, "wood_dark")
	_door(bottom, w, h, facing)
	var band := Vector3(w * 0.9, 0.04, 0.03) if facing == Vector3.BACK else Vector3(0.03, 0.04, w * 0.9)
	for k: float in [0.25, 0.7]:
		_box(band, bottom + Vector3(0, h * k, 0) + facing * 0.065, "iron")


## Küçük pencere: koyu ahşap çerçeve, cam (gece ışır), ahşap kepenk. `center` üst orta.
func _window(center: Vector3, facing: Vector3, w: float = 0.22, h: float = 0.22) -> void:
	var frame := Vector3(w + 0.08, h + 0.08, 0.05) if facing == Vector3.BACK else Vector3(0.05, h + 0.08, w + 0.08)
	var glass := Vector3(w, h, 0.05) if facing == Vector3.BACK else Vector3(0.05, h, w)
	_box(frame, center + facing * 0.02 - Vector3(0, (h + 0.08) / 2.0, 0), "wood_dark")
	_box(glass, center + facing * 0.045 - Vector3(0, h / 2.0, 0), "glass")
	var side := Vector3(1, 0, 0) if facing == Vector3.BACK else Vector3(0, 0, 1)
	var shutter := Vector3(w * 0.45, h + 0.04, 0.03) if facing == Vector3.BACK else Vector3(0.03, h + 0.04, w * 0.45)
	_box(shutter, center + facing * 0.05 + side * (w * 0.5 + 0.12) - Vector3(0, (h + 0.06) / 2.0, 0), "wood")


## Meşale / fener direği: ahşap direk, tepede ışık kutusu ("lamp"; gece ışır) ve küçük demir başlık.
func _torch(g: Vector3, h: float = 0.9) -> void:
	_box(Vector3(0.07, h, 0.07), g, "wood_dark")
	_box(Vector3(0.14, 0.14, 0.14), g + Vector3(0, h, 0), "lamp")
	_box(Vector3(0.18, 0.04, 0.18), g + Vector3(0, h + 0.14, 0), "iron")


## Duvara asılı fener (kapı yanı): `at` fenerin altı, duvardan `facing` yönünde.
func _wall_lamp(at: Vector3, facing: Vector3) -> void:
	_box(Vector3(0.05, 0.05, 0.05) + facing.abs() * 0.12, at + Vector3(0, 0.14, 0) + facing * 0.06, "iron")
	_box(Vector3(0.12, 0.14, 0.12), at + facing * 0.12, "lamp")


# --- Süsler ---

## Yuvarlak kalkan: koyu kenar, renkli yüz, beyaz yarım, ortada demir umbo. `center` kalkanın ortası.
func _shield(center: Vector3, facing: Vector3, r: float = 0.17, color: String = "shield_red") -> void:
	var rot := Vector3(PI / 2.0, 0, 0) if facing == Vector3.BACK else Vector3(0, 0, PI / 2.0)
	for layer: Array in [[r, 0.03, "wood_dark", 0.0], [r * 0.86, 0.03, color, 0.012], [r * 0.24, 0.05, "iron", 0.03]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = float(layer[0])
		mesh.bottom_radius = float(layer[0])
		mesh.height = float(layer[1])
		mesh.radial_segments = 10
		mesh.rings = 1
		var disc := _mesh(_model, mesh, center + facing * (0.02 + float(layer[3])), _material(layer[2]))
		disc.rotation = rot
	# Beyaz dilim (kalkanın yarısını bölen şerit).
	var stripe := Vector3(r * 1.6, r * 0.42, 0.02) if facing == Vector3.BACK else Vector3(0.02, r * 0.42, r * 1.6)
	_box(stripe, center + facing * 0.045 - Vector3(0, r * 0.21, 0), "shield_white")


## Duvar boyunca kalkan sırası: `from`→`to` (kalkan ortaları), renkler sırayla.
func _shield_row(from: Vector3, to: Vector3, count: int, facing: Vector3, r: float = 0.16) -> void:
	var palette := ["shield_red", "shield_blue", "shield_white", "shield_blue"]
	for i in count:
		_shield(from.lerp(to, i / float(maxi(count - 1, 1))), facing, r, palette[i % palette.size()])


## Kazık çit: `a`→`b` (zemin) boyunca sivri uçlu kütükler.
func _palisade(a: Vector3, b: Vector3, h: float = 0.9) -> void:
	var length := a.distance_to(b)
	var n := maxi(2, ceili(length / 0.2))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var hh := h * (0.94 + 0.06 * float(i % 3) / 2.0)
		_cylinder(p, 0.085, hh, "wood", 6)
		_cone(p + Vector3(0, hh, 0), 0.085, 0.16, "wood", 6)
	var yaw := atan2(-(b.z - a.z), b.x - a.x)
	var rail := _part(_model, Vector3(length, 0.07, 0.06), (a + b) / 2.0 + Vector3(0, h * 0.55, 0), _material("wood_dark"))
	rail.rotation.y = yaw


## Örgü çit (çubuklardan): seyrek dikmeler, aralarında örgü pano, üst kuşak.
func _wattle(a: Vector3, b: Vector3, h: float = 0.38) -> void:
	var length := a.distance_to(b)
	var yaw := atan2(-(b.z - a.z), b.x - a.x)
	var panel := _part(_model, Vector3(length, h * 0.8, 0.05), (a + b) / 2.0 + Vector3(0, 0.04, 0), _material("wattle"))
	panel.rotation.y = yaw
	var n := maxi(2, ceili(length / 0.55) + 1)
	for i in n:
		_box(Vector3(0.05, h + 0.06, 0.05), a.lerp(b, i / float(n - 1)), "wood_dark")
	for k: float in [0.3, 0.62]:
		var band := _part(_model, Vector3(length, 0.035, 0.07), (a + b) / 2.0 + Vector3(0, h * k, 0), _material("wood_dark"))
		band.rotation.y = yaw


## Run taşı: gri dikili taş, yüzünde kırmızı kıvrımlı yazı şeridi (`facing` yüzünde).
func _rune_stone(g: Vector3, h: float = 0.7, facing: Vector3 = Vector3.BACK) -> void:
	var size := Vector3(0.36, h, 0.13) if facing == Vector3.BACK else Vector3(0.13, h, 0.36)
	_box(size, g, "stone")
	var cap := Vector3(0.28, 0.1, 0.11) if facing == Vector3.BACK else Vector3(0.11, 0.1, 0.28)
	_box(cap, g + Vector3(0, h, 0), "stone")
	var band := Vector3(0.05, h * 0.75, 0.02) if facing == Vector3.BACK else Vector3(0.02, h * 0.75, 0.05)
	var side := Vector3(1, 0, 0) if facing == Vector3.BACK else Vector3(0, 0, 1)
	for s: float in [-1.0, 1.0]:
		_box(band, g + side * s * 0.09 + Vector3(0, h * 0.12, 0) + facing * 0.07, "rune")
	var loop := Vector3(0.2, 0.05, 0.02) if facing == Vector3.BACK else Vector3(0.02, 0.05, 0.2)
	for k: float in [0.15, 0.5, 0.85]:
		_box(loop, g + Vector3(0, h * k, 0) + facing * 0.075, "rune")


## Uzun gemi: daralan gövde parçaları, kalkık baş ve kıç direkleri (baş ejderli), ortada direk. `along_x` gövde x boyunca.
## `ribs_only` ise yapımı süren iskelet (kaburgalar ve omurga).
func _longship(g: Vector3, length: float, along_x: bool = true, ribs_only: bool = false) -> void:
	var pivot := Node3D.new()
	pivot.position = g
	if along_x:
		pivot.rotation.y = PI / 2.0
	_model.add_child(pivot)
	var beam := length * 0.24
	_part(pivot, Vector3(0.1, 0.1, length * 0.92), Vector3(0, 0, 0), _material("wood_dark"))   # omurga
	if ribs_only:
		var ribs := 7
		for i in ribs:
			var z := -length * 0.36 + i * length * 0.72 / (ribs - 1)
			var span := beam * (1.0 - absf(z) / (length * 0.6))
			for s: float in [-1.0, 1.0]:
				var rib := _part(pivot, Vector3(0.05, 0.42, 0.05), Vector3(s * span * 0.3, 0.05, z), _material("plank"))
				rib.rotation.z = -s * 0.55
	else:
		var segments := 5
		for i in segments:
			var t := (i + 0.5) / segments - 0.5
			var wdt := beam * (1.0 - absf(t) * 1.5)
			var hh := 0.32 + absf(t) * 0.25
			_part(pivot, Vector3(wdt, hh, length / segments + 0.01), Vector3(0, 0.04 + absf(t) * 0.12, t * length),
					_material("wood"))
			_part(pivot, Vector3(wdt + 0.03, 0.05, length / segments + 0.01),
					Vector3(0, 0.04 + absf(t) * 0.12 + hh, t * length), _material("wood_dark"))
		_part(pivot, Vector3(beam * 0.7, 0.03, length * 0.55), Vector3(0, 0.3, 0), _material("plank"))
		for k in 4:
			var z := -length * 0.27 + k * length * 0.18
			for s: float in [-1.0, 1.0]:
				var shield := _part(pivot, Vector3(0.03, 0.17, 0.17), Vector3(s * beam * 0.52, 0.3, z),
						_material("shield_red" if k % 2 == 0 else "shield_blue"))
				shield.rotation.x = 0.0
	for s: float in [-1.0, 1.0]:
		var stem := _part(pivot, Vector3(0.09, 0.7, 0.09), Vector3(0, 0.25, s * length * 0.48), _material("wood_dark"))
		stem.rotation.x = s * 0.5
		if not ribs_only and s > 0:
			_part(pivot, Vector3(0.09, 0.1, 0.2), Vector3(0, 0.82, s * length * 0.6), _material("wood_dark"))


## Gözetleme kulesi: dört direk, çapraz bağlar, korkuluklu platform, padavra piramit çatı. `g` tabanın ortası.
func _watch_tower(g: Vector3, h: float, s: float = 0.9) -> float:
	var hs := s / 2.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var post := _part(_model, Vector3(0.1, h + 0.7, 0.1), g + Vector3(sx * hs, 0, sz * hs), _material("wood_dark"))
			post.rotation = Vector3(-sz * 0.04, 0, sx * 0.04)
	for k: float in [0.35, 0.7]:
		_box(Vector3(s, 0.06, 0.06), g + Vector3(0, h * k, hs), "wood")
		_box(Vector3(0.06, 0.06, s), g + Vector3(hs, h * k, 0), "wood")
	_box(Vector3(s + 0.3, 0.1, s + 0.3), g + Vector3(0, h, 0), "plank")
	for side: Array in [[Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(1, 0, 0), Vector3(0, 0, 1)]]:
		var normal: Vector3 = side[0]
		var along: Vector3 = side[1]
		var size := along * (s + 0.3) + normal * 0.05 + Vector3(0, 0.32, 0)
		_box(size, g + Vector3(0, h + 0.1, 0) + normal * (hs + 0.13), "wood")
	_pyramid(s + 0.5, 0.55, g.y + h + 0.75, Vector3(g.x, 0, g.z), "shingle")
	_torch(g + Vector3(hs + 0.05, h + 0.1, hs + 0.05), 0.3)
	return g.y + h + 1.3


## Kil fırını: taş halka üstünde kil kubbe, önünde korlu ağız, tepesinde baca deliği; duman tüter.
func _clay_kiln(g: Vector3, r: float = 0.42, facing: Vector3 = Vector3.BACK) -> void:
	_cylinder(g, r + 0.06, 0.16, "stone", 10)
	_dome(g + Vector3(0, 0.16, 0), r, "clay")
	_cylinder(g + Vector3(0, r + 0.08, 0), 0.09, 0.14, "clay", 6)
	_arch(g + facing * (r - 0.08), r * 0.5, r * 0.62, facing, "ember")
	_smoke(g + Vector3(0, r + 0.3, 0), 0.7)


## Taş ocak (demirci): taş kutu, üstünde kor, yanında körük.
func _forge(g: Vector3, w: float = 0.6) -> void:
	_box(Vector3(w, 0.45, w * 0.8), g, "stone")
	_box(Vector3(w * 0.7, 0.06, w * 0.55), g + Vector3(0, 0.45, 0), "ember")
	_box(Vector3(0.3, 0.12, 0.2), g + Vector3(-w / 2.0 - 0.2, 0.3, 0), "wood_dark")
	_smoke(g + Vector3(0, 0.6, 0), 0.6)


## Ahşap tekne / küvet (su dolu): `r` yarıçap.
func _tub(g: Vector3, r: float = 0.3, h: float = 0.3) -> void:
	_cylinder(g, r, h, "wood", 10)
	_cylinder(g + Vector3(0, h * 0.3, 0), r + 0.01, 0.04, "iron", 10)
	_cylinder(g + Vector3(0, h - 0.05, 0), r - 0.04, 0.04, "water", 10)


## Taş döşeli zemin parçası.
func _flagstones(size: Vector2, center: Vector3) -> void:
	_box(Vector3(size.x, 0.03, size.y), center, "stone")


## Kuru taş duvar (eksenlere paralel): `a` → `b` taban noktaları.
func _stone_run(a: Vector3, b: Vector3, h: float, t: float = 0.3) -> void:
	var size := Vector3(absf(b.x - a.x) + t, h, absf(b.z - a.z) + t)
	var mid := (a + b) / 2.0
	_box(size, mid, "stone")
	_box(size * Vector3(1.0, 0.0, 1.0) + Vector3(0.02, 0.06, 0.02), mid + Vector3(0, h, 0), "stone_dark")


## Silah askısı ve kalkanlar: mızrak rafı + yanında iki kalkan (dik duran).
func _weapon_rack(g: Vector3, along_x: bool = true) -> void:
	if along_x:
		_spear_rack(g, 4, 0.7)
		_shield(g + Vector3(0.55, 0.22, 0.05), Vector3.BACK, 0.17, "shield_red")
		_shield(g + Vector3(-0.55, 0.22, 0.05), Vector3.BACK, 0.17, "shield_blue")
	else:
		_box(Vector3(0.08, 0.6, 0.06), g + Vector3(0, 0, -0.35), "timber")
		_box(Vector3(0.08, 0.6, 0.06), g + Vector3(0, 0, 0.35), "timber")
		_box(Vector3(0.08, 0.06, 0.76), g + Vector3(0, 0.5, 0), "timber")
		for i in 4:
			var z := -0.26 + i * 0.17
			_box(Vector3(0.03, 1.0, 0.03), g + Vector3(0.06, 0, z), "timber")
			_cone(g + Vector3(0.06, 1.0, z), 0.035, 0.14, "iron", 4)
		_shield(g + Vector3(0.05, 0.22, 0.6), Vector3.RIGHT, 0.17, "shield_red")


## Çuval, fıçı ve sandıklardan küçük yığın.
func _goods(g: Vector3) -> void:
	_barrel(g)
	_barrel(g + Vector3(0.3, 0, 0.05))
	_box(Vector3(0.28, 0.24, 0.28), g + Vector3(0.1, 0, 0.32), "plank")
	_sacks(g + Vector3(-0.3, 0, 0.3), 2)


## Kütük istifi (x boyunca, küçük).
func _woodpile(g: Vector3, length: float = 0.7, along_x: bool = true) -> void:
	if along_x:
		_log_pile(g, length, 2)
	else:
		var pivot := Node3D.new()
		pivot.position = g
		pivot.rotation.y = PI / 2.0
		_model.add_child(pivot)
		var r := 0.1
		for row in 2:
			for i in 3 - row:
				var mesh := CylinderMesh.new()
				mesh.top_radius = r
				mesh.bottom_radius = r
				mesh.height = length
				mesh.radial_segments = 6
				var piece := _mesh(pivot, mesh, Vector3(0, r + row * r * 1.7, (i - (2 - row) / 2.0) * r * 2.05),
						_material("timber"))
				piece.rotation.z = PI / 2.0


## Çimen örtü (arsanın üstünde yeşil zemin; tapınak gibi).
func _lawn(y: float, size: float = 3.9) -> void:
	_box(Vector3(size, 0.02, size), Vector3(0, y, 0), "grass")
