class_name OttomanModel
extends BuildingModel
## Osmanlı binalarının ortak temeli: Gemini'nin referans çizimlerinin paleti (art/gemini/bina_osm_*.jpg; arayüzdeki
## resimler assets/buildings/osmanli/) — açık kumtaşı arsa, sıcak kesme taş, badanalı sıva, koyu ahşap çatkı, parlak
## kiremit, mavimsi kurşun kubbe, İznik mavisi kuşak — ve Osmanlı parçaları: başlıklı baca (tüter), kemerli taş kapı
## ve pencere, ahşap çatkılı duvar, çıkma payandaları, avlu duvarı, kasnaklı kubbe, kuyu, sedir.
## Kamera +x ve +z yüzlerini görür: çizimin sol ön yüzü +z, sağ ön yüzü +x.

const OTTOMAN_COLORS := {
	"plot": "#CDBB94",
	"stone": "#CDB58C",
	"stone_dark": "#A48F6B",
	"plaster": "#F0E7D3",
	"timber": "#74502F",
	"roof": "#BB5634",
	"roof_dark": "#94432A",
	"lead": "#848E9B",
	"lead_dark": "#6E7E97",
	"trim": "#2F6FB3",
	"glass": "#4B4134",
	"door": "#6A4528",
	"flag": "#C0302A",
	"paving": "#D9CCAB",
	"plank": "#A9794A",
	"hay": "#D9B95B",
	"sack": "#E2D6B5",
	"canvas": "#E6DDC6",
	"goods": "#5E8F4A",
	"cypress": "#3E6B3E",
	"water": "#5E9CC0",
	"brick": "#B65A3A",
	"purple": "#5E3A7A",
}


func _init() -> void:
	for key: String in OTTOMAN_COLORS:
		colors[key] = OTTOMAN_COLORS[key]


## Arsa: açık kumtaşı; boş arsa biraz daha açık (taban sınıfının 0,25 açması bu renkte bembeyaz kalıyordu).
func _plot_color(level: int) -> Color:
	var plot_color := _color("plot")
	return plot_color if level > 0 else plot_color.lightened(0.08)


## Ahşap çerçeveli koyu pencere (çizimlerdeki gibi); `center` pencerenin üst ortası.
func _window(center: Vector3, facing: Vector3, w: float = 0.26, h: float = 0.36) -> void:
	var frame := Vector3(w + 0.08, h + 0.08, 0.05) if facing == Vector3.BACK else Vector3(0.05, h + 0.08, w + 0.08)
	var glass := Vector3(w, h, 0.05) if facing == Vector3.BACK else Vector3(0.05, h, w)
	_box(frame, center + facing * 0.02 - Vector3(0, (h + 0.08) / 2.0, 0), "timber")
	_box(glass, center + facing * 0.045 - Vector3(0, h / 2.0, 0), "glass")


## Kemerli pencere (taş duvarda): taş çerçeve + koyu kemerli cam. `bottom` altının ortası.
func _arch_window(bottom: Vector3, facing: Vector3, w: float = 0.24, h: float = 0.42) -> void:
	_arch(bottom - Vector3(0, 0.04, 0) - facing * 0.01, w + 0.1, h + 0.08, facing, "stone_dark")
	_arch(bottom + facing * 0.01, w, h, facing, "glass")


## Kemerli taş kapı: açık taş kemer çerçevesi + ahşap kanat. `bottom` eşiğin ortası.
func _stone_door(bottom: Vector3, w: float, h: float, facing: Vector3) -> void:
	_arch(bottom - facing * 0.01, w + 0.16, h + 0.1, facing, "stone_dark")
	_arch(bottom + facing * 0.01, w, h, facing, "door")


## Başlıklı badanalı baca (küçük kiremit külahlı); ağzından duman tüter (`smoke` çarpanı, 0 = tütmez).
func _capped_chimney(g: Vector3, h: float, smoke: float = 1.0, w: float = 0.28) -> void:
	_box(Vector3(w, h, w), g, "plaster")
	_box(Vector3(w + 0.06, 0.05, w + 0.06), g + Vector3(0, h, 0), "stone_dark")
	_box(Vector3(w - 0.06, 0.1, w - 0.06), g + Vector3(0, h + 0.05, 0), "coal")
	_roof(w + 0.16, w + 0.16, 0.15, g.y + h + 0.17, Vector3(g.x, 0, g.z))
	if smoke > 0.0:
		_smoke(g + Vector3(0, h + 0.28, 0), smoke)


## Ahşap çatkılı duvar süsü: köşe dikmeleri, üst kiriş, görünen yüzlerde (+z, +x) ara dikmeler ve köşeye yakın çapraz
## payanda. `c` gövdenin taban ortası (y = alt), `xs`: +z yüzündeki ara dikmelerin x'leri, `zs`: +x yüzündekilerin z'leri.
func _half_timber(c: Vector3, w: float, d: float, h: float, xs: Array = [], zs: Array = []) -> void:
	_timber_frame(w, d, c.y, h, Vector3(c.x, 0, c.z))
	var t := 0.08
	for x: float in xs:
		_box(Vector3(t, h, 0.04), c + Vector3(x, 0, d / 2.0 + 0.01), "timber")
	for z: float in zs:
		_box(Vector3(0.04, h, t), c + Vector3(w / 2.0 + 0.01, 0, z), "timber")
	_box(Vector3(w + 0.04, 0.07, 0.04), c + Vector3(0, h * 0.42, d / 2.0 + 0.01), "timber")
	_box(Vector3(0.04, 0.07, d + 0.04), c + Vector3(w / 2.0 + 0.01, h * 0.42, 0), "timber")
	var brace_len := minf(h, 0.9) * 0.75
	var brace := _part(_model, Vector3(0.06, brace_len, 0.03), c + Vector3(-w / 2.0 + 0.32, h * 0.45, d / 2.0 + 0.02),
			_material("timber"))
	brace.rotation.z = -0.6
	var brace2 := _part(_model, Vector3(0.03, brace_len, 0.06), c + Vector3(w / 2.0 + 0.02, h * 0.45, -d / 2.0 + 0.32),
			_material("timber"))
	brace2.rotation.x = 0.6


## Çıkma payandaları: üst katın taşan kenarının altında eğik ahşap destekler. `edge_y` üst katın tabanı; `face`
## BACK (+z yüzü, xs boyunca) veya RIGHT (+x yüzü, zs boyunca); `at` duvarın yüzündeki nokta (x veya z).
func _brackets(edge_y: float, face: Vector3, at: float, positions: Array, reach: float = 0.25) -> void:
	for p: float in positions:
		var base := Vector3(p, edge_y - 0.42, at) if face == Vector3.BACK else Vector3(at, edge_y - 0.42, p)
		var piece := _part(_model, Vector3(0.07, 0.5, 0.07), base + face * (reach / 2.0), _material("timber"))
		if face == Vector3.BACK:
			piece.rotation.x = 0.55
		else:
			piece.rotation.z = -0.55


## Düz taş duvar parçası (eksenlere paralel): `a` → `b` taban noktaları, yükseklik `h`, kalınlık `t`, taş başlık.
func _wall_run(a: Vector3, b: Vector3, h: float, t: float = 0.18, material: String = "stone") -> void:
	var size := Vector3(absf(b.x - a.x) + t, h, absf(b.z - a.z) + t)
	var mid := (a + b) / 2.0
	_box(size, mid, material)
	_box(size + Vector3(0.05, 0.0, 0.05) - Vector3(0, h - 0.05, 0), mid + Vector3(0, h, 0), "stone_dark")


## Kasnaklı kubbe: sekizgen taş kasnak + kurşun kubbe + tepede alem. `g` kasnağın tabanı.
func _drum_dome(g: Vector3, r: float, drum_h: float = 0.25, material: String = "lead") -> void:
	_cylinder(g, r + 0.04, drum_h, "stone", 8)
	_dome(g + Vector3(0, drum_h, 0), r, material)
	_cylinder(g + Vector3(0, drum_h + r - 0.02, 0), 0.025, 0.16, "gold", 4)
	_box(Vector3(0.06, 0.06, 0.06), g + Vector3(0, drum_h + r + 0.12, 0), "gold")


## Taş bilezikli kuyu, üstünde ahşap çıkrık.
func _well(g: Vector3) -> void:
	_cylinder(g, 0.24, 0.32, "stone", 8)
	_cylinder(g + Vector3(0, 0.3, 0), 0.17, 0.03, "water", 8)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, 0.55, 0.05), g + Vector3(sx * 0.2, 0.3, 0), "timber")
	_box(Vector3(0.48, 0.05, 0.05), g + Vector3(0, 0.82, 0), "timber")
	_roof(0.6, 0.36, 0.14, g.y + 0.9, Vector3(g.x, 0, g.z))


## Ahşap sedir (oturak): `along_x` ise x boyunca uzanır.
func _bench(g: Vector3, along_x: bool = true, length: float = 0.6) -> void:
	var size := Vector3(length, 0.06, 0.18) if along_x else Vector3(0.18, 0.06, length)
	_box(size, g + Vector3(0, 0.2, 0), "timber")
	for s: float in [-1.0, 1.0]:
		var leg := Vector3(s * (length / 2.0 - 0.06), 0, 0) if along_x else Vector3(0, 0, s * (length / 2.0 - 0.06))
		_box(Vector3(0.06, 0.2, 0.14) if along_x else Vector3(0.14, 0.2, 0.06), g + leg, "timber")


## Taş döşeli avlu zemini.
func _court(size: Vector2, center: Vector3) -> void:
	_box(Vector3(size.x, 0.03, size.y), center, "paving")


## Tahta merdiven: ayağı `foot`'ta, +x'ten −x'e (binaya) yaslanır; genişliği z boyunca.
func _ladder(foot: Vector3, height: float, lean: float = 0.45, w: float = 0.36) -> void:
	var pivot := Node3D.new()
	pivot.position = foot
	pivot.rotation.z = lean
	_model.add_child(pivot)
	var length := height / cos(lean)
	for sz: float in [-1.0, 1.0]:
		_part(pivot, Vector3(0.05, length, 0.05), Vector3(0, 0, sz * w / 2.0), _material("timber"))
	var rungs := maxi(2, floori(length / 0.25))
	for i in rungs:
		_part(pivot, Vector3(0.04, 0.03, w), Vector3(0, (i + 0.7) * length / (rungs + 0.4), 0), _material("timber"))


## Ahşap korkuluk (eksenlere paralel): `a` → `b` döşeme hizasında, yükseklik `h`.
func _railing(a: Vector3, b: Vector3, h: float = 0.4) -> void:
	var length := a.distance_to(b)
	var n := maxi(2, ceili(length / 0.22) + 1)
	for i in n:
		_box(Vector3(0.04, h, 0.04), a.lerp(b, i / float(n - 1)), "timber")
	var size := Vector3(absf(b.x - a.x) + 0.05, 0.05, absf(b.z - a.z) + 0.05)
	_box(size, (a + b) / 2.0 + Vector3(0, h, 0), "timber")


## Kesik koni gövde (değirmen kulesi, fırın bacası): taban yarıçapı `r0`, tepe `r1`.
func _frustum(g: Vector3, r0: float, r1: float, h: float, material: String, sides: int = 10) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r1
	mesh.bottom_radius = r0
	mesh.height = h
	mesh.radial_segments = sides
	mesh.rings = 1
	_mesh(_model, mesh, g + Vector3(0, h / 2.0, 0), _material(material))


## Hamam kubbesi: kasnaklı kurşun kubbe, üstünde iki sıra yıldız biçimli cam fil gözü (ışıklık).
func _skylight_dome(g: Vector3, r: float, drum_h: float = 0.22) -> void:
	_drum_dome(g, r, drum_h)
	var center := g + Vector3(0, drum_h, 0)
	for ring: Array in [[0.55, 8], [1.05, 5]]:
		var elev := float(ring[0])
		var count := int(ring[1])
		for i in count:
			var a := TAU * (i + 0.5 * float(elev > 1.0)) / count
			var dir := Vector3(cos(a) * cos(elev), sin(elev), sin(a) * cos(elev))
			var dot := _part(_model, Vector3.ONE * r * 0.11, center + dir * (r - 0.01) - Vector3(0, r * 0.05, 0),
					_material("water"))
			dot.rotation = Vector3(0.0, -a, elev)


## Kubbeli taş fırın (ocak): `facing` yönünde korlu kemerli ağız; tepesinden duman (`smoke` çarpanı).
func _stone_kiln(g: Vector3, r: float, facing: Vector3 = Vector3.BACK, smoke: float = 0.7) -> void:
	_cylinder(g, r, 0.18, "stone", 10)
	_dome(g + Vector3(0, 0.18, 0), r, "stone")
	_cylinder(g + Vector3(0, r + 0.1, 0), 0.1, 0.12, "stone_dark", 6)
	_arch(g + facing * (r - 0.08), r * 0.55, r * 0.75, facing, "ember")
	if smoke > 0.0:
		_smoke(g + Vector3(0, r + 0.3, 0), smoke)
