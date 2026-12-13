class_name HeroFigure
extends Control
## Kahramanın tam boy çizimi, takılı eşyalarıyla (Görkem'in isteği, 2026-12-07; Gemini katmanları 2026-12-10).
## assets/figures/hero_<medeniyet>/: body.png (teçhizatsız taban) ve <katman>_<nadirlik>.png (yalnızca eşya, aynı
## 600 × 900 tuval); hepsi tools/kahraman_katman.py ile Gemini resimlerinden kesilir. Sıra: body → armor → weapon →
## helmet → shield; eşya yuvası boşsa o katman yok. Medeniyetin klasörü yoksa varsayılan medeniyetinki.
## Tuvalin boş kenarları kırpılarak (FIGURE_REGION, tüm katmanların ortak dolu alanı) çizilir. Binek ayrı kutuda
## (MountPicture; kahramanın arkasında duran at doğal görünmüyordu).

const LAYER_DIR := "res://assets/figures/hero_%s/"
const STACK: Array[String] = ["body", "armor", "weapon", "helmet", "shield"]
## Yuva kimliği (hero.json › items.slots) → katman adı.
const SLOT_LAYERS := {"armor": "armor", "weapon": "weapon", "helmet": "helmet", "shield": "shield"}
## Katmanların ortak dolu alanı (600 × 900 tuvalde; iki medeniyetin tüm katmanları).
const FIGURE_REGION := Rect2(146, 8, 384, 843)
## Sütun genişliği (kahraman genişliğinin katı; kalkan ve silah taşmasın diye biraz pay).
const COLUMN_WIDTH_RATIO := 1.04

var _height := 400.0
var _scale := 1.0
var _layers: Dictionary[String, TextureRect] = {}
var _key := ""


## `height`: çizimin yüksekliği (piksel); genişlik bundan hesaplanır.
func setup(height: int) -> void:
	_height = height
	_scale = height / FIGURE_REGION.size.y
	var hero_width := FIGURE_REGION.size.x * _scale
	custom_minimum_size = Vector2(roundf(hero_width * COLUMN_WIDTH_RATIO), height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	for layer in STACK:
		var r := TextureRect.new()
		r.size = Vector2(hero_width, height)
		_prepare(r)
		add_child(r)
		_layers[layer] = r


static func _prepare(r: TextureRect) -> void:
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Takılı eşyalara göre katmanları kurar (değişmediyse dokunmaz).
func refresh(db: GameDb, s: GameStateData) -> void:
	var names := {"body": "body"}
	for slot: String in SLOT_LAYERS:
		var it := HeroItems.item(db, HeroItems.equipped(s, slot))
		if not it.is_empty():
			names[SLOT_LAYERS[slot]] = "%s_%d" % [SLOT_LAYERS[slot], int(it["tier"])]
	var dir := layer_dir(db, s.civilization)
	var key := "%s|%s" % [dir, str(names)]
	if key == _key:
		return
	_key = key
	for layer in STACK:
		var layer_name := str(names.get(layer, ""))
		_layers[layer].texture = _region(dir + layer_name + ".png", FIGURE_REGION) if not layer_name.is_empty() else null


## Vitrin (başlangıç menüsü): medeniyetin kahramanı tüm katmanları `tier` nadirliğinde takılı.
func show_kit(db: GameDb, civ: String, tier: int) -> void:
	var dir := layer_dir(db, civ)
	_key = "kit|%s|%d" % [dir, tier]
	for layer in STACK:
		var layer_name := "body" if layer == "body" else "%s_%d" % [layer, tier]
		_layers[layer].texture = _region(dir + layer_name + ".png", FIGURE_REGION)


## Medeniyetin katman klasörü; yoksa varsayılan medeniyetinki.
static func layer_dir(db: GameDb, civ: String) -> String:
	var dir := LAYER_DIR % civ
	return dir if ResourceLoader.exists(dir + "body.png") else LAYER_DIR % db.civilizations.default_id


## Dokunun `region` bölgesi (boş kenarlar kırpılır).
static func _region(path: String, region: Rect2) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = load(path)
	atlas.region = region
	return atlas
