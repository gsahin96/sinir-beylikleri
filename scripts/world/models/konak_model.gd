extends Node3D
## Merkez Konak — ilk gerçek model denemesi (low-poly, düz renk, doku yok).
## Geometri kodla, basit parçalardan (kutu + kırma çatı) kurulur; dış araç gerekmez.
## Aşama visuals.json'dan gelir (params.stage): 1 küçük ev, 2 iki katlı konak, 3 cumbalı büyük konak.
## Renkler aşağıdaki dışa açık alanlarda; params.colors ile (anahtar → "#rrggbb") değiştirilebilir.
##
## Görsel sözleşme (building_block.gd ile aynı): apply_visual(info) · info: {id, name, level, max_level,
## params, selected, under_construction, target_level}. Seçim için Body (StaticBody3D) vardır.
## Ölçek: 1 birim = 1 m, arsa 4 × 4 m; kamera +x ve +z yüzlerini gördüğü için kapı ve pencereler oradadır.

@export var plot_size: float = 4.0
@export var selected_color: Color = Color("#F2C94C")
@export var colors: Dictionary = {
	"plot": "#8A7F66",
	"stone": "#A39A88",
	"stone_dark": "#857C6B",
	"plaster": "#EFE7D6",
	"timber": "#6B4A32",
	"roof": "#B4543A",
	"roof_dark": "#8F3F2C",
	"trim": "#1F4E9C",
	"glass": "#2B3A4A",
	"door": "#5A3A24",
}

const PLOT_THICKNESS := 0.12
const LABEL_GAP := 0.9
const EMISSION_ENERGY := 0.22

var _materials: Dictionary[String, StandardMaterial3D] = {}
var _plot_material := StandardMaterial3D.new()
var _built_stage := -1
var _top := 0.0
var _pulse_time := 0.0

@onready var _plot: MeshInstance3D = $Plot
@onready var _model: Node3D = $Model
@onready var _scaffold: Node3D = $Scaffold
@onready var _label: Label3D = $Label
@onready var _shape: CollisionShape3D = $Body/Shape


func _ready() -> void:
	var plot_mesh := BoxMesh.new()
	plot_mesh.size = Vector3(plot_size, PLOT_THICKNESS, plot_size)
	_plot.mesh = plot_mesh
	_plot.position.y = PLOT_THICKNESS / 2.0
	_plot.material_override = _plot_material
	_shape.shape = BoxShape3D.new()
	set_process(false)


func apply_visual(info: Dictionary) -> void:
	var level: int = info.get("level", 0)
	var params: Dictionary = info.get("params", {})
	var selected: bool = info.get("selected", false)
	var constructing := bool(info.get("under_construction", false))
	_apply_palette(params.get("colors", {}))

	var stage := int(params.get("stage", 1)) if level > 0 else 0
	if stage != _built_stage:
		_built_stage = stage
		_build(stage)

	for mat: StandardMaterial3D in _materials.values():
		mat.emission_enabled = selected
		mat.emission = selected_color
		mat.emission_energy_multiplier = EMISSION_ENERGY
	var plot_color := _color("plot")
	_plot_material.albedo_color = selected_color if selected else (plot_color if level > 0 else plot_color.lightened(0.25))

	_scaffold.visible = constructing
	if constructing:
		_build_scaffold(maxf(_top, 1.6))
	set_process(constructing)

	var top := maxf(_top, 1.6 if constructing else 0.0)
	(_shape.shape as BoxShape3D).size = Vector3(plot_size, PLOT_THICKNESS + top, plot_size)
	_shape.position.y = (PLOT_THICKNESS + top) / 2.0

	var status := "Boş arsa" if level == 0 else "Seviye %d" % level
	if constructing:
		status = "Seviye %d → %d" % [level, info.get("target_level", level + 1)]
	_label.text = "%s\n%s" % [info.get("name", ""), status]
	_label.position.y = PLOT_THICKNESS + top + LABEL_GAP
	_label.modulate = selected_color if selected else Color.WHITE


func _process(delta: float) -> void:
	# İnşaat sürerken iskele hafifçe "nefes alır".
	_pulse_time += delta
	_scaffold.scale = Vector3.ONE * (1.0 + 0.015 * sin(_pulse_time * 3.0))


# --- Aşamalar ---

func _build(stage: int) -> void:
	for child in _model.get_children():
		child.queue_free()
	_top = 0.0
	var y := PLOT_THICKNESS
	match stage:
		1:
			_build_small_house(y)
		2:
			_build_two_story(y)
		3:
			_build_grand(y)


## Aşama 1: taş temel, badanalı tek kat, köşe dikmeleri, kırma çatı, baca.
func _build_small_house(y: float) -> void:
	var w := 2.6
	var d := 2.2
	_box(Vector3(w + 0.2, 0.35, d + 0.2), Vector3(0, y, 0), "stone")
	y += 0.35
	var wall_h := 1.5
	_box(Vector3(w, wall_h, d), Vector3(0, y, 0), "plaster")
	_timber_frame(w, d, y, wall_h)
	_door(Vector3(0.35, y, d / 2.0), 0.6, 1.05, Vector3.BACK)
	_window(Vector3(-0.75, y + 0.7, d / 2.0), Vector3.BACK)
	_window(Vector3(w / 2.0, y + 0.7, -0.4), Vector3.RIGHT)
	_window(Vector3(w / 2.0, y + 0.7, 0.5), Vector3.RIGHT)
	y += wall_h
	_roof(w + 0.6, d + 0.6, 0.9, y)
	_box(Vector3(0.3, 0.8, 0.3), Vector3(-0.6, y + 0.35, -0.4), "stone_dark")
	_top = y + 1.15


## Aşama 2: taş zemin kat, önde hafif çıkmalı badanalı üst kat, kiriş kuşağı, geniş saçaklı çatı.
func _build_two_story(y: float) -> void:
	var w := 3.0
	var d := 2.6
	_box(Vector3(w, 1.35, d), Vector3(0, y, 0), "stone")
	_door(Vector3(0.0, y, d / 2.0), 0.75, 1.1, Vector3.BACK)
	_window(Vector3(w / 2.0, y + 0.55, -0.5), Vector3.RIGHT, 0.3, 0.4)
	_window(Vector3(w / 2.0, y + 0.55, 0.6), Vector3.RIGHT, 0.3, 0.4)
	y += 1.35
	# Üst kat öne ve sağa 0.2 m taşar (çıkma).
	var uw := w + 0.3
	var ud := d + 0.3
	var shift := Vector3(0.15, 0, 0.15)
	_box(Vector3(uw + 0.1, 0.12, ud + 0.1), Vector3(shift.x, y, shift.z), "timber")
	y += 0.12
	var upper_h := 1.35
	_box(Vector3(uw, upper_h, ud), Vector3(shift.x, y, shift.z), "plaster")
	_timber_frame(uw, ud, y, upper_h, shift)
	for x: float in [-0.95, 0.0, 0.95]:
		_window(Vector3(shift.x + x, y + 0.6, shift.z + ud / 2.0), Vector3.BACK)
	for z: float in [-0.7, 0.4]:
		_window(Vector3(shift.x + uw / 2.0, y + 0.6, shift.z + z), Vector3.RIGHT)
	y += upper_h
	_roof(uw + 0.8, ud + 0.8, 1.0, y, shift)
	_box(Vector3(0.32, 0.9, 0.32), Vector3(-0.8, y + 0.4, -0.6), "stone_dark")
	_top = y + 1.3


## Aşama 3: geniş taş zemin kat, iki kemerli kapı, cumbalı üst kat, İznik mavisi kuşak, iki baca.
func _build_grand(y: float) -> void:
	var w := 3.3
	var d := 2.9
	_box(Vector3(w + 0.2, 0.25, d + 0.2), Vector3(0, y, 0), "stone_dark")
	y += 0.25
	_box(Vector3(w, 1.35, d), Vector3(0, y, 0), "stone")
	_door(Vector3(-0.55, y, d / 2.0), 0.7, 1.1, Vector3.BACK)
	_door(Vector3(0.55, y, d / 2.0), 0.7, 1.1, Vector3.BACK)
	_door(Vector3(w / 2.0, y, 0.2), 0.7, 1.1, Vector3.RIGHT)
	y += 1.35
	_box(Vector3(w + 0.25, 0.1, d + 0.25), Vector3(0, y, 0), "trim")
	y += 0.1
	var uw := w + 0.2
	var ud := d + 0.2
	var upper_h := 1.45
	_box(Vector3(uw, upper_h, ud), Vector3(0, y, 0), "plaster")
	_timber_frame(uw, ud, y, upper_h)
	for z: float in [-0.95, 0.0, 0.95]:
		_window(Vector3(uw / 2.0, y + 0.65, z), Vector3.RIGHT)
	for x: float in [-1.25, 1.25]:
		_window(Vector3(x, y + 0.65, ud / 2.0), Vector3.BACK)
	# Cumba: ön yüzün ortasında dışa taşan kutu; ana çatının saçağı altında kalır, altında ahşap payandalar.
	var bay_w := 1.5
	var bay_d := 0.4
	var bay_z := ud / 2.0 + bay_d / 2.0
	_box(Vector3(bay_w + 0.06, 0.14, bay_d + 0.06), Vector3(0, y + 0.05, bay_z), "timber")
	_box(Vector3(bay_w, upper_h - 0.19, bay_d), Vector3(0, y + 0.19, bay_z), "plaster")
	_box(Vector3(bay_w + 0.06, 0.1, bay_d + 0.06), Vector3(0, y + upper_h - 0.1, bay_z), "timber")
	for x: float in [-0.4, 0.4]:
		_window(Vector3(x, y + 0.85, bay_z + bay_d / 2.0), Vector3.BACK, 0.28, 0.5)
	for x: float in [-0.6, 0.6]:
		_box(Vector3(0.1, 0.4, 0.1), Vector3(x, y - 0.35, ud / 2.0 + 0.08), "timber")
		_box(Vector3(0.1, 0.1, bay_d), Vector3(x, y - 0.05, bay_z), "timber")
	y += upper_h
	_roof(uw + 0.9, ud + 0.9, 1.15, y)
	for x: float in [-1.0, 1.0]:
		_box(Vector3(0.32, 1.0, 0.32), Vector3(x, y + 0.45, -0.75), "stone_dark")
	_top = y + 1.45


# --- Parçalar ---

## Köşe dikmeleri ve üst kiriş (ahşap çatkı izlenimi).
func _timber_frame(w: float, d: float, y: float, h: float, offset: Vector3 = Vector3.ZERO) -> void:
	var t := 0.1
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(t, h, t), offset + Vector3(sx * (w / 2.0 - t / 2.0 + 0.02), y, sz * (d / 2.0 - t / 2.0 + 0.02)),
					"timber")
	_box(Vector3(w + 0.06, t, d + 0.06), offset + Vector3(0, y + h - t, 0), "timber")


## Pencere: mavi çerçeve + koyu cam, verilen yüzeyin dışına hafifçe taşar. `facing`: Vector3.BACK (+z) veya RIGHT (+x).
func _window(center: Vector3, facing: Vector3, w: float = 0.34, h: float = 0.46) -> void:
	var frame := Vector3(w + 0.1, h + 0.1, 0.05) if facing == Vector3.BACK else Vector3(0.05, h + 0.1, w + 0.1)
	var glass := Vector3(w, h, 0.05) if facing == Vector3.BACK else Vector3(0.05, h, w)
	_box(frame, center + facing * 0.02 - Vector3(0, (h + 0.1) / 2.0, 0), "trim")
	_box(glass, center + facing * 0.05 - Vector3(0, h / 2.0, 0), "glass")


## Kapı: koyu ahşap, yere oturur.
func _door(bottom_center: Vector3, w: float, h: float, facing: Vector3) -> void:
	var size := Vector3(w, h, 0.06) if facing == Vector3.BACK else Vector3(0.06, h, w)
	_box(size, bottom_center + facing * 0.03, "door")


## Kırma çatı (dört yana eğimli): taban w × d, sırt yüksekliği `rise`. Taban `y` yüksekliğinde.
func _roof(w: float, d: float, rise: float, y: float, offset: Vector3 = Vector3.ZERO, material: String = "roof") -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = _hip_roof_mesh(w, d, rise)
	instance.material_override = _material(material)
	instance.position = offset + Vector3(0, y, 0)
	_model.add_child(instance)
	# Saçak alnı: çatının altında ince koyu şerit.
	_box(Vector3(w, 0.08, d), offset + Vector3(0, y - 0.08, 0), "roof_dark")


static func _hip_roof_mesh(w: float, d: float, rise: float) -> ArrayMesh:
	var hw := w / 2.0
	var hd := d / 2.0
	# Sırt uzun kenar boyunca; kare tabanda piramit olur.
	var along_x := w >= d
	var r := (w - d) / 2.0 if along_x else (d - w) / 2.0
	var a := Vector3(-r, rise, 0) if along_x else Vector3(0, rise, -r)
	var b := Vector3(r, rise, 0) if along_x else Vector3(0, rise, r)
	var p0 := Vector3(-hw, 0, -hd)
	var p1 := Vector3(hw, 0, -hd)
	var p2 := Vector3(hw, 0, hd)
	var p3 := Vector3(-hw, 0, hd)
	var tris: Array[PackedVector3Array] = []
	if along_x:
		tris.append_array([PackedVector3Array([p3, p2, b]), PackedVector3Array([p3, b, a]),      # ön (+z)
				PackedVector3Array([p1, p0, a]), PackedVector3Array([p1, a, b]),                  # arka (−z)
				PackedVector3Array([p2, p1, b]), PackedVector3Array([p0, p3, a])])                # yanlar
	else:
		tris.append_array([PackedVector3Array([p2, p1, a]), PackedVector3Array([p2, a, b]),
				PackedVector3Array([p0, p3, b]), PackedVector3Array([p0, b, a]),
				PackedVector3Array([p3, p2, b]), PackedVector3Array([p1, p0, a])])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector3(0, rise * 0.3, 0)
	for tri in tris:
		var n := (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
		var mid := (tri[0] + tri[1] + tri[2]) / 3.0
		var verts := tri
		if n.dot(mid - center) < 0.0:
			n = -n
			verts = PackedVector3Array([tri[0], tri[2], tri[1]])
		for v in verts:
			st.set_normal(n)
			st.add_vertex(v)
	# Alt yüz (saçağın altı), aşağı bakar.
	for tri in [PackedVector3Array([p0, p1, p2]), PackedVector3Array([p0, p2, p3])]:
		for v in tri:
			st.set_normal(Vector3.DOWN)
			st.add_vertex(v)
	return st.commit()


## İnşaat iskelesi: dört köşe direği ve iki kat yatay kuşak.
func _build_scaffold(height: float) -> void:
	for child in _scaffold.get_children():
		child.queue_free()
	var half := plot_size / 2.0 - 0.25
	var mat := _material("timber")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_part(_scaffold, Vector3(0.08, height, 0.08), Vector3(sx * half, PLOT_THICKNESS, sz * half), mat)
	for level: float in [0.45, 0.85]:
		var ry := PLOT_THICKNESS + height * level
		_part(_scaffold, Vector3(half * 2.0, 0.06, 0.06), Vector3(0, ry, half), mat)
		_part(_scaffold, Vector3(0.06, 0.06, half * 2.0), Vector3(half, ry, 0), mat)


func _box(size: Vector3, bottom_center: Vector3, material: String) -> void:
	_part(_model, size, bottom_center, _material(material))


static func _part(parent: Node3D, size: Vector3, bottom_center: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = bottom_center + Vector3(0, size.y / 2.0, 0)
	parent.add_child(instance)


# --- Renkler ---

func _apply_palette(overrides: Dictionary) -> void:
	for key: Variant in overrides:
		colors[str(key)] = str(overrides[key])
	for key: String in _materials:
		_materials[key].albedo_color = _color(key)


func _color(key: String) -> Color:
	return Color.from_string(str(colors.get(key, "")), Color.MAGENTA)


func _material(key: String) -> StandardMaterial3D:
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = _color(key)
		mat.roughness = 0.9
		if key.begins_with("roof"):
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = mat
	return _materials[key]
