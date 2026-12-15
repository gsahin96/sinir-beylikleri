class_name ArmyModel
extends RefCounted
## Haritada yürüyen ordunun low-poly bölüğü (Görkem'in isteği, 2026-12-15: "haritada ilerleyen orduları daha iyi
## hale getir"; hazır CC0 paketleri dört medeniyete ve birlik türlerine uymadığı için kodla). Sancak kökün arkasında
## (MapView._make_marker), bölük önünde: öndeki sırada atlılar (atın üstünde, mızraklı), arkada piyadeler (medeniyetin
## miğferi ve kalkanı, mızrak), en arkada kuşatma araçları (koçbaşı: tekerlekli çatı ve kütük; mancınık: çerçeve ve
## kol). Eşkıyalar başlıklı ve kalkansız. Figür sayısı birlik sayısının log2'si (en çok MAX_FIGURES), türler oranla
## (her tür en az bir). Yürürken bacaklar sallanır, gövdeler hafifçe zıplar, tekerlekler döner (`animate`).
## Kökün metaları: "soldiers" (figürler), "limbs" ([düğüm, faz, genlik]), "wheels" (dönen tekerlekler).

const MAX_FIGURES := 10
const FIGURE_SCALE := 1.35
const COLUMNS := 3
const SPACING := 0.44
const ROW_DEPTH := 0.5
## Bölüğün sancaktan önce başladığı yer (yerel +Z: gidiş yönü).
const FRONT := 0.35
const SKIN := Color("#E2A57C")
const STEEL := Color("#9AA3AD")
const WOOD := Color("#6B4A2E")
const LEATHER := Color("#5A3E28")
const HORSE_COLORS: Array[Color] = [Color("#7A5233"), Color("#4A3426"), Color("#9C7A55"), Color("#2E2622")]
const WALK_RATE := 9.0
const BOB := 0.03
const LEG_SWING := 0.55
const GALLOP_SWING := 0.75


## Bölüğü kurar. `troops` boşsa `hint` kadar piyade (birlikleri bilinmeyen ordu). `civ` boşsa eşkıya kılığı.
static func build(root: Node3D, db: GameDb, troops: Dictionary, civ: String, color: Color, hint: int = 0) -> void:
	var counts := {"infantry": 0, "cavalry": 0, "ram": 0, "catapult": 0}
	var total := 0
	for unit_id: Variant in troops:
		var n := int(troops[unit_id])
		if n <= 0:
			continue
		var unit: UnitDef = db.units.get(str(unit_id))
		var kind := "infantry"
		if unit != null:
			if unit.siege == UnitDef.SIEGE_WALL:
				kind = "ram"
			elif not unit.siege.is_empty():
				kind = "catapult"
			elif unit.cavalry:
				kind = "cavalry"
		counts[kind] += n
		total += n
	var figures := 0
	if total > 0:
		figures = clampi(int(round(log(float(total) + 1.0) / log(2.0))), 1, MAX_FIGURES)
	else:
		figures = clampi(hint, 0, MAX_FIGURES)
		counts["infantry"] = figures
		total = figures
	var plan := {}
	var left := figures
	for kind: String in ["ram", "catapult", "cavalry"]:
		var n := 0
		if counts[kind] > 0:
			n = maxi(1, int(round(figures * counts[kind] / float(maxi(total, 1)))))
			if kind != "cavalry":
				n = mini(n, 2)
			n = mini(n, maxi(left - (1 if counts["infantry"] > 0 else 0), 1))
		plan[kind] = n
		left -= n
	plan["infantry"] = maxi(0, left) if counts["infantry"] > 0 else 0
	var mats := _materials(db, civ, color)
	var limbs: Array = root.get_meta("limbs", [])
	var wheels: Array = root.get_meta("wheels", [])
	var soldiers: Array = root.get_meta("soldiers", [])
	var z := FRONT + ROW_DEPTH * (ceili(plan["cavalry"] / float(COLUMNS)) + ceili(plan["infantry"] / float(COLUMNS)))
	# Atlılar önde, piyade arkada, kuşatma en arkada (sancağın iki yanında).
	for kind: String in ["cavalry", "infantry"]:
		var n: int = plan[kind]
		for i in n:
			var row := i / COLUMNS
			var in_row := mini(COLUMNS, n - row * COLUMNS)
			var x := ((i % COLUMNS) - (in_row - 1) / 2.0) * SPACING * (1.15 if kind == "cavalry" else 1.0)
			var figure := _rider(mats, limbs, i, false, civ) if kind == "cavalry" else _footman(mats, limbs, i, civ)
			figure.position = Vector3(x, 0.0, z - row * ROW_DEPTH)
			root.add_child(figure)
			soldiers.append(figure)
		z -= ROW_DEPTH * ceili(n / float(COLUMNS))
	var siege_n: int = plan["ram"] + plan["catapult"]
	for i in siege_n:
		var engine := _ram(mats, wheels) if i < plan["ram"] else _catapult(mats, wheels)
		engine.position = Vector3((i - (siege_n - 1) / 2.0) * 0.75 + (0.55 if siege_n == 1 else 0.0), 0.0, -0.25)
		root.add_child(engine)
	if figures > 0 or siege_n > 0:
		root.add_child(_shadow(z, FRONT + ROW_DEPTH * 3.0))
	root.set_meta("soldiers", soldiers)
	root.set_meta("limbs", limbs)
	root.set_meta("wheels", wheels)


## Kahraman: bölüğün önünde, altın renkli, pelerinli; binek takılıysa atın üstünde (`mount_tier` ≥ 0).
static func add_hero(root: Node3D, hero_color: Color, mount_tier: int, mount_colors: Array) -> void:
	var limbs: Array = root.get_meta("limbs", [])
	var soldiers: Array = root.get_meta("soldiers", [])
	var mats := {"body": _mat(hero_color), "trim": _mat(hero_color.lightened(0.35)), "skin": _mat(SKIN),
			"steel": _mat(Color("#E8D9A8")), "wood": _mat(WOOD), "leather": _mat(LEATHER),
			"cape": _mat(Color("#8E1B1B")), "dark": _mat(Color("#2B2624"))}
	var figure: Node3D
	if mount_tier >= 0:
		var horse := Color.from_string(str(mount_colors[mount_tier]) if mount_tier < mount_colors.size() else "#8A5A38",
				Color.SADDLE_BROWN)
		mats["horse"] = _mat(horse)
		figure = _rider(mats, limbs, 0, true)
	else:
		figure = _footman(mats, limbs, 0, "", true)
	figure.scale = Vector3.ONE * FIGURE_SCALE * 1.15
	var front := FRONT
	for other: Node3D in soldiers:
		front = maxf(front, other.position.z)
	figure.position = Vector3(0.0, 0.0, front + ROW_DEPTH)
	root.add_child(figure)
	soldiers.append(figure)
	root.set_meta("soldiers", soldiers)
	root.set_meta("limbs", limbs)


## Yürüyüş canlandırması: bacaklar sallanır, gövdeler zıplar, tekerlekler döner; durunca hepsi sıfırlanır.
static func animate(root: Node3D, clock: float, moving: bool) -> void:
	for entry: Array in root.get_meta("limbs", []):
		var limb: Node3D = entry[0]
		limb.rotation.x = sin(clock * WALK_RATE + float(entry[1])) * float(entry[2]) if moving else 0.0
	for figure: Node3D in root.get_meta("soldiers", []):
		var base_y: float = figure.get_meta("base_y", 0.0)
		figure.position.y = base_y + (absf(sin(clock * WALK_RATE + float(figure.get_meta("phase", 0.0)))) * BOB
				if moving else 0.0)
	for wheel: Node3D in root.get_meta("wheels", []):
		if moving:
			wheel.rotation.x = clock * 3.0


# --- Parçalar ---

static func _materials(db: GameDb, civ: String, color: Color) -> Dictionary:
	var civ_color := color
	if not civ.is_empty() and db.civilizations.colors.has(civ):
		civ_color = db.civilizations.colors[civ]
	if civ.is_empty():
		civ_color = Color("#6E5A44")   # eşkıya: toprak rengi giysi
	return {
		"body": _mat(civ_color), "trim": _mat(civ_color.lightened(0.3)), "skin": _mat(SKIN), "steel": _mat(STEEL),
		"wood": _mat(WOOD), "leather": _mat(LEATHER), "flag": _mat(color if color.a > 0.0 else civ_color),
		"white": _mat(Color("#EEE8DA")), "dark": _mat(Color("#2B2624")), "red": _mat(Color("#8E1B1B")),
		"gold": _mat(Color("#C9A13A")), "horse": _mat(HORSE_COLORS[0]),
	}


static func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


static func _part(parent: Node3D, mesh: Mesh, position: Vector3, material: Material, rotation := Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = position
	instance.rotation = rotation
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _cyl(top: float, bottom: float, height: float, sides: int = 8) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


## Bacak: kalçada dönen düğüm, altında kutu.
static func _leg(parent: Node3D, limbs: Array, position: Vector3, size: Vector3, material: Material, phase: float,
		swing: float) -> void:
	var hip := Node3D.new()
	hip.position = position
	parent.add_child(hip)
	_part(hip, _box(size), Vector3(0, -size.y / 2.0, 0), material)
	limbs.append([hip, phase, swing])


## Piyade: bacaklar, gövde ve kemer, kollar, baş, medeniyetin miğferi ve kalkanı, mızrak.
static func _footman(mats: Dictionary, limbs: Array, index: int, civ: String, hero := false) -> Node3D:
	var f := Node3D.new()
	f.scale = Vector3.ONE * FIGURE_SCALE
	var phase := float(index) * 1.7
	f.set_meta("phase", phase)
	_leg(f, limbs, Vector3(0.035, 0.17, 0), Vector3(0.05, 0.17, 0.06), mats["leather"], phase, LEG_SWING)
	_leg(f, limbs, Vector3(-0.035, 0.17, 0), Vector3(0.05, 0.17, 0.06), mats["leather"], phase + PI, LEG_SWING)
	_part(f, _box(Vector3(0.14, 0.19, 0.1)), Vector3(0, 0.265, 0), mats["body"])            # gövde
	_part(f, _box(Vector3(0.145, 0.03, 0.105)), Vector3(0, 0.19, 0), mats["leather"])        # kemer
	_part(f, _box(Vector3(0.04, 0.16, 0.05)), Vector3(0.092, 0.27, 0.0), mats["body"])       # sağ kol
	_part(f, _box(Vector3(0.04, 0.16, 0.05)), Vector3(-0.092, 0.27, 0.01), mats["body"])     # sol kol
	_part(f, _box(Vector3(0.085, 0.085, 0.085)), Vector3(0, 0.41, 0), mats["skin"])          # baş
	if hero:
		_part(f, _box(Vector3(0.15, 0.24, 0.02)), Vector3(0, 0.28, -0.06), mats["cape"], Vector3(0.12, 0, 0))
		_part(f, _cyl(0.04, 0.055, 0.05), Vector3(0, 0.47, 0), mats["steel"])
		_part(f, _box(Vector3(0.02, 0.36, 0.02)), Vector3(0.11, 0.34, 0.05), mats["steel"], Vector3(0.25, 0, 0))
		return f
	_helmet(f, mats, civ, 0.455)
	_shield(f, mats, civ, Vector3(-0.12, 0.27, 0.03))
	_part(f, _box(Vector3(0.018, 0.62, 0.018)), Vector3(0.115, 0.4, 0.03), mats["wood"])     # mızrak
	_part(f, _cyl(0.0, 0.022, 0.06, 4), Vector3(0.115, 0.74, 0.03), mats["steel"])          # mızrak ucu
	return f


## Medeniyetin başlığı (`y`: başın tepesi).
static func _helmet(f: Node3D, mats: Dictionary, civ: String, y: float) -> void:
	match civ:
		"osmanli":   # beyaz börk
			_part(f, _cyl(0.04, 0.048, 0.12), Vector3(0, y + 0.05, -0.01), mats["white"], Vector3(-0.15, 0, 0))
		"roma":      # tunç miğfer, kızıl sorguç
			_part(f, _cyl(0.035, 0.052, 0.045), Vector3(0, y, 0), mats["gold"])
			_part(f, _box(Vector3(0.018, 0.045, 0.11)), Vector3(0, y + 0.04, 0), mats["red"])
		"viking":    # sivri miğfer
			_part(f, _cyl(0.0, 0.054, 0.08, 6), Vector3(0, y + 0.025, 0), mats["steel"])
		"japon":     # jingasa
			_part(f, _cyl(0.008, 0.1, 0.05, 8), Vector3(0, y + 0.005, 0), mats["dark"])
		_:           # eşkıya başlığı
			_part(f, _box(Vector3(0.1, 0.06, 0.1)), Vector3(0, y - 0.01, -0.01), mats["leather"])


## Medeniyetin kalkanı (sol kolda; Japon ve eşkıya kalkansız).
static func _shield(f: Node3D, mats: Dictionary, civ: String, at: Vector3) -> void:
	match civ:
		"osmanli":
			_part(f, _cyl(0.075, 0.075, 0.02, 10), at, mats["trim"], Vector3(0, 0, PI / 2.0))
			_part(f, _cyl(0.025, 0.025, 0.03, 6), at + Vector3(-0.012, 0, 0), mats["gold"], Vector3(0, 0, PI / 2.0))
		"roma":
			_part(f, _box(Vector3(0.025, 0.2, 0.13)), at, mats["red"])
			_part(f, _box(Vector3(0.028, 0.03, 0.03)), at + Vector3(-0.002, 0, 0), mats["gold"])
		"viking":
			_part(f, _cyl(0.085, 0.085, 0.02, 10), at, mats["trim"], Vector3(0, 0, PI / 2.0))
			_part(f, _cyl(0.06, 0.06, 0.024, 10), at, mats["body"], Vector3(0, 0, PI / 2.0))
		_:
			pass


## Atlı: dört bacağı koşan at, üstünde süvari (gövde, baş, miğfer) ve mızrak.
static func _rider(mats: Dictionary, limbs: Array, index: int, hero := false, civ := "") -> Node3D:
	var f := Node3D.new()
	f.scale = Vector3.ONE * FIGURE_SCALE
	var phase := float(index) * 1.3
	f.set_meta("phase", phase)
	var horse: Material = mats["horse"] if hero else _mat(HORSE_COLORS[index % HORSE_COLORS.size()])
	_part(f, _box(Vector3(0.13, 0.13, 0.34)), Vector3(0, 0.25, 0), horse)                       # gövde
	_part(f, _box(Vector3(0.08, 0.17, 0.09)), Vector3(0, 0.34, 0.16), horse, Vector3(-0.5, 0, 0))  # boyun
	_part(f, _box(Vector3(0.07, 0.07, 0.15)), Vector3(0, 0.41, 0.23), horse)                    # baş
	_part(f, _box(Vector3(0.03, 0.14, 0.03)), Vector3(0, 0.24, -0.19), mats["dark"], Vector3(0.5, 0, 0))  # kuyruk
	for leg: Array in [[0.045, 0.12, 0.0], [-0.045, 0.12, PI], [0.045, -0.12, PI], [-0.045, -0.12, 0.0]]:
		_leg(f, limbs, Vector3(float(leg[0]), 0.2, float(leg[1])), Vector3(0.035, 0.2, 0.035), horse,
				phase + float(leg[2]), GALLOP_SWING)
	_part(f, _box(Vector3(0.15, 0.03, 0.14)), Vector3(0, 0.325, 0), mats["leather"])            # eyer
	_part(f, _box(Vector3(0.12, 0.17, 0.09)), Vector3(0, 0.43, -0.01), mats["body"])            # süvari
	_part(f, _box(Vector3(0.18, 0.06, 0.06)), Vector3(0, 0.34, -0.01), mats["body"])            # bacaklar
	_part(f, _box(Vector3(0.08, 0.08, 0.08)), Vector3(0, 0.56, -0.01), mats["skin"])
	if hero:
		_part(f, _cyl(0.04, 0.055, 0.05), Vector3(0, 0.61, -0.01), mats["steel"])
		_part(f, _box(Vector3(0.15, 0.2, 0.02)), Vector3(0, 0.42, -0.08), mats["cape"], Vector3(0.25, 0, 0))
	else:
		_helmet(f, mats, civ, 0.605)
	_part(f, _box(Vector3(0.016, 0.016, 0.62)), Vector3(0.08, 0.47, 0.12), mats["wood"], Vector3(0.35, 0, 0))  # mızrak
	return f


## Koçbaşı: tekerlekli tahta gövde, üçgen çatı, önden çıkan kütük.
static func _ram(mats: Dictionary, wheels: Array) -> Node3D:
	var f := Node3D.new()
	f.scale = Vector3.ONE * FIGURE_SCALE
	_part(f, _box(Vector3(0.26, 0.05, 0.44)), Vector3(0, 0.12, 0), mats["wood"])
	_part(f, _cyl(0.17, 0.17, 0.44, 3), Vector3(0, 0.22, 0), mats["leather"], Vector3(PI / 2.0, 0, 0))
	_part(f, _cyl(0.035, 0.035, 0.6, 6), Vector3(0, 0.17, 0.12), mats["wood"], Vector3(PI / 2.0, 0, 0))
	_part(f, _cyl(0.045, 0.045, 0.05, 6), Vector3(0, 0.17, 0.43), mats["steel"], Vector3(PI / 2.0, 0, 0))
	_wheels(f, mats, wheels, 0.15, 0.14)
	return f


## Mancınık: tekerlekli çerçeve, eğik atma kolu ve sepeti.
static func _catapult(mats: Dictionary, wheels: Array) -> Node3D:
	var f := Node3D.new()
	f.scale = Vector3.ONE * FIGURE_SCALE
	_part(f, _box(Vector3(0.24, 0.05, 0.4)), Vector3(0, 0.12, 0), mats["wood"])
	_part(f, _box(Vector3(0.03, 0.2, 0.03)), Vector3(0.1, 0.24, 0.0), mats["wood"])
	_part(f, _box(Vector3(0.03, 0.2, 0.03)), Vector3(-0.1, 0.24, 0.0), mats["wood"])
	_part(f, _box(Vector3(0.22, 0.03, 0.03)), Vector3(0, 0.33, 0.0), mats["wood"])
	_part(f, _box(Vector3(0.03, 0.03, 0.42)), Vector3(0, 0.3, -0.06), mats["wood"], Vector3(-0.6, 0, 0))
	_part(f, _box(Vector3(0.08, 0.04, 0.08)), Vector3(0, 0.45, -0.24), mats["leather"])
	_wheels(f, mats, wheels, 0.14, 0.13)
	return f


static func _wheels(f: Node3D, mats: Dictionary, wheels: Array, x: float, z: float) -> void:
	for spot: Vector3 in [Vector3(x, 0.07, z), Vector3(-x, 0.07, z), Vector3(x, 0.07, -z), Vector3(-x, 0.07, -z)]:
		var pivot := Node3D.new()
		pivot.position = spot
		f.add_child(pivot)
		_part(pivot, _cyl(0.07, 0.07, 0.03, 8), Vector3.ZERO, mats["dark"], Vector3(0, 0, PI / 2.0))
		_part(pivot, _box(Vector3(0.032, 0.11, 0.02)), Vector3.ZERO, mats["wood"])
		wheels.append(pivot)


## Bölüğün altında yumuşak gölge (zemine otursun).
static func _shadow(back: float, front: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()   # yassı disk, boyuna uzatılır
	mesh.top_radius = 0.5
	mesh.bottom_radius = 0.5
	mesh.height = 0.004
	mesh.radial_segments = 20
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0, 0, 0, 0.16)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = Vector3(0, 0.012, (front + back) / 2.0)
	instance.scale = Vector3(SPACING * COLUMNS * FIGURE_SCALE * 0.95, 1.0, maxf(front - back, 0.6) + 0.5)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance
