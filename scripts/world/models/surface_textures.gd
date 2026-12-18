class_name SurfaceTextures
extends RefCounted
## Yüzey dokuları (Görkem'in kararı, 2026-12-18; CLAUDE.md §4.69): ambientCG'nin CC0 dokuları (taş, sıva, kiremit,
## ahşap…) modellerin palet renklerine ayrıntı olarak biner (assets/shaders/surface.gdshader). Dokular
## assets/textures/surface_*.jpg (tools/doku_hazirla.py; LAYERS sırası orada da aynı). Palet anahtarı → katman:
## KEY_LAYER; anahtarı listede olmayan parça düz renk kalır.

const LAYERS: Array[String] = ["plaster", "stone", "brick", "tiles", "thatch", "siding", "planks", "marble", "paving",
		"rock", "grass", "sand", "ground"]
## Katman başına bir doku tekrarının boyu (m; modeller "küçültülmüş" ölçekte: kat ~1,4 m, kapı ~1 m) ve ayrıntının
## gücü (0..1).
const SIZE := {"plaster": 2.0, "stone": 1.1, "brick": 0.9, "tiles": 0.8, "thatch": 1.2, "siding": 1.0, "planks": 1.0,
		"marble": 1.6, "paving": 1.3, "rock": 1.8, "grass": 2.2, "sand": 2.5, "ground": 3.0}
const STRENGTH := {"plaster": 0.7, "stone": 0.9, "brick": 0.9, "tiles": 0.9, "thatch": 0.9, "siding": 0.85,
		"planks": 0.85, "marble": 0.6, "paving": 0.9, "rock": 0.9, "grass": 0.8, "sand": 0.7, "ground": 0.8}
## Palet anahtarı → katman (BuildingModel.COLORS ve medeniyet paletleri).
const KEY_LAYER := {
	"plaster": "plaster", "jp_plaster": "plaster", "wool": "", "gable": "planks",
	"stone": "stone", "stone_dark": "stone", "jp_stone": "stone", "jp_stone_dark": "stone",
	"brick": "brick", "clay": "brick", "terracotta": "brick", "roman_red": "",
	"roof": "tiles", "roof_dark": "tiles", "jp_roof": "tiles",
	"thatch": "thatch", "thatch_dark": "thatch", "hay": "thatch", "wattle": "thatch",
	"turf": "grass", "turf_dark": "grass", "grass": "grass", "moss": "grass",
	"shingle": "planks", "shingle_dark": "planks",
	"wood": "siding", "wood_dark": "siding", "wood_light": "siding", "jp_wood": "siding",
	"timber": "planks", "plank": "planks", "door": "planks",
	"marble": "marble",
	"paving": "paving",
	"rock": "rock", "rock_dark": "rock",
	"plot": "sand", "earth": "sand", "soil": "ground", "soil_dark": "ground",
	# Araziler (FieldModel.BLOCK_COLORS): yan bantlar, yollar, kayalar.
	"side_soil": "sand", "side_soil_dark": "sand", "side_rock": "rock", "side_stone": "rock", "side_grass": "grass",
	"dirt": "sand", "dirt_dark": "sand", "earth_hill": "sand", "clay_patch": "sand", "ore": "rock",
}

const SHADER := preload("res://assets/shaders/surface.gdshader")
const ALBEDO := preload("res://assets/textures/surface_albedo.jpg")
const NORMAL := preload("res://assets/textures/surface_normal.jpg")


## Palet anahtarının köşe UV'sine yazılacak değeri (0 = dokusuz, n = LAYERS'ın n−1. katmanı).
static func layer_value(key: String) -> float:
	var layer: String = KEY_LAYER.get(key, "")
	return 0.0 if layer.is_empty() else float(LAYERS.find(layer) + 1)


## Yeni malzeme (her bina kendi örneğini alır: seçim vurgusu örneğe yazılır). `fixed`: tek katmanlı parça için
## katman adı (köşe UV'si yerine).
static func material(fixed: String = "") -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("albedo_layers", ALBEDO)
	mat.set_shader_parameter("normal_layers", NORMAL)
	var sizes := PackedFloat32Array()
	var strengths := PackedFloat32Array()
	sizes.resize(16)
	strengths.resize(16)
	for i in LAYERS.size():
		sizes[i] = float(SIZE[LAYERS[i]])
		strengths[i] = float(STRENGTH[LAYERS[i]])
	mat.set_shader_parameter("layer_size", sizes)
	mat.set_shader_parameter("layer_strength", strengths)
	mat.set_shader_parameter("fixed_layer", LAYERS.find(fixed) if not fixed.is_empty() else -1)
	return mat


## Seçim vurgusu (ShaderMaterial; StandardMaterial3D'nin emission alanlarının karşılığı).
static func set_emission(mat: ShaderMaterial, on: bool, color: Color, energy: float) -> void:
	mat.set_shader_parameter("emission_color", color)
	mat.set_shader_parameter("emission_energy", energy if on else 0.0)
