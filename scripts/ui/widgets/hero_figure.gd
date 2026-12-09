class_name HeroFigure
extends HBoxContainer
## Kahramanın tam boy çizimi, takılı eşyalarıyla (Görkem'in isteği, 2026-12-07; Gemini katmanları 2026-12-10).
## assets/figures/hero_<medeniyet>/: body.png (teçhizatsız taban) ve <katman>_<nadirlik>.png (yalnızca eşya, aynı
## tuval); hepsi tools/kahraman_katman.py ile Gemini resimlerinden kesilir. Sıra: body → armor → weapon → helmet →
## shield; eşya yuvası boşsa o katman yok. Binek takılıysa yanında atı (assets/figures/hero_mounts/mount_<n>.png,
## ayak çizgisi kahramanınkiyle aynı). Medeniyetin klasörü yoksa varsayılan medeniyetinki.

const LAYER_DIR := "res://assets/figures/hero_%s/"
const MOUNT_PATH := "res://assets/figures/hero_mounts/mount_%d.png"
const STACK: Array[String] = ["body", "armor", "weapon", "helmet", "shield"]
## Yuva kimliği (hero.json › items.slots) → katman adı.
const SLOT_LAYERS := {"armor": "armor", "weapon": "weapon", "helmet": "helmet", "shield": "shield"}
## Tuval oranları: kahraman 600 × 900, binek 1000 × 900.
const FIGURE_ASPECT := 1.5
const MOUNT_WIDTH_RATIO := 1000.0 / 600.0

var _width := 160
var _stack := Control.new()
var _layers: Dictionary[String, TextureRect] = {}
var _horse := TextureRect.new()
var _key := ""


func setup(width: int) -> void:
	_width = width
	add_theme_constant_override("separation", 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.custom_minimum_size = Vector2(width, width * FIGURE_ASPECT)
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stack)
	for layer in STACK:
		var r := TextureRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stack.add_child(r)
		_layers[layer] = r
	_horse.custom_minimum_size = Vector2(width * MOUNT_WIDTH_RATIO, width * FIGURE_ASPECT)
	_horse.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_horse.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_horse.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_horse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_horse)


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
		_layers[layer].texture = _load(dir + layer_name + ".png") if not layer_name.is_empty() else null
	_horse.visible = mount_tier >= 0
	_horse.texture = _load(MOUNT_PATH % mount_tier) if mount_tier >= 0 else null


## Medeniyetin katman klasörü; yoksa varsayılan medeniyetinki.
static func layer_dir(db: GameDb, civ: String) -> String:
	var dir := LAYER_DIR % civ
	return dir if ResourceLoader.exists(dir + "body.png") else LAYER_DIR % db.civilizations.default_id


static func _load(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null
