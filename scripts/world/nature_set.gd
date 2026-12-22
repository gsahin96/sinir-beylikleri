class_name NatureSet
extends RefCounted
## Dokulu ağaç ve çalılar (gorseller.md §4.72; assets/nature, lisans KAYNAK.md): Scenery noktaları toplar, bitince tür ve
## `chunk` metrelik parça başına bir MultiMesh kurulur (kamera görmediği parçayı çizmez).

const SCENE := "res://assets/nature/nature.glb"
const ATLAS := "res://assets/nature/tree_atlas.png"
const SHADER := "res://assets/shaders/nature_leaf.gdshader"
const GROUND_SHADER := "res://assets/shaders/nature_ground.gdshader"
## Mevsimle renk değiştiren türler.
const DECIDUOUS: Array[String] = ["broadleaf_a", "broadleaf_b", "bush_a"]

static var _meshes: Dictionary[String, Mesh] = {}

## Tür → parça (Vector2i) → [Transform3D, parlaklık] listesi.
var _placed: Dictionary[String, Array] = {}


## `kind` nature.glb'deki mesh adı; `height` metre; `turn` radyan; `shade` parlaklık çeşitliliği (1 = olduğu gibi).
func add(kind: String, at: Vector3, height: float, turn: float, shade: float) -> void:
	if not _placed.has(kind):
		_placed[kind] = []
	_placed[kind].append([Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * height), at), shade])


static func chunk_key(at: Vector3, chunk: float) -> Vector2i:
	return Vector2i(floori(at.x / chunk), floori(at.z / chunk))


## Toplanan ağaçları `parent` altına kurar; düğüm sayısını döndürür.
func build_nodes(parent: Node3D, chunk: float, shadows: bool) -> int:
	var count := 0
	for kind in _placed:
		var material := _material(kind)
		var chunks: Dictionary[Vector2i, Array] = {}
		for entry: Array in _placed[kind]:
			var key := chunk_key((entry[0] as Transform3D).origin, chunk)
			if not chunks.has(key):
				chunks[key] = []
			chunks[key].append(entry)
		for key in chunks:
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.use_custom_data = true
			multimesh.mesh = _mesh(kind)
			multimesh.instance_count = chunks[key].size()
			for i in chunks[key].size():
				multimesh.set_instance_transform(i, chunks[key][i][0])
				multimesh.set_instance_custom_data(i, Color(chunks[key][i][1], 0.0, 0.0))
			var node := MultiMeshInstance3D.new()
			node.name = "%s_%d_%d" % [kind, key.x, key.y]
			node.multimesh = multimesh
			node.material_override = material
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows \
					else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)
			count += 1
	return count


## Zemin malzemesi: çim, toprak lekeleri ve `scenery.roads` (görünüm çevresinin ayarları; zeminin yarı kenarı `half_size`).
static func ground_material(scenery: Dictionary, half_size: float) -> ShaderMaterial:
	var nature: Dictionary = scenery["nature"]
	var roads: Array = []
	for src: Array in scenery.get("roads", []):
		roads.append(src.map(func(xy: Array) -> Vector2: return Vector2(float(xy[0]), float(xy[1]))))
	var mask := GroundMask.build(roads, float(scenery["road_width"]) / 2.0, float(nature["road_feather"]), half_size,
			int(nature["mask_pixels"]))
	var material := ShaderMaterial.new()
	material.shader = load(GROUND_SHADER)
	material.set_shader_parameter("albedo_layers", SurfaceTextures.ALBEDO)
	material.set_shader_parameter("road_mask", ImageTexture.create_from_image(mask))
	material.set_shader_parameter("half_size", half_size)
	for pair: Array in [["grass_layer", "grass"], ["soil_layer", "ground"], ["road_layer", "sand"]]:
		material.set_shader_parameter(pair[0], SurfaceTextures.LAYERS.find(pair[1]))
	return material


static func _mesh(kind: String) -> Mesh:
	if _meshes.is_empty():
		var root := (load(SCENE) as PackedScene).instantiate()
		for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			_meshes[str(node.name)] = node.mesh
		root.free()
	return _meshes[kind]


static func _material(kind: String) -> ShaderMaterial:
	var sway: Dictionary = Ambience.param("sway")
	var material := ShaderMaterial.new()
	material.shader = load(SHADER)
	material.set_shader_parameter("atlas", load(ATLAS))
	material.set_shader_parameter("deciduous", 1.0 if kind in DECIDUOUS else 0.0)
	material.set_shader_parameter("amplitude", float(sway["amplitude"]))
	material.set_shader_parameter("frequency", float(sway["frequency"]))
	material.set_shader_parameter("sway_height", float(sway["height"]))
	return material
