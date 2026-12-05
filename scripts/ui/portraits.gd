class_name Portraits
extends RefCounted
## Birlik ve kahraman portreleri (2B, arayüz): visuals.json › portraits'taki SVG'ler istenen piksel boyutunda
## çizilir (her boyutta keskin) ve önbelleğe alınır. Portresi olmayan kimlik için null.

const HERO := VisualsDef.HERO_PORTRAIT
## SVG'lerin tasarım boyutu (viewBox 256).
const DESIGN_SIZE := 256.0

static var _cache: Dictionary = {}


static func texture(db: GameDb, id: String, size: int) -> Texture2D:
	var key := "%s@%d" % [id, size]
	if _cache.has(key):
		return _cache[key]
	var path: String = db.visuals.portraits.get(id, "")
	var result: Texture2D = null
	if not path.is_empty():
		if path.ends_with(".svg"):
			var image := Image.new()
			if image.load_svg_from_string(FileAccess.get_file_as_string(path), size / DESIGN_SIZE) == OK:
				result = ImageTexture.create_from_image(image)
		elif ResourceLoader.exists(path):
			result = load(path)
	_cache[key] = result
	return result


## Portre düğümü (boyut × boyut, tıklamayı geçirir); portre yoksa boş bir yer tutucu.
static func rect(db: GameDb, id: String, size: int) -> TextureRect:
	var r := TextureRect.new()
	r.custom_minimum_size = Vector2(size, size)
	r.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture = texture(db, id, size)
	return r
