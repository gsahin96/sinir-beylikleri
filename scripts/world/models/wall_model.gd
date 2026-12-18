class_name WallModel
extends Node3D
## Sur — low-poly, düz renk (stil denemesi). Köyü elips biçiminde çevreler; önde (+z, köy yolunun
## geçtiği yer) kapı. Aşamalar (visuals.json › params.stage):
##   0 (seviye 0) kesikli taş temel çizgisi,
##   1 ahşap çit (kazıklar) + ahşap gözetleme kuleleri + ahşap kapı,
##   2 mazgallı taş sur + kare burçlar + iki burçlu kapı,
##   3 yüksek mazgallı sur + konik külahlı yuvarlak burçlar + bayraklı kapı.
## İnşaat sürerken bir sonraki aşamanın yarı saydam hayaleti görünür.
## params: stage, radius_x, radius_z, segments, towers, colors (isteğe bağlı), style (isteğe bağlı; "roma": aşama 3'te
## kulelerde ve surun üstünde kırmızı kuşak, kapıda iki sancak; renkler
## params.colors'tan; referans assets/buildings/roma/sur_*.png; "viking": aşama 2–3 toprak sur üstünde kazık çit,
## ahşap kuleler ve kapı evi, aşama 3'te taş kaplama, çimen sırt, kapıda boyalı kalkanlar ve sancak; "japon": aşama 2–3
## basamaklı taş temel (ishigaki) üstünde kiremit başlıklı beyaz duvar, katlı beyaz yagura kuleleri, çatılı kapı kulesi
## (yaguramon), aşama 3'te yüksek temel, mazgal delikleri, üç katlı kuleler ve kapıda sancaklar).
## Ayrıntılar (Görkem'in isteği, 2026-12-11): taş surda koyu kaide, korniş ve dış yüzde mazgal delikleri; kulelerde
## kaide, korniş, mazgal delikleri ve külahın tepesinde altın alem; kapıda taş çerçeve, kilit taşı, fenerler, yol
## döşemesi ve (aşama 3) kapı üstünde çıkma (makikuli) sırası; çit aşamasında iç tarafta kuşak; Viking ve Japon
## surlarına kendi ayrıntıları. Kapılardaki bayraklar ve asılı sancaklar medeniyetin bayrağı (civilizations.json ›
## flag; stil boşsa varsayılan medeniyet), aşama 1'den itibaren.
## Görsel sözleşme için building_block.gd'ye bakınız (apply_visual). Her duvar parçası tıklanabilir.

@export var selected_color: Color = Color("#F2C94C")
@export var colors: Dictionary = {
	"stone": "#A39A88",
	"stone_dark": "#857C6B",
	"timber": "#6B4A32",
	"roof": "#B4543A",
	"door": "#5A3A24",
	"flag": "#B8332E",
	"trim": "#9B1B1B",
	"earth": "#9C8462",
	"turf": "#6F8F45",
	"shield": "#2F5E9E",
	"gold": "#D4A62A",
	"ember": "#F2A33A",
}

const LABEL_GAP := 1.0
const EMISSION_ENERGY := 0.22
## Kapı açıklığının yarı genişliği (m).
const GATE_HALF := 1.3

## Aşama → [duvar yüksekliği, kalınlık, kule yüksekliği, kule genişliği]
const STAGE_SHAPES := {
	0: [0.15, 0.5, 0.0, 0.0],
	1: [1.5, 0.28, 2.4, 1.0],
	2: [1.6, 0.6, 2.4, 1.4],
	3: [2.1, 0.7, 3.0, 1.0],
}

## Palet anahtarı → malzeme: dokulu anahtarlar (taş, ahşap, çimen; SurfaceTextures) ShaderMaterial, ötekiler düz renk.
var _materials: Dictionary[String, Material] = {}
var _wave_materials: Dictionary[String, ShaderMaterial] = {}
var _ghost_material := StandardMaterial3D.new()
var _built_key := ""
var _pulse_time := 0.0
var _height := 0.0
var _style := ""
var _rx := 16.0
var _rz := 12.0

@onready var _parts: Node3D = $Parts
@onready var _ghost: Node3D = $Ghost
@onready var _label: Label3D = $Label


func _ready() -> void:
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	set_process(false)


func apply_visual(info: Dictionary) -> void:
	var level: int = info.get("level", 0)
	var params: Dictionary = info.get("params", {})
	var selected: bool = info.get("selected", false)
	var constructing: bool = info.get("under_construction", false)
	for key: Variant in params.get("colors", {}):
		colors[str(key)] = str(params["colors"][key])
	var radius_x := float(params.get("radius_x", 16.0))
	var radius_z := float(params.get("radius_z", 12.0))
	var segments := maxi(8, int(params.get("segments", 32)))
	var towers := maxi(0, int(params.get("towers", 8)))
	var stage := clampi(int(params.get("stage", 1)), 1, 3) if level > 0 else 0
	_style = str(params.get("style", ""))

	var key := "%d|%s|%s|%d|%d|%s" % [stage, radius_x, radius_z, segments, towers, _style]
	if key != _built_key:
		_built_key = key
		for child in _parts.get_children():
			child.queue_free()
		_wave_materials.clear()   # bayrak dokusu surun medeniyetine göre
		_build(stage, radius_x, radius_z, segments, towers)
	# Hayalet: bir sonraki aşamanın duvar yüksekliğinde (seviye içinde aşama değişmiyorsa aynı yükseklik).
	for child in _ghost.get_children():
		child.queue_free()
	if constructing:
		var next_stage := clampi(maxi(stage, 1), 1, 3)
		_build_ghost(radius_x, radius_z, segments, float(STAGE_SHAPES[next_stage][0]) + 0.1)
	set_process(constructing)

	for key_name: String in _materials:
		var color := _color(key_name) if level > 0 else _color(key_name).darkened(0.2)
		if _materials[key_name] is ShaderMaterial:
			var textured := _materials[key_name] as ShaderMaterial
			textured.set_shader_parameter("base_color", color)
			SurfaceTextures.set_emission(textured, selected, selected_color, EMISSION_ENERGY)
			continue
		var mat := _materials[key_name] as StandardMaterial3D
		mat.albedo_color = color
		mat.emission_enabled = selected
		mat.emission = selected_color
		mat.emission_energy_multiplier = EMISSION_ENERGY
	for wave: ShaderMaterial in _wave_materials.values():
		wave.set_shader_parameter("color", _color("flag"))
		wave.set_shader_parameter("highlight", selected_color)
		wave.set_shader_parameter("highlight_energy", EMISSION_ENERGY if selected else 0.0)

	var status := "inşa edilmedi" if level == 0 else "Seviye %d" % level
	if constructing:
		status = "Seviye %d → %d" % [level, info.get("target_level", level + 1)]
	_label.text = "%s · %s" % [info.get("name", "Sur"), status]
	_label.position = Vector3(0, _height + LABEL_GAP, -radius_z)
	_label.modulate = selected_color if selected else Color.WHITE


func _process(delta: float) -> void:
	_pulse_time += delta
	_ghost_material.albedo_color = Color(1, 1, 1, 0.15 + 0.1 * sin(_pulse_time * 3.0))


# --- Kurulum ---

func _build(stage: int, rx: float, rz: float, segments: int, towers: int) -> void:
	var shape: Array = STAGE_SHAPES[stage]
	var h: float = shape[0]
	var t: float = shape[1]
	var tower_h: float = shape[2]
	var tower_w: float = shape[3]
	_height = maxf(h, tower_h)
	_rx = rx
	_rz = rz
	var wall_material := "timber" if stage == 1 else ("stone_dark" if stage == 0 else "stone")

	for piece in _wall_pieces(rx, rz, segments):
		var p0: Vector3 = piece[0]
		var p1: Vector3 = piece[1]
		var yaw := atan2(-(p1.z - p0.z), p1.x - p0.x)
		var length := p0.distance_to(p1)
		if stage == 0:
			# Kesikli temel: parçanın yalnızca ortası.
			_add_box((p0 + p1) / 2.0, Vector3(length * 0.5, h, t), yaw, wall_material)
			continue
		if stage == 1:
			# Kazık çit toprak sırtın üstünde (Osmanlı ve Roma çizimleri).
			_add_box((p0 + p1) / 2.0, Vector3(length + 0.3, 0.45, 1.1), yaw, "earth", false)
			_palisade(p0, p1, h)
			_rail(p0, p1, h * 0.62, 0.0)
			_add_pick_body((p0 + p1) / 2.0, Vector3(length, h, t + 0.3), yaw)
			continue
		if _style == "viking":
			_viking_piece(p0, p1, stage, yaw)
			continue
		if _style == "japon":
			_japan_piece(p0, p1, stage, yaw)
			continue
		_add_box((p0 + p1) / 2.0, Vector3(length + t * 0.5, h, t), yaw, wall_material)
		_wall_details(p0, p1, stage, h, t, yaw)
		if _style == "roma" and stage == 3:
			_add_box((p0 + p1) / 2.0 + Vector3(0, h - 0.35, 0), Vector3(length + t * 0.5 + 0.02, 0.14, t + 0.04), yaw,
					"trim", false)
		_merlons(p0, p1, h, yaw)

	if stage == 0:
		return
	if _style == "viking" and stage >= 2:
		for a in tower_angles(rx, rz, towers):
			_viking_tower(stage, Vector3(rx * cos(a), 0.0, rz * sin(a)))
		_viking_gate(stage, Vector3(0, 0, rz))
		return
	if _style == "japon" and stage >= 2:
		for a in tower_angles(rx, rz, towers):
			_japan_tower(stage, Vector3(rx * cos(a), 0.0, rz * sin(a)))
		_japan_gate(stage, Vector3(0, 0, rz))
		return
	for a in tower_angles(rx, rz, towers):
		_tower(stage, Vector3(rx * cos(a), 0.0, rz * sin(a)), tower_w, tower_h)
	_gate(stage, Vector3(0, 0, rz), h, t, tower_w, tower_h)


## Kulelerin elips açıları (nokta = (rx·cos a, 0, rz·sin a)). Kapının yanına kule konmaz; kapının kendi
## burçları var. Köy yaşamı nöbetçileri kulelerin içinden geçmesin diye de kullanılır.
static func tower_angles(rx: float, rz: float, towers: int) -> Array[float]:
	var angles: Array[float] = []
	for i in towers:
		var a := TAU * (i + 0.5) / towers
		if rz * sin(a) > 0.0 and absf(rx * cos(a)) < GATE_HALF + 3.0:
			continue
		angles.append(a)
	return angles


## Bir kulenin yataydaki yarı genişliği (merkezden en uzak kenarı, m).
static func tower_radius(stage: int) -> float:
	var w: float = STAGE_SHAPES.get(stage, STAGE_SHAPES[1])[3]
	match stage:
		2:
			return w * 0.71  # kare burç, köşegen
		3:
			return w * 0.8   # yuvarlak burç
	return w * 0.55          # ahşap kule, platform


## Elips üzerindeki duvar parçaları; kapı açıklığı (+z, |x| < GATE_HALF) kırpılır.
func _wall_pieces(rx: float, rz: float, segments: int) -> Array:
	var pieces := []
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var p0 := Vector3(rx * cos(a0), 0.0, rz * sin(a0))
		var p1 := Vector3(rx * cos(a1), 0.0, rz * sin(a1))
		var in0 := p0.z > 0.0 and absf(p0.x) < GATE_HALF
		var in1 := p1.z > 0.0 and absf(p1.x) < GATE_HALF
		var crosses := p0.z > 0.0 and p1.z > 0.0 and signf(p0.x) != signf(p1.x)
		if in0 and in1:
			continue
		if not in0 and not in1 and not crosses:
			pieces.append([p0, p1])
			continue
		# Kapı kenarına kadar kırp (p0 tarafı ve/veya p1 tarafı).
		var edge0 := GATE_HALF * signf(p0.x)
		var edge1 := GATE_HALF * signf(p1.x)
		if not in0:
			pieces.append([p0, p0.lerp(p1, (p0.x - edge0) / (p0.x - p1.x))])
		if not in1:
			pieces.append([p1.lerp(p0, (p1.x - edge1) / (p1.x - p0.x)), p1])
	return pieces


## Ahşap çit: sivri uçlu kazıklar.
func _palisade(p0: Vector3, p1: Vector3, h: float) -> void:
	var count := maxi(1, floori(p0.distance_to(p1) / 0.34))
	for i in count:
		var p := p0.lerp(p1, (i + 0.5) / count)
		var post_h := h * (0.92 + 0.08 * SeededRandom.hash2(roundi(p.x * 10.0), roundi(p.z * 10.0), 5))
		_add_cylinder(p, 0.15, post_h, "timber", 6)
		_add_cone(p + Vector3(0, post_h, 0), 0.15, 0.25, "timber", 6)


## Elipsin `p` noktasındaki dışa bakan normali (yatay).
func _outward(p: Vector3) -> Vector3:
	return Vector3(p.x / (_rx * _rx), 0.0, p.z / (_rz * _rz)).normalized()


## Taş sur parçasının ayrıntıları: koyu taş kaide, mazgalların altında korniş, dış yüzde mazgal delikleri.
func _wall_details(p0: Vector3, p1: Vector3, stage: int, h: float, t: float, yaw: float) -> void:
	var mid := (p0 + p1) / 2.0
	var length := p0.distance_to(p1) + t * 0.5
	_add_box(mid, Vector3(length, 0.35, t + 0.16), yaw, "stone_dark", false)
	_add_box(mid + Vector3(0, h - 0.12, 0), Vector3(length, 0.12, t + 0.12), yaw, "stone_dark", false)
	var n := _outward(mid)
	var count := maxi(1, floori(length / (1.4 if stage == 3 else 1.9)))
	for i in count:
		var p := p0.lerp(p1, (i + 0.5) / count)
		_add_box(p + n * (t / 2.0 + 0.01) + Vector3(0, h * 0.42, 0), Vector3(0.12, 0.38, 0.06), yaw, "door", false)


## Çitin iç tarafında yatay kuşak (kazıkları bağlayan kiriş). `y0` kuşağın oturduğu yükseklik ekleri için.
func _rail(p0: Vector3, p1: Vector3, y: float, y0: float) -> void:
	var mid := (p0 + p1) / 2.0
	var yaw := atan2(-(p1.z - p0.z), p1.x - p0.x)
	_add_box(mid - _outward(mid) * 0.2 + Vector3(0, y0 + y, 0), Vector3(p0.distance_to(p1) + 0.1, 0.1, 0.08), yaw,
			"door", false)


## Kare yüzlerde mazgal delikleri (4 yüz), `y` yüksekliğinde; `half` merkezden yüzeye.
func _square_slits(p: Vector3, half: float, y: float) -> void:
	for side: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var size := Vector3(0.12, 0.36, 0.05) if side.z != 0.0 else Vector3(0.05, 0.36, 0.12)
		_add_box(p + side * (half + 0.01) + Vector3(0, y, 0), size, 0.0, "door", false)


## Külahın tepesinde altın alem (ince direk + top + uç).
func _finial(top: Vector3) -> void:
	_add_cylinder(top - Vector3(0, 0.05, 0), 0.03, 0.3, "gold", 6)
	_add_mesh(_sphere_mesh(0.08), top + Vector3(0, 0.3, 0), "gold")
	_add_cone(top + Vector3(0, 0.36, 0), 0.04, 0.16, "gold", 6)


static func _sphere_mesh(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	return mesh


## Kapı yanında fener: ahşap kol, sıcak ışıklı kutu.
func _lantern(at: Vector3) -> void:
	_add_box(at, Vector3(0.06, 0.06, 0.25), 0.0, "door", false)
	_add_box(at + Vector3(0, -0.24, 0.14), Vector3(0.16, 0.22, 0.16), 0.0, "ember", false)
	_add_box(at + Vector3(0, -0.03, 0.14), Vector3(0.2, 0.05, 0.2), 0.0, "door", false)


## Kapının tam üstünde, uzaktan seçilen büyük medeniyet bayrağı (Görkem'in isteği, 2026-12-13: kapı burçlarındaki
## küçük bayraklar görünmüyordu). `top`: kapının en üst noktası (düğüme göre y).
func _gate_standard(center: Vector3, top: float, stage: int) -> void:
	var pole_h := 2.0 + 0.4 * stage
	_pole_flag(center + Vector3(-0.05, top, 0.0), pole_h, Vector2(1.6, 1.05))
	_height = maxf(_height, top + pole_h + 0.2)


## Direkte medeniyet bayrağı; `pole_base` direğin dibi, bayrak +x'e açılır.
func _pole_flag(pole_base: Vector3, pole_h: float, cloth: Vector2 = Vector2(0.9, 0.6)) -> void:
	_add_box(pole_base, Vector3(0.07, pole_h, 0.07), 0.0, "door", false)
	_add_mesh(_sphere_mesh(0.06), pole_base + Vector3(0, pole_h + 0.03, 0), "gold")
	_add_cloth(pole_base + Vector3(cloth.x / 2.0 + 0.03, pole_h - cloth.y / 2.0 - 0.05, 0), cloth, false)


func _merlons(p0: Vector3, p1: Vector3, h: float, yaw: float) -> void:
	var count := maxi(1, floori(p0.distance_to(p1) / 0.7))
	for i in count:
		var p := p0.lerp(p1, (i + 0.5) / count)
		_add_box(p + Vector3(0, h, 0), Vector3(0.35, 0.3, 0.3), yaw, "stone", false)


func _tower(stage: int, p: Vector3, w: float, h: float) -> void:
	match stage:
		1:
			# Ahşap gözetleme kulesi: dört direk, platform, küçük külah.
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_add_box(p + Vector3(sx * w * 0.4, 0, sz * w * 0.4), Vector3(0.12, h, 0.12), 0.0, "timber", false)
			_add_box(p + Vector3(0, h - 0.6, 0), Vector3(w, 0.12, w), 0.0, "timber")
			_add_box(p + Vector3(0, h - 0.48, 0), Vector3(w, 0.35, w), 0.0, "timber", false)
			_add_cone(p + Vector3(0, h, 0), w * 0.75, 0.7, "timber", 4)
			# Platforma çıkan merdiven (köy tarafında).
			var inward := -_outward(p)
			for k in 2:
				_add_box(p + inward * (w * 0.55) + Vector3(-0.22 + 0.44 * k, 0, 0), Vector3(0.06, h - 0.6, 0.06), 0.0,
						"door", false)
			for k in 5:
				_add_box(p + inward * (w * 0.55) + Vector3(0, 0.3 + (h - 0.9) * k / 4.0, 0), Vector3(0.5, 0.05, 0.05),
						0.0, "door", false)
		2:
			_add_box(p, Vector3(w, h, w), 0.0, "stone")
			_add_box(p, Vector3(w + 0.22, 0.45, w + 0.22), 0.0, "stone_dark", false)
			_add_box(p + Vector3(0, h - 0.15, 0), Vector3(w + 0.14, 0.15, w + 0.14), 0.0, "stone_dark", false)
			_square_slits(p, w / 2.0, h * 0.55)
			for sx: float in [-1.0, 1.0]:
				_add_box(p + Vector3(sx * w * 0.35, h, 0), Vector3(0.35, 0.3, 0.35), 0.0, "stone", false)
				_add_box(p + Vector3(0, h, sx * w * 0.35), Vector3(0.35, 0.3, 0.35), 0.0, "stone", false)
		3:
			var r := w * 0.8
			_add_cylinder(p, r, h, "stone", 10)
			_add_box(p, Vector3(r * 1.6, h, r * 1.6), 0.0, "stone", true, false)  # yalnızca tıklama kutusu
			_add_cylinder(p + Vector3(0, h, 0), r + 0.12, 0.2, "stone_dark", 10)
			_add_cone(p + Vector3(0, h + 0.2, 0), r + 0.2, 1.1, "roof", 10)
			_add_cylinder(p, r + 0.14, 0.5, "stone_dark", 10)
			for k in 4:
				var a := TAU * (k + 0.125) / 4.0
				var face := p + Vector3(cos(a), 0, sin(a)) * (r - 0.02)
				_add_box(face + Vector3(0, h * 0.55, 0), Vector3(0.12, 0.38, 0.12), 0.0, "door", false)
			_finial(p + Vector3(0, h + 1.3, 0))
			if _style == "roma":
				for band: float in [0.35, 0.7]:
					_add_cylinder(p + Vector3(0, h * band, 0), r + 0.03, 0.14, "trim", 10)


func _gate(stage: int, center: Vector3, h: float, t: float, tower_w: float, tower_h: float) -> void:
	var span := GATE_HALF * 2.0
	match stage:
		1:
			for sx: float in [-1.0, 1.0]:
				_add_cylinder(center + Vector3(sx * GATE_HALF, 0, 0), 0.2, h + 0.5, "timber", 6)
			_add_box(center + Vector3(0, h + 0.2, 0), Vector3(span + 0.4, 0.22, 0.22), 0.0, "timber")
			for sx: float in [-1.0, 1.0]:
				_add_box(center + Vector3(sx * GATE_HALF * 0.5, 0, 0.05), Vector3(GATE_HALF - 0.05, h * 0.9, 0.1), 0.0,
						"door")
				# Kanatlarda demir kuşaklar.
				for band: float in [0.25, 0.65]:
					_add_box(center + Vector3(sx * GATE_HALF * 0.5, h * 0.9 * band, 0.11),
							Vector3(GATE_HALF - 0.15, 0.06, 0.03), 0.0, "stone_dark", false)
			_pole_flag(center + Vector3(GATE_HALF, 0, 0.25), h + 1.4)
			_gate_standard(center, h + 0.31, stage)
		2, 3:
			var tw := tower_w * (1.1 if stage == 3 else 1.0)
			for sx: float in [-1.0, 1.0]:
				var tp := center + Vector3(sx * (GATE_HALF + tw / 2.0), 0, 0)
				if stage == 2:
					_add_box(tp, Vector3(tw, tower_h + 0.3, tw), 0.0, "stone")
				else:
					_add_cylinder(tp, tw * 0.8, tower_h + 0.3, "stone", 10)
					_add_box(tp, Vector3(tw * 1.6, tower_h + 0.3, tw * 1.6), 0.0, "stone", true, false)
					_add_cone(tp + Vector3(0, tower_h + 0.3, 0), tw * 0.8 + 0.2, 1.1, "roof", 10)
				_add_box(tp, Vector3(tw + 0.24, 0.5, tw + 0.24), 0.0, "stone_dark", false)
				_square_slits(tp, tw / 2.0 if stage == 2 else tw * 0.8, (tower_h + 0.3) * 0.6)
			# Kapı üstü köprü ve kemerli kanatlar.
			var front := t / 2.0
			_add_box(center + Vector3(0, h * 0.72, 0), Vector3(span, h * 0.28 + 0.2, t + 0.1), 0.0, "stone")
			_add_box(center + Vector3(0, 0, front + 0.04), Vector3(span - 0.3, h * 0.7, 0.08), 0.0, "door", false)
			for band: float in [0.22, 0.5]:   # kanatlarda demir kuşaklar
				_add_box(center + Vector3(0, h * 0.7 * band, front + 0.09), Vector3(span - 0.4, 0.06, 0.03), 0.0,
						"stone_dark", false)
			_add_box(center + Vector3(0, 0, front + 0.09), Vector3(0.05, h * 0.68, 0.03), 0.0, "stone_dark", false)
			# Taş çerçeve (söveler + kemer alnı) ve kilit taşı.
			for sx: float in [-1.0, 1.0]:
				_add_box(center + Vector3(sx * (span / 2.0 - 0.08), 0, front + 0.08), Vector3(0.22, h * 0.72, 0.12), 0.0,
						"stone_dark", false)
			_add_box(center + Vector3(0, h * 0.7, front + 0.08), Vector3(span + 0.1, 0.2, 0.14), 0.0, "stone_dark", false)
			_add_box(center + Vector3(0, h * 0.66, front + 0.12), Vector3(0.24, 0.34, 0.1), 0.0, "stone", false)
			# Kapı üstünde mazgallar; aşama 3'te öne taşan çıkma (makikuli) sırası.
			_merlons(center + Vector3(-span / 2.0, 0, 0), center + Vector3(span / 2.0, 0, 0), h + 0.2, 0.0)
			if stage == 3:
				_add_box(center + Vector3(0, h + 0.02, front + 0.18), Vector3(span, 0.18, 0.3), 0.0, "stone", false)
				for k in 5:
					_add_box(center + Vector3(-span / 2.0 + 0.26 + (span - 0.52) * k / 4.0, h - 0.28, front + 0.18),
							Vector3(0.14, 0.3, 0.2), 0.0, "stone_dark", false)
			# Fenerler ve yol döşemesi.
			for sx: float in [-1.0, 1.0]:
				_lantern(center + Vector3(sx * (span / 2.0 + 0.22), h * 0.55, front + 0.12))
			_add_box(center + Vector3(0, 0, front + 0.6), Vector3(span - 0.2, 0.04, 1.6), 0.0, "stone_dark", false)
			if stage == 3 and _style == "roma":
				# Kapının iki yanında asılı medeniyet sancakları.
				for sx: float in [-1.0, 1.0]:
					var bp := center + Vector3(sx * (GATE_HALF - 0.35), h * 0.08, front + 0.12)
					_add_cloth(bp + Vector3(0, h * 0.2, 0), Vector2(0.46, 0.69), true)
					_add_box(bp + Vector3(0, h * 0.37, 0), Vector3(0.54, 0.06, 0.08), 0.0, "door", false)
			# Kapı burçlarında medeniyet bayrakları (aşama 2'den).
			for sx: float in [-1.0, 1.0]:
				var top := tower_h + 0.3 + (1.1 if stage == 3 else 0.0)
				_pole_flag(center + Vector3(sx * (GATE_HALF + tw / 2.0) + (0.0 if stage == 3 else -0.2 * sx), top,
						0.0 if stage == 3 else 0.15), 1.2 if stage == 3 else 1.0)
			_gate_standard(center, h + 0.2, stage)
	_height = maxf(_height, tower_h + (2.7 if stage == 3 else 1.4))


# --- Viking suru (style "viking", aşama 2–3) ---

## Aşama → [toprak surun yüksekliği, taban genişliği, çitin yüksekliği, kule yüksekliği (sur üstünden), kule genişliği]
const VIKING_SHAPES := {
	2: [0.6, 1.5, 1.1, 2.0, 1.2],
	3: [0.85, 1.8, 1.3, 2.5, 1.4],
}


## Toprak sur (iki basamak: geniş taban, dar sırt; aşama 3'te taban taş kaplı, sırt çimenli) ve üstünde kazık çit.
func _viking_piece(p0: Vector3, p1: Vector3, stage: int, yaw: float) -> void:
	var shape: Array = VIKING_SHAPES[stage]
	var bank: float = shape[0]
	var width: float = shape[1]
	var fence: float = shape[2]
	var mid := (p0 + p1) / 2.0
	var length := p0.distance_to(p1) + 0.3
	_add_box(mid, Vector3(length, bank * 0.5, width), yaw, "stone" if stage == 3 else "earth", false)
	_add_box(mid + Vector3(0, bank * 0.5, 0), Vector3(length, bank * 0.5, width * 0.62), yaw, "earth", false)
	if stage == 3:
		_add_box(mid + Vector3(0, bank, 0), Vector3(length, 0.05, width * 0.62), yaw, "turf", false)
	var top := Vector3(0, bank + (0.05 if stage == 3 else 0.0), 0)
	_palisade(p0 + top, p1 + top, fence)
	_rail(p0, p1, fence * 0.62, top.y)
	# Dış yüzde boyalı kalkanlar (seyrek) ve sırtın dibinde taşlar.
	var n := _outward(mid)
	var count := maxi(1, floori(length / 2.6))
	for i in count:
		var p := p0.lerp(p1, (i + 0.5) / count)
		if SeededRandom.hash2(roundi(p.x * 10.0), roundi(p.z * 10.0), 9) < 0.55:
			_add_shield_facing(p + top + n * 0.2 + Vector3(0, fence * 0.45, 0), n,
					"shield" if i % 2 == 0 else "flag")
	_add_pick_body(mid, Vector3(length - 0.3, bank + fence, width), yaw)
	_height = maxf(_height, bank + fence + 0.3)


## Ahşap kule: dört direk, üstte kapalı nöbet odası, dört yüzlü ahşap kiremit (shingle) çatı; aşama 3'te
## çatının ucunda ejder başı.
func _viking_tower(stage: int, p: Vector3) -> void:
	var shape: Array = VIKING_SHAPES[stage]
	var h: float = float(shape[0]) + float(shape[3])
	var w: float = shape[4]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_add_box(p + Vector3(sx * w * 0.4, 0, sz * w * 0.4), Vector3(0.14, h, 0.14), 0.0, "timber", false)
	_add_box(p + Vector3(0, h - 0.85, 0), Vector3(w, 0.85, w), 0.0, "timber")
	_add_box(p + Vector3(0, h - 0.95, 0), Vector3(w + 0.2, 0.1, w + 0.2), 0.0, "door", false)
	var roof := 0.9 if stage == 2 else 1.2
	_add_pyramid(p + Vector3(0, h, 0), w * 0.65, roof, "roof")
	if stage == 3:
		_add_box(p + Vector3(0, h + roof - 0.05, 0), Vector3(0.1, 0.3, 0.1), 0.0, "timber", false)
	_height = maxf(_height, h + roof)


## Kapı evi: iki kule, aralarında üstü kapalı ahşap köprü, iki kanatlı kapı; aşama 3'te köprünün önünde boyalı
## yuvarlak kalkanlar ve kulede sancak.
func _viking_gate(stage: int, center: Vector3) -> void:
	var shape: Array = VIKING_SHAPES[stage]
	var bank: float = shape[0]
	var fence: float = shape[2]
	var w: float = shape[4]
	var span := GATE_HALF * 2.0
	for sx: float in [-1.0, 1.0]:
		_viking_tower(stage, center + Vector3(sx * (GATE_HALF + w / 2.0), 0, 0))
	var deck := bank + fence
	_add_box(center + Vector3(0, deck - 0.1, 0), Vector3(span + 0.2, 0.75, 1.2), 0.0, "timber")
	_add_pyramid(center + Vector3(0, deck + 0.65, 0), span * 0.45, 0.6, "roof")
	for sx: float in [-1.0, 1.0]:
		_add_box(center + Vector3(sx * GATE_HALF * 0.5, 0, 0.1), Vector3(GATE_HALF - 0.05, deck - 0.15, 0.1), 0.0,
				"door")
	for i in 3:
		_add_shield(center + Vector3(-0.8 + 0.8 * i, deck + 0.28, 0.63), "shield" if i % 2 == 0 else "flag")
	# Kanatlarda demir kuşaklar, iki yanda meşale, kapı önünde tahta döşeme.
	for band: float in [0.25, 0.6]:
		_add_box(center + Vector3(0, (deck - 0.15) * band, 0.17), Vector3(GATE_HALF * 2.0 - 0.2, 0.06, 0.03), 0.0,
				"stone_dark", false)
	for sx: float in [-1.0, 1.0]:
		_lantern(center + Vector3(sx * (GATE_HALF + 0.15), deck * 0.6, 0.55))
	_add_box(center + Vector3(0, 0, 0.95), Vector3(GATE_HALF * 2.0 - 0.4, 0.05, 1.1), 0.0, "door", false)
	# Kulelerde medeniyet bayrakları.
	for sx: float in [-1.0, 1.0]:
		var roof := 0.9 if stage == 2 else 1.2
		_pole_flag(center + Vector3(sx * (GATE_HALF + w / 2.0), bank + float(shape[3]) + roof - 0.2, 0), 1.1)
	_gate_standard(center, deck + 1.2, stage)
	_height = maxf(_height, bank + float(shape[3]) + 2.6)


# --- Japon suru (style "japon", aşama 2–3) ---

## Aşama → [taş temelin yüksekliği, temelin taban genişliği, beyaz duvarın yüksekliği, kulenin kat sayısı, kule genişliği]
const JAPAN_SHAPES := {
	2: [0.8, 1.4, 0.85, 2, 1.4],
	3: [1.3, 1.8, 1.0, 3, 1.6],
}


## Basamaklı taş temel (yukarı doğru daralan üç sıra: eğimli ishigaki görünümü), üstünde beyaz sıvalı duvar ve
## koyu kiremit başlık; aşama 3'te duvarda mazgal delikleri.
func _japan_piece(p0: Vector3, p1: Vector3, stage: int, yaw: float) -> void:
	var shape: Array = JAPAN_SHAPES[stage]
	var base: float = shape[0]
	var width: float = shape[1]
	var wall: float = shape[2]
	var mid := (p0 + p1) / 2.0
	var length := p0.distance_to(p1) + 0.3
	for k in 3:
		_add_box(mid + Vector3(0, base * k / 3.0, 0), Vector3(length, base / 3.0, width * (1.0 - 0.15 * k)), yaw,
				"stone_dark" if k == 1 else "stone", false)
	_add_box(mid + Vector3(0, base, 0), Vector3(length, wall, 0.32), yaw, "plaster", false)
	_add_box(mid + Vector3(0, base, 0), Vector3(length + 0.01, 0.14, 0.34), yaw, "timber", false)
	_add_box(mid + Vector3(0, base + wall, 0), Vector3(length, 0.14, 0.62), yaw, "roof", false)
	_add_box(mid + Vector3(0, base + wall + 0.14, 0), Vector3(length, 0.07, 0.18), yaw, "roof", false)   # mahya
	# Taş temelde koyu derzler (iri taş sıraları).
	var n := _outward(mid)
	var joints := maxi(1, floori(length / 0.9))
	for i in joints:
		var p := p0.lerp(p1, (i + 0.5) / joints)
		_add_box(p + n * (width / 2.0 - 0.02) + Vector3(0, base * 0.12, 0), Vector3(0.05, base / 3.0 * 0.8, 0.05), yaw,
				"stone_dark", false)
	if stage == 3:
		var count := maxi(1, floori(length / 1.1))
		for i in count:
			var p := p0.lerp(p1, (i + 0.5) / count)
			_add_box(p + Vector3(0, base + wall * 0.45, 0), Vector3(0.16, 0.16, 0.36), yaw, "door", false)
	_add_pick_body(mid, Vector3(length - 0.3, base + wall, width), yaw)
	_height = maxf(_height, base + wall + 0.3)


## Geniş saçaklı koyu kiremit kırma çatı ve altında koyu ahşap saçak şeridi.
func _japan_roof(bottom_center: Vector3, w: float, d: float, rise: float) -> void:
	_add_mesh(BuildingModel._hip_roof_mesh(w, d, rise), bottom_center, "roof")
	_add_box(bottom_center + Vector3(0, -0.1, 0), Vector3(w * 0.84, 0.1, d * 0.84), 0.0, "timber", false)


## Yagura: basamaklı taş temel, üstünde küçülen beyaz katlar (üst kuşağı koyu ahşap), her katta geniş saçaklı çatı.
func _japan_tower(stage: int, p: Vector3) -> void:
	var shape: Array = JAPAN_SHAPES[stage]
	var base: float = float(shape[0]) + 0.15
	var tiers: int = shape[3]
	var w: float = shape[4]
	for k in 3:
		_add_box(p + Vector3(0, base * k / 3.0, 0), Vector3(w * (1.35 - 0.1 * k), base / 3.0, w * (1.35 - 0.1 * k)), 0.0,
				"stone_dark" if k == 1 else "stone", false)
	var y := base
	var tw := w
	var th := 1.0
	for i in tiers:
		_add_box(p + Vector3(0, y, 0), Vector3(tw, th, tw), 0.0, "plaster", false)
		_add_box(p + Vector3(0, y + th * 0.78, 0), Vector3(tw + 0.02, th * 0.22, tw + 0.02), 0.0, "timber", false)
		for side: Vector3 in [Vector3(0, 0, 1), Vector3(1, 0, 0)]:
			var face := p + side * (tw / 2.0) + Vector3(0, y + th * 0.3, 0)
			var size := Vector3(tw * 0.3, th * 0.24, 0.04) if side.z != 0.0 else Vector3(0.04, th * 0.24, tw * 0.3)
			_add_box(face, size, 0.0, "door", false)
		var rise := th * (0.6 if i == tiers - 1 else 0.38)
		_japan_roof(p + Vector3(0, y + th, 0), tw * 1.5, tw * 1.5, rise)
		y += th + rise * 0.3
		tw *= 0.72
		th *= 0.9
	_add_pick_body(p, Vector3(w * 1.3, y, w * 1.3), 0.0)
	_height = maxf(_height, y + 0.6)


## Kapı kulesi (yaguramon): iki yanda taş temel, üstünde açıklığı aşan beyaz kapı evi ve çatısı, koyu ahşap kanatlar;
## aşama 3'te iki katlı ve iki yanda asılı sancaklar.
func _japan_gate(stage: int, center: Vector3) -> void:
	var shape: Array = JAPAN_SHAPES[stage]
	var base: float = shape[0]
	var width: float = shape[1]
	var span := GATE_HALF * 2.0
	for sx: float in [-1.0, 1.0]:
		var bp := center + Vector3(sx * (GATE_HALF + 0.7), 0, 0)
		for k in 3:
			_add_box(bp + Vector3(0, base * k / 3.0, 0), Vector3(1.4 * (1.0 - 0.1 * k), base / 3.0, width * (1.0 - 0.12 * k)),
					0.0, "stone_dark" if k == 1 else "stone")
		_add_box(center + Vector3(sx * GATE_HALF, 0, 0.1), Vector3(0.22, base, 0.22), 0.0, "timber", false)
	for sx: float in [-1.0, 1.0]:
		_add_box(center + Vector3(sx * GATE_HALF * 0.5, 0, 0.15), Vector3(GATE_HALF - 0.08, base * 0.95, 0.1), 0.0,
				"door", false)
		# Taş fener (tōrō): kaide, gövde, ışık odası, çatı.
		var lp := center + Vector3(sx * (GATE_HALF + 0.5), 0, width / 2.0 + 0.7)
		_add_box(lp, Vector3(0.36, 0.12, 0.36), 0.0, "stone_dark", false)
		_add_cylinder(lp + Vector3(0, 0.12, 0), 0.07, 0.45, "stone", 6)
		_add_box(lp + Vector3(0, 0.57, 0), Vector3(0.26, 0.24, 0.26), 0.0, "ember", false)
		_add_pyramid(lp + Vector3(0, 0.81, 0), 0.24, 0.2, "stone")
	for band: float in [0.3, 0.65]:   # kanatlarda demir kuşaklar
		_add_box(center + Vector3(0, base * 0.95 * band, 0.21), Vector3(span - 0.25, 0.06, 0.03), 0.0, "stone_dark",
				false)
	var house_w := span + 2.4
	var house_h := 1.0
	_add_box(center + Vector3(0, base, 0), Vector3(house_w, house_h, 1.5), 0.0, "plaster")
	_add_box(center + Vector3(0, base + house_h * 0.78, 0), Vector3(house_w + 0.02, house_h * 0.22, 1.52), 0.0, "timber",
			false)
	var top := base + house_h
	if stage == 3:
		_japan_roof(center + Vector3(0, top, 0), house_w + 0.8, 2.2, 0.35)
		_add_box(center + Vector3(0, top + 0.1, 0), Vector3(house_w * 0.6, 0.8, 1.0), 0.0, "plaster", false)
		top += 0.9
	# İki yanda asılı medeniyet sancakları (nobori; aşama 2'de küçük).
	var banner := Vector2(0.56, 0.84) if stage == 3 else Vector2(0.42, 0.63)
	for sx: float in [-1.0, 1.0]:
		var bp := center + Vector3(sx * (GATE_HALF + 1.1), base - banner.y - 0.05, width / 2.0 + 0.1)
		_add_box(bp + Vector3(0, banner.y + 0.02, 0), Vector3(banner.x + 0.08, 0.06, 0.08), 0.0, "timber", false)
		_add_cloth(bp + Vector3(0, banner.y / 2.0, 0), banner, true)
	_japan_roof(center + Vector3(0, top, 0), (house_w * (0.75 if stage == 3 else 1.0)) + 0.8, 2.2, 0.6)
	_gate_standard(center, top + 0.55, stage)
	_height = maxf(_height, top + 0.9)


## Dört yüzlü (kare tabanlı) çatı: kenarları duvarlara paralel.
func _add_pyramid(bottom_center: Vector3, half_width: float, height: float, material: String) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = half_width * sqrt(2.0)
	mesh.height = height
	mesh.radial_segments = 4
	mesh.rings = 1
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(material)
	instance.position = bottom_center + Vector3(0, height / 2.0, 0)
	instance.rotation.y = PI / 4.0
	_parts.add_child(instance)


## `normal` yönüne bakan yuvarlak kalkan (çit üstünde) ve ortasında demir göbek.
func _add_shield_facing(center: Vector3, normal: Vector3, material: String) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.24
	mesh.bottom_radius = 0.24
	mesh.height = 0.05
	mesh.radial_segments = 10
	mesh.rings = 1
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(material)
	instance.basis = Basis.looking_at(normal, Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
	instance.position = center
	_parts.add_child(instance)
	_add_mesh(_sphere_mesh(0.06), center + normal * 0.03, "stone_dark")


## Duvara asılı yuvarlak kalkan (+z'ye bakar).
func _add_shield(center: Vector3, material: String) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.26
	mesh.bottom_radius = 0.26
	mesh.height = 0.05
	mesh.radial_segments = 10
	mesh.rings = 1
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(material)
	instance.position = center
	instance.rotation.x = PI / 2.0
	_parts.add_child(instance)


func _build_ghost(rx: float, rz: float, segments: int, h: float) -> void:
	for piece in _wall_pieces(rx, rz, segments):
		var p0: Vector3 = piece[0]
		var p1: Vector3 = piece[1]
		var instance := _box_mesh(Vector3(p0.distance_to(p1) + 0.1, h, 0.8), _ghost_material)
		instance.transform = Transform3D(Basis(Vector3.UP, atan2(-(p1.z - p0.z), p1.x - p0.x)),
				(p0 + p1) / 2.0 + Vector3(0, h / 2.0, 0))
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ghost.add_child(instance)


# --- Parçalar ---

## Zemine (veya `bottom_center.y` yüksekliğine) oturan kutu. `pickable` ise tıklama kutusu da eklenir;
## `visible_mesh` false ise yalnızca tıklama kutusu.
func _add_box(bottom_center: Vector3, size: Vector3, yaw: float, material: String, pickable: bool = true,
		visible_mesh: bool = true) -> void:
	if visible_mesh:
		var instance := _box_mesh(size, _material(material))
		instance.transform = Transform3D(Basis(Vector3.UP, yaw), bottom_center + Vector3(0, size.y / 2.0, 0))
		_parts.add_child(instance)
	if pickable:
		_add_pick_body(bottom_center, size, yaw)


func _add_pick_body(bottom_center: Vector3, size: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# Alçak temel de rahat tıklanabilsin diye çarpışma kutusu en az 1 m yüksek.
	box.size = Vector3(size.x, maxf(size.y, 1.0), size.z + 0.4)
	shape.shape = box
	body.add_child(shape)
	body.transform = Transform3D(Basis(Vector3.UP, yaw), bottom_center + Vector3(0, box.size.y / 2.0, 0))
	_parts.add_child(body)


func _add_cylinder(bottom_center: Vector3, radius: float, height: float, material: String, sides: int) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_add_mesh(mesh, bottom_center + Vector3(0, height / 2.0, 0), material)


func _add_cone(bottom_center: Vector3, radius: float, height: float, material: String, sides: int) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_add_mesh(mesh, bottom_center + Vector3(0, height / 2.0, 0), material)


func _add_mesh(mesh: Mesh, center: Vector3, material: String) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(material)
	instance.position = center
	_parts.add_child(instance)


static func _box_mesh(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	return instance


func _color(key: String) -> Color:
	return Color.from_string(str(colors.get(key, "")), Color.MAGENTA)


## Rüzgârda dalgalanan bayrak bezi (Ambience.flag_material; `hanging` ise üstten asılı sancak). `center` ortası.
func _add_cloth(center: Vector3, cloth_size: Vector2, hanging: bool) -> void:
	var id := "asili" if hanging else "bayrak"
	if not _wave_materials.has(id):
		_wave_materials[id] = Ambience.flag_material(_color("flag"), hanging, _civ_flag())
	var cloth := PlaneMesh.new()
	cloth.size = cloth_size
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.subdivide_width = 2 if hanging else 7
	cloth.subdivide_depth = 6 if hanging else 2
	var instance := MeshInstance3D.new()
	instance.mesh = cloth
	instance.material_override = _wave_materials[id]
	instance.position = center
	_parts.add_child(instance)


## Surun medeniyetinin bayrağı (stil = medeniyet kimliği; boşsa varsayılan medeniyet); bayrağı yoksa null (düz renk).
func _civ_flag() -> Texture2D:
	var data := get_node_or_null(^"/root/GameData")
	if data == null or data.get("db") == null:
		return null
	var db: GameDb = data.db
	return Ambience.flag_texture(db, _style if not _style.is_empty() else db.civilizations.default_id)


func _material(key: String) -> Material:
	if not _materials.has(key):
		var layer: String = SurfaceTextures.KEY_LAYER.get(key, "")
		if not layer.is_empty():
			var textured := SurfaceTextures.material(layer)   # taş örgü, ahşap, çimen (§4.69)
			textured.set_shader_parameter("base_color", _color(key))
			_materials[key] = textured
		else:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = _color(key)
			mat.roughness = 0.9
			_materials[key] = mat
	return _materials[key]
