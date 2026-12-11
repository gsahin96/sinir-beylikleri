class_name SpriteBuildingModel
extends BuildingModel
## 2B deneme (Görkem, 2026-12-10): bina 3B model yerine Gemini çiziminin kendisiyle gösterilir. Kamera sabit ve
## çizimler aynı açıyla (−30°, 45°) çizildiği için resim kameraya dönük düz bir levha (Sprite3D, billboard) olarak
## doğru görünür. Çizimin kumtaşı arsası oyunun arsasının yerini alır: resim, çizimdeki arsanın köşegeni oyunun 4 m'lik
## arsasının köşegenine (4·√2 m) eşit olacak ölçekte ve arsanın üst yüzünün ortası arsamızın ortasına gelecek
## biçimde yerleştirilir. Seviye 0'da (boş arsa) resim yok, oyunun arsası görünür.
##
## params (visuals.json): stage, image (arayüz resmi), sprite (büyük kesim, `tools/bina_resimleri.py --hd`),
## anchor [x, y, w]: resimde arsanın üst yüzünün ortası (piksel) ve arsanın köşeden köşeye genişliği (piksel),
## smoke [[x, y], ...]: baca ağızları (piksel; duman orada tüter),
## spin [{image, at [x, y], radius, axis "x"|"z", speed}]: dönen parça (değirmen kanadı, su çarkı). Gemini'nin tam
## karşıdan çizdiği parça resmi (`tools/parca_resimleri.py`, göbek ortada) milin bulunduğu yüze paralel düzleme konur
## (axis "z": +z yüzünde, düzlemi x–y; "x": +x yüzünde, düzlemi z–y) ve göbeğinden döner (speed rad/sn); göbek resimde
## `at` pikselinde (çizimdeki mil ucu), yarıçap `radius` m. Kamera eğik baktığı için dönen parça gerçekçi görünür.
## water_mask: çizimdeki suyun maskesi (`tools/su_maskesi.py`, çizimle aynı boyut); varsa çizimin hemen önüne akan su
## katmanı konur (`assets/shaders/sprite_water.gdshader`; water_flow [x, y] akış yönü resmin pikselinde).
## Seçimde resim sarıya çalar; inşaat iskelesi, etiket ve tıklama kutusu BuildingModel'deki gibi.

## Kameranın eksenleri (−30° eğim, 45° dönüş; §4.4): resimdeki bir noktayı dünyaya çevirmek için.
const CAMERA_RIGHT := Vector3(0.7071, 0.0, -0.7071)
const CAMERA_UP := Vector3(-0.3536, 0.866, -0.3536)
const CAMERA_BACK := Vector3(0.6124, 0.5, 0.6124)
const SELECT_TINT := 0.35
## Levhanın alt ucu zeminden bu kadar yukarıda kalsın (m, kamera ekseni boyunca).
const LIFT := 0.15
const WATER_SHADER := "res://assets/shaders/sprite_water.gdshader"
## Su katmanı çizimin bu kadar önünde (m, kamera ekseni boyunca).
const WATER_FRONT := 0.03

var _params: Dictionary = {}
var _sprite: Sprite3D


func apply_visual(info: Dictionary) -> void:
	_params = info.get("params", {})
	super(info)
	var shown := _sprite != null and is_instance_valid(_sprite) and not _sprite.is_queued_for_deletion()
	_plot.visible = not shown
	if shown:
		_sprite.modulate = Color.WHITE.lerp(selected_color, SELECT_TINT) if info.get("selected", false) else Color.WHITE


func _build_stage(_stage: int, y: float) -> void:
	_sprite = null
	var path := str(_params.get("sprite", ""))
	var anchor: Array = _params.get("anchor", [])
	if path.is_empty() or anchor.size() < 3 or not ResourceLoader.exists(path):
		return
	var texture := load(path) as Texture2D
	var center := Vector2(float(anchor[0]), float(anchor[1]))
	var px := plot_size * sqrt(2.0) / float(anchor[2])
	_sprite = make_drawing(texture, center, px, y)
	var base := _sprite.position
	_model.add_child(_sprite)
	# Resmin tepesi: ekrandaki yükseklik ÷ cos 30° = dünyadaki yükseklik (etiket ve tıklama kutusu için).
	_top = center.y * px / cos(deg_to_rad(30.0))
	var mask_path := str(_params.get("water_mask", ""))
	if not mask_path.is_empty() and ResourceLoader.exists(mask_path):
		_add_water(load(mask_path) as Texture2D, base, px)
	for spec: Variant in _params.get("spin", []):
		_add_spinner(spec as Dictionary, base, center, px)
	for point: Variant in _params.get("smoke", []):
		var screen := Vector2(float(point[0]) - center.x, center.y - float(point[1])) * px
		# Levhanın biraz önüne: duman resmin arkasında kalmasın.
		_smoke(base + CAMERA_RIGHT * screen.x + CAMERA_UP * screen.y + CAMERA_BACK * 0.3, 0.9)


## Çizimin levhası: `center` (resmin pikselinde) düğümün `y` yüksekliğindeki ortasına gelir, `px` m/piksel.
## Levha kameraya doğru kaydırılır (ortografik: ekrandaki yeri değişmez): arsanın ortasından geçerse resmin alt kısmı
## (arsanın önü) zeminin altına düşer ve zemin/yollar onu keser; alt ucu zeminin üstüne çıkacak kadar öne alınır.
## Araziler (SpriteFieldModel) de kullanır.
static func make_drawing(texture: Texture2D, center: Vector2, px: float, y: float) -> Sprite3D:
	var size := texture.get_size()
	var sprite := Sprite3D.new()
	sprite.name = "Drawing"
	sprite.texture = texture
	sprite.pixel_size = px
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ortalanmış resimde `center` düğümün konumuna gelsin (Sprite3D'de +y yukarı).
	sprite.offset = Vector2(size.x / 2.0 - center.x, center.y - size.y / 2.0)
	var below := (size.y - center.y) * px
	sprite.position = Vector3(0, y, 0) + CAMERA_BACK * (below * CAMERA_UP.y / CAMERA_BACK.y + LIFT)
	return sprite


## Dönen parça: göbeği resimdeki `at` noktasında, levhanın önünde (yarıçapı kadar kameraya yakın: döndükçe binanın
## resminin arkasına girmesin); ekrandaki yeri kameraya doğru kaydırmakla değişmez.
func _add_spinner(spec: Dictionary, base: Vector3, center: Vector2, px: float) -> void:
	var path := str(spec.get("image", ""))
	var at: Array = spec.get("at", [])
	if path.is_empty() or at.size() < 2 or not ResourceLoader.exists(path):
		return
	var texture := load(path) as Texture2D
	var radius := float(spec.get("radius", 1.0))
	var screen := Vector2(float(at[0]) - center.x, center.y - float(at[1])) * px
	var hub := base + CAMERA_RIGHT * screen.x + CAMERA_UP * screen.y + CAMERA_BACK * (radius + 0.3)
	var along_x := str(spec.get("axis", "z")) == "x"
	var pivot := _spinner(hub, Vector3.RIGHT if along_x else Vector3.BACK, float(spec.get("speed", 0.6)))
	var blades := Sprite3D.new()
	blades.name = "Spinning"
	blades.texture = texture
	blades.pixel_size = radius * 2.0 / texture.get_size().x
	blades.shaded = false
	blades.double_sided = true
	blades.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	blades.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if along_x:
		blades.rotation.y = PI / 2.0
	pivot.add_child(blades)


## Çizimin suyu üstünde akan katman: çizimle aynı boyut ve yerleşimde maske dokulu dörtgen (billboard gölgelendiricide).
func _add_water(mask: Texture2D, base: Vector3, px: float) -> void:
	var quad := QuadMesh.new()
	quad.size = mask.get_size() * px
	quad.center_offset = Vector3(_sprite.offset.x * px, _sprite.offset.y * px, 0.0)
	var material := ShaderMaterial.new()
	material.shader = load(WATER_SHADER)
	material.set_shader_parameter("mask", mask)
	var flow: Array = _params.get("water_flow", [1.0, -0.55])
	material.set_shader_parameter("flow", Vector2(float(flow[0]), float(flow[1])))
	# Çizim de saydam geçişte (alfa ön geçişli) çizilir: su katmanı ondan sonra gelsin.
	material.render_priority = 1
	quad.material = material
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = quad
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = base + CAMERA_BACK * WATER_FRONT
	_model.add_child(water)
