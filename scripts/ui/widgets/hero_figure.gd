class_name HeroFigure
extends Control
## Kahramanın tam boy çizimi, takılı eşyalarıyla (Görkem'in isteği, 2026-12-07; Gemini katmanları 2026-12-10).
## assets/figures/hero_<medeniyet>/: body.png (teçhizatsız taban) ve <katman>_<nadirlik>.png (yalnızca eşya, aynı
## 600 × 900 tuval); hepsi tools/kahraman_katman.py ile Gemini resimlerinden kesilir. Sıra: body → armor → weapon →
## helmet → shield; eşya yuvası boşsa o katman yok. Medeniyetin klasörü yoksa varsayılan medeniyetinki.
## Tuvalin boş kenarları kırpılarak (FIGURE_REGION, tüm katmanların ortak dolu alanı) çizilir. Binek ayrı kutuda
## (MountPicture; kahramanın arkasında duran at doğal görünmüyordu).
## "Canlı resim" (2026-12-13, HeroMotion; visuals.json › hero_motion.figure): katmanlar bir taşıyıcıda (_rig) durur;
## taşıyıcı nefeste ayaklardan hafifçe küçülür (hep birlikte), silah ve kalkan katmanları onları tutan elin çevresinde
## birkaç derece salınır, tüy/pelerin bölgeleri gölgelendiriciyle dalgalanır. Ortam efektleri kapalıysa durur.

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
var _rig := Control.new()
## Hareket ayarları (HeroMotion.params › figure); boşsa hareket yok.
var _motion: Dictionary = {}
var _motion_on := false


## `height`: çizimin yüksekliği (piksel); genişlik bundan hesaplanır.
func setup(height: int) -> void:
	_height = height
	_scale = height / FIGURE_REGION.size.y
	var hero_width := FIGURE_REGION.size.x * _scale
	custom_minimum_size = Vector2(roundf(hero_width * COLUMN_WIDTH_RATIO), height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rig.size = Vector2(hero_width, height)
	_rig.pivot_offset = Vector2(hero_width / 2.0, height)
	add_child(_rig)
	for layer in STACK:
		var r := TextureRect.new()
		r.size = Vector2(hero_width, height)
		_prepare(r)
		_rig.add_child(r)
		_layers[layer] = r
	set_process(false)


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
	_setup_motion(db, _folder_civ(db, s.civilization))


## Vitrin (başlangıç menüsü): medeniyetin kahramanı tüm katmanları `tier` nadirliğinde takılı.
func show_kit(db: GameDb, civ: String, tier: int) -> void:
	var dir := layer_dir(db, civ)
	_key = "kit|%s|%d" % [dir, tier]
	for layer in STACK:
		var layer_name := "body" if layer == "body" else "%s_%d" % [layer, tier]
		_layers[layer].texture = _region(dir + layer_name + ".png", FIGURE_REGION)
	_setup_motion(db, _folder_civ(db, civ))


## Katmanları çizilen medeniyet (klasörü yoksa varsayılan; dönme noktaları ve dalgalar o çizime göre).
static func _folder_civ(db: GameDb, civ: String) -> String:
	return civ if ResourceLoader.exists(LAYER_DIR % civ + "body.png") else db.civilizations.default_id


## Hareketi medeniyetin çizimine göre kurar: dönme noktaları, dalga malzemeleri (eşya değişince de çağrılır;
## dönme noktası eldedir, eşyanın nadirliğine bağlı değil).
func _setup_motion(db: GameDb, civ: String) -> void:
	_motion = HeroMotion.params(db, "figure", civ)
	var own: Dictionary = _motion["civ"]
	for layer: String in ["weapon", "shield"]:
		var pivot: Array = own.get(layer + "_pivot", [])
		var r := _layers[layer]
		r.rotation = 0.0
		if pivot.size() == 2:
			r.pivot_offset = (Vector2(pivot[0], pivot[1]) - FIGURE_REGION.position) * _scale
	for layer in STACK:
		_layers[layer].material = HeroMotion.layer_material(db, civ, layer)
	_rig.scale = Vector2.ONE
	_motion_on = false
	set_process(not own.is_empty())


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var on := HeroMotion.enabled()
	if on != _motion_on:
		_motion_on = on
		for layer in STACK:
			var material := _layers[layer].material as ShaderMaterial
			if material != null:
				material.set_shader_parameter("enabled", on)
		if not on:
			_rig.scale = Vector2.ONE
			_layers["weapon"].rotation = 0.0
			_layers["shield"].rotation = 0.0
	if not on:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var breath := 0.5 - 0.5 * cos(t * TAU / float(_motion.get("breath_period", 4.0)))
	_rig.scale = Vector2(1.0, 1.0 - float(_motion.get("breath_amount", 0.0)) * breath)
	_layers["weapon"].rotation = deg_to_rad(float(_motion.get("weapon_angle", 0.0))) \
			* sin(t * TAU / float(_motion.get("weapon_period", 5.0)))
	_layers["shield"].rotation = deg_to_rad(float(_motion.get("shield_angle", 0.0))) \
			* sin(t * TAU / float(_motion.get("shield_period", 6.0)) + 1.3)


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
