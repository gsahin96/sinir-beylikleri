extends FieldModel
## Harita karesi — low-poly, düz renk. Kare arazi levhası (türüne göre renk ve yükseklik: visuals.json ›
## map_tile.params.terrain_colors / terrain_heights) ve üstünde arazi süsü: çayırda ot öbekleri ve çalı,
## ormanda sık ağaçlar, tepede höyükler ve kayalar, gölde saz ve nilüfer. Kare bir yer taşıyorsa arazi süsü
## kenara çekilir ve yer kurulur:
##   home       oyuncu köyü: taş sur halkası, Konak, evler, mavi bayrak
##   player     başka bir oyuncunun köyü (çok oyunculu): aynı köy, bayrak o oyuncunun renginde (site_color)
##   camp       eşkıya obası: seviyeye göre çadırlar (camp_color), ateş, bayrak; seviye 3+ ahşap çit, gözcü kulesi
##   oasis      vaha: seviyeye göre gölet ve hurmalar, kaynağın renginde (site_color) yığın; ilhaklıysa
##              annexed_color bayrak ve kulübe
##   adventure  macera: sandık (adventure_color), işaret direği, meşale
##   rival      rakip beylik: surlu kasaba, seviyeyle büyür (çit → taş sur, ev sayısı, burçlar; seviye 5+
##              kubbeli cami ve minare, 8+ büyük konak), kulelerde beyliğin renginde (site_color) bayraklar;
##              tabi beylikte (annexed) oyuncunun bayrağı (home_color)
## FieldModel'den türer (tohumlu yerleşim `_rand/_spot`, ağaç/kaya/kulübe parçaları); taban altıgen değil
## kare. Görsel sözleşme BuildingModel ile aynı; info'da ek olarak: x, y, terrain, tile_size, site_kind,
## site_level, site_color, annexed, label (map_view.gd).

## Kareler arası boşluk (m).
const GAP := 0.12
## Bu işaretli parçalar birleşik meshe girmez (akan nehir suyu kendi malzemesiyle).
const NO_MERGE_META := &"no_merge"

var _key := ""
## Etiketin sahnedeki yazı boyu ve kenar rengi (oyuncu köylerinde büyütülür; bkz. _style_label).
var _label_font_size := 0
var _label_outline := Color.BLACK
var _size := 4.0
var _info: Dictionary = {}
var _terrain_color := Color("#A9C28A")
## Göl arazisinin rengi (hareketli su için; visuals.json › terrain_colors.water) ve birleşik meshin malzemesi.
var _water_terrain_color := Color("#7FB2C4")
var _vertex_material: ShaderMaterial = null
## Göl karesinde arazi levhasının (arsa) hareketli su malzemesi.
var _plot_water: ShaderMaterial = null
## Nehir karesinin akan suyu (birleşik meshe girmez; tüm karelerde ortak malzeme, akış yönünde kayan desen).
static var _flow_material: ShaderMaterial = null


func _init() -> void:
	# FieldModel._init: bina birleştirmesi, gece ışığı ve kiremit sıraları kapalı. Görkem 2026-12-16: super() yokken
	# BuildingModel parçaları beyaz malzemeli tek meshe birleştiriyor, _merge_model o beyazı alıyordu (harita bembeyaz).
	super()
	_plot_layer = "grass"   # karenin zemini (§4.69; çimenli toprak açık zeminde lekeli duruyordu)
	ground_height = 0.3
	_bake_parts = false   # kendi birleştirmesi var (_merge_model)
	_label_low = false
	# Parçalar tek meshte birleşir (_merge_model): dalgalanan bez ve duman olmaz.
	_waving_flags = false
	_smoking = false
	_animated_water = false
	for key: String in MAP_COLORS:
		if not colors.has(key):
			colors[key] = MAP_COLORS[key]


const MAP_COLORS := {
	"canvas": "#E8DCC0",
	"canvas_dark": "#B8332E",
	"reed": "#6E8F4A",
	"lily": "#5E9A55",
	"flower": "#E8C14A",
	"palm": "#3F7D4E",
	"sand": "#D9C48F",
	"annexed": "#2F7D4E",
	"home_flag": "#1F4E9C",
	"chest": "#D98E04",
	"gold_ore": "#F2C230",
	"gold_ore_dark": "#C9971A",
	"mine_rock": "#6A645C",
	"mine_rock_dark": "#4E4943",
	"mine_dirt": "#8A7458",
	"roman_stone": "#D8C9A3",
	"roman_plaster": "#D9A65A",
	"marble": "#E8DFC8",
	"terracotta": "#B5532E",
	"roman_red": "#9B1B1B",
	"viking_wood": "#5A3E28",
	"thatch": "#9C7A3C",
	"turf": "#6F8F45",
	"viking_shield": "#A8322B",
	"shingle": "#3B2C22",
	"vertex": "#FFFFFF",  # birleştirilmiş mesh (renkler köşe renginde)
	"river_bank": "#8E7B57",
	"bridge": "#B7A88C",
	"bridge_dark": "#8F826A",
}


func apply_visual(info: Dictionary) -> void:
	var params: Dictionary = info.get("params", {})
	var terrain := str(info.get("terrain", ""))
	var size := float(info.get("tile_size", 4.0))
	var terrain_colors: Dictionary = params.get("terrain_colors", {})
	var heights: Dictionary = params.get("terrain_heights", {})
	_terrain_color = Color.from_string(str(terrain_colors.get(terrain, "")), Color("#A9C28A"))
	_water_terrain_color = Color.from_string(str(terrain_colors.get("water", "")), _water_terrain_color)
	# Tepe höyükleri arazinin kendi renginin koyusu.
	colors["hill_mound"] = _terrain_color.darkened(0.14).to_html(false)
	# Yerlerin renkleri visuals.json'dan (yer tutucuyla aynı anahtarlar).
	for pair: Array in [["camp_color", "canvas_dark"], ["home_color", "home_flag"], ["annexed_color", "annexed"],
			["adventure_color", "chest"], ["tree_color", "leaf_dark"]]:
		if params.has(pair[0]):
			colors[pair[1]] = str(params[pair[0]])
	# Bayrak ve yığın rengi yerin türünden (malzemeler apply_visual başında renklenir).
	var kind := str(info.get("site_kind", ""))
	var flag_key: String = {"home": "home_flag", "camp": "canvas_dark", "adventure": "chest"}.get(kind, "annexed")
	colors["flag"] = colors[flag_key]
	colors["goods"] = Color.from_string(str(info.get("site_color", "")), Color("#178A8A")).to_html(false)
	if kind == "player":
		colors["flag"] = colors["goods"]
	# Oyuncu köylerinin işareti (halka, yüksek sancak, etiket kenarı): sen mavi, takım arkadaşın yeşil, rakip kırmızı.
	colors["team"] = colors["home_flag"] if kind == "home" else colors["goods"]
	if kind == "rival":
		# Beyliğin rengi; tabi beylikte (annexed) oyuncunun mavi bayrağı.
		colors["flag"] = colors["home_flag"] if info.get("annexed", false) else colors["goods"]
	# Roma oyuncusunun köyü: krem taş, aşı boyalı evler, kiremit çatılar, ortada forum; Viking: ahşap ve saman.
	_apply_civ_skin(str(info.get("site_civ", "")) if kind in ["home", "player"]
			or (kind == "rival" and str(info.get("site_civ", "")) == "japon") else "")
	var key := "%s|%s|%s|%s|%s|%s|%s|%s" % [terrain, size, kind, info.get("site_level", 0),
			info.get("annexed", false), info.get("site_color", ""), ",".join(PackedStringArray(info.get("town", []))),
			info.get("site_civ", "")] + "|%s|%s|%s|%s|%s" % [",".join(PackedStringArray(info.get("river", []))), info.get("bridge", false),
			info.get("river_up", ""), info.get("river_down", ""), info.get("river_order", 0)]
	_info = info
	var rebuilt := key != _key
	if rebuilt:
		_key = key
		_size = size
		ground_height = float(heights.get(terrain, 0.3))
		_built_stage = -1
		_rebuild_plot()
	var full := info.duplicate()
	full["hex_radius"] = size / 2.0
	super.apply_visual(full)
	if rebuilt:
		_merge_model(bool(info.get("selected", false)))
	elif _vertex_material != null:   # seçim ışıması (birleşik meshin malzemesi _materials'ta değil)
		var selected := bool(info.get("selected", false))
		_vertex_material.set_shader_parameter("highlight", selected_color)
		_vertex_material.set_shader_parameter("highlight_energy", EMISSION_ENERGY if selected else 0.0)
	_apply_water_plot(terrain == "water", bool(info.get("selected", false)))
	_label.visible = not str(info.get("label", "")).is_empty()
	_style_label(kind, params)


## Oyuncu köylerinin etiketi büyük ve takım renginde kenarlı (beylik, oba ve vahalardan ayrılsın).
func _style_label(kind: String, params: Dictionary) -> void:
	if _label_font_size == 0:
		_label_font_size = _label.font_size
		_label_outline = _label.outline_modulate
	var marker: Dictionary = params.get("player_marker", {})
	if kind in ["home", "player"] and not marker.is_empty():
		_label.font_size = roundi(_label_font_size * float(marker.get("label_scale", 1.0)))
		var team := Color.from_string(str(colors.get("team", "")), Color.WHITE)
		_label.outline_modulate = Color(team.darkened(0.35), 0.95)
	else:
		_label.font_size = _label_font_size
		_label.outline_modulate = _label_outline


## Göl karesinin levhası hareketli su (Ambience.water_material); diğer arazilerde düz arsa malzemesi.
func _apply_water_plot(is_water: bool, selected: bool) -> void:
	if not is_water:
		_plot.material_override = _plot_material
		return
	if _plot_water == null:
		_plot_water = Ambience.water_material(_terrain_color)
	_plot_water.set_shader_parameter("color", _terrain_color)
	_plot_water.set_shader_parameter("highlight", selected_color)
	_plot_water.set_shader_parameter("highlight_energy", EMISSION_ENERGY * 2.0 if selected else 0.0)
	_plot.material_override = _plot_water


## 225 kare × onlarca parça çok çizim çağrısı demek: karenin tüm parçaları tek meshte birleşir, renkler
## köşe rengine taşınır, tek malzeme ("vertex") kalır (seçim ışıması bu malzemede).
func _merge_model(selected: bool) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var cols := PackedColorArray()
	var indices := PackedInt32Array()
	var parts: Array[Node] = []
	for child in _model.get_children():
		if child.is_queued_for_deletion() or child.has_meta(NO_MERGE_META):
			continue
		parts.append(child)
		var instances: Array[Node] = [child]
		instances.append_array(child.find_children("*", "MeshInstance3D", true, false))
		for node in instances:
			var mi := node as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var xf := _relative_transform(mi)
			var normal_xf := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
			var scaled := not xf.basis.get_scale().is_equal_approx(Vector3.ONE)
			var color := (mi.material_override as StandardMaterial3D).albedo_color
			for surface in mi.mesh.get_surface_count():
				var arrays := mi.mesh.surface_get_arrays(surface)
				var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
				if n.size() != v.size():
					n.resize(v.size())
					n.fill(Vector3.UP)
				var base := verts.size()
				verts.append_array(xf * v)
				var nt := normal_xf * n
				if scaled:
					for i in nt.size():
						nt[i] = nt[i].normalized()
				normals.append_array(nt)
				var c := PackedColorArray()
				c.resize(v.size())
				c.fill(color)
				cols.append_array(c)
				var idx: Variant = arrays[Mesh.ARRAY_INDEX]
				if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
					for i: int in idx:
						indices.append(base + i)
				else:
					for i in v.size():
						indices.append(base + i)
	for part in parts:
		part.queue_free()
	if verts.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# Köşe rengi + hareketli su: göl karesinin üstü ve vaha göleti (rengi su renklerinden birine yakın, yukarı bakan
	# yüzler) dalgalanır; kalanı köşe rengiyle olduğu gibi.
	if _vertex_material == null:
		var water_colors: Array[Color] = [_water_terrain_color, _color("water")]
		_vertex_material = Ambience.water_material(Color.WHITE, true, water_colors)
	var mat := _vertex_material
	mat.set_shader_parameter("highlight", selected_color)
	mat.set_shader_parameter("highlight_energy", EMISSION_ENERGY if selected else 0.0)
	var merged := MeshInstance3D.new()
	merged.mesh = mesh
	merged.material_override = mat
	_model.add_child(merged)


## Düğümün _model'e göre dönüşümü.
func _relative_transform(node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != _model:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


func _rebuild_plot() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(_size - GAP, ground_height, _size - GAP)
	_plot.mesh = mesh
	_plot.position.y = ground_height / 2.0
	_shape.shape = BoxShape3D.new()


func _fit_shape(height: float) -> void:
	# Alçak levha tüm kareyi, çekirdek ortadaki yeri kaplar (FieldModel._fit_shape ile aynı neden).
	var low := minf(height, ground_height + CLICK_LOW_HEIGHT)
	(_shape.shape as BoxShape3D).size = Vector3(_size, low, _size)
	_shape.position.y = low / 2.0
	var core := _core_shape()
	var box := BoxShape3D.new()
	box.size = Vector3(_size * CLICK_CORE_RATIO, height + 0.2, _size * CLICK_CORE_RATIO)
	core.shape = box
	core.position.y = (height + 0.2) / 2.0


func _plot_color(_level: int) -> Color:
	return _terrain_color


func _label_text(info: Dictionary, _level: int, _constructing: bool) -> String:
	return str(info.get("label", ""))


# --- Kurulum ---

func _build_stage(_stage: int, y: float) -> void:
	var kind := str(_info.get("site_kind", ""))
	var half := _size / 2.0 - 0.25
	# Yer varsa arazi süsü ortadan (yerin durduğu daireden) kaçınır.
	var clear := 0.0 if kind.is_empty() else (1.85 if kind == "rival" else 1.35)
	var town := not (_info.get("town", []) as Array).is_empty()
	_top = 0.2
	if not town:   # kasaba karesi surla dolu: arazi süsü yok
		match str(_info.get("terrain", "")):
			"forest":
				_forest(y, half, clear)
			"hill":
				_hill(y, half, clear)
			"water":
				_water(y, half)
			"river":
				_river(y, half)
			_:
				_grass(y, half, clear)
	var level := int(_info.get("site_level", 1))
	match kind:
		"home", "player":
			if (_info.get("town", []) as Array).is_empty():
				_home(y)
			else:
				_town(y, _info["town"])
			_player_marker(y, not (_info.get("town", []) as Array).is_empty())
			if bool(_info.get("battle", false)):
				_battle_marker(y)
		"camp":
			_camp(y, level)
		"oasis":
			if bool(_info.get("gold_vein", false)):
				_gold_vein(y, bool(_info.get("annexed", false)))
			else:
				_oasis(y, level, bool(_info.get("annexed", false)))
		"adventure":
			_adventure(y)
		"rival":
			match str(_info.get("site_civ", "")):
				"roma":
					_roman_city(y, level)
				"viking":
					_viking_city(y, level)
				"japon":
					_japanese_city(y, level)
				_:
					_rival(y, level)


## Karenin içinde tohumlu nokta (kenardan `half` kadar), ortadaki `clear` yarıçaplı daireden kaçınır.
func _square_spot(i: int, y: float, half: float, clear: float) -> Vector3:
	for attempt in 8:
		var p := Vector3((_rand(i, 31 + attempt * 5) * 2.0 - 1.0) * half, y,
				(_rand(i, 32 + attempt * 5) * 2.0 - 1.0) * half)
		if Vector2(p.x, p.z).length() >= clear:
			return p
	return Vector3(half * signf(_rand(i, 99) - 0.5), y, half * signf(_rand(i, 98) - 0.5))


# --- Arazi ---

func _grass(y: float, half: float, clear: float) -> void:
	for i in 5:
		var p := _square_spot(i, y, half, clear)
		_box(Vector3(0.18, 0.1, 0.16), p, "sprout")
		if i % 2 == 0:
			_box(Vector3(0.06, 0.12, 0.06), p + Vector3(0.12, 0, 0.05), "flower")
	# Bir iki çalı ya da tek ağaç.
	if _rand(0, 40) < 0.55:
		var p := _square_spot(7, y, half, clear)
		_mound(p, 0.3, 0.28, "leaf")
	if _rand(0, 41) < 0.35:
		_tree(_square_spot(8, y, half, maxf(clear, 0.8)), 0.8)
		_top = 1.2


func _forest(y: float, half: float, clear: float) -> void:
	var count := 7 if clear <= 0.0 else 5
	for i in count:
		var scale := 0.85 + _rand(i, 42) * 0.55
		_tree(_square_spot(i, y, half, clear), scale, _rand(i, 43) < 0.5)
		_top = maxf(_top, 1.15 * scale)
	if clear <= 0.0:
		_stump(_square_spot(9, y, half, 0.0))


func _hill(y: float, half: float, clear: float) -> void:
	if clear <= 0.0:
		_mound(Vector3(-0.3, y, -0.2), 1.35, 0.75, "hill_mound")
		_mound(Vector3(0.9, y, 0.8), 0.8, 0.45, "hill_mound")
		_rock(Vector3(0.35, y + 0.5, -0.5), 0.35, 1)
		_top = 0.8
	else:
		# Yer ortada: höyükler köşelerde.
		_mound(Vector3(-1.2, y, -1.1), 0.7, 0.45, "hill_mound")
		_mound(Vector3(1.25, y, -1.15), 0.5, 0.3, "hill_mound")
	for i in 3:
		_rock(_square_spot(20 + i, y, half, maxf(clear, 0.6)), 0.22 + _rand(i, 44) * 0.15, i)


## Nehir karesi (Rivers): ortadan bağlı kenarlara uzanan kanal (kıyı + su; su köşe renginden tanınıp dalgalanır),
## kıyıda saz; köprü karesinde akışa dik taş köprü (ayaklar, tabliye, korkuluklar).
func _river(y: float, half: float) -> void:
	var w := 1.5
	var bank := 0.35
	var dirs: Array[Vector2] = []
	for text: Variant in _info.get("river", []):
		var xy := str(text).split(",")
		dirs.append(Vector2(float(xy[0]), float(xy[1])))
	var edge := _size / 2.0
	_box(Vector3(w + bank * 2.0, 0.02, w + bank * 2.0), Vector3(0, y, 0), "river_bank")
	_box(Vector3(w, 0.05, w), Vector3(0, y, 0), "water")
	_flow_water(y + 0.07, w, edge)
	for d in dirs:
		var length := edge
		var mid := Vector3(d.x, 0, d.y) * length / 2.0
		var along_x := absf(d.x) > 0.5
		var size_bank := Vector3(length if along_x else w + bank * 2.0, 0.02, w + bank * 2.0 if along_x else length)
		var size_water := Vector3(length if along_x else w, 0.05, w if along_x else length)
		_box(size_bank, mid + Vector3(0, y, 0), "river_bank")
		_box(size_water, mid + Vector3(0, y, 0), "water")
	# Kıyıda birkaç saz öbeği (kanalın dışında).
	for i in 3:
		var p := Vector3((_rand(i, 61) * 2.0 - 1.0) * half, y, (_rand(i, 62) * 2.0 - 1.0) * half)
		if absf(p.x) < w and absf(p.z) < w:
			continue
		var on_channel := false
		for d in dirs:
			on_channel = on_channel or (absf(d.x) > 0.5 and absf(p.z) < w) or (absf(d.y) > 0.5 and absf(p.x) < w)
		if on_channel:
			continue
		for k in 3:
			_box(Vector3(0.04, 0.3 + 0.1 * k, 0.04), p + Vector3(0.08 * k, 0, 0.05 * (k % 2)), "reed")
	if bool(_info.get("bridge", false)):
		# Akış yönü: çoğunluk hangi eksendeyse; köprü ona dik uzanır.
		var flow_x := 0
		for d in dirs:
			flow_x += 1 if absf(d.x) > 0.5 else -1
		var span := w + bank * 2.0 + 0.9
		var deck := Vector3(0.9, 0.14, span) if flow_x >= 0 else Vector3(span, 0.14, 0.9)
		var height := 0.32
		for s: float in [-1.0, 1.0]:
			var pier := Vector3(0, 0, s * w * 0.3) if flow_x >= 0 else Vector3(s * w * 0.3, 0, 0)
			_box(Vector3(0.5, height, 0.3) if flow_x >= 0 else Vector3(0.3, height, 0.5), pier + Vector3(0, y, 0), "bridge_dark")
		_box(deck, Vector3(0, y + height, 0), "bridge")
		for s: float in [-1.0, 1.0]:
			var rail := Vector3(s * 0.4, 0, 0) if flow_x >= 0 else Vector3(0, 0, s * 0.4)
			var rail_size := Vector3(0.1, 0.18, span) if flow_x >= 0 else Vector3(span, 0.18, 0.1)
			_box(rail_size, rail + Vector3(0, y + height + 0.14, 0), "bridge_dark")
		_top = maxf(_top, y + height + 0.4)


## Akan su: suyun geldiği kenardan ortaya ve ortadan gittiği kenara iki şerit (kanalın üstünde, birleşik meshin
## dışında). UV.x akış boyunca metre (nehir boyunca sürer: karenin sırası × kare boyu), UV.y akışın soluna enine
## metre; water.gdshader'ın uv_flow kipi deseni akış yönünde kaydırır (Köy/Araziler nehriyle aynı).
func _flow_water(top: float, w: float, edge: float) -> void:
	var up := _dir_of(str(_info.get("river_up", "")))
	var down := _dir_of(str(_info.get("river_down", "")))
	if up == Vector2.ZERO and down == Vector2.ZERO:
		return
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var base := float(_info.get("river_order", 0)) * _size
	var along := base
	if up != Vector2.ZERO:   # gelen şerit: kenardan ortanın biraz ötesine (orta kareyi örter)
		_flow_strip(verts, uvs, up * edge, -up * (w / 2.0), along, w, top)
	along = base + edge + w / 2.0
	if down != Vector2.ZERO:
		_flow_strip(verts, uvs, down * (w / 2.0), down * edge, along, w, top)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _flow_material == null:
		var params: Dictionary = _info.get("params", {})
		_flow_material = Ambience.water_material(_color("water"))
		_flow_material.set_shader_parameter("uv_flow", true)
		_flow_material.set_shader_parameter("flow_speed", float(params.get("river_flow_speed", 3.0)))
	var instance := MeshInstance3D.new()
	instance.name = "FlowWater"
	instance.mesh = mesh
	instance.material_override = _flow_material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.set_meta(NO_MERGE_META, true)
	_model.add_child(instance)


## `a`'dan `b`'ye (karenin içinde, xz) `w` genişliğinde şerit; akış a → b, UV.x `along`'dan başlar.
static func _flow_strip(verts: PackedVector3Array, uvs: PackedVector2Array, a: Vector2, b: Vector2, along: float,
		w: float, top: float) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / length
	var left := Vector2(dir.y, -dir.x) * (w / 2.0)
	var p := [a + left, b + left, b - left, a - left]
	var uv := [Vector2(along, w / 2.0), Vector2(along + length, w / 2.0), Vector2(along + length, -w / 2.0),
			Vector2(along, -w / 2.0)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		verts.append(Vector3(p[i].x, top, p[i].y))
		uvs.append(uv[i])


static func _dir_of(text: String) -> Vector2:
	var xy := text.split(",")
	if xy.size() != 2:
		return Vector2.ZERO
	return Vector2(float(xy[0]), float(xy[1]))


func _water(y: float, half: float) -> void:
	# Kıyıda saz öbekleri, suda nilüferler.
	for i in 3:
		var p := Vector3((_rand(i, 45) * 2.0 - 1.0) * half, y, (-half if _rand(i, 46) < 0.5 else half) * 0.95)
		for k in 3:
			_box(Vector3(0.04, 0.35 + 0.1 * k, 0.04), p + Vector3(0.08 * k, 0, 0.05 * (k % 2)), "reed")
	for i in 3:
		_cylinder(_square_spot(30 + i, y, half * 0.8, 0.0), 0.16, 0.02, "lily", 6)


# --- Yerler ---

## Oyuncu köyü: alçak taş sur halkası (kapı +z), ortada Konak, çevresinde evler, mavi bayrak.
## Rakip beylik: seviyeyle büyüyen surlu kasaba. 1–3 ahşap çit, 4+ taş sur ve burçlar; evler 2 + seviye/2;
## 5+ kubbeli cami ve minare; 8+ iki katlı büyük konak. Burçlarda beyliğin renginde bayraklar.
## Roma şehri (rakip): 1–3 kazık çit + ahşap kuleler, 4+ krem taş mazgallı sur + kiremit külahlı yuvarlak
## kuleler (kırmızı kuşak), ortada villa (8+ sütunlu bazilika), 5+ sütunlu tapınak, kiremit çatılı evler;
## kulelerde şehrin renginde bayraklar. Referans: assets/buildings/roma/.
func _roman_city(y: float, level: int) -> void:
	var r := 1.6
	var stone := level >= 4
	var segments := 22
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		if absf(wrapf((a0 + a1) / 2.0 - PI / 2.0, -PI, PI)) < 0.28:
			continue  # kapı (+z)
		var p0 := Vector3(cos(a0) * r, y, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, y, sin(a1) * r)
		if stone:
			var h := 0.32 + 0.03 * (level - 4)
			var piece := _part(_model, Vector3(p0.distance_to(p1) + 0.04, h, 0.16), (p0 + p1) / 2.0,
					_material("roman_stone"))
			piece.rotation.y = atan2(-(p1.z - p0.z), p1.x - p0.x)
			_merlons(p0, p1, y + h, "roman_stone", 0.07, 0.16)
		else:
			for k in 2:
				var p := p0.lerp(p1, (k + 0.5) / 2.0)
				_cylinder(p, 0.05, 0.36, "timber", 5)
				_cone(p + Vector3(0, 0.36, 0), 0.05, 0.08, "timber", 5)
	var towers := 2 + floori(mini(level, 8) / 2.0)
	for i in towers:
		var a := PI / 2.0 + 0.4 + (TAU - 0.8) * i / maxf(1.0, towers - 1.0)
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		var th := 0.55 + 0.04 * level
		if stone:
			_cylinder(p, 0.15, th, "roman_stone", 8)
			_cylinder(p + Vector3(0, th * 0.55, 0), 0.155, 0.05, "roman_red", 8)
			_cone(p + Vector3(0, th, 0), 0.19, 0.24, "terracotta", 8)
		else:
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.04, th, 0.04), p + Vector3(sx * 0.09, 0, sz * 0.09), "timber")
			_box(Vector3(0.24, 0.06, 0.24), p + Vector3(0, th - 0.06, 0), "timber")
			_cone(p + Vector3(0, th, 0), 0.18, 0.16, "terracotta", 4)
		_flag(p + Vector3(0, th + (0.24 if stone else 0.16), 0), 0.4, Vector2(0.26, 0.17))
	# Merkez: villa; 8+ sütunlu bazilika (alınlık önde).
	var c := Vector3(-0.15, y, -0.25)
	if level < 8:
		_box(Vector3(0.8, 0.4, 0.7), c, "roman_plaster")
		_box(Vector3(0.14, 0.22, 0.02), c + Vector3(0, 0, 0.36), "door")
		_gable(0.95, 0.85, 0.28, y + 0.4, Vector3(c.x, 0, c.z), false, "terracotta", "roman_plaster")
	else:
		_box(Vector3(0.9, 0.08, 0.95), c, "marble")
		_box(Vector3(0.8, 0.55, 0.65), c + Vector3(0, 0.08, -0.12), "marble")
		_colonnade(c + Vector3(-0.34, 0.08, 0.36), c + Vector3(0.34, 0.08, 0.36), 4, 0.55, 0.04)
		_gable(0.95, 1.0, 0.3, y + 0.63, Vector3(c.x, 0, c.z), true, "terracotta", "marble")
	_top = 1.4 + 0.04 * level
	# Tapınak (5+): kaide, dört sütun, alınlıklı çatı.
	if level >= 5:
		var m := Vector3(0.72, y, -0.5)
		_box(Vector3(0.56, 0.12, 0.7), m, "marble")
		_box(Vector3(0.42, 0.42, 0.36), m + Vector3(0, 0.12, -0.12), "marble")
		_colonnade(m + Vector3(-0.2, 0.12, 0.24), m + Vector3(0.2, 0.12, 0.24), 4, 0.42, 0.035)
		_box(Vector3(0.52, 0.05, 0.68), m + Vector3(0, 0.54, 0), "roman_red")
		_gable(0.56, 0.72, 0.2, y + 0.59, Vector3(m.x, 0, m.z), true, "terracotta", "marble")
		_top = maxf(_top, 1.5)
	# Evler.
	var houses := 2 + floori(level / 2.0)
	for i in houses:
		var a := TAU * (i + 0.5) / houses + 0.35
		var p := Vector3(cos(a) * 1.05, y, sin(a) * 1.05)
		if absf(p.x) < 0.25 and p.z > 0.0:
			p.x += 0.35
		if level >= 5 and Vector2(p.x - 0.72, p.z + 0.5).length() < 0.55:
			continue
		if Vector2(p.x + 0.15, p.z + 0.25).length() < 0.62:
			continue
		_box(Vector3(0.3, 0.22, 0.26), p, "roman_plaster")
		_box(Vector3(0.07, 0.12, 0.02), p + Vector3(0.05, 0, 0.135), "door")
		_gable(0.36, 0.32, 0.13, p.y + 0.22, Vector3(p.x, 0, p.z), i % 2 == 0, "terracotta", "roman_plaster")


## Viking uzun evi: ahşap duvarlar, uzun ekseni boyunca beşik çatı (saman veya çimen), iki ucunda ejder başı.
## `c` tabanın ortası; `along_x`: uzun eksen x'te mi.
func _longhouse(c: Vector3, length: float, width: float, height: float, along_x: bool, roof: String = "thatch") -> void:
	var size := Vector3(length, height, width) if along_x else Vector3(width, height, length)
	_box(size, c, "viking_wood")
	var rise := width * 0.75
	_gable(size.x + 0.1, size.z + 0.1, rise, c.y + height, Vector3(c.x, 0, c.z), not along_x, roof, "viking_wood")
	var axis := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	for sign_: float in [-1.0, 1.0]:
		var tip := c + axis * sign_ * (length / 2.0 + 0.03) + Vector3(0, height + rise - 0.02, 0)
		_box(Vector3(0.05, 0.12, 0.05), tip, "viking_wood")


## Viking yurdu (rakip): kazık çit (4+ toprak sırt üstünde, gözcü kuleleri), ortada büyük uzun ev, çimen damlı
## evler, 5+ ejder başlı katlı ahşap Hof, 8+ ikinci büyük salon; kulelerde yurdun renginde bayraklar.
func _viking_city(y: float, level: int) -> void:
	var r := 1.6
	var bank := level >= 4
	var segments := 26
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		if absf(wrapf((a0 + a1) / 2.0 - PI / 2.0, -PI, PI)) < 0.26:
			continue  # kapı (+z)
		var p0 := Vector3(cos(a0) * r, y, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, y, sin(a1) * r)
		var base := y
		if bank:
			var piece := _part(_model, Vector3(p0.distance_to(p1) + 0.04, 0.12, 0.26), (p0 + p1) / 2.0, _material("earth"))
			piece.rotation.y = atan2(-(p1.z - p0.z), p1.x - p0.x)
			base += 0.12
		var stake := 0.34 + (0.08 if bank else 0.0)
		for k in 3:
			var p := p0.lerp(p1, (k + 0.5) / 3.0)
			p.y = base
			_cylinder(p, 0.045, stake, "viking_wood", 5)
			_cone(p + Vector3(0, stake, 0), 0.045, 0.07, "viking_wood", 5)
	var towers := 2 + floori(mini(level, 8) / 3.0)
	for i in towers:
		var a := PI / 2.0 + 0.4 + (TAU - 0.8) * i / maxf(1.0, towers - 1.0)
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		var th := 0.6 + 0.04 * level
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_box(Vector3(0.04, th, 0.04), p + Vector3(sx * 0.09, 0, sz * 0.09), "viking_wood")
		_box(Vector3(0.26, 0.08, 0.26), p + Vector3(0, th - 0.08, 0), "viking_wood")
		_gable(0.3, 0.3, 0.16, y + th, Vector3(p.x, 0, p.z), i % 2 == 0, "thatch", "viking_wood")
		_flag(p + Vector3(0, th + 0.16, 0), 0.36, Vector2(0.24, 0.16))
	# Merkez: büyük uzun ev; kapısında kırmızı kalkanlar.
	var c := Vector3(-0.15, y, -0.25)
	var hall := 1.0 + 0.04 * mini(level, 8)
	_longhouse(c, hall, 0.55, 0.36, true)
	for k in 3:
		_cylinder(c + Vector3(-0.3 + 0.3 * k, 0.14, 0.29), 0.07, 0.02, "viking_shield", 8)
	_top = 1.4 + 0.04 * level
	# Hof (5+): katlı ahşap tapınak, iki çatı.
	if level >= 5:
		var m := Vector3(0.72, y, -0.5)
		_box(Vector3(0.4, 0.34, 0.4), m, "viking_wood")
		_cone(m + Vector3(0, 0.34, 0), 0.34, 0.2, "shingle", 4)
		_box(Vector3(0.24, 0.22, 0.24), m + Vector3(0, 0.46, 0), "viking_wood")
		_cone(m + Vector3(0, 0.68, 0), 0.22, 0.28, "shingle", 4)
		_box(Vector3(0.04, 0.12, 0.04), m + Vector3(0, 0.96, 0), "viking_wood")
		_top = maxf(_top, 1.6)
	# İkinci salon (8+).
	if level >= 8:
		_longhouse(Vector3(-0.6, y, 0.55), 0.7, 0.4, 0.28, false)
	# Çimen damlı evler.
	var houses := 2 + floori(level / 2.0)
	for i in houses:
		var a := TAU * (i + 0.5) / houses + 0.35
		var p := Vector3(cos(a) * 1.05, y, sin(a) * 1.05)
		if absf(p.x) < 0.25 and p.z > 0.0:
			p.x += 0.35
		if level >= 5 and Vector2(p.x - 0.72, p.z + 0.5).length() < 0.55:
			continue
		if level >= 8 and Vector2(p.x + 0.6, p.z - 0.55).length() < 0.5:
			continue
		if Vector2(p.x + 0.15, p.z + 0.25).length() < 0.62:
			continue
		_longhouse(p, 0.42, 0.26, 0.2, i % 2 == 0, "turf")


## Japon klanı (rakip): 1–3 toprak sırt üstünde ahşap çit ve gözcü kuleleri; 4+ ishigaki taş temelli beyaz sur,
## köşelerde yagura kuleleri ve çatılı kapı; ortada seviyeyle kat kat yükselen tenshu; 5+ torii ve Şinto tapınağı,
## 8+ beş katlı pagoda; machiya evleri; kulelerde klanın renginde sancaklar.
func _japanese_city(y: float, level: int) -> void:
	var r := 1.6
	var stone := level >= 4
	var segments := 24
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		if absf(wrapf((a0 + a1) / 2.0 - PI / 2.0, -PI, PI)) < 0.27:
			continue  # kapı (+z)
		var p0 := Vector3(cos(a0) * r, y, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, y, sin(a1) * r)
		if stone:
			_jp_wall(p0, p1, 0.15 + 0.015 * mini(level - 4, 5), 0.18)
		else:
			var bank := _part(_model, Vector3(p0.distance_to(p1) + 0.04, 0.08, 0.24), (p0 + p1) / 2.0, _material("earth"))
			bank.rotation.y = atan2(-(p1.z - p0.z), p1.x - p0.x)
			for k in 3:
				var p := p0.lerp(p1, (k + 0.5) / 3.0)
				p.y = y + 0.08
				_box(Vector3(0.05, 0.3, 0.05), p, "jp_wood")
	# Kapı: iki direk üstünde çatılı kapı (4+ taş ayaklar üstünde).
	var gate_z := r - 0.02
	var gate_base := 0.22 if stone else 0.0
	for gx: float in [-0.24, 0.24]:
		if stone:
			_box(Vector3(0.18, gate_base, 0.24), Vector3(gx, y, gate_z), "jp_stone")
		_box(Vector3(0.05, 0.26, 0.05), Vector3(gx, y + gate_base, gate_z), "jp_wood")
	_box(Vector3(0.56, 0.1, 0.2), Vector3(0, y + gate_base + 0.26, gate_z), "jp_plaster" if stone else "jp_wood")
	_jp_roof(0.72, 0.32, 0.12, y + gate_base + 0.36, Vector3(0, 0, gate_z))
	# Kuleler (seviyeyle çoğalır), her birinde sancak.
	var towers := 2 + floori(mini(level, 8) / 2.0)
	for i in towers:
		var a := PI / 2.0 + 0.45 + (TAU - 0.9) * i / maxf(1.0, towers - 1.0)
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		var th := 0.55 + 0.04 * level
		if stone:
			_jp_yagura(p, th, 0.24)
			_flag(p + Vector3(0, th * 0.93 + 0.12, 0), 0.3, Vector2(0.1, 0.2))
		else:
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.04, th, 0.04), p + Vector3(sx * 0.09, 0, sz * 0.09), "jp_wood")
			_box(Vector3(0.24, 0.06, 0.24), p + Vector3(0, th - 0.06, 0), "jp_wood")
			_jp_roof(0.34, 0.34, 0.12, y + th, Vector3(p.x, 0, p.z))
			_flag(p + Vector3(0, th + 0.1, 0), 0.3, Vector2(0.1, 0.2))
	# Tenshu: seviye 1–2 tek kat, 3–5 iki, 6–8 üç, 9+ dört kat.
	var tiers := 1 + floori(mini(level, 9) / 3.0)
	_top = _jp_keep(Vector3(-0.15, y, -0.3), tiers, 0.62, 0.5) + 0.35
	# Torii ve tapınak (5+).
	if level >= 5:
		var m := Vector3(0.78, y, -0.5)
		_box(Vector3(0.42, 0.06, 0.36), m, "jp_stone")
		_box(Vector3(0.32, 0.22, 0.26), m + Vector3(0, 0.06, 0), "jp_red")
		_gable(0.46, 0.4, 0.2, y + 0.28, Vector3(m.x, 0, m.z), false, "jp_roof", "jp_red")
		_torii(m + Vector3(0, 0, 0.42), 0.3, 0.26)
	# Pagoda (8+).
	if level >= 8:
		_top = maxf(_top, _pagoda(Vector3(-0.85, y, 0.55), 5, 0.24) + 0.2)
	# Machiya evleri.
	var houses := 2 + floori(level / 2.0)
	for i in houses:
		var a := TAU * (i + 0.5) / houses + 0.35
		var p := Vector3(cos(a) * 1.05, y, sin(a) * 1.05)
		if absf(p.x) < 0.3 and p.z > 0.0:
			p.x += 0.4
		if level >= 5 and Vector2(p.x - 0.78, p.z + 0.3).length() < 0.6:
			continue
		if level >= 8 and Vector2(p.x + 0.85, p.z - 0.55).length() < 0.45:
			continue
		if Vector2(p.x + 0.15, p.z + 0.3).length() < 0.66:
			continue
		_machiya(p, 0.34, 0.26, 0.26, i % 2 == 0)


func _rival(y: float, level: int) -> void:
	var r := 1.6
	var stone := level >= 4
	var segments := 22
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		if absf(wrapf((a0 + a1) / 2.0 - PI / 2.0, -PI, PI)) < 0.28:
			continue  # kapı (+z)
		var p0 := Vector3(cos(a0) * r, y, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, y, sin(a1) * r)
		if stone:
			var h := 0.32 + 0.03 * (level - 4)
			var piece := _part(_model, Vector3(p0.distance_to(p1) + 0.04, h, 0.16), (p0 + p1) / 2.0, _material("stone"))
			piece.rotation.y = atan2(-(p1.z - p0.z), p1.x - p0.x)
			_merlons(p0, p1, y + h, "stone", 0.07, 0.16)
		else:
			for k in 2:
				var p := p0.lerp(p1, (k + 0.5) / 2.0)
				_cylinder(p, 0.05, 0.36, "timber", 5)
				_cone(p + Vector3(0, 0.36, 0), 0.05, 0.08, "timber", 5)
	# Burçlar (seviyeyle çoğalır), her birinde bayrak.
	var towers := 2 + floori(mini(level, 8) / 2.0)
	for i in towers:
		var a := PI / 2.0 + 0.4 + (TAU - 0.8) * i / maxf(1.0, towers - 1.0)
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		var th := 0.55 + 0.04 * level
		if stone:
			_cylinder(p, 0.15, th, "stone", 8)
			_cone(p + Vector3(0, th, 0), 0.18, 0.22, "roof", 8)
		else:
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.04, th, 0.04), p + Vector3(sx * 0.09, 0, sz * 0.09), "timber")
			_box(Vector3(0.24, 0.06, 0.24), p + Vector3(0, th - 0.06, 0), "timber")
			_cone(p + Vector3(0, th, 0), 0.18, 0.16, "roof_dark", 4)
		_flag(p + Vector3(0, th + (0.22 if stone else 0.16), 0), 0.4, Vector2(0.26, 0.17))
	# Merkez: bey konağı (seviye 8+ iki katlı).
	var keep_h := 0.4 if level < 8 else 0.7
	_box(Vector3(0.8, keep_h, 0.7), Vector3(-0.15, y, -0.25), "stone" if stone else "plaster")
	if level >= 8:
		_box(Vector3(0.86, 0.04, 0.76), Vector3(-0.15, y + 0.4, -0.25), "timber")
	_box(Vector3(0.14, 0.22, 0.02), Vector3(-0.15, y, 0.11), "door")
	_box(Vector3(0.1, 0.1, 0.02), Vector3(-0.4, y + keep_h - 0.18, 0.11), "glass")
	_box(Vector3(0.1, 0.1, 0.02), Vector3(0.1, y + keep_h - 0.18, 0.11), "glass")
	_roof(0.98, 0.88, 0.3, y + keep_h, Vector3(-0.15, 0, -0.25))
	_top = 1.4 + 0.04 * level
	# Cami: kubbe + minare (seviye 5+).
	if level >= 5:
		var m := Vector3(0.75, y, -0.45)
		_box(Vector3(0.5, 0.3, 0.5), m, "plaster")
		_dome(m + Vector3(0, 0.3, 0), 0.26, "lead")
		var minaret := m + Vector3(0.36, 0, 0.3)
		_cylinder(minaret, 0.06, 0.95, "plaster", 8)
		_cylinder(minaret + Vector3(0, 0.7, 0), 0.09, 0.05, "plaster", 8)
		_cone(minaret + Vector3(0, 0.95, 0), 0.07, 0.25, "lead", 8)
		_top = maxf(_top, 1.6)
	# Evler.
	var houses := 2 + floori(level / 2.0)
	for i in houses:
		var a := TAU * (i + 0.5) / houses + 0.35
		var p := Vector3(cos(a) * 1.05, y, sin(a) * 1.05)
		if absf(p.x) < 0.25 and p.z > 0.0:
			p.x += 0.35  # kapı yolunu açık bırak
		if level >= 5 and Vector2(p.x - 0.75, p.z + 0.45).length() < 0.55:
			continue  # caminin yeri
		if Vector2(p.x + 0.15, p.z + 0.25).length() < 0.62:
			continue  # konağın yeri
		_box(Vector3(0.3, 0.22, 0.26), p, "plaster")
		_box(Vector3(0.07, 0.12, 0.02), p + Vector3(0.05, 0, 0.135), "door")
		_roof(0.38, 0.34, 0.15, p.y + 0.22, Vector3(p.x, 0, p.z), "roof" if i % 2 == 0 else "roof_dark")


## Oyuncu köyünün uzaktan görünen işareti: zeminde takım renginde halka (kasabada yok: sur kare kenarında) ve arka
## köşede yüksek direkte takım renginde sancak. Ölçüler visuals.json › map_tile.params.player_marker.
func _player_marker(y: float, town: bool) -> void:
	var marker: Dictionary = (_info.get("params", {}) as Dictionary).get("player_marker", {})
	if marker.is_empty():
		return
	if not town:
		var r := float(marker.get("ring_radius", 1.78))
		var width := float(marker.get("ring_width", 0.16))
		var height := float(marker.get("ring_height", 0.05))
		var segments := 28
		for i in segments:
			var a0 := TAU * i / segments
			var a1 := TAU * (i + 1) / segments
			var p0 := Vector3(cos(a0) * r, y, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, y, sin(a1) * r)
			var piece := _part(_model, Vector3(p0.distance_to(p1) + 0.02, height, width), (p0 + p1) / 2.0, _material("team"))
			piece.rotation.y = atan2(-(p1.z - p0.z), p1.x - p0.x)
	var corner := _size / 2.0 - 0.35
	var flag_size: Array = marker.get("flag_size", [1.05, 0.68])
	var pole := float(marker.get("pole_height", 3.4))
	var size := Vector2(float(flag_size[0]), float(flag_size[1]))
	var base := Vector3(-corner, y, -corner)
	var texture := Ambience.flag_texture(GameData.db, str(_info.get("site_civ", ""))) if GameData.is_valid() else null
	if texture == null:
		_flag(base, pole, size, "team")
		return
	# Medeniyetin bayrağı rüzgârda dalgalanır (Görkem, 2026-12-13); bez birleştirilen meshe girmez. Takım rengi halkada
	# ve direğin tepesinde kalır.
	_part(_model, Vector3(0.07, pole, 0.07), base, _material("timber"))
	_part(_model, Vector3(0.2, 0.14, 0.2), base + Vector3(0, pole, 0), _material("team"))
	var cloth := PlaneMesh.new()
	cloth.size = size
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.subdivide_width = 7
	cloth.subdivide_depth = 2
	var flag := MeshInstance3D.new()
	flag.mesh = cloth
	flag.material_override = Ambience.flag_material(_color("team"), false, texture)
	flag.position = base + Vector3(size.x / 2.0 + 0.03, pole - size.y / 2.0 - 0.05, 0)
	flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flag.set_meta(NO_MERGE_META, true)
	_model.add_child(flag)


func _home(y: float) -> void:
	var viking := str(_info.get("site_civ", "")) == "viking"
	if str(_info.get("site_civ", "")) == "japon":
		_japanese_home(y)
		return
	var r := 1.45
	var segments := 20
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		if absf(wrapf((a0 + a1) / 2.0 - PI / 2.0, -PI, PI)) < 0.3:
			continue  # kapı
		var p0 := Vector3(cos(a0) * r, y, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, y, sin(a1) * r)
		if viking:
			for k in 2:
				var p := p0.lerp(p1, (k + 0.5) / 2.0)
				_cylinder(p, 0.045, 0.34, "viking_wood", 5)
				_cone(p + Vector3(0, 0.34, 0), 0.045, 0.07, "viking_wood", 5)
			continue
		var piece := _part(_model, Vector3(p0.distance_to(p1) + 0.04, 0.3, 0.14), (p0 + p1) / 2.0, _material("stone"))
		piece.rotation.y = atan2(-(p1.z - p0.z), p1.x - p0.x)
	for a: float in [PI / 2.0 - 0.38, PI / 2.0 + 0.38, -PI / 4.0, PI + PI / 4.0]:
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		_box(Vector3(0.26, 0.5, 0.26), p, "viking_wood" if viking else "stone")
		if viking:
			_gable(0.3, 0.3, 0.16, y + 0.5, Vector3(p.x, 0, p.z), true, "thatch", "viking_wood")
		else:
			_cone(p + Vector3(0, 0.5, 0), 0.2, 0.25, "roof", 4)
	_village_center(y, [Vector3(-0.8, y, 0.6), Vector3(0.85, y, 0.5), Vector3(0.75, y, -0.85), Vector3(-0.85, y, -0.75)])


## Japon köyü: ishigaki taş temelli beyaz sur, kapı yanlarında ve arka köşelerde yagura.
func _japanese_home(y: float) -> void:
	var r := 1.45
	var segments := 20
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		if absf(wrapf((a0 + a1) / 2.0 - PI / 2.0, -PI, PI)) < 0.3:
			continue  # kapı
		_jp_wall(Vector3(cos(a0) * r, y, sin(a0) * r), Vector3(cos(a1) * r, y, sin(a1) * r), 0.2, 0.16)
	for a: float in [PI / 2.0 - 0.38, PI / 2.0 + 0.38, -PI / 4.0, PI + PI / 4.0]:
		_jp_yagura(Vector3(cos(a) * r, y, sin(a) * r), 0.55, 0.22)
	_village_center(y, [Vector3(-0.8, y, 0.6), Vector3(0.85, y, 0.5), Vector3(0.75, y, -0.85), Vector3(-0.85, y, -0.75)])


## Köyün ortası: Konak (Roma'da sütunlu forum, Vikinglerde uzun ev, Japonya'da tenshu), evler, bayrak.
func _village_center(y: float, houses: Array) -> void:
	var roman := str(_info.get("site_civ", "")) == "roma"
	if str(_info.get("site_civ", "")) == "japon":
		_top = maxf(1.75, _jp_keep(Vector3(0, y, -0.15), 2, 0.6, 0.48) + 0.3)
		for i in houses.size():
			_machiya(houses[i], 0.4, 0.3, 0.28, i % 2 == 0)
		_flag(Vector3(-0.55, y, -0.6), 1.0, Vector2(0.16, 0.4))
		return
	if str(_info.get("site_civ", "")) == "viking":
		_longhouse(Vector3(0, y, -0.1), 1.1, 0.55, 0.36, true)
		for i in houses.size():
			_longhouse(houses[i], 0.5, 0.3, 0.22, i % 2 == 0, "turf")
		_flag(Vector3(0.3, y + 0.99, -0.2), 0.7, Vector2(0.38, 0.24))
		_top = 1.75
		return
	if roman:
		_box(Vector3(1.0, 0.12, 0.95), Vector3(0, y, -0.05), "marble")
		_box(Vector3(0.84, 0.5, 0.6), Vector3(0, y + 0.12, -0.2), "marble")
		_box(Vector3(0.86, 0.1, 0.62), Vector3(0, y + 0.12, -0.2), "roman_red")
		_colonnade(Vector3(-0.36, y + 0.12, 0.25), Vector3(0.36, y + 0.12, 0.25), 4, 0.5, 0.045)
		_box(Vector3(0.92, 0.06, 0.92), Vector3(0, y + 0.62, -0.05), "marble")
		_gable(1.0, 1.0, 0.32, y + 0.68, Vector3(0, 0, -0.05), true, "terracotta", "marble")
	else:
		_box(Vector3(0.9, 0.35, 0.8), Vector3(0, y, -0.1), "stone")
		_box(Vector3(0.96, 0.32, 0.86), Vector3(0, y + 0.35, -0.1), "plaster")
		_box(Vector3(0.1, 0.12, 0.02), Vector3(-0.2, y + 0.45, 0.34), "glass")
		_box(Vector3(0.1, 0.12, 0.02), Vector3(0.2, y + 0.45, 0.34), "glass")
		_box(Vector3(0.14, 0.22, 0.02), Vector3(0, y, 0.31), "door")
		_roof(1.14, 1.04, 0.32, y + 0.67, Vector3(0, 0, -0.1))
	for i in houses.size():
		var p: Vector3 = houses[i]
		_box(Vector3(0.36, 0.26, 0.32), p, "plaster")
		_box(Vector3(0.08, 0.14, 0.02), p + Vector3(0.06, 0, 0.165), "door")
		if roman:
			_gable(0.44, 0.4, 0.16, p.y + 0.26, Vector3(p.x, 0, p.z), i % 2 == 0, "terracotta", "plaster")
		else:
			_roof(0.46, 0.42, 0.18, p.y + 0.26, Vector3(p.x, 0, p.z), "roof_dark")
	_flag(Vector3(0.3, y + 0.99, -0.2), 0.7, Vector2(0.38, 0.24))
	_top = 1.75


## Kasaba köyü (Towns): kare kenarında kare sur, bitişik köy olan kenarlarda sur yok (kasaba tek surla çevrilir);
## komşu yönlerine toprak yol, dış köşelerde külahlı kule, kapı +z kenarında (o kenarda sur varsa). `dirs`: "dx,dy".
func _town(y: float, dirs: Array) -> void:
	var half := _size / 2.0
	var inset := half - 0.2
	var has := func(dx: int, dy: int) -> bool: return dirs.has("%d,%d" % [dx, dy])
	# Kenarlar: (yön, başlangıç, bitiş). Komşu kenarı da kasabaysa duvar karenin kenarına kadar uzar (komşununkiyle birleşir).
	var sides := [[Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)], [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)],
			[Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)], [Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]]
	for side: Array in sides:
		var n: Vector2i = side[0]
		if has.call(n.x, n.y):
			continue
		var a: Vector2i = side[1]
		var b: Vector2i = side[2]
		var from_extent := half if has.call(a.x, a.y) else inset
		var to_extent := half if has.call(b.x, b.y) else inset
		var line := Vector2(n) * inset
		var p0 := Vector3(line.x + a.x * from_extent, y, line.y + a.y * from_extent)
		var p1 := Vector3(line.x + b.x * to_extent, y, line.y + b.y * to_extent)
		if n == Vector2i(0, 1):
			# Kapı: +z kenarının ortasında boşluk.
			_wall_piece(p0, Vector3(-0.35, y, p0.z))
			_wall_piece(Vector3(0.35, y, p0.z), p1)
			for gx: float in [-0.4, 0.4]:
				_box(Vector3(0.26, 0.5, 0.26), Vector3(gx, y, p0.z), "stone")
				_cone(Vector3(gx, y + 0.5, p0.z), 0.2, 0.25, "roof", 4)
		else:
			_wall_piece(p0, p1)
	# Dış köşelerde kule (iki bitişik kenarda da sur varsa).
	for corner: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		if not has.call(corner.x, 0) and not has.call(0, corner.y):
			var p := Vector3(corner.x * inset, y, corner.y * inset)
			_box(Vector3(0.3, 0.55, 0.3), p, "stone")
			_cone(p + Vector3(0, 0.55, 0), 0.24, 0.28, "roof", 4)
	# Komşulara yollar (kasabanın köyleri birbirine bağlı).
	for d: String in dirs:
		var parts := d.split(",")
		var dir := Vector2(int(parts[0]), int(parts[1]))
		var length := half * dir.length()
		var mid := dir.normalized() * length / 2.0
		var road := _part(_model, Vector3(length, 0.02, 0.32), Vector3(mid.x, y, mid.y), _material("earth"))
		road.rotation.y = atan2(-dir.y, dir.x)
	# Konak, evler, bayrak (tek köydeki gibi).
	_village_center(y, [Vector3(-0.95, y, 0.75), Vector3(1.0, y, 0.65), Vector3(0.95, y, -0.95), Vector3(-1.0, y, -0.9),
			Vector3(-1.1, y, -0.05), Vector3(1.1, y, -0.15)])


## Düz sur parçası (iki nokta arası, yerde).
func _wall_piece(p0: Vector3, p1: Vector3) -> void:
	if p0.distance_to(p1) < 0.05:
		return
	var piece := _part(_model, Vector3(p0.distance_to(p1) + 0.04, 0.32, 0.14), (p0 + p1) / 2.0, _material("stone"))
	piece.rotation.y = atan2(-(p1.z - p0.z), p1.x - p0.x)


## Eşkıya obası: seviye kadar (1–4) çadır, ortada ateş, kırmızı bayrak; seviye 3+ ahşap çit ve gözcü kulesi.
func _camp(y: float, level: int) -> void:
	var tents := clampi(level + 1, 2, 5)
	for i in tents:
		var a := TAU * i / tents + 0.6
		var p := Vector3(cos(a) * 0.95, y, sin(a) * 0.95)
		var r := 0.42 + 0.05 * level
		_cone(p, r, 0.75 + 0.06 * level, "canvas" if i % 2 == 0 else "canvas_dark", 6)
		_box(Vector3(0.14, 0.26, 0.02), p + Vector3(-cos(a) * r * 0.75, 0, -sin(a) * r * 0.75), "door")
	# Ateş: taş halka, kor, küçük alev.
	for i in 6:
		var a := TAU * i / 6.0
		_box(Vector3(0.1, 0.07, 0.1), Vector3(cos(a) * 0.2, y, sin(a) * 0.2), "stone_dark")
	_cone(Vector3(0, y, 0), 0.14, 0.3, "ember", 5)
	_log_pile(Vector3(0.1, y, 0.45), 0.5, 1)
	_flag(Vector3(-0.4, y, -0.3), 1.3, Vector2(0.45, 0.3))
	_top = 1.3
	if level >= 3:
		for i in 14:
			var a := TAU * i / 14.0
			if absf(wrapf(a - PI / 2.0, -PI, PI)) < 0.35:
				continue
			var p := Vector3(cos(a) * 1.65, y, sin(a) * 1.65)
			_cylinder(p, 0.07, 0.45, "timber", 5)
			_cone(p + Vector3(0, 0.45, 0), 0.07, 0.12, "timber", 5)
		var t := Vector3(1.2, y, -1.2)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_box(Vector3(0.06, 1.4, 0.06), t + Vector3(sx * 0.18, 0, sz * 0.18), "timber")
		_box(Vector3(0.5, 0.18, 0.5), t + Vector3(0, 1.2, 0), "timber")
		_cone(t + Vector3(0, 1.38, 0), 0.36, 0.3, "roof_dark", 4)
		_top = 1.8


## Vaha: kumlu kıyılı gölet (seviyeyle büyür), hurmalar, kaynağın renginde yığın; ilhaklıysa bayrak ve kulübe.
func _oasis(y: float, level: int, annexed: bool) -> void:
	var pond := 0.7 + 0.15 * level
	_cylinder(Vector3(0, y, 0), pond + 0.2, 0.03, "sand", 10)
	_cylinder(Vector3(0, y + 0.03, 0), pond, 0.03, "water", 10)
	var palms := level + 1
	for i in palms:
		var a := TAU * i / palms + 0.3
		_palm(Vector3(cos(a) * (pond + 0.4), y, sin(a) * (pond + 0.4)), 0.9 + 0.15 * (i % 2), i)
	# Kaynağın rengi: küçük yığın (çuval/sandık).
	_crates([Vector3(-1.35, y, 1.2), Vector3(-1.05, y, 1.35)], 0.24, "goods")
	_top = 1.5
	if annexed:
		_hut(Vector3(1.25, y, 1.2), 0.5, 0.45, 0.4)
		_flag(Vector3(1.45, y, -1.3), 1.5, Vector2(0.5, 0.32))
		_top = 1.6


## Turlu savaş süren köy (Battles): köyün önünde iki çapraz kılıç, yerde savaş tozu ve kızıl sancak.
func _battle_marker(y: float) -> void:
	var base := Vector3(1.05, y, 1.05)
	_cylinder(base, 0.55, 0.03, "mine_dirt", 8)
	for i in 2:
		var lean := 0.55 if i == 0 else -0.55
		var blade := _part(_model, Vector3(0.09, 1.1, 0.04), base + Vector3(0, 0.15, 0), _material("stone"))
		blade.rotation = Vector3(0, PI / 4.0, lean)
		var guard := _part(_model, Vector3(0.34, 0.06, 0.06), base + Vector3(-sin(lean) * 0.32, 0.47, 0), _material("chest"))
		guard.rotation = Vector3(0, PI / 4.0, lean)
	_flag(base + Vector3(-0.35, 0, -0.25), 1.3, Vector2(0.4, 0.26))
	_top = maxf(_top, 1.7)


## Altın damarı (Görkem, 2026-12-15): kayalık tepecik, yarığında parlayan altın damarları ve külçeler, maden ağzı;
## ilhaklıysa ağızda kazık ve bayrak.
func _gold_vein(y: float, annexed: bool) -> void:
	_cylinder(Vector3(0, y, 0), 1.5, 0.05, "mine_dirt", 9)
	# Koyu kayalık; her kayanın tepesinden altın kristalleri fışkırır.
	var rocks := [[Vector3(-0.45, y, -0.35), 1.15, 0], [Vector3(0.55, y, -0.45), 0.9, 1], [Vector3(0.05, y, 0.3), 0.75, 2],
			[Vector3(-1.0, y, 0.45), 0.5, 3]]
	for r: Array in rocks:
		var size: float = r[1]
		var i := int(r[2])
		var base: Vector3 = r[0]
		var piece := _part(_model, Vector3(size, size * 0.7, size * 0.85), base,
				_material("mine_rock" if i % 2 == 0 else "mine_rock_dark"))
		piece.rotation = Vector3(0.15 * (_rand(i, 71) - 0.5), _rand(i, 72) * TAU, 0.15 * (_rand(i, 73) - 0.5))
		for k in 2:
			var crystal := _part(_model, Vector3(0.14, 0.3 - 0.08 * k, 0.14),
					base + Vector3(0.12 * (k * 2 - 1), size * 0.62, 0.06 * k), _material("gold_ore" if k == 0 else "gold_ore_dark"))
			crystal.rotation = Vector3(0.35 * (k * 2 - 1), _rand(i * 3 + k, 74) * TAU, 0.3 * (_rand(i * 3 + k, 75) - 0.5))
	# Önde altın yığını ve külçeler.
	_cone(Vector3(0.75, y, 0.85), 0.32, 0.28, "gold_ore", 6)
	for i in 3:
		_box(Vector3(0.2, 0.1, 0.12), Vector3(0.2 + 0.24 * i, y, 1.2 - 0.08 * i), "gold_ore_dark" if i % 2 else "gold_ore")
	# Maden ağzı: büyük kayanın önünde koyu açıklık, iki dikme ve kiriş.
	_box(Vector3(0.46, 0.4, 0.06), Vector3(-0.45, y, 0.12), "shingle")
	for x: float in [-0.7, -0.2]:
		_box(Vector3(0.07, 0.48, 0.07), Vector3(x, y, 0.16), "timber")
	_box(Vector3(0.62, 0.07, 0.08), Vector3(-0.45, y + 0.48, 0.16), "timber")
	_top = 1.45
	if annexed:
		_flag(Vector3(1.2, y, -1.1), 1.5, Vector2(0.5, 0.32))
		_top = 1.6


## Hurma: hafif eğik ince gövde, tepede yıldız gibi dağılan yapraklar.
func _palm(ground: Vector3, height: float, i: int) -> void:
	var lean := (_rand(i, 61) - 0.5) * 0.3
	var trunk := _part(_model, Vector3(0.08, height, 0.08), ground, _material("timber"))
	trunk.rotation.z = lean
	var top := ground + Vector3(-sin(lean) * height, height * cos(lean), 0)
	for k in 5:
		var a := TAU * k / 5.0 + _rand(i, 62)
		var leaf := _part(_model, Vector3(0.5, 0.04, 0.14), top, _material("palm"))
		leaf.rotation = Vector3(0, a, -0.35)
		leaf.position = top + Vector3(cos(a) * 0.2, 0, -sin(a) * 0.2)


## Macera: altın kaplamalı sandık, işaret direği ve bayrak, meşale.
func _adventure(y: float) -> void:
	_box(Vector3(0.7, 0.4, 0.5), Vector3(0, y, 0), "chest")
	_box(Vector3(0.74, 0.14, 0.54), Vector3(0, y + 0.4, 0), "timber")
	for x: float in [-0.25, 0.25]:
		_box(Vector3(0.06, 0.56, 0.56), Vector3(x, y, 0), "iron")
	_box(Vector3(0.1, 0.12, 0.04), Vector3(0, y + 0.3, 0.26), "iron")
	# Etrafta saçılmış altınlar.
	for i in 4:
		_cylinder(Vector3(0.45 + 0.12 * i, y, 0.3 - 0.1 * i), 0.06, 0.03, "chest", 6)
	_flag(Vector3(0.9, y, -0.7), 1.4, Vector2(0.45, 0.3))
	_box(Vector3(0.05, 0.6, 0.05), Vector3(-0.7, y, 0.5), "timber")
	_cone(Vector3(-0.7, y + 0.6, 0.5), 0.07, 0.18, "ember", 5)
	_top = 1.4
