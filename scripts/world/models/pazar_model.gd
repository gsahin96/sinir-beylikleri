extends BuildingModel
## Pazar — low-poly, düz renk (stil denemesi). Parçalar ve sözleşme BuildingModel'de.
## Aşamalar (visuals.json › params.stage):
##   1 açık pazar: tenteli tezgâhlar, sandıklar ve çuvallar,
##   2 arasta: kemerli taş çarşı, tek kubbe, önde bir tezgâh,
##   3 bedesten: büyük taş han, iki sıra kemer, dört kubbe, önde tenteler.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_open_market(y)
		2:
			_build_arasta(y)
		3:
			_build_bedesten(y)


## Aşama 1: üç tezgâh (dört direk + eğik tente), mallar.
func _build_open_market(y: float) -> void:
	_stall(Vector3(-1.0, y, -0.9), "roof")
	_stall(Vector3(1.0, y, -0.9), "trim")
	_stall(Vector3(0.0, y, 1.0), "awning")
	for p: Vector3 in [Vector3(-1.5, 0, 0.6), Vector3(1.4, 0, 0.5), Vector3(1.55, 0, 0.9)]:
		_box(Vector3(0.35, 0.3, 0.35), Vector3(p.x, y, p.z), "timber")
	for p: Vector3 in [Vector3(-0.9, 0, 0.3), Vector3(-0.55, 0, 0.35)]:
		_box(Vector3(0.28, 0.35, 0.28), Vector3(p.x, y, p.z), "awning")
	_top = y + 1.6


## Aşama 2: taş arasta, önde üç, yanda iki kemer; düz dam üstünde kurşun kubbe; önde bir tezgâh.
func _build_arasta(y: float) -> void:
	var w := 3.1
	var d := 2.1
	var z := -0.55
	_box(Vector3(w, 1.5, d), Vector3(0, y, z), "stone")
	for x: float in [-1.0, 0.0, 1.0]:
		_arch(Vector3(x, y, z + d / 2.0), 0.55, 1.05, Vector3.BACK)
	for zz: float in [-0.5, 0.5]:
		_arch(Vector3(w / 2.0, y, z + zz), 0.5, 1.0, Vector3.RIGHT)
	_box(Vector3(w + 0.12, 0.14, d + 0.12), Vector3(0, y + 1.5, z), "stone_dark")
	_box(Vector3(1.3, 0.25, 1.3), Vector3(0, y + 1.64, z), "stone")
	_dome(Vector3(0, y + 1.89, z), 0.62, "lead")
	_box(Vector3(0.06, 0.25, 0.06), Vector3(0, y + 1.89 + 0.6, z), "timber")
	_stall(Vector3(0.9, y, 1.25), "roof", 0.9)
	_top = y + 1.89 + 0.85


## Aşama 3: bedesten — iki sıra kemerli büyük taş yapı, 2 × 2 kurşun kubbe, önde tenteler.
func _build_bedesten(y: float) -> void:
	var w := 3.4
	var d := 3.0
	var z := -0.25
	_box(Vector3(w + 0.2, 0.2, d + 0.2), Vector3(0, y, z), "stone_dark")
	var base := y + 0.2
	_box(Vector3(w, 1.75, d), Vector3(0, base, z), "stone")
	for x: float in [-1.15, 0.0, 1.15]:
		_arch(Vector3(x, base, z + d / 2.0), 0.6, 1.1, Vector3.BACK)
	for zz: float in [-0.9, 0.0, 0.9]:
		_arch(Vector3(w / 2.0, base, z + zz), 0.55, 1.05, Vector3.RIGHT)
	# Üst sıra küçük pencereler.
	for x: float in [-1.15, 0.0, 1.15]:
		_window(Vector3(x, base + 1.62, z + d / 2.0), Vector3.BACK, 0.22, 0.28)
	for zz: float in [-0.9, 0.0, 0.9]:
		_window(Vector3(w / 2.0, base + 1.62, z + zz), Vector3.RIGHT, 0.22, 0.28)
	_box(Vector3(w + 0.14, 0.14, d + 0.14), Vector3(0, base + 1.75, z), "trim")
	var roof_y := base + 1.89
	for sx: float in [-0.8, 0.8]:
		for sz: float in [-0.7, 0.7]:
			_box(Vector3(1.4, 0.18, 1.3), Vector3(sx, roof_y, z + sz), "stone")
			_dome(Vector3(sx, roof_y + 0.18, z + sz), 0.55, "lead")
	# Önde tenteler (kemerlerin önüne eğik).
	for x: float in [-1.15, 1.15]:
		_awning(Vector3(x, base + 1.15, z + d / 2.0 + 0.3), 0.8, "awning")
	_top = roof_y + 0.18 + 0.6


## Tezgâh: dört direk, tezgâh tahtası ve öne eğik tente. `bottom_center` tezgâhın ortası.
func _stall(bottom_center: Vector3, awning_color: String, width: float = 1.2) -> void:
	var d := 0.8
	var h := 1.25
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.06, h, 0.06), bottom_center + Vector3(sx * (width / 2.0 - 0.03), 0, sz * (d / 2.0 - 0.03)),
					"timber")
	_box(Vector3(width, 0.1, d * 0.6), bottom_center + Vector3(0, 0.6, -d * 0.15), "timber")
	_box(Vector3(width * 0.8, 0.15, d * 0.4), bottom_center + Vector3(0, 0.7, -d * 0.15), "goods")
	_awning(bottom_center + Vector3(0, h, 0), width + 0.2, awning_color, d + 0.2)


## Öne (+z) doğru eğik ince tente levhası.
func _awning(top_center: Vector3, width: float, material: String, depth: float = 0.6) -> void:
	var instance := _part(_model, Vector3(width, 0.05, depth), top_center, _material(material))
	instance.rotation.x = 0.28
