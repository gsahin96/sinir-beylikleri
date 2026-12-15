class_name HeroFigure
extends Control
## Kahramanın tam boy çizimi, takılı eşyalarıyla (Görkem'in isteği, 2026-12-07; Gemini katmanları 2026-12-10).
## assets/figures/hero_<medeniyet>/: body.png (teçhizatsız taban) ve <katman>_<nadirlik>.png (yalnızca eşya, aynı
## 600 × 900 tuval); hepsi tools/kahraman_katman.py ile Gemini resimlerinden kesilir. Sıra: body → armor → weapon →
## helmet → shield; eşya yuvası boşsa o katman yok. Medeniyetin klasörü yoksa varsayılan medeniyetinki.
## Tuvalin boş kenarları kırpılarak (FIGURE_REGION, tüm katmanların ortak dolu alanı) çizilir. Binek ayrı kutuda
## (MountPicture; kahramanın arkasında duran at doğal görünmüyordu).
## Teçhizatsızken hareketli (Görkem'in isteği, 2026-12-13): klasörde idle.ogv varsa (Gemini Omni videosu, magenta
## zemin; tools/kahraman_video.py FIGURE_REGION'a hizalayıp keser) taban çizimin yerine sessiz ve döngüde oynar,
## zemin magenta_key gölgelendiricisiyle saydam olur. Eşya takılınca durağan katmanlara döner (hareket eden gövdeye
## durağan eşya oturmaz). Görünmezken durur.

const LAYER_DIR := "res://assets/figures/hero_%s/"
const STACK: Array[String] = ["body", "armor", "weapon", "helmet", "shield"]
## Yuva kimliği (hero.json › items.slots) → katman adı.
const SLOT_LAYERS := {"armor": "armor", "weapon": "weapon", "helmet": "helmet", "shield": "shield"}
## Katmanların ortak dolu alanı (600 × 900 tuvalde; iki medeniyetin tüm katmanları).
const FIGURE_REGION := Rect2(146, 8, 384, 843)
## Sütun genişliği (kahraman genişliğinin katı; kalkan ve silah taşmasın diye biraz pay).
const COLUMN_WIDTH_RATIO := 1.04
const VIDEO_NAME := "idle.ogv"
const KEY_SHADER := "res://assets/shaders/magenta_key.gdshader"
## Video ilk karesini çözene kadar taban çizim görünür kalır (boş kare görünmesin).
const VIDEO_SWAP_SEC := 0.15
## +4 ve üstü eşyanın parıltısı (Görkem, 2026-12-15): eşya katmanının hemen üstünde aynı doku, item_aura
## gölgelendiricisiyle (eşyanın çevresinde hale, üstünde süzülen ışık ve pırıltı; seviyeler ItemTile.GLOW_LEVELS).
const AURA_SHADER := "res://assets/shaders/item_aura.gdshader"
## Hale ve pırıltı çizimin küçültülmüş hâlinde de görünsün diye kalınlık (doku pikseli).
const AURA_RADIUS := 20.0
var _auras: Dictionary[String, TextureRect] = {}

var _height := 400.0
var _scale := 1.0
var _layers: Dictionary[String, TextureRect] = {}
var _key := ""
var _video: VideoStreamPlayer = null
## Oynatılacak video ("" = yok: durağan katmanlar).
var _video_path := ""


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
		if layer != "body":
			var aura := TextureRect.new()
			aura.size = r.size
			_prepare(aura)
			var material := ShaderMaterial.new()
			material.shader = load(AURA_SHADER)
			material.set_shader_parameter("radius", AURA_RADIUS)
			aura.material = material
			aura.visible = false
			add_child(aura)
			_auras[layer] = aura
	visibility_changed.connect(_update_video)


static func _prepare(r: TextureRect) -> void:
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Takılı eşyalara göre katmanları kurar (değişmediyse dokunmaz).
func refresh(db: GameDb, s: GameStateData) -> void:
	var names := {"body": "body"}
	var pluses := {}
	for slot: String in SLOT_LAYERS:
		var item_id := HeroItems.equipped(s, slot)
		var it := HeroItems.item(db, item_id)
		if not it.is_empty():
			names[SLOT_LAYERS[slot]] = "%s_%d" % [SLOT_LAYERS[slot], int(it["tier"])]
			pluses[SLOT_LAYERS[slot]] = HeroItems.plus_of(item_id)
	var dir := layer_dir(db, s.civilization)
	var key := "%s|%s|%s" % [dir, str(names), str(pluses)]
	if key == _key:
		return
	_key = key
	for layer in STACK:
		var layer_name := str(names.get(layer, ""))
		_layers[layer].texture = _region(dir + layer_name + ".png", FIGURE_REGION) if not layer_name.is_empty() else null
		_set_aura(layer, int(pluses.get(layer, 0)))
	_video_path = dir + VIDEO_NAME if names.size() == 1 and ResourceLoader.exists(dir + VIDEO_NAME) else ""
	_update_video()


## Vitrin (başlangıç menüsü): medeniyetin kahramanı tüm katmanları `tier` nadirliğinde takılı.
func show_kit(db: GameDb, civ: String, tier: int) -> void:
	var dir := layer_dir(db, civ)
	_key = "kit|%s|%d" % [dir, tier]
	for layer in STACK:
		var layer_name := "body" if layer == "body" else "%s_%d" % [layer, tier]
		_layers[layer].texture = _region(dir + layer_name + ".png", FIGURE_REGION)
		_set_aura(layer, 0)
	_video_path = ""
	_update_video()


## Teçhizatsızken video: görünürken oynar (taban çizim ilk kare gelince gizlenir), değilse durur.
func _update_video() -> void:
	var body: TextureRect = _layers.get("body")
	if _video_path.is_empty() or not is_visible_in_tree():
		if _video != null:
			_video.stop()
			_video.visible = false
		if body != null:
			body.visible = true
		return
	if _video == null:
		_video = VideoStreamPlayer.new()
		_video.expand = true
		_video.volume = 0.0
		_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_video.size = body.size
		var material := ShaderMaterial.new()
		material.shader = load(KEY_SHADER)
		_video.material = material
		if "loop" in _video:
			_video.set("loop", true)
		_video.finished.connect(func() -> void:
			if _video.visible:
				_video.play())
		add_child(_video)
		move_child(_video, body.get_index() + 1)   # eşya katmanlarının altında (eşyasızken zaten boşlar)
	var stream := load(_video_path) as VideoStream
	if _video.stream != stream:
		_video.stream = stream
	_video.visible = true
	if not _video.is_playing():
		_video.play()
		get_tree().create_timer(VIDEO_SWAP_SEC).timeout.connect(func() -> void:
			if _video != null and _video.visible and _video.is_playing():
				body.visible = false)


## Katmanın parıltısı: artı +4 ve üstüyse eşyanın dokusuyla açılır, değilse gizlenir.
func _set_aura(layer: String, plus: int) -> void:
	var aura: TextureRect = _auras.get(layer)
	if aura == null:
		return
	var level := ItemTile.glow_level(plus)
	aura.visible = not level.is_empty() and _layers[layer].texture != null
	if not aura.visible:
		aura.texture = null
		return
	aura.texture = _layers[layer].texture
	var material := aura.material as ShaderMaterial
	material.set_shader_parameter("strength", level[1])
	material.set_shader_parameter("rim", maxf(float(level[2]), 0.75))
	material.set_shader_parameter("sparkle", level[3])
	material.set_shader_parameter("speed", level[4])
	material.set_shader_parameter("glow_color", level[5])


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
