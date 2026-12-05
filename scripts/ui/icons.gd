class_name Icons
extends RefCounted
## Arayüz simgeleri (visuals.json › icons; kaynak kimlikleri, nüfus, süre, ZP, ayarlar, inşaat, sekmeler): SVG
## istenen piksel boyutunda keskin çizilir ve önbelleğe alınır (Portraits ile aynı yol). Simgesi olmayan için null.

static var _cache: Dictionary = {}


static func texture(db: GameDb, id: String, size: int) -> Texture2D:
	var key := "%s@%d" % [id, size]
	if _cache.has(key):
		return _cache[key]
	var result := Portraits.load_texture(str(db.visuals.icons.get(id, "")), size)
	_cache[key] = result
	return result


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
