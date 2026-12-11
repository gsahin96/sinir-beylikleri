extends FieldModel
## Araziler görünümünün ortasındaki köy altıgeni: köyün low-poly minyatürü (tıklanınca Köy'e geçilir).
## İznik mavisi altıgen kenar, içinde çayır; ortada Merkez Konak'ın küçüğü (aşaması Konak modelinin
## aşamasıyla aynı), çevresinde evler (sayı inşa edilmiş bina sayısından), ağaçlar, kapıya giden yol ve
## Sur inşa edildiyse aşamasına göre minyatür sur (ahşap çit / mazgallı taş / yuvarlak burçlu).
## info'da ek olarak: `konak_stage` (0–3), `wall_stage` (0–3), `buildings_built` (seviyesi > 0 olan bina sayısı),
## `civ` (Roma: kırmızı kenar, Forum minyatürü (villa / bazilika / tapınak), kiremit çatılı evler, krem taş sur).
## params: houses_min, houses_max, buildings_per_house → ev = sınırla(houses_min + inşa edilmiş /
## buildings_per_house, houses_min, houses_max).

## Minyatür surun yarıçapı (altıgenin iç çemberine oranı) ve kapı açıklığının yarı açısı.
const WALL_RATIO := 0.84
const GATE_HALF_ANGLE := 0.32
## Etiketin minyatürün tepesinden yüksekliği (m).
const LABEL_OFFSET := 0.25

var _key := ""
var _wall_stage := 0
var _houses := 0
var _roman := false
var _viking := false
var _japan := false


func apply_visual(info: Dictionary) -> void:
	var params: Dictionary = info.get("params", {})
	_wall_stage = int(info.get("wall_stage", 0))
	var houses_min := int(params.get("houses_min", 2))
	_houses = clampi(houses_min + floori(int(info.get("buildings_built", 0))
			/ maxf(1.0, float(params.get("buildings_per_house", 2)))), houses_min, int(params.get("houses_max", 8)))
	var konak_stage := clampi(int(info.get("konak_stage", 1)), 1, 3)
	_roman = str(info.get("civ", "")) == "roma"
	_viking = str(info.get("civ", "")) == "viking"
	_japan = str(info.get("civ", "")) == "japon"
	_apply_civ_skin(str(info.get("civ", "")))
	if not _viking and not _japan:
		colors["trim"] = "#9B1B1B" if _roman else "#1F4E9C"
	var key := "%d|%d|%d|%s|%s|%s" % [konak_stage, _wall_stage, _houses, _roman, _viking, _japan]
	if key != _key:
		_key = key
		_built_stage = -1
	var merged := params.duplicate()
	merged["stage"] = konak_stage
	var full := info.duplicate()
	full["params"] = merged
	super.apply_visual(full)
	# Etiket minyatürün hemen üstünde (arkadaki alanın üstüne taşmasın).
	_label.position.y = ground_height + _top + LABEL_OFFSET


func _plot_color(_level: int) -> Color:
	return _color("trim")


func _label_text(info: Dictionary, _level: int, _constructing: bool) -> String:
	return "%s\nKöye gir" % info.get("name", "Köy")


func _build_stage(stage: int, y: float) -> void:
	var inner := _inner()
	# Çayır (mavi kenar görünür kalır) ve kapıya (+z) giden toprak yol.
	_mesh(_model, _hex_mesh(_radius * 0.9, 0.04), Vector3(0, y + 0.02, 0), _material("grass"))
	y += 0.04
	_box(Vector3(0.2, 0.012, inner * 0.95), Vector3(0, y, inner * 0.5), "earth")
	_box(Vector3(inner * 1.3, 0.012, 0.16), Vector3(0, y, -0.05), "earth")
	var top := 0.0
	if _roman:
		top = _mini_forum(stage, y)
	elif _viking:
		top = _mini_langhus(stage, y)
	elif _japan:
		top = _mini_tenshu(stage, y)
	else:
		top = _mini_konak(stage, y)
	_place_houses(y)
	if _wall_stage > 0:
		top = maxf(top, _mini_wall(_wall_stage, y))
	_top = top + 0.04


# --- Konak ---

## Konak'ın küçüğü; döndürdüğü: en yüksek nokta.
func _mini_konak(stage: int, y: float) -> float:
	match stage:
		1:
			_box(Vector3(0.66, 0.08, 0.56), Vector3(0, y, 0), "stone")
			_box(Vector3(0.6, 0.36, 0.5), Vector3(0, y + 0.08, 0), "plaster")
			_mini_windows(Vector3.ZERO, 0.6, 0.5, y + 0.3, 2)
			_mini_door(Vector3(0.1, y + 0.08, 0.25), Vector3.BACK)
			_roof(0.76, 0.66, 0.24, y + 0.44)
			_box(Vector3(0.08, 0.2, 0.08), Vector3(-0.16, y + 0.52, -0.1), "stone_dark")
			return y + 0.72
		2:
			_box(Vector3(0.72, 0.3, 0.62), Vector3(0, y, 0), "stone")
			_mini_door(Vector3(0, y, 0.31), Vector3.BACK)
			_box(Vector3(0.82, 0.03, 0.72), Vector3(0.04, y + 0.3, 0.04), "timber")
			_box(Vector3(0.8, 0.3, 0.7), Vector3(0.04, y + 0.33, 0.04), "plaster")
			_mini_windows(Vector3(0.04, 0, 0.04), 0.8, 0.7, y + 0.56, 3)
			_roof(0.98, 0.88, 0.26, y + 0.63, Vector3(0.04, 0, 0.04))
			_box(Vector3(0.08, 0.22, 0.08), Vector3(-0.2, y + 0.72, -0.16), "stone_dark")
			return y + 0.95
		_:
			_box(Vector3(0.86, 0.06, 0.76), Vector3(0, y, 0), "stone_dark")
			_box(Vector3(0.8, 0.32, 0.7), Vector3(0, y + 0.06, 0), "stone")
			for x: float in [-0.15, 0.15]:
				_mini_door(Vector3(x, y + 0.06, 0.35), Vector3.BACK)
			_box(Vector3(0.86, 0.03, 0.76), Vector3(0, y + 0.38, 0), "trim")
			_box(Vector3(0.84, 0.34, 0.74), Vector3(0, y + 0.41, 0), "plaster")
			_mini_windows(Vector3.ZERO, 0.84, 0.74, y + 0.66, 3)
			# Cumba: ön yüzde, üst katta çıkma.
			_box(Vector3(0.36, 0.28, 0.14), Vector3(0, y + 0.44, 0.43), "plaster")
			_box(Vector3(0.38, 0.03, 0.16), Vector3(0, y + 0.72, 0.43), "timber")
			_box(Vector3(0.12, 0.09, 0.02), Vector3(0, y + 0.55, 0.5), "glass")
			_roof(1.06, 0.96, 0.3, y + 0.75)
			for x: float in [-0.26, 0.24]:
				_box(Vector3(0.08, 0.24, 0.08), Vector3(x, y + 0.85, -0.2), "stone_dark")
			_box(Vector3(0.02, 0.3, 0.02), Vector3(0.3, y + 0.9, 0.2), "timber")
			_box(Vector3(0.14, 0.09, 0.012), Vector3(0.37, y + 1.1, 0.2), "flag")
			return y + 1.24


## Forum'un küçüğü (Roma): 1 aşı boyalı villa, 2 sütunlu bazilika, 3 kaide üstünde tapınak; en yüksek nokta.
func _mini_forum(stage: int, y: float) -> float:
	match stage:
		1:
			_box(Vector3(0.62, 0.06, 0.52), Vector3(0, y, 0), "stone")
			_box(Vector3(0.56, 0.34, 0.46), Vector3(0, y + 0.06, 0), "plaster")
			_mini_door(Vector3(0.1, y + 0.06, 0.23), Vector3.BACK)
			_gable(0.68, 0.58, 0.2, y + 0.4, Vector3.ZERO, false, "roof", "plaster")
			return y + 0.62
		2:
			_box(Vector3(0.74, 0.06, 0.78), Vector3(0, y, 0.05), "marble")
			_box(Vector3(0.66, 0.46, 0.5), Vector3(0, y + 0.06, -0.08), "marble")
			_box(Vector3(0.67, 0.1, 0.51), Vector3(0, y + 0.06, -0.08), "roman_red")
			_colonnade(Vector3(-0.28, y + 0.06, 0.3), Vector3(0.28, y + 0.06, 0.3), 4, 0.46, 0.035)
			_gable(0.76, 0.84, 0.24, y + 0.52, Vector3(0, 0, 0.05), true, "roof", "marble")
			return y + 0.78
		_:
			_box(Vector3(0.8, 0.14, 0.86), Vector3(0, y, 0.0), "marble")
			_box(Vector3(0.6, 0.5, 0.44), Vector3(0, y + 0.14, -0.14), "marble")
			_colonnade(Vector3(-0.3, y + 0.14, 0.3), Vector3(0.3, y + 0.14, 0.3), 5, 0.5, 0.035)
			_box(Vector3(0.74, 0.05, 0.82), Vector3(0, y + 0.64, 0.0), "roman_red")
			_box(Vector3(0.76, 0.03, 0.84), Vector3(0, y + 0.69, 0.0), "gold")
			_gable(0.8, 0.88, 0.26, y + 0.72, Vector3.ZERO, true, "roof", "marble")
			_box(Vector3(0.02, 0.3, 0.02), Vector3(0.32, y + 0.14, 0.42), "timber")
			_box(Vector3(0.1, 0.14, 0.012), Vector3(0.32, y + 0.3, 0.43), "roman_red")
			return y + 0.98


## Langhus'un küçüğü (Vikingler): 1 uzun ev, 2 daha uzun ev + yan ambar, 3 büyük salon, ejder başları, sancak;
## en yüksek nokta.
func _mini_langhus(stage: int, y: float) -> float:
	var length: float = [0.7, 0.9, 1.0][stage - 1]
	var h: float = [0.26, 0.3, 0.36][stage - 1]
	_box(Vector3(length, h, 0.4), Vector3(0, y, 0), "plaster")
	for x: float in [-length / 2.0, length / 2.0]:
		_box(Vector3(0.03, h, 0.03), Vector3(x, y, 0.2), "timber")
	_mini_door(Vector3(0.1, y, 0.2), Vector3.BACK)
	_gable(length + 0.1, 0.52, 0.3, y + h, Vector3.ZERO, false, "roof", "timber")
	var top := y + h + 0.3
	if stage >= 3:
		for x: float in [-1.0, 1.0]:
			_box(Vector3(0.04, 0.12, 0.04), Vector3(x * (length / 2.0 + 0.04), top - 0.04, 0), "timber")
		_box(Vector3(0.02, 0.32, 0.02), Vector3(0.36, y, 0.28), "timber")
		_box(Vector3(0.12, 0.09, 0.012), Vector3(0.43, y + 0.22, 0.28), "trim")
	if stage >= 2:
		_box(Vector3(0.24, 0.18, 0.2), Vector3(-0.3, y, -0.32), "plaster")
		_gable(0.3, 0.26, 0.12, y + 0.18, Vector3(-0.3, 0, -0.32), true, "roof_dark", "timber")
	return top + (0.1 if stage >= 3 else 0.0)


## Tenshu'nun küçüğü: aşama kadar kat (1: tek katlı köşk, 3: üç katlı kale); 2+ yanında küçük torii.
func _mini_tenshu(stage: int, y: float) -> float:
	var top := _jp_keep(Vector3(0, y, -0.05), stage, 0.42, 0.34)
	if stage >= 2:
		_torii(Vector3(0.36, y, 0.3), 0.2, 0.16)
	return top


## +z ve +x yüzlerinde küçük pencereler (kamera bu yüzleri görür); `top` pencerelerin üstü.
func _mini_windows(offset: Vector3, w: float, d: float, top: float, count: int) -> void:
	for i in count:
		var t := (i + 0.5) / count - 0.5
		_box(Vector3(0.07, 0.09, 0.02), offset + Vector3(t * w * 0.8, top - 0.09, d / 2.0 + 0.005), "glass")
		if i < count - 1:
			_box(Vector3(0.02, 0.09, 0.07), offset + Vector3(w / 2.0 + 0.005, top - 0.09, (t + 0.5 / count) * d * 0.7), "glass")


func _mini_door(bottom: Vector3, facing: Vector3) -> void:
	var size := Vector3(0.1, 0.16, 0.02) if facing == Vector3.BACK else Vector3(0.02, 0.16, 0.1)
	_box(size, bottom + facing * 0.005, "door")


# --- Evler ve ağaçlar ---

## Evler Konak'ın çevresinde, sur halkasının içinde, yolların üstüne gelmeden; boş kalan yerlerin birkaçına ağaç.
func _place_houses(y: float) -> void:
	var inner := _inner()
	var spots: Array[Vector3] = []
	var slots := 10
	for i in slots:
		# Yolların (±z, ±x ekseni boyunca) arasında kalan açılar; biraz tohumlu oynatılır.
		var a := TAU * (i + 0.5) / slots + (_rand(i, 71) - 0.5) * 0.25
		var r := lerpf(inner * 0.5, inner * 0.68, _rand(i, 72))
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		if absf(p.x) < 0.22 and p.z > 0.0:
			continue  # kapı yolu
		if absf(p.z + 0.05) < 0.2:
			continue  # yan yol
		spots.append(p)
	# Evler önce sabit sırayla (her açılışta aynı), kalan yerlere ağaç.
	var order := range(spots.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _rand(a, 73) < _rand(b, 73))
	for k in order.size():
		var p := spots[order[k]]
		if k < _houses:
			_mini_house(p, order[k])
		elif k < _houses + 3:
			_tree(p, 0.45, k % 2 == 0)


## Küçük ev: badanalı gövde, ahşap dikmeler, kırma çatı (renk tohumlu), kameraya bakan kapı.
func _mini_house(p: Vector3, i: int) -> void:
	var w := 0.26 + _rand(i, 81) * 0.08
	var d := 0.22 + _rand(i, 82) * 0.06
	var h := 0.18 + _rand(i, 83) * 0.05
	_box(Vector3(w, h, d), p, "plaster")
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.025, h, 0.025), p + Vector3(sx * w / 2.0, 0, d / 2.0), "timber")
	_box(Vector3(0.06, 0.11, 0.015), p + Vector3(w * 0.2, 0, d / 2.0 + 0.005), "door")
	_box(Vector3(0.05, 0.05, 0.015), p + Vector3(-w * 0.2, h * 0.5, d / 2.0 + 0.005), "glass")
	if _japan:
		_box(Vector3(w + 0.01, h * 0.45, d + 0.01), p, "timber")
		_gable(w + 0.1, d + 0.1, 0.11, p.y + h, Vector3(p.x, 0, p.z), _rand(i, 85) < 0.5, "roof", "plaster")
	elif _roman or _viking:
		_gable(w + 0.08, d + 0.08, 0.12, p.y + h, Vector3(p.x, 0, p.z), _rand(i, 85) < 0.5,
				"roof" if _rand(i, 84) < 0.6 else "roof_dark", "plaster")
	else:
		_roof(w + 0.08, d + 0.08, 0.13, p.y + h, Vector3(p.x, 0, p.z), "roof" if _rand(i, 84) < 0.6 else "roof_dark")


# --- Sur ---

## Minyatür sur halkası, kapı +z'de; döndürdüğü: en yüksek nokta.
func _mini_wall(stage: int, y: float) -> float:
	var r := _inner() * WALL_RATIO
	var segments := 28
	var h := 0.2 if stage == 1 else (0.22 if stage == 2 else 0.3)
	var gate := PI / 2.0
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var mid := (a0 + a1) / 2.0
		if absf(wrapf(mid - gate, -PI, PI)) < GATE_HALF_ANGLE:
			continue
		var p0 := Vector3(cos(a0) * r, y, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, y, sin(a1) * r)
		if _japan and stage >= 2:
			_jp_wall(p0, p1, h * 0.75, 0.1)
			continue
		if stage == 1 or _viking:
			if _viking and stage >= 2:
				var bank := _part(_model, Vector3(p0.distance_to(p1) + 0.03, 0.05 * stage, 0.12), (p0 + p1) / 2.0,
						_material("earth"))
				bank.rotation.y = atan2(-(p1.z - p0.z), p1.x - p0.x)
			for k in 3:
				var p := p0.lerp(p1, (k + 0.5) / 3.0)
				if _viking and stage >= 2:
					p.y += 0.05 * stage
				_cylinder(p, 0.03, h, "timber", 5)
				_cone(p + Vector3(0, h, 0), 0.03, 0.05, "timber", 5)
			continue
		var length := p0.distance_to(p1)
		var yaw := atan2(-(p1.z - p0.z), p1.x - p0.x)
		var piece := _part(_model, Vector3(length + 0.03, h, 0.08), (p0 + p1) / 2.0, _material("stone"))
		piece.rotation.y = yaw
		_merlons(p0, p1, y + h, "stone", 0.05, 0.12)
	# Kuleler: kapının iki yanında ve çevrede.
	var tower_top := y + h
	for side: float in [-1.0, 1.0]:
		tower_top = maxf(tower_top, _mini_tower(stage, gate + side * (GATE_HALF_ANGLE + 0.05), r, y, h))
	for a: float in [gate + PI * 0.5, gate + PI, gate + PI * 1.5]:
		tower_top = maxf(tower_top, _mini_tower(stage, a, r, y, h))
	return tower_top


func _mini_tower(stage: int, a: float, r: float, y: float, h: float) -> float:
	var p := Vector3(cos(a) * r, y, sin(a) * r)
	if _japan and stage >= 2:
		_jp_yagura(p, h + 0.2 + 0.06 * stage, 0.12)
		return y + h + 0.4 + 0.06 * stage
	match 1 if _viking else stage:
		1:
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_box(Vector3(0.025, 0.36, 0.025), p + Vector3(sx * 0.06, 0, sz * 0.06), "timber")
			_box(Vector3(0.16, 0.05, 0.16), p + Vector3(0, 0.3, 0), "timber")
			_cone(p + Vector3(0, 0.35, 0), 0.12, 0.1, "roof", 4)
			return y + 0.45
		2:
			_box(Vector3(0.16, h + 0.14, 0.16), p, "stone")
			_merlons(p + Vector3(-0.08, 0, 0.08), p + Vector3(0.08, 0, 0.08), y + h + 0.14, "stone", 0.04, 0.08)
			return y + h + 0.18
		_:
			_cylinder(p, 0.09, h + 0.16, "stone", 8)
			if _roman:
				_cylinder(p + Vector3(0, (h + 0.16) * 0.55, 0), 0.093, 0.03, "roman_red", 8)
			_cone(p + Vector3(0, h + 0.16, 0), 0.11, 0.16, "roof", 8)
			return y + h + 0.32
