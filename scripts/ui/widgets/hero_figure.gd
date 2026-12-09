class_name HeroFigure
extends Control
## Kahramanın tam boy çizimi, takılı eşyalarıyla (Görkem'in isteği, 2026-12-07; Gemini katmanları 2026-12-10).
## assets/figures/hero_<medeniyet>/: body.png (teçhizatsız taban) ve <katman>_<nadirlik>.png (yalnızca eşya, aynı
## 600 × 900 tuval); hepsi tools/kahraman_katman.py ile Gemini resimlerinden kesilir. Sıra: body → armor → weapon →
## helmet → shield; eşya yuvası boşsa o katman yok. Medeniyetin klasörü yoksa varsayılan medeniyetinki.
## Tuvalin boş kenarları kırpılarak (FIGURE_REGION, tüm katmanların ortak dolu alanı) çizilir. Binek takılıysa
## (assets/figures/hero_mounts/mount_<n>.png) kahramanın arkasında, biraz daha küçük (geride) ve başı sağdan
## görünecek şekilde durur; sütun genişliği binekten bağımsızdır (sayfa genişliği değişmez).

const LAYER_DIR := "res://assets/figures/hero_%s/"
const MOUNT_PATH := "res://assets/figures/hero_mounts/mount_%d.png"
const STACK: Array[String] = ["body", "armor", "weapon", "helmet", "shield"]
## Yuva kimliği (hero.json › items.slots) → katman adı.
const SLOT_LAYERS := {"armor": "armor", "weapon": "weapon", "helmet": "helmet", "shield": "shield"}
## Katmanların ortak dolu alanı (600 × 900 tuvalde; iki medeniyetin tüm katmanları) ve ayak çizgisi.
const FIGURE_REGION := Rect2(146, 8, 384, 843)
const FOOT_Y := 843.0
## Binek tuvalinde (1000 × 900) dolu alan ve ayak çizgisi.
const MOUNT_REGION := Rect2(60, 135, 880, 716)
const MOUNT_FOOT_Y := 843.0
## Bineğin kahramana göre ölçeği (geride durur), ayak çizgisinin yüksekliğe oranla yukarıda kalışı ve sütun genişliği
## (kahraman genişliğinin katı; başı sağdan görünür).
const MOUNT_SCALE := 0.56
const MOUNT_LIFT := 0.035
const COLUMN_WIDTH_RATIO := 1.32

var _height := 400.0
var _scale := 1.0
var _layers: Dictionary[String, TextureRect] = {}
var _horse := TextureRect.new()
var _key := ""


## `height`: çizimin yüksekliği (piksel); genişlik bundan hesaplanır.
func setup(height: int) -> void:
	_height = height
	_scale = height / FIGURE_REGION.size.y
	var hero_width := FIGURE_REGION.size.x * _scale
	custom_minimum_size = Vector2(roundf(hero_width * COLUMN_WIDTH_RATIO), height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	# Binek önce (arkada), sonra kahramanın katmanları.
	var mount_scale := _scale * MOUNT_SCALE
	_horse.size = MOUNT_REGION.size * mount_scale
	_horse.position = Vector2(custom_minimum_size.x - _horse.size.x,
			(FOOT_Y - FIGURE_REGION.position.y) * _scale - (MOUNT_FOOT_Y - MOUNT_REGION.position.y) * mount_scale
			- MOUNT_LIFT * height)
	_prepare(_horse)
	add_child(_horse)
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
	var mount := HeroItems.item(db, HeroItems.equipped(s, "mount"))
	var mount_tier := int(mount["tier"]) if not mount.is_empty() else -1
	var dir := layer_dir(db, s.civilization)
	var key := "%s|%s|%d" % [dir, str(names), mount_tier]
	if key == _key:
		return
	_key = key
	for layer in STACK:
		var layer_name := str(names.get(layer, ""))
		_layers[layer].texture = _region(dir + layer_name + ".png", FIGURE_REGION) if not layer_name.is_empty() else null
	_horse.visible = mount_tier >= 0
	_horse.texture = _region(MOUNT_PATH % mount_tier, MOUNT_REGION) if mount_tier >= 0 else null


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
