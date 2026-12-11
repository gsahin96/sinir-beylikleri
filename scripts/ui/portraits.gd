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
	var result := load_texture(str(db.visuals.portraits.get(id, "")), size)
	_cache[key] = result
	return result


## SVG'yi `size` piksel genişliğinde çizer (diğer biçimler doku olarak yüklenir); yol boşsa veya okunamazsa null.
static func load_texture(path: String, size: int) -> Texture2D:
	if path.is_empty():
		return null
	if path.ends_with(".svg"):
		var image := Image.new()
		var text := FileAccess.get_file_as_string(path)
		if image.load_svg_from_string(text, size / design_size(text)) == OK:
			return ImageTexture.create_from_image(image)
		return null
	return load(path) if ResourceLoader.exists(path) else null


## SVG'nin viewBox genişliği (portreler 256, simgeler 64; yoksa DESIGN_SIZE).
static func design_size(text: String) -> float:
	var re := RegEx.create_from_string('viewBox="[-0-9.]+ [-0-9.]+ ([0-9.]+)')
	var m := re.search(text)
	return float(m.get_string(1)) if m != null else DESIGN_SIZE


## Medeniyetin kahraman portresinin kimliği ("hero_roma"); yoksa ortak "hero".
static func hero_id(db: GameDb, civ: String) -> String:
	var key := "%s_%s" % [HERO, civ]
	return key if db.visuals.portraits.has(key) else HERO


## Valinin portre anahtarı: medeniyetin ("vali_<medeniyet>") yoksa "vali".
static func governor_id(db: GameDb, civ: String) -> String:
	var key := "%s_%s" % [VisualsDef.GOVERNOR_PORTRAIT, civ]
	return key if db.visuals.portraits.has(key) else VisualsDef.GOVERNOR_PORTRAIT


## Hükümdarın portre anahtarı (visuals.json › portraits "hukumdar_<kimlik>").
static func ruler_id(ruler: String) -> String:
	return VisualsDef.RULER_PORTRAIT_PREFIX + ruler


## Portre düğümü (boyut × boyut, tıklamayı geçirir); portre yoksa boş bir yer tutucu.
static func rect(db: GameDb, id: String, size: int) -> TextureRect:
	var r := TextureRect.new()
	r.custom_minimum_size = Vector2(size, size)
	r.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # büyük PNG portreler küçültülünce pürüzsüz
	r.texture = texture(db, id, size)
	return r
