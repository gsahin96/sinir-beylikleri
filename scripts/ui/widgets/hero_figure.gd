class_name HeroFigure
extends HBoxContainer
## Kahramanın tam boy çizimi, takılı eşyalarıyla (Görkem'in isteği, 2026-12-07): assets/figures/hero_<katman>.svg
## katmanları üst üste (tools/kahraman_figur.py üretir). Sıra: body → armor → weapon → top (kollar, baş) → helmet →
## shield; eşya yuvası boşsa o katman yok (başta sade gömlekli). Binek takılıysa yanında atı.

const LAYER_PATH := "res://assets/figures/hero_%s.svg"
## Medeniyete özgü katman (ör. hero_roma_body.svg; tools/kahraman_figur_roma.py); yoksa ortak katman.
## Katman sırası: yuva kimliği (eşya derecesine göre "<yuva>_<derece>") veya sabit katman.
const STACK: Array[String] = ["body", "armor", "weapon", "top", "helmet", "shield"]
## Yuva kimliği (hero.json › items.slots) → katman adı.
const SLOT_LAYERS := {"armor": "armor", "weapon": "weapon", "helmet": "helmet", "shield": "shield"}

static var _cache: Dictionary = {}

var _width := 160
var _stack := Control.new()
var _layers: Dictionary[String, TextureRect] = {}
var _horse := TextureRect.new()
var _key := ""


func setup(width: int) -> void:
	_width = width
	add_theme_constant_override("separation", 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.custom_minimum_size = Vector2(width, width * 1.5)
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stack)
	for layer in STACK:
		var r := TextureRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stack.add_child(r)
		_layers[layer] = r
	_horse.custom_minimum_size = Vector2(width * 1.05, width * 1.5)
	_horse.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_horse.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_horse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_horse)


## Takılı eşyalara göre katmanları kurar (değişmediyse dokunmaz).
func refresh(db: GameDb, s: GameStateData) -> void:
	var names := {"body": "body", "top": "top"}
	for slot: String in SLOT_LAYERS:
		var it := HeroItems.item(db, HeroItems.equipped(s, slot))
		if not it.is_empty():
			names[SLOT_LAYERS[slot]] = "%s_%d" % [SLOT_LAYERS[slot], int(it["tier"])]
	var mount := HeroItems.item(db, HeroItems.equipped(s, "mount"))
	var horse_name := "mount_%d" % int(mount["tier"]) if not mount.is_empty() else ""
	var civ_prefix := "" if s.civilization == db.civilizations.default_id else s.civilization + "_"
	var key := civ_prefix + str(names) + horse_name
	if key == _key:
		return
	_key = key
	for layer in STACK:
		var layer_name := str(names.get(layer, ""))
		var civ_layer := civ_prefix + layer_name
		if not layer_name.is_empty() and not civ_prefix.is_empty() and FileAccess.file_exists(LAYER_PATH % civ_layer):
			layer_name = civ_layer
		_layers[layer].texture = _texture(layer_name, _width)
	_horse.visible = not horse_name.is_empty()
	_horse.texture = _texture(horse_name, roundi(_width * 1.05))


static func _texture(layer_name: String, width: int) -> Texture2D:
	if layer_name.is_empty():
		return null
	var cache_key := "%s@%d" % [layer_name, width]
	if not _cache.has(cache_key):
		_cache[cache_key] = Portraits.load_texture(LAYER_PATH % layer_name, width * 2)
	return _cache[cache_key]
