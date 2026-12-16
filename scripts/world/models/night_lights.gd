class_name NightLights
extends Node
## Gece pencere ışıkları (2026-12-16; binalar 2B çizimden low-poly 3B'ye dönünce): BuildingModel'in pencere camı
## ("glass") ve fener ("lamp") malzemeleri güneş batarken sıcak sarı ışımaya başlar, gün doğarken söner. Gün
## döngüsü kapalıysa (Ayarlar › Görüntü) ya da oyun çalışmıyorsa (anasayfa) ışık yok. SkyFx görüntüyü gece mavisiyle
## çarptığı için ışıma güçlü verilir. Malzemeler zayıf başvuruyla tutulur; model silinince listeden düşer. Düğüm ilk
## kayıtta ağacın köküne kendiliğinden eklenir.

## Işıyan malzeme anahtarları (BuildingModel._material).
const GLOW_KEYS: Array[String] = ["glass", "lamp"]
const GLOW_COLOR := Color("#FFB04A")
const GLOW_ENERGY := 5.0
## Binaların önündeki nokta ışığının en yüksek gücü (BuildingModel._add_night_light).
const LIGHT_ENERGY := 5.0
## Gün batımından bu kadar saat önce yanmaya başlar, bu kadar sonra tam yanar (doğumda tersi).
const RAMP_HOURS := 0.75
const UPDATE_SECONDS := 0.5
const SKY_FX := "res://scripts/world/sky_fx.gd"

## Önizleme araçları için: 0–1 sabit ışık düzeyi (eksi ise oyun saatinden).
static var force := -1.0
static var _materials: Array[WeakRef] = []
static var _lights: Array[WeakRef] = []
static var _level := 0.0
static var _node: NightLights = null


## Bir malzemeyi gece ışığına kaydeder ve şu anki düzeye getirir.
static func register(mat: StandardMaterial3D) -> void:
	_materials.append(weakref(mat))
	_apply_to(mat, force if force >= 0.0 else _level)
	_ensure_node()


## Gece yanan nokta ışığını kaydeder (gündüz görünmez; görünmez ışık çizime yük olmaz).
static func register_light(light: OmniLight3D) -> void:
	light.light_color = GLOW_COLOR
	_lights.append(weakref(light))
	_apply_light(light, force if force >= 0.0 else _level)
	_ensure_node()


static func _ensure_node() -> void:
	if _node == null or not is_instance_valid(_node):
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			_node = NightLights.new()
			_node.name = "NightLights"
			tree.root.add_child.call_deferred(_node)


var _wait := 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = UPDATE_SECONDS
	var level := force if force >= 0.0 else _current_level()
	var changed := absf(level - _level) >= 0.01 or (level == 0.0) != (_level == 0.0)
	_level = level
	var alive: Array[WeakRef] = []
	for ref in _materials:
		var mat := ref.get_ref() as StandardMaterial3D
		if mat != null:
			if changed:
				_apply_to(mat, level)
			alive.append(ref)
	_materials = alive
	var lit: Array[WeakRef] = []
	for ref in _lights:
		var light := ref.get_ref() as OmniLight3D
		if light != null:
			if changed:
				_apply_light(light, level)
			lit.append(ref)
	_lights = lit


static func _apply_light(light: OmniLight3D, level: float) -> void:
	light.visible = level > 0.001
	light.light_energy = LIGHT_ENERGY * level


static func _apply_to(mat: StandardMaterial3D, level: float) -> void:
	mat.emission_enabled = level > 0.001
	mat.emission = GLOW_COLOR
	mat.emission_energy_multiplier = GLOW_ENERGY * level


## Oyun saatine göre ışık düzeyi (0 gündüz, 1 gece). GameState ve SkyFx'e adla erişilir: önizleme araçlarında
## (`-s` betikleri) autoload yok, doğrudan başvuru betiği derletmiyordu.
static func _current_level() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	var game := tree.root.get_node_or_null("GameState") if tree != null and tree.root != null else null
	if game == null or not game.call("is_running"):
		return 0.0
	var sky := load(SKY_FX) as Script
	if not sky.call("is_enabled"):
		return 0.0
	var s: GameStateData = game.get("data")
	var db: GameDb = game.get("db")
	var hour := float(sky.call("hour_of_day", s))
	var sunrise := Seasons.day_time(db, s, "sunrise")
	var sunset := Seasons.day_time(db, s, "sunset")
	var evening := smoothstep(sunset - RAMP_HOURS, sunset + RAMP_HOURS, hour)
	var morning := 1.0 - smoothstep(sunrise - RAMP_HOURS, sunrise + RAMP_HOURS, hour)
	return maxf(evening, morning)
