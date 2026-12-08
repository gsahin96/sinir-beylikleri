class_name BuildingImages
extends RefCounted
## Bina aşama resimleri (arayüz; visuals.json › params.image, ör. assets/buildings/roma/konak_2.png). Önbellekli.

static var _cache: Dictionary[String, Texture2D] = {}


## Yoldaki resim (yoksa veya yüklenemezse null).
static func texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _cache.has(path):
		_cache[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _cache[path]
