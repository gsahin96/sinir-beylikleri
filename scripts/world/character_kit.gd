class_name CharacterKit
extends RefCounted
## Hazır CC0 köylüler (Quaternius, ücretsiz sürümler; Görkem'in isteği, 2026-12-14; kaynaklar
## assets/characters/quaternius/KAYNAK.md, hazırlayan tools/koylu_hazirla.py). Bir figür birkaç glTF'ten kurulur:
## kıyafet (Male/Female_Peasant, Male_Ranger), temel gövdeden kesilmiş baş (ve kısa kollu kıyafette eller), saç. Hepsi
## aynı insan iskeletini kullanır; her parçanın kendi AnimationPlayer'ı ortak animasyon kütüphanesini (UAL1_Standard)
## aynı anda oynatır.
##
## VillageLife figürü bununla kurar (visuals.json › village_life.params.kit true): eski low-poly figürün parçalarına
## (bacak, kol, baş; yük ve bohça onlara takılır) karşılık görünmez yer tutucular da eklenir ki aynı kod çalışsın.

const DIR := "res://assets/characters/quaternius/"
const ANIMATIONS := "UAL1_Standard.glb"
## Modellerin boyu (m); figür `height`'a ölçeklenir.
const MODEL_HEIGHT := 1.8
## Yürüme animasyonunun 1,8 m boyda doğal hızı (m/sn): oynatma hızı gerçek hıza uyar, ayak kaymaz.
const WALK_SPEED := 1.25
const BLEND := 0.25
## Eski low-poly figürün boyu: yük ve bohça yer tutucuları ona göre yerleşir.
const PROXY_HEIGHT := 0.85

## Tür → parçalar ve saç seçenekleri ("" saçsız).
const KINDS := {
	"peasant_m": {"parts": ["Male_Peasant", "Male_Head_Hands"],
			"hair": ["Hair_SimpleParted", "Hair_Buzzed", "Hair_SimpleParted"], "beard": 0.4},
	"peasant_f": {"parts": ["Female_Peasant", "Female_Head_Hands"], "hair": ["Hair_Long", "Hair_Buns"], "beard": 0.0},
	"guard": {"parts": ["Male_Ranger", "Male_Head"], "hair": [""], "beard": 0.5},
}

## Hareket → animasyon (Godot içe aktarırken adların "_Loop" ekini atar ve döngüye alır).
const ANIM := {
	"walk": "Walk", "idle": "Idle", "talk": "Idle_Talking", "sit": "Sitting_Idle", "sit_talk": "Sitting_Talking",
	"guard_walk": "Walk_Formal",
}

## Saç ve kaş renkleri (paketin saç dokusu gri; renk ücretli sürümün gölgelendiricisinde): koyu kahve ağırlıklı.
const HAIR_COLORS := ["#2B1D14", "#3A2718", "#4A3220", "#1C1714", "#5C3D22", "#6E6A66"]

static var _library: AnimationLibrary
static var _scenes: Dictionary[String, PackedScene] = {}


static func is_available() -> bool:
	return ResourceLoader.exists(DIR + ANIMATIONS)


## Figür: kök (ölçeksiz; konum ve yön VillageLife'ta), içinde ölçekli model ve eski figürün yer tutucuları.
static func make(kind: String, height: float, rng: RandomNumberGenerator) -> Node3D:
	var spec: Dictionary = KINDS.get(kind, KINDS["peasant_m"])
	var root := Node3D.new()
	var model := Node3D.new()
	model.name = "Model"
	model.scale = Vector3.ONE * (height / MODEL_HEIGHT)
	root.add_child(model)
	var names: Array = (spec["parts"] as Array).duplicate()
	var hairs: Array = spec["hair"]
	var hair := str(hairs[rng.randi() % hairs.size()])
	if not hair.is_empty():
		names.append(hair)
	if rng.randf() < float(spec["beard"]):
		names.append("Hair_Beard")
	var players: Array[AnimationPlayer] = []
	var meshes: Array[MeshInstance3D] = []
	var hair_color := Color.from_string(str(HAIR_COLORS[rng.randi() % HAIR_COLORS.size()]), Color.SADDLE_BROWN)
	for part: String in names:
		var scene := _scene(part)
		if scene == null:
			continue
		var instance := scene.instantiate() as Node3D
		model.add_child(instance)
		var player := AnimationPlayer.new()
		player.add_animation_library("", _animations())
		instance.add_child(player)
		players.append(player)
		for mesh: Node in instance.find_children("*", "MeshInstance3D", true, false):
			var mi := mesh as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_tint_hair(mi, hair_color)
			meshes.append(mi)
	# Eski figürün parçaları (görünmez): VillageLife onları döndürür, yükleri onlara takar.
	var proxy := Node3D.new()
	proxy.name = "Proxy"
	proxy.scale = Vector3.ONE * (height / PROXY_HEIGHT)
	root.add_child(proxy)
	var parts := {"soldier": kind == "guard", "meshes": meshes, "kit": true}
	for side: Array in [["leg_l", -0.06], ["leg_r", 0.06]]:
		var hip := Node3D.new()
		hip.position = Vector3(float(side[1]), 0.36, 0)
		proxy.add_child(hip)
		parts[side[0]] = hip
	var upper := Node3D.new()
	upper.position.y = 0.36
	proxy.add_child(upper)
	parts["upper"] = upper
	for side: Array in [["arm_l", -0.155], ["arm_r", 0.155]]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(float(side[1]), 0.29, 0)
		upper.add_child(shoulder)
		parts[side[0]] = shoulder
	var head := Node3D.new()
	head.position.y = 0.33
	upper.add_child(head)
	parts["head"] = head
	root.set_meta("parts", parts)
	root.set_meta("kit_players", players)
	root.set_meta("kit_anim", "")
	root.set_meta("kit_height", height)
	return root


## Saç malzemeli (MI_Hair_*) yüzeyler figürün saç rengiyle çarpılır (renk başına bir malzeme kopyası).
static var _hair_materials: Dictionary[String, Material] = {}


static func _tint_hair(mi: MeshInstance3D, color: Color) -> void:
	if mi.mesh == null:
		return
	for surface in mi.mesh.get_surface_count():
		var source := mi.mesh.surface_get_material(surface) as StandardMaterial3D
		if source == null or not source.resource_name.begins_with("MI_Hair"):
			continue
		var key := "%s|%s" % [source.resource_name, color.to_html()]
		if not _hair_materials.has(key):
			var tinted := source.duplicate() as StandardMaterial3D
			tinted.albedo_color = color
			_hair_materials[key] = tinted
		mi.set_surface_override_material(surface, _hair_materials[key])


static func is_kit(node: Node3D) -> bool:
	return node.has_meta("kit_players")


## Animasyonu değiştirir (aynıysa yalnızca hızı); `speed` m/sn yürüyüşte oynatma hızını ayarlar.
static func play(node: Node3D, motion: String, speed: float = 0.0) -> void:
	var anim := str(ANIM.get(motion, motion))
	var scale := 1.0
	if speed > 0.0:
		scale = clampf(speed / (WALK_SPEED * float(node.get_meta("kit_height")) / MODEL_HEIGHT), 0.4, 2.0)
	var changed := str(node.get_meta("kit_anim")) != anim
	node.set_meta("kit_anim", anim)
	for player: AnimationPlayer in node.get_meta("kit_players"):
		if changed:
			# Parçalar aynı anda başlar; ilk oynatmada rastgele bir yerden (herkes aynı adımda olmasın).
			player.play(anim, BLEND)
		player.speed_scale = scale


## İlk oynatmada animasyonun rastgele bir anına atlar (kalabalık aynı adımda yürümesin).
static func randomize_phase(node: Node3D) -> void:
	var players: Array = node.get_meta("kit_players")
	if players.is_empty():
		return
	var first := players[0] as AnimationPlayer
	if not first.has_animation(first.current_animation):
		return
	var at := randf() * first.get_animation(first.current_animation).length
	for player: AnimationPlayer in players:
		player.seek(at, true)


static func _scene(part: String) -> PackedScene:
	if not _scenes.has(part):
		var path := DIR + part + ".gltf"
		_scenes[part] = load(path) as PackedScene if ResourceLoader.exists(path) else null
	return _scenes[part]


## Ortak animasyon kütüphanesi (UAL1_Standard.glb'deki AnimationPlayer'dan; döngüler açılır).
static func _animations() -> AnimationLibrary:
	if _library != null:
		return _library
	_library = AnimationLibrary.new()
	var scene := load(DIR + ANIMATIONS) as PackedScene
	if scene == null:
		return _library
	var instance := scene.instantiate()
	var players := instance.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		var source := players[0] as AnimationPlayer
		for anim_name: String in ANIM.values():
			if source.has_animation(anim_name):
				var anim := source.get_animation(anim_name).duplicate() as Animation
				anim.loop_mode = Animation.LOOP_LINEAR
				_library.add_animation(anim_name, anim)
	instance.free()
	return _library
