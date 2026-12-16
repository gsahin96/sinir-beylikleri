class_name Icons
extends RefCounted
## Arayüz simgeleri (visuals.json › icons; kaynak kimlikleri, nüfus, süre, ZP, ayarlar, inşaat, sekmeler): SVG
## istenen piksel boyutunda keskin çizilir ve önbelleğe alınır (Portraits ile aynı yol). Simgesi olmayan için null.
## visuals.json'da yazmayan kimlik `assets/icons/<kimlik>.svg`'de aranır (eşyaların kendi simgeleri `item_<eşya>`,
## Görkem 2026-12-16; yoksa ItemTile yuva simgesine düşer).

const FALLBACK_PATH := "res://assets/icons/%s.svg"

static var _cache: Dictionary = {}


static func texture(db: GameDb, id: String, size: int) -> Texture2D:
	var key := "%s@%d" % [id, size]
	if _cache.has(key):
		return _cache[key]
	var path := str(db.visuals.icons.get(id, ""))
	if path.is_empty() and not id.is_empty() and FileAccess.file_exists(FALLBACK_PATH % id):
		path = FALLBACK_PATH % id
	var result := Portraits.load_texture(path, size)
	_cache[key] = result
	return result


## Kahraman eşyasının simgesi: kendi simgesi (`item_<eşya>`, artısız kimlik) varsa o, yoksa yuvasınınki (`item_<yuva>`).
static func item_texture(db: GameDb, item_id: String, slot: String, size: int) -> Texture2D:
	var own := texture(db, "item_" + HeroItems.base_id(item_id), size) if not item_id.is_empty() else null
	if own != null:
		return own
	return texture(db, "item_" + slot, size) if not slot.is_empty() else null


## Simge düğümü (boyut × boyut, dikeyde ortalı, tıklamayı geçirir). Simge yoksa `fallback` renginde kare.
static func rect(db: GameDb, id: String, size: int, fallback: Color = Color(0, 0, 0, 0)) -> Control:
	var tex := texture(db, id, size)
	if tex == null and fallback.a > 0.0:
		var swatch := ColorRect.new()
		swatch.color = fallback
		swatch.custom_minimum_size = Vector2(size, size) * 0.6
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return swatch
	var r := TextureRect.new()
	r.custom_minimum_size = Vector2(size, size)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture = tex
	return r


## Birliğin küçük simgesi (visuals.json › icons `unit_<kimlik>`); üstüne gelince adı görünür. Simgesi yoksa adı yazar.
static func unit_rect(db: GameDb, unit_id: String, size: int) -> Control:
	var unit_name: String = db.units[unit_id].name if db.units.has(unit_id) else unit_id
	if texture(db, "unit_" + unit_id, size * 2) == null:
		var label := Label.new()
		label.text = unit_name
		return label
	var r := TextureRect.new()
	r.texture = texture(db, "unit_" + unit_id, size * 2)
	r.custom_minimum_size = Vector2(size, size)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.tooltip_text = unit_name
	return r
