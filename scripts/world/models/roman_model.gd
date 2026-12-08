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
}


func _init() -> void:
	for key: String in ROMAN_COLORS:
		colors[key] = ROMAN_COLORS[key]


## Beşik çatı: taban w × d, sırt yüksekliği `rise`; `ridge_along_z` ise sırt z boyunca (alınlık +z ve −z'de).
## Eğimli yüzler `material`, üçgen alınlıklar `gable_material`. Altında ince koyu saçak şeridi.
func _gable(w: float, d: float, rise: float, y: float, offset: Vector3 = Vector3.ZERO, ridge_along_z: bool = true,
		material: String = "roof", gable_material: String = "marble") -> void:
	var hw := w / 2.0
	var hd := d / 2.0
	var p0 := Vector3(-hw, 0, -hd)
	var p1 := Vector3(hw, 0, -hd)
	var p2 := Vector3(hw, 0, hd)
	var p3 := Vector3(-hw, 0, hd)
	var slopes: Array[PackedVector3Array] = []
	var ends: Array[PackedVector3Array] = []
	if ridge_along_z:
		var a := Vector3(0, rise, -hd)
		var b := Vector3(0, rise, hd)
		slopes = [PackedVector3Array([p0, p3, b]), PackedVector3Array([p0, b, a]),
				PackedVector3Array([p2, p1, a]), PackedVector3Array([p2, a, b])]
		ends = [PackedVector3Array([p3, p2, b]), PackedVector3Array([p1, p0, a])]
	else:
		var a := Vector3(-hw, rise, 0)
		var b := Vector3(hw, rise, 0)
		slopes = [PackedVector3Array([p3, p2, b]), PackedVector3Array([p3, b, a]),
				PackedVector3Array([p1, p0, a]), PackedVector3Array([p1, a, b])]
		ends = [PackedVector3Array([p0, p3, a]), PackedVector3Array([p2, p1, b])]
	var center := Vector3(0, rise * 0.3, 0)
	_mesh(_model, _tri_mesh(slopes, center, true), offset + Vector3(0, y, 0), _material(material))
	_mesh(_model, _tri_mesh(ends, center, false), offset + Vector3(0, y, 0), _material(gable_material))
	_box(Vector3(w, 0.08, d), offset + Vector3(0, y - 0.08, 0), "roof_dark")


static func _tri_mesh(tris: Array[PackedVector3Array], center: Vector3, with_bottom: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in tris:
		var n := (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
		# Godot'da ön yüz saat yönünde: dışa bakan normalin tersine dolanan sırayla yazılır.
		var verts := PackedVector3Array([tri[0], tri[2], tri[1]])
		if n.dot((tri[0] + tri[1] + tri[2]) / 3.0 - center) < 0.0:
			n = -n
			verts = tri
		for v in verts:
			st.set_normal(n)
			st.add_vertex(v)
	if with_bottom and not tris.is_empty():
		# Saçağın altı: eğimli yüzlerin alt köşelerinden düz yüz (aşağı bakar).
		var xs: Array[float] = []
		var zs: Array[float] = []
		for tri in tris:
			for v in tri:
				if v.y == 0.0:
					xs.append(v.x)
					zs.append(v.z)
		var q0 := Vector3(xs.min(), 0, zs.min())
		var q1 := Vector3(xs.max(), 0, zs.min())
		var q2 := Vector3(xs.max(), 0, zs.max())
		var q3 := Vector3(xs.min(), 0, zs.max())
		for v: Vector3 in [q0, q2, q1, q0, q3, q2]:
			st.set_normal(Vector3.DOWN)
			st.add_vertex(v)
	return st.commit()


## Sütun: kaide, gövde, başlık. `bottom` sütunun tabanı.
func _column(bottom: Vector3, height: float, radius: float = 0.09, material: String = "marble") -> void:
	_box(Vector3(radius * 2.6, 0.08, radius * 2.6), bottom, material)
	_cylinder(bottom + Vector3(0, 0.08, 0), radius, height - 0.18, material, 8)
	_box(Vector3(radius * 2.8, 0.1, radius * 2.8), bottom + Vector3(0, height - 0.1, 0), material)


## `from`→`to` arasında eşit aralıklı `count` sütun (uçlar dahil).
func _colonnade(from: Vector3, to: Vector3, count: int, height: float, radius: float = 0.09) -> void:
	for i in count:
		_column(from.lerp(to, i / float(maxi(count - 1, 1))), height, radius)


## Merdiven: `front` en alt basamağın ön ortası; basamaklar `facing` yönünden binaya doğru yükselir.
func _steps(front: Vector3, w: float, count: int, step_h: float = 0.1, step_d: float = 0.18,
		facing: Vector3 = Vector3.BACK, material: String = "marble") -> void:
	for i in count:
		var depth := step_d * (count - i)
		var center := front - facing * depth / 2.0 + Vector3(0, i * step_h, 0)
		var size := Vector3(w, step_h, depth) if facing == Vector3.BACK else Vector3(depth, step_h, w)
		_box(size, center, material)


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
		_box(Vector3(0.22, 0.14, 0.3), p, "canvas")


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
