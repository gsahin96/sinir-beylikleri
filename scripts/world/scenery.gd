class_name Scenery
extends Node3D
## Görünümlerin çevresi (yalnızca görsel; oyun durumuna bakmaz): verilen zemin çokgenine tohumlu orman — iğne
## yapraklı ve yaprak döken ağaçlar, çalılar, kayalar —, ağaç konmayan yerlere ot öbekleri ve çiçekler, isteğe bağlı
## ekin tarlaları, isteğe bağlı toprak yollar (params.roads) ve tarım kuşağı (params.farm_belt: halka içinde tohumlu
## tarlalar). Uzak katmanda (params.simple_trees) ağaçlar sadedir. Yoğunluk değer gürültüsüyle kümelenir (koruluklar, açıklıklar), zeminin kenarına doğru artar, dolu
## alanların (arazi altıgenleri, sur, yollar, tarlalar) yanında açıklık kalır. Tüm parçalar tek meshte (köşe
## renkleri; tek çizim çağrısı); params.nature varsa ağaç ve çalılar dokulu settendir (NatureSet). Ayarlar visuals.json › fields_scenery / village_scenery .params.

## Mesh dizileri (doğrudan doldurulur; SurfaceTool köşe başına çok yavaştı).
var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _cols := PackedColorArray()
var _params: Dictionary = {}
var _colors: Dictionary = {}
var _seed := 0
var _farms: Array[Dictionary] = []
var _roads: Array = []
var _road_half := 0.0
## Nehir (params.river ya da params.rivers listesi): yumuşatılmış orta çizgi, yarı genişlik ve kıyı payı (yollar
## gibi kaçınılır). _river* o an çizilen nehir; _river_lines hepsi [orta çizgi, yarı genişlik, kıyı payı].
var _river: Array[Vector2] = []
var _river_half := 0.0
var _river_bank := 0.0
var _river_lines: Array = []
## Parça parça üretim (params.points_per_frame > 0): kurulum kareler arasına yayılır, açılışı uzatmaz.
var _building := false
var _cancelled := false
## Dokulu ağaçlar (params.nature); yoksa null: ağaçlar kodla kurulan köşe renkli mesh'te.
var _nature: NatureSet = null


## `ground`: zemin çokgeni (x, z); `ground_y`: zemin üstü; `occupied`: Callable(Vector2) -> float, noktanın dolu
## alanlara uzaklığı (içindeyse ≤ 0); `farms`: ekin tarlaları [{"center": Vector2, "size": Vector2, "angle": float}]
## (çizilir ve dolu sayılır). params.points_per_frame > 0 ise üretim kareler arasına yayılır (eşzamansız; mesh
## bitince eklenir); dispose() yarıdaki üretimi güvenle durdurur.
func build(params: Dictionary, ground: PackedVector2Array, ground_y: float, occupied: Callable,
		farms: Array[Dictionary] = []) -> void:
	for child in get_children():
		child.queue_free()
	_params = params
	if not bool(params.get("enabled", true)):
		return
	_seed = int(params.get("seed", 7))
	var color_src: Dictionary = params.get("colors", {})
	for key: String in color_src:
		_colors[key] = Color.from_string(str(color_src[key]), Color.MAGENTA)
	_farms = farms.duplicate()
	_roads.clear()
	for src: Variant in params.get("roads", []):
		var points: Array[Vector2] = []
		for xy: Variant in src:
			points.append(Vector2(float(xy[0]), float(xy[1])))
		_roads.append(points)
	_road_half = float(params.get("road_width", 1.4)) / 2.0
	_nature = NatureSet.new() if not (params.get("nature", {}) as Dictionary).is_empty() else null
	_verts.clear()
	_normals.clear()
	_cols.clear()
	if bool(params.get("draw_roads", true)):
		for points: Array[Vector2] in _roads:
			_road(points, ground_y)
	_river.clear()
	_river_lines.clear()
	var rivers: Array = params.get("rivers", []).duplicate()
	if not (params.get("river", {}) as Dictionary).is_empty():
		rivers.append(params["river"])
	var drawn := rivers.size()
	rivers.append_array(params.get("avoid_rivers", []))   # başka katmanın çizdiği nehirler: yalnızca kaçınılır
	for k in rivers.size():
		var river: Dictionary = rivers[k]
		var raw: Array[Vector2] = []
		for xy: Variant in river.get("points", []):
			raw.append(Vector2(float(xy[0]), float(xy[1])))
		if raw.size() < 2:
			continue
		_river = TownStreets.smooth(raw, int(river.get("smooth", 3)))
		_river_half = float(river.get("width", 3.6)) / 2.0
		_river_bank = float(river.get("bank", 0.7))
		_river_lines.append([_river, _river_half, _river_bank])
		if k >= drawn:
			continue
		_river_banks(ground_y)
		_river_water(river, ground_y)
		_bridges(river, ground_y)
	_farm_belt(params.get("farm_belt", {}), ground, occupied)
	for k in _farms.size():
		_farm(_farms[k], ground_y, k)

	var spacing := float(params.get("spacing", 1.2))
	var jitter := float(params.get("jitter", 0.45)) * spacing
	var clearance := float(params.get("field_clearance", 0.6))
	var meadow_clearance := float(params.get("meadow_clearance", 0.2))
	var field_fade := maxf(0.1, float(params.get("field_fade", 2.5)))
	var edge_margin := float(params.get("edge_margin", 0.5))
	var edge_band := maxf(0.1, float(params.get("edge_band", 6.0)))
	var noise_scale := maxf(0.1, float(params.get("noise_scale", 6.0)))
	var bounds := Rect2(ground[0], Vector2.ZERO)
	for v in ground:
		bounds = bounds.expand(v)
	var i := 0
	var per_frame := int(params.get("points_per_frame", 0))
	for gz in range(floori(bounds.position.y / spacing) - 1, ceili(bounds.end.y / spacing) + 2):
		for gx in range(floori(bounds.position.x / spacing) - 1, ceili(bounds.end.x / spacing) + 2):
			i += 1
			if per_frame > 0 and i % per_frame == 0 and is_inside_tree():
				_building = true
				await get_tree().process_frame
				if _cancelled:
					queue_free()
					return
			var p := Vector2(gx * spacing + (_rand(i, 1) - 0.5) * 2.0 * jitter,
					gz * spacing + (_rand(i, 2) - 0.5) * 2.0 * jitter)
			if not Geometry2D.is_point_in_polygon(p, ground):
				continue
			var to_edge := distance_to_edge(p, ground)
			if to_edge < edge_margin:
				continue
			var near := minf(minf(float(occupied.call(p)), _farm_distance(p)), _road_distance(p))
			if near < meadow_clearance:
				continue
			var at := Vector3(p.x, ground_y, p.y)
			var kind := _sector_kind(p)
			if not kind.is_empty() and near >= clearance and _sector_place(kind, at, i, near):
				continue
			if near < clearance:
				_meadow(at, i)
				continue
			# Yoğunluk: taban + gürültü (kümeler) + kenara yakınlık; dolu alanların çevresinde inceltilir.
			var edge_factor := 1.0 - clampf(to_edge / edge_band, 0.0, 1.0)
			var noise := SeededRandom.value_noise(p.x / noise_scale, p.y / noise_scale, _seed) * 2.0 - 1.0
			var near_factor := clampf((near - clearance) / field_fade, 0.0, 1.0)
			var density := (float(params.get("density_base", 0.3)) + float(params.get("density_noise", 0.6)) * noise
					+ float(params.get("density_edge", 0.6)) * edge_factor) * lerpf(0.35, 1.0, near_factor) \
					* _ring_factor(p)
			if _rand(i, 3) > density:
				_meadow(at, i)
				continue
			_place(at, i, near)

	# Köşe rengi + rüzgârda sallanma (ağaç tepeleri, otlar; zemin, tarla ve yollar kıpırdamaz); params.wind false
	# ise durağan (harita).
	var material: Material = Ambience.sway_material(ground_y)
	if not bool(params.get("wind", true)):
		var still := StandardMaterial3D.new()
		still.vertex_color_use_as_albedo = true
		still.vertex_color_is_srgb = true
		still.roughness = 1.0
		material = still
	_building = false
	if _nature != null:
		var nature: Dictionary = params["nature"]
		_nature.build_nodes(self, float(nature["chunk"]), bool(nature["shadows"]))
	if _verts.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var instance := MeshInstance3D.new()
	instance.name = "Scenery"
	instance.mesh = mesh
	add_child(instance)


## Ekin tarlası: toprak taban ve üstünde sıra sıra ekin (her tarla tohumla buğday veya yeşil ekin).
func _farm(farm: Dictionary, ground_y: float, k: int) -> void:
	var center: Vector2 = farm["center"]
	var size: Vector2 = farm["size"]
	var angle: float = farm["angle"]
	var soil: Color = _colors.get("soil", Color("#8A6A45"))
	_box(Vector3(center.x, ground_y, center.y), Vector3(size.x, 0.06, size.y), angle, soil)
	var ripe := _rand(k, 90) < float(_params.get("farm_ripe_share", 0.5))
	var crop := _shade("wheat", "wheat_light", _rand(k, 91)) if ripe else _shade("crop", "crop_light", _rand(k, 91))
	var row_gap := float(_params.get("farm_row_gap", 0.5))
	var rows := maxi(1, floori(size.y / row_gap))
	var axis := Vector2(cos(angle), -sin(angle))     # tarlanın uzun kenarı (x)
	var across := Vector2(sin(angle), cos(angle))    # sıraların dizildiği yön (z)
	for r in rows:
		var offset := (r + 0.5) * size.y / rows - size.y / 2.0
		var c := center + across * offset
		_box(Vector3(c.x, ground_y + 0.06, c.y), Vector3(size.x - 0.3, 0.16 if ripe else 0.12, row_gap * 0.45), angle,
				crop if r % 2 == 0 else crop.darkened(0.08))
	if ripe and _rand(k, 92) < 0.6:
		# Köşede bir iki saman yığını.
		var corner := center + axis * (size.x / 2.0 + 0.5) + across * (size.y / 2.0 - 0.4)
		_ball(Vector3(corner.x, ground_y + 0.25, corner.y), Vector3(0.3, 0.3, 0.3), _colors.get("hay", Color("#D9B95A")), 0.0)


## Toprak yol: her parça zeminin hemen üstünde bir şerit (köşelerde yuvarlak birleşim için uçlarda disk).
func _road(points: Array[Vector2], ground_y: float) -> void:
	var color: Color = _colors.get("road", Color("#B8A27A"))
	var y := ground_y + 0.02
	for k in points.size() - 1:
		var a := points[k]
		var b := points[k + 1]
		var side := (b - a).normalized().orthogonal() * _road_half
		var q: Array[Vector3] = []
		for v: Vector2 in [a + side, b + side, b - side, a - side]:
			q.append(Vector3(v.x, y, v.y))
		var below := Vector3((a.x + b.x) / 2.0, y - 1.0, (a.y + b.y) / 2.0)
		_tri(q[0], q[1], q[2], color, below)
		_tri(q[0], q[2], q[3], color, below)
	for v in points:
		var center := Vector3(v.x, y, v.y)
		var ring := _ring(center, _road_half, 8, 0.0)
		for k in 8:
			_tri(center, ring[k], ring[(k + 1) % 8], color, center - Vector3(0, 1, 0))


func _road_distance(p: Vector2) -> float:
	var best := INF
	for points: Array[Vector2] in _roads:
		best = minf(best, distance_to_polyline(p, points) - _road_half)
	for line: Array in _river_lines:
		best = minf(best, distance_to_polyline(p, line[0]) - float(line[1]) - float(line[2]))
	return best


# --- Nehir (params.river; yalnızca görsel) ---

## Orta çizginin her noktasında sola dik birim vektör (köşelerde iki komşunun ortalaması: şerit kopmaz).
func _river_normals() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var n := _river.size()
	for i in n:
		var a := _river[maxi(i - 1, 0)]
		var b := _river[mini(i + 1, n - 1)]
		result.append((b - a).normalized().orthogonal())
	return result


## Toprak kıyılar: suyun iki yanında kıyı payı genişliğinde şerit (köşe renkli ana mesh).
func _river_banks(ground_y: float) -> void:
	var color: Color = _colors.get("river_bank", Color("#8E7B57"))
	var normals := _river_normals()
	var y := ground_y + 0.015
	var w := _river_half + _river_bank
	for i in _river.size() - 1:
		var a := _river[i]
		var b := _river[i + 1]
		var la := a + normals[i] * w
		var ra := a - normals[i] * w
		var lb := b + normals[i + 1] * w
		var rb := b - normals[i + 1] * w
		var below := Vector3((a.x + b.x) / 2.0, y - 1.0, (a.y + b.y) / 2.0)
		_tri(Vector3(la.x, y, la.y), Vector3(lb.x, y, lb.y), Vector3(rb.x, y, rb.y), color, below)
		_tri(Vector3(la.x, y, la.y), Vector3(rb.x, y, rb.y), Vector3(ra.x, y, ra.y), color, below)


## Su: ayrı mesh (UV.x akış boyunca metre, UV.y enine metre), akan su gölgelendiricisi (Ambience.water_material).
## İsteğe bağlı: `along_start` (ilk noktada UV.x) ya da `along_end` (son noktada): başka bir suyla (haritanın nehir
## kareleri) deseni aynı yerden sürsün diye; `lift` su ve kıyının zeminden yüksekliği.
func _river_water(river: Dictionary, ground_y: float) -> void:
	var normals := _river_normals()
	var y := ground_y + float(river.get("lift", 0.035))
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var length := 0.0
	var along: Array[float] = [0.0]
	for i in range(1, _river.size()):
		length += _river[i].distance_to(_river[i - 1])
		along.append(length)
	var offset := float(river.get("along_start", 0.0))
	if river.has("along_end"):
		offset = float(river["along_end"]) - length
	for i in along.size():
		along[i] += offset
	for i in _river.size() - 1:
		var quad: Array[Vector2] = [_river[i] + normals[i] * _river_half, _river[i + 1] + normals[i + 1] * _river_half,
				_river[i + 1] - normals[i + 1] * _river_half, _river[i] - normals[i] * _river_half]
		var quad_uv: Array[Vector2] = [Vector2(along[i], _river_half), Vector2(along[i + 1], _river_half),
				Vector2(along[i + 1], -_river_half), Vector2(along[i], -_river_half)]
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			var order: Array = tri
			var p0: Vector2 = quad[order[0]]
			# Godot'da ön yüz saat yönünde: (x, z) düzleminde çapraz çarpım pozitifse yukarı bakar.
			if (quad[order[1]] - p0).cross(quad[order[2]] - p0) < 0.0:
				order = [order[0], order[2], order[1]]
			for k: int in order:
				verts.append(Vector3(quad[k].x, y, quad[k].y))
				uvs.append(quad_uv[k])
	var normals_up := PackedVector3Array()
	normals_up.resize(verts.size())
	normals_up.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals_up
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := Ambience.water_material(Color.from_string(str(river.get("color", "#4F8FB8")), Color("#4F8FB8")))
	material.set_shader_parameter("uv_flow", true)
	material.set_shader_parameter("flow_speed", float(river.get("flow_speed", 3.0)))
	var water := MeshInstance3D.new()
	water.name = "River"
	water.mesh = mesh
	water.material_override = material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


## Yolların nehri kestiği yerlerde taş köprü: yol yönünde tabliye, iki yanda korkuluk, ayaklar (river.bridge).
func _bridges(river: Dictionary, ground_y: float) -> void:
	var rules: Dictionary = river.get("bridge", {})
	var stone: Color = _colors.get("bridge", Color("#B7A88C"))
	var dark: Color = _colors.get("bridge_dark", Color("#8F826A"))
	var span := (_river_half + _river_bank) * 2.0 + float(rules.get("overhang", 1.6))
	var width := _road_half * 2.0 + float(rules.get("extra_width", 0.6))
	var height := float(rules.get("height", 0.45))
	for points: Array[Vector2] in _roads:
		for k in points.size() - 1:
			for i in _river.size() - 1:
				var hit: Variant = Geometry2D.segment_intersects_segment(points[k], points[k + 1], _river[i], _river[i + 1])
				if hit == null:
					continue
				var at: Vector2 = hit
				var dir := (points[k + 1] - points[k]).normalized()
				var angle := atan2(-dir.y, dir.x)
				var side := dir.orthogonal() * (width / 2.0 - 0.08)
				var base := Vector3(at.x, ground_y, at.y)
				# Ayaklar (suyun ortasının iki yanında), tabliye, korkuluklar.
				for s: float in [-0.5, 0.5]:
					var pier := at + dir * s * _river_half
					_box(Vector3(pier.x, ground_y, pier.y), Vector3(0.5, height, width * 0.8), angle, dark)
				_box(base + Vector3(0, height, 0), Vector3(span, 0.18, width), angle, stone)
				for sgn: float in [-1.0, 1.0]:
					var rail := at + side * sgn
					_box(Vector3(rail.x, ground_y + height + 0.18, rail.y), Vector3(span, 0.28, 0.16), angle, dark)
				# Rampalar: tabliyenin uçlarından yola inen alçak kutular.
				for sgn: float in [-1.0, 1.0]:
					var ramp := at + dir * sgn * (span / 2.0 + 0.4)
					_box(Vector3(ramp.x, ground_y, ramp.y), Vector3(0.9, height * 0.6, width), angle, stone.darkened(0.05))


## Açık halka (params.open_ring: inner..outer m, kenarlarda fade m yumuşar): ağaç yoğunluğu density katına iner
## (tarım kuşağı ağaçlarla kapanmasın).
## Araziler'de tür dilimlerinin arkası (params.sectors: [{angle, half (derece), kind}]; FieldsView): noktanın düştüğü
## dilimin türü ("" = dilim dışı, olağan orman).
func _sector_kind(p: Vector2) -> String:
	var sectors: Array = _params.get("sectors", [])
	if sectors.is_empty():
		return ""
	var a := rad_to_deg(atan2(p.y, p.x))
	for s: Dictionary in sectors:
		if absf(rad_to_deg(angle_difference(deg_to_rad(a), deg_to_rad(float(s["angle"]))))) <= float(s["half"]):
			return str(s["kind"])
	return ""


## Dilime göre yerleştirme (params.sector_rules[kind]); true dönerse nokta işlendi:
##   forest: sık orman (yoğunluk alt sınırı yüksek, çoğu iğne yapraklı).
##   mountain: yakında iri kayalar ve seyrek çam; uzak katmanda (simple_trees) karlı tepeli dağlar.
##   plain: ağaçsız düz ova (ot öbekleri, çiçek, ara sıra çalı).
##   clay: kızıl toprak lekeleri, kızıl kayalar, seyrek çalı.
func _sector_place(kind: String, at: Vector3, i: int, near: float) -> bool:
	var rules: Dictionary = (_params.get("sector_rules", {}) as Dictionary).get(kind, {})
	var far := bool(_params.get("simple_trees", false))
	var roll := _rand(i, 40)
	match kind:
		"forest":
			if roll < float(rules.get("density", 0.85)):
				var scale := lerpf(float(_params.get("tree_scale_min", 0.8)), float(_params.get("tree_scale_max", 1.5)),
						_rand(i, 5))
				if _rand(i, 41) < float(rules.get("pine_share", 0.7)):
					_pine(at, scale, _rand(i, 6) * TAU, _shade("pine", "pine_dark", _rand(i, 8)))
				else:
					_deciduous(at, scale, _rand(i, 6) * TAU, _shade("leaf", "leaf_light", _rand(i, 8)))
			return true
		"mountain":
			var rock: Color = Color.from_string(str(rules.get("rock_color", "#8E8A82")), Color.GRAY)
			if far:
				if roll < float(rules.get("peak_chance", 0.3)) and near > float(rules.get("peak_clearance", 4.0)):
					var r := lerpf(float(rules.get("peak_min", 2.5)), float(rules.get("peak_max", 6.0)), _rand(i, 42))
					var h := r * lerpf(1.1, 1.7, _rand(i, 43))
					var turn := _rand(i, 44) * TAU
					_cone(at, r, h, 6, rock.darkened(0.12 * _rand(i, 45)), turn)
					var snow := Color.from_string(str(rules.get("snow_color", "#F2F0EA")), Color.WHITE)
					_cone(at + Vector3(0, h * 0.62, 0), r * 0.38 * 1.02, h * 0.38 * 1.02, 6, snow, turn)
				elif roll < 0.6:
					_pine(at, lerpf(0.8, 1.3, _rand(i, 5)), _rand(i, 6) * TAU, _shade("pine", "pine_dark", _rand(i, 8)))
				return true
			if roll < float(rules.get("rock_chance", 0.45)):
				var r := lerpf(float(rules.get("rock_min", 0.4)), float(rules.get("rock_max", 1.3)), _rand(i, 42))
				_frustum(at, r, r * 0.7, r * 0.5, 5, rock.darkened(0.15 * _rand(i, 45)), _rand(i, 44) * TAU)
			elif roll < 0.7:
				_pine(at, lerpf(0.7, 1.2, _rand(i, 5)), _rand(i, 6) * TAU, _shade("pine", "pine_dark", _rand(i, 8)))
			return true
		"plain":
			if roll < float(rules.get("bush_chance", 0.04)):
				_bush(at, 0.25 + 0.15 * _rand(i, 7), _shade("bush", "leaf", _rand(i, 8)))
			else:
				_meadow(at, i)
			return true
		"clay":
			var earth := Color.from_string(str(rules.get("earth_color", "#B5704B")), Color.SIENNA)
			if roll < float(rules.get("patch_chance", 0.35)):
				_frustum(at, lerpf(0.5, 1.1, _rand(i, 42)), lerpf(0.45, 1.0, _rand(i, 42)), 0.04, 6,
						earth.darkened(0.12 * _rand(i, 45)), _rand(i, 44) * TAU)
			elif roll < float(rules.get("patch_chance", 0.35)) + float(rules.get("rock_chance", 0.12)):
				var r := 0.25 + 0.4 * _rand(i, 43)
				_frustum(at, r, r * 0.55, r * 0.45, 5, earth.darkened(0.25), _rand(i, 44) * TAU)
			elif roll < 0.62:
				_bush(at, 0.22 + 0.15 * _rand(i, 7), _shade("bush", "leaf", _rand(i, 8)))
			return true
	return false


func _ring_factor(p: Vector2) -> float:
	var ring: Dictionary = _params.get("open_ring", {})
	if ring.is_empty():
		return 1.0
	var r := p.length()
	var fade := maxf(0.1, float(ring.get("fade", 6.0)))
	var inside := minf(clampf((r - float(ring.get("inner", 0.0))) / fade, 0.0, 1.0),
			clampf((float(ring.get("outer", 0.0)) - r) / fade, 0.0, 1.0))
	return lerpf(1.0, float(ring.get("density", 0.3)), inside)


## Tarım kuşağı: merkezden inner..outer uzaklıkta, tohumlu, birbirine ve yollara/dolu alanlara değmeyen tarlalar;
## uzun kenarı merkeze dik (halkaya teğet) ya da rastgele açılı.
func _farm_belt(rules: Dictionary, ground: PackedVector2Array, occupied: Callable) -> void:
	if rules.is_empty():
		return
	var inner := float(rules.get("inner", 20.0))
	var outer := float(rules.get("outer", 40.0))
	var smin: Array = rules.get("size_min", [4.0, 2.5])
	var smax: Array = rules.get("size_max", [7.0, 4.0])
	var clearance := float(rules.get("clearance", 1.0))
	var placed := 0
	for attempt in int(rules.get("attempts", 400)):
		if placed >= int(rules.get("count", 20)):
			break
		var a := _rand(attempt, 201) * TAU
		var r := lerpf(inner, outer, sqrt(_rand(attempt, 202)))
		var center := Vector2(cos(a), sin(a)) * r
		var size := Vector2(lerpf(float(smin[0]), float(smax[0]), _rand(attempt, 203)),
				lerpf(float(smin[1]), float(smax[1]), _rand(attempt, 204)))
		var diag := size.length() / 2.0
		if not Geometry2D.is_point_in_polygon(center, ground) or distance_to_edge(center, ground) < diag:
			continue
		if float(occupied.call(center)) < diag + clearance or _road_distance(center) < diag + clearance:
			continue
		if _farm_distance(center) < diag + clearance:
			continue
		var tangent := Vector2(-sin(a), cos(a))
		var angle := atan2(-tangent.y, tangent.x) + (_rand(attempt, 205) - 0.5) * float(rules.get("angle_jitter", 0.6))
		_farms.append({"center": center, "size": size, "angle": angle})
		placed += 1


## Tarla dikdörtgenlerine uzaklık (içindeyse ≤ 0); tarla yoksa INF.
func _farm_distance(p: Vector2) -> float:
	var best := INF
	for farm in _farms:
		var local := (p - (farm["center"] as Vector2)).rotated(float(farm["angle"]))
		var half: Vector2 = (farm["size"] as Vector2) / 2.0
		var q := local.abs() - half
		best = minf(best, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0))
	return best


## Noktaya bir süs koyar: türü paylara göre (kaya, çalı, iğne yapraklı, yaprak döken). `near`: dolu alana uzaklık (m).
func _place(at: Vector3, i: int, near: float) -> void:
	var roll := _rand(i, 4)
	var rock := float(_params.get("rock_share", 0.05))
	var bush := float(_params.get("bush_share", 0.12))
	var pine := float(_params.get("pine_share", 0.55))
	var cypress := float(_params.get("cypress_share", 0.0))
	var scale := lerpf(float(_params.get("tree_scale_min", 0.8)), float(_params.get("tree_scale_max", 1.5)), _rand(i, 5))
	var turn := _rand(i, 6) * TAU
	if roll < rock:
		_rock(at, 0.25 + 0.35 * _rand(i, 7), turn)
	elif _nature != null:
		var is_bush := roll < rock + bush
		var pines := bush + rock + cypress + (1.0 - rock - bush) * pine
		var kind := "bush_a" if is_bush else ("conifer_" if roll < pines else "broadleaf_") + ("a" if _rand(i, 9) < 0.5 else "b")
		var heights: Array = _params["nature"]["bush_height" if is_bush else "tree_height"]
		var height := lerpf(float(heights[0]), float(heights[1]), _rand(i, 5))
		var limit: Array = _params.get("tree_near_height", [])
		if not limit.is_empty():   # surun ve yolun dibindeki ağaç arkasını örtmesin
			height = minf(height, float(limit[0]) + near * float(limit[1]))
		_nature.add(kind, at, height, turn, 0.8 + 0.4 * _rand(i, 8))
	elif roll < rock + bush:
		_bush(at, 0.25 + 0.2 * _rand(i, 7), _shade("bush", "leaf", _rand(i, 8)))
	elif roll < rock + bush + cypress:
		_cypress(at, scale, turn, _shade("cypress", "cypress_dark", _rand(i, 8)))
	elif roll < rock + bush + (1.0 - rock - bush) * pine:
		_pine(at, scale, turn, _shade("pine", "pine_dark", _rand(i, 8)))
	else:
		_deciduous(at, scale, turn, _shade("leaf", "leaf_light", _rand(i, 8)))


## Çayır süsü (isteğe bağlı): ot öbeği veya çiçek; ızgara noktasından biraz kaydırılmış.
func _meadow(at: Vector3, i: int) -> void:
	var roll := _rand(i, 20)
	var tuft := float(_params.get("tuft_share", 0.3))
	var flower := float(_params.get("flower_share", 0.1))
	if roll >= tuft + flower:
		return
	var p := at + Vector3((_rand(i, 21) - 0.5) * 0.6, 0, (_rand(i, 22) - 0.5) * 0.6)
	if roll < tuft:
		var grass := _shade("grass", "grass_light", _rand(i, 23))
		for k in 3:
			var a := _rand(i, 24 + k) * TAU
			var blade := p + Vector3(cos(a), 0, sin(a)) * 0.07
			_cone(blade, 0.035, 0.18 + 0.1 * _rand(i, 27 + k), 3, grass, a)
	else:
		var palette: Array = _params.get("flower_colors", ["#E8D25A"])
		var color := Color.from_string(str(palette[floori(_rand(i, 30) * palette.size()) % palette.size()]), Color.YELLOW)
		var stem := _shade("grass", "grass_light", 0.5)
		for k in 2:
			var bloom := p + Vector3((_rand(i, 31 + k) - 0.5) * 0.25, 0, (_rand(i, 33 + k) - 0.5) * 0.25)
			_cylinder(bloom, 0.012, 0.14, 3, stem, 0.0)
			_ball(bloom + Vector3(0, 0.16, 0), Vector3(0.045, 0.035, 0.045), color, 0.0)


func _shade(a: String, b: String, t: float) -> Color:
	return (_colors.get(a, Color.DARK_GREEN) as Color).lerp(_colors.get(b, Color.DARK_GREEN), t)


# --- Parçalar (dizinsiz üçgenler: yüzler düz gölgelenir) ---

## İğne yapraklı: gövde + üç kat koni (sade: gövdesiz iki koni).
func _pine(at: Vector3, s: float, turn: float, leaf: Color) -> void:
	if bool(_params.get("simple_trees", false)):
		_cone(at, 0.5 * s, 0.95 * s, 5, leaf, turn)
		_cone(at + Vector3(0, 0.6 * s, 0), 0.34 * s, 0.75 * s, 5, leaf.lightened(0.08), turn + 0.6)
		return
	var trunk: Color = _colors.get("trunk", Color.SADDLE_BROWN)
	_cylinder(at, 0.07 * s, 0.4 * s, 5, trunk, turn)
	_cone(at + Vector3(0, 0.3 * s, 0), 0.5 * s, 0.75 * s, 6, leaf, turn)
	_cone(at + Vector3(0, 0.65 * s, 0), 0.38 * s, 0.6 * s, 6, leaf.lightened(0.05), turn + 0.5)
	_cone(at + Vector3(0, 0.95 * s, 0), 0.25 * s, 0.5 * s, 6, leaf.lightened(0.1), turn)


## Yaprak döken: gövde + yuvarlak taç (sade: gövdesiz taç).
func _deciduous(at: Vector3, s: float, turn: float, leaf: Color) -> void:
	if bool(_params.get("simple_trees", false)):
		_ball(at + Vector3(0, 0.55 * s, 0), Vector3(0.52, 0.5, 0.52) * s, leaf, turn)
		return
	var trunk: Color = _colors.get("trunk", Color.SADDLE_BROWN)
	_cylinder(at, 0.08 * s, 0.55 * s, 5, trunk, turn)
	_ball(at + Vector3(0, 0.85 * s, 0), Vector3(0.48, 0.42, 0.48) * s, leaf, turn)


## Servi (params.cypress_share; köyün içi): ince gövde, uzun sivri taç.
func _cypress(at: Vector3, s: float, turn: float, leaf: Color) -> void:
	var trunk: Color = _colors.get("trunk", Color.SADDLE_BROWN)
	_cylinder(at, 0.05 * s, 0.25 * s, 5, trunk, turn)
	_ball(at + Vector3(0, 0.95 * s, 0), Vector3(0.24, 0.8, 0.24) * s, leaf, turn)
	_cone(at + Vector3(0, 1.5 * s, 0), 0.14 * s, 0.55 * s, 6, leaf.lightened(0.06), turn)


func _bush(at: Vector3, r: float, leaf: Color) -> void:
	_ball(at + Vector3(0, r * 0.5, 0), Vector3(r, r * 0.7, r), leaf, 0.0)


func _rock(at: Vector3, r: float, turn: float) -> void:
	var color: Color = _colors.get("rock", Color.GRAY)
	_frustum(at, r, r * 0.55, r * 0.45, 5, color, turn)


## Üçgen; `inside` parçanın içinde bir nokta: yüz ondan dışa bakar (Godot'da ön yüz saat yönünde), normal düz.
func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color, inside: Vector3) -> void:
	var cross := (b - a).cross(c - a)
	if cross.dot((a + b + c) / 3.0 - inside) > 0.0:
		var swap := b
		b = c
		c = swap
		cross = -cross
	var normal := -cross.normalized()
	_verts.append(a)
	_verts.append(b)
	_verts.append(c)
	_normals.append(normal)
	_normals.append(normal)
	_normals.append(normal)
	_cols.append(color)
	_cols.append(color)
	_cols.append(color)


func _ring(center: Vector3, r: float, sides: int, turn: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for k in sides:
		var a := turn + TAU * k / sides
		points.append(center + Vector3(cos(a) * r, 0, sin(a) * r))
	return points


func _cone(base: Vector3, r: float, h: float, sides: int, color: Color, turn: float) -> void:
	var ring := _ring(base, r, sides, turn)
	var tip := base + Vector3(0, h, 0)
	var inside := base + Vector3(0, h * 0.3, 0)
	for k in sides:
		var a := ring[k]
		var b := ring[(k + 1) % sides]
		_tri(a, tip, b, color, inside)   # alt yüz yukarıdan hiç görünmez: çizilmez


func _cylinder(base: Vector3, r: float, h: float, sides: int, color: Color, turn: float) -> void:
	_frustum(base, r, r, h, sides, color, turn)


## Kesik koni: alt yarıçap `r0`, üst `r1`, yükseklik `h` (üst kapak dahil).
func _frustum(base: Vector3, r0: float, r1: float, h: float, sides: int, color: Color, turn: float) -> void:
	var bottom := _ring(base, r0, sides, turn)
	var top_center := base + Vector3(0, h, 0)
	var top := _ring(top_center, r1, sides, turn)
	var inside := base + Vector3(0, h * 0.5, 0)
	for k in sides:
		var n := (k + 1) % sides
		_tri(bottom[k], top[k], bottom[n], color, inside)
		_tri(bottom[n], top[k], top[n], color, inside)
		_tri(top[k], top_center, top[n], color.lightened(0.08), inside)


## Döndürülmüş kutu: `at` alt yüz merkezi, `size` (x, y, z), y ekseni etrafında `angle`.
func _box(at: Vector3, size: Vector3, angle: float, color: Color) -> void:
	var h := size / 2.0
	var basis := Basis(Vector3.UP, angle)
	var center := at + Vector3(0, h.y, 0)
	var c: Array[Vector3] = []
	for corner: Vector3 in [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(-1, -1, 1),
			Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]:
		c.append(center + basis * (corner * h))
	var top := color.lightened(0.05)
	for face: Array in [[4, 5, 6, 7, top], [0, 1, 5, 4, color], [1, 2, 6, 5, color], [2, 3, 7, 6, color],
			[3, 0, 4, 7, color]]:
		_tri(c[face[0]], c[face[1]], c[face[2]], face[4], center)
		_tri(c[face[0]], c[face[2]], c[face[3]], face[4], center)


## Alçak çokgenli küre (6 dilim × 3 kat), `radii` ile basık/uzun.
func _ball(center: Vector3, radii: Vector3, color: Color, turn: float) -> void:
	var rows := 3
	var sides := 6
	var points: Array[PackedVector3Array] = []
	for row in rows + 1:
		var phi := PI * row / rows
		var ring := PackedVector3Array()
		for k in sides:
			var a := turn + TAU * (k + 0.5 * (row % 2)) / sides
			ring.append(center + Vector3(sin(phi) * cos(a) * radii.x, cos(phi) * radii.y, sin(phi) * sin(a) * radii.z))
		points.append(ring)
	for row in rows:
		var shade := color.lightened(0.08) if row == 0 else (color if row == 1 else color.darkened(0.15))
		for k in sides:
			var n := (k + 1) % sides
			var a := points[row][k]
			var b := points[row][n]
			var c := points[row + 1][k]
			var d := points[row + 1][n]
			if row > 0:
				_tri(a, b, c, shade, center)
			if row < rows - 1:
				_tri(b, d, c, shade, center)


# --- Yardımcılar ---

func _rand(i: int, salt: int) -> float:
	return SeededRandom.hash2(i, salt, _seed)


## Görünüm bu katmanı kaldırırken: üretim sürüyorsa bir sonraki parçada kendini siler (bekleyen işlev yarıda
## kalmasın), yoksa hemen.
func dispose() -> void:
	if _building:
		_cancelled = true
		visible = false
	else:
		queue_free()


## Uzak katmanın ayarları: üst ayarların kopyası, üzerine params.far (yoksa boş sözlük: uzak katman yok).
static func far_params(params: Dictionary) -> Dictionary:
	var far: Dictionary = params.get("far", {})
	if far.is_empty():
		return {}
	var merged := params.duplicate(true)
	merged.erase("far")
	merged.erase("farms")
	merged.merge(far, true)
	return merged


## Altıgen zeminin köşeleri (CylinderMesh 6 dilim: köşeler +z'den başlar).
static func hex_polygon(r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 6:
		var a := TAU * k / 6.0
		points.append(Vector2(sin(a) * r, cos(a) * r))
	return points


## Dikdörtgen zeminin köşeleri (merkez 0, yarı boyutlar `half`).
static func rect_polygon(half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y),
			Vector2(-half.x, half.y)])


## Noktanın çokgenin kenarlarına en kısa uzaklığı.
static func distance_to_edge(p: Vector2, polygon: PackedVector2Array) -> float:
	var best := INF
	for k in polygon.size():
		var a := polygon[k]
		var b := polygon[(k + 1) % polygon.size()]
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best


## (Yardımcı) Noktanın bir parçalı yola uzaklığı.
static func distance_to_polyline(p: Vector2, points: Array[Vector2]) -> float:
	var best := INF
	for k in points.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[k], points[k + 1])))
	return best
