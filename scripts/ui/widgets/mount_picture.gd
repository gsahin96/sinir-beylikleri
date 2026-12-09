class_name MountPicture
extends PanelContainer
## Kahramanın bineği, kendi kutusunda (Kahraman sekmesinde sağ sütun; Görkem'in isteği, 2026-12-10: kahramanın
## arkasında duran at doğal görünmüyordu). assets/figures/hero_mounts/mount_<nadirlik>.png, boş kenarları kırpılarak;
## altında adı, nadirliği ve etkisi. Binek takılı değilse gizli.

const MOUNT_PATH := "res://assets/figures/hero_mounts/mount_%d.png"
## Binek tuvalinde (1000 × 900) dolu alan.
const MOUNT_REGION := Rect2(60, 135, 880, 716)

var _picture := TextureRect.new()
var _name := Label.new()
var _effects := Label.new()
var _key := ""


## Yatay kutu: solda resim (`image_height` yüksekliğinde, oranı korunur), sağda başlık, ad ve etki.
func setup(image_height: int) -> void:
	theme_type_variation = &"CardPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_picture.custom_minimum_size = Vector2(roundf(image_height * MOUNT_REGION.size.x / MOUNT_REGION.size.y), image_height)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_picture)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 4)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var eyebrow := Label.new()
	eyebrow.text = "BİNEK"
	eyebrow.theme_type_variation = &"EyebrowLabel"
	texts.add_child(eyebrow)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(_name)
	_effects.theme_type_variation = &"MutedLabel"
	_effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(_effects)


func refresh(db: GameDb, s: GameStateData) -> void:
	var item_id := HeroItems.equipped(s, "mount")
	var it := HeroItems.item(db, item_id)
	visible = not it.is_empty()
	if it.is_empty() or item_id == _key:
		return
	_key = item_id
	var tier := int(it["tier"])
	_name.text = "%s\n%s" % [it["name"], db.hero.items.tiers[tier]["name"]]
	_effects.text = UiText.item_effects_text(db, item_id)
	var path := MOUNT_PATH % tier
	if ResourceLoader.exists(path):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(path)
		atlas.region = MOUNT_REGION
		_picture.texture = atlas
	else:
		_picture.texture = null
