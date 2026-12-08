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
