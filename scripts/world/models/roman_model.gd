class_name RomanModel
extends BuildingModel
## Roma binalarının ortak temeli (medeniyetler, CLAUDE.md §4.35): Roma paleti ve Roma'ya özgü parçalar
## (alınlıklı beşik çatı, sütun dizisi, merdiven, heykel, sancak, çadır, amfora). Biçimler Gemini'nin referans
## çizimlerinden (art/gemini/bina_roma_*.png; arayüzdeki resimler assets/buildings/roma/).

const ROMAN_COLORS := {
	"plot": "#CDBB94",         # açık kum arsa (çizimlerdeki gibi; Osmanlı ve Viking arsalarıyla aynı)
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


## Arsa: açık kum; boş arsa biraz daha açık (taban sınıfının 0,25 açması bu renkte bembeyaz kalıyordu).
func _plot_color(level: int) -> Color:
	var plot_color := _color("plot")
	return plot_color if level > 0 else plot_color.lightened(0.08)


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
	_cloth(ground + Vector3(0, height - 0.37, 0.05), Vector2(0.32, 0.46), "flag", true)
	_box(Vector3(0.32, 0.05, 0.035), ground + Vector3(0, height - 0.63, 0.05), "gold")


## Çadır: üçgen kesitli, sırt x boyunca.
func _tent(ground: Vector3, w: float, d: float, h: float) -> void:
	_gable(w, d, h, ground.y + 0.0, Vector3(ground.x, 0, ground.z), false, "canvas", "canvas")
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.05, h, 0.05), ground + Vector3(sx * (w / 2.0 + 0.02), 0, 0), "timber")


## Sıvalı (veya taş) duvarlı, beşik çatılı basit Roma yapısı: taban merkezi `c`, w × d, duvar yüksekliği h.
func _house(c: Vector3, w: float, d: float, h: float, ridge_along_z: bool = false, wall: String = "plaster",
		rise: float = 0.45) -> void:
	_box(Vector3(w, h, d), c, wall)
	_gable(w + 0.2, d + 0.2, rise, c.y + h, Vector3(c.x, 0, c.z), ridge_along_z, "roof", wall)


## Kırmızı dikdörtgen Roma kalkanı (scutum), altın göbekli; `center` kalkanın ortası, `facing` BACK (+z) veya RIGHT (+x).
func _scutum(center: Vector3, facing: Vector3 = Vector3.BACK, s: float = 1.0) -> void:
	var size := Vector3(0.28, 0.4, 0.04) * s if facing == Vector3.BACK else Vector3(0.04, 0.4, 0.28) * s
	_box(size, center - Vector3(0, size.y / 2.0, 0) + facing * 0.02, "trim")
	_box(Vector3(0.08, 0.08, 0.08) * s, center - Vector3(0, 0.04 * s, 0) + facing * 0.04, "gold")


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


