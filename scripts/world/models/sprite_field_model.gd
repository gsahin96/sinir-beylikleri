class_name SpriteFieldModel
extends FieldModel
## Arazi, Gemini çiziminin kendisiyle (2B; Görkem, 2026-12-11; GEMINI_PROMPTLARI §14): SpriteBuildingModel gibi kameraya
## dönük levha. Çizimdeki blok altıgenin yerini alır: bloğun genişliği altıgenin ekrandaki genişliğine (2·sin 75°·r)
## `fit` oranında ölçeklenir, üst yüzünün ortası altıgenin ortasına gelir. Çizim varken oyunun altıgen tabanı gizlenir.
##
## params (visuals.json): stage 0–3, sprite (`tools/arazi_resimleri.py`), anchor [x, y, w]: resimde bloğun üst yüzünün
## ortası ve bloğun genişliği (piksel), isteğe bağlı fit (varsayılan FIT) ve squash (varsayılan SQUASH).

## Altıgenin ekrandaki genişliği / yarıçap (sivri tepeli altıgen, kamera 45° dönük).
const SCREEN_WIDTH_PER_RADIUS := 1.9319
const FIT := 0.88
## Dikey basıklık: Gemini blokları bizim kameradan daha dik açıyla çizdi (üst yüzleri uzun); öndeki blok arkadakini
## örtmesin diye çizim dikeyde bu oranda basıklaştırılır (params.squash ile geçersiz kılınır).
const SQUASH := 0.85
const SELECT_TINT := 0.35
## Tüm arazi çizimleri kameraya doğru aynı miktarda kaydırılır (m; ortografik kamerada ekrandaki yer değişmez): çizimin
## alt kısmı (blokların kalın toprak yanları) zeminin altına düşüp kesilmesin. Kaydırma her çizimde aynı olmalı, yoksa
## yan yana araziler birbirinin önüne/arkasına yanlış geçer; ortadaki köy altıgeni de aynı miktarda kaydırılır
## (FieldsView). En büyük çizimin gerektirdiğinden büyük olmalı (bkz. _build_stage).
const DEPTH_SHIFT := 5.0
## Tıklama çekirdeğinin yüksekliği (m).
const CLICK_TOP := 1.1
## Etiket arazinin ortasında, zeminden bu kadar yukarıda (m): çizimin tepesinde (ağaçlar, dağ) dursa arkadaki
## araziye aitmiş gibi görünüyordu.
const LABEL_HEIGHT := 0.45

var _params: Dictionary = {}
var _sprite: Sprite3D


func apply_visual(info: Dictionary) -> void:
	_params = info.get("params", {})
	super(info)
	var shown := _sprite != null and is_instance_valid(_sprite) and not _sprite.is_queued_for_deletion()
	_plot.visible = not shown
	if shown:
		_label.position.y = ground_height + LABEL_HEIGHT
		_sprite.modulate = Color.WHITE.lerp(selected_color, SELECT_TINT) if info.get("selected", false) else Color.WHITE


func _build_stage(_stage: int, y: float) -> void:
	_sprite = null
	var path := str(_params.get("sprite", ""))
	var anchor: Array = _params.get("anchor", [])
	if path.is_empty() or anchor.size() < 3 or not ResourceLoader.exists(path):
		return
	var texture := load(path) as Texture2D
	var center := Vector2(float(anchor[0]), float(anchor[1]))
	var px := _radius * SCREEN_WIDTH_PER_RADIUS * float(_params.get("fit", FIT)) / float(anchor[2])
	_sprite = SpriteBuildingModel.make_drawing(texture, center, px, y)
	var needed := _sprite.position.distance_to(Vector3(0, y, 0))
	if needed > DEPTH_SHIFT:
		push_warning("SpriteFieldModel: %s çizimi %.2f m kaydırma istiyor (DEPTH_SHIFT %.1f)" % [path, needed, DEPTH_SHIFT])
	_sprite.position = Vector3(0, y, 0) + SpriteBuildingModel.CAMERA_BACK * DEPTH_SHIFT
	_sprite.scale.y = float(_params.get("squash", SQUASH))
	_model.add_child(_sprite)
	_top = CLICK_TOP
