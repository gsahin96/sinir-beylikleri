extends BuildingModel
## Merkez Konak — low-poly, düz renk (stil denemesi). Parçalar ve sözleşme BuildingModel'de.
## Aşamalar (visuals.json › params.stage): 1 küçük ev, 2 iki katlı konak, 3 cumbalı büyük konak.


# --- Aşamalar ---

func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_small_house(y)
		2:
			_build_two_story(y)
		3:
			_build_grand(y)


## Aşama 1: taş temel, badanalı tek kat, köşe dikmeleri, kırma çatı, baca.
func _build_small_house(y: float) -> void:
	var w := 2.6
	var d := 2.2
	_box(Vector3(w + 0.2, 0.35, d + 0.2), Vector3(0, y, 0), "stone")
	y += 0.35
	var wall_h := 1.5
	_box(Vector3(w, wall_h, d), Vector3(0, y, 0), "plaster")
	_timber_frame(w, d, y, wall_h)
	_door(Vector3(0.35, y, d / 2.0), 0.6, 1.05, Vector3.BACK)
	_window(Vector3(-0.75, y + 0.7, d / 2.0), Vector3.BACK)
	_window(Vector3(w / 2.0, y + 0.7, -0.4), Vector3.RIGHT)
	_window(Vector3(w / 2.0, y + 0.7, 0.5), Vector3.RIGHT)
	y += wall_h
	_roof(w + 0.6, d + 0.6, 0.9, y)
	_box(Vector3(0.3, 0.8, 0.3), Vector3(-0.6, y + 0.35, -0.4), "stone_dark")
	_top = y + 1.15


## Aşama 2: taş zemin kat, önde hafif çıkmalı badanalı üst kat, kiriş kuşağı, geniş saçaklı çatı.
func _build_two_story(y: float) -> void:
	var w := 3.0
	var d := 2.6
	_box(Vector3(w, 1.35, d), Vector3(0, y, 0), "stone")
	_door(Vector3(0.0, y, d / 2.0), 0.75, 1.1, Vector3.BACK)
	_window(Vector3(w / 2.0, y + 0.55, -0.5), Vector3.RIGHT, 0.3, 0.4)
	_window(Vector3(w / 2.0, y + 0.55, 0.6), Vector3.RIGHT, 0.3, 0.4)
	y += 1.35
	# Üst kat öne ve sağa 0.2 m taşar (çıkma).
	var uw := w + 0.3
	var ud := d + 0.3
	var shift := Vector3(0.15, 0, 0.15)
	_box(Vector3(uw + 0.1, 0.12, ud + 0.1), Vector3(shift.x, y, shift.z), "timber")
	y += 0.12
	var upper_h := 1.35
	_box(Vector3(uw, upper_h, ud), Vector3(shift.x, y, shift.z), "plaster")
	_timber_frame(uw, ud, y, upper_h, shift)
	for x: float in [-0.95, 0.0, 0.95]:
		_window(Vector3(shift.x + x, y + 0.6, shift.z + ud / 2.0), Vector3.BACK)
	for z: float in [-0.7, 0.4]:
		_window(Vector3(shift.x + uw / 2.0, y + 0.6, shift.z + z), Vector3.RIGHT)
	y += upper_h
	_roof(uw + 0.8, ud + 0.8, 1.0, y, shift)
	_box(Vector3(0.32, 0.9, 0.32), Vector3(-0.8, y + 0.4, -0.6), "stone_dark")
	_top = y + 1.3


## Aşama 3: geniş taş zemin kat, iki kemerli kapı, cumbalı üst kat, İznik mavisi kuşak, iki baca.
func _build_grand(y: float) -> void:
	var w := 3.3
	var d := 2.9
	_box(Vector3(w + 0.2, 0.25, d + 0.2), Vector3(0, y, 0), "stone_dark")
	y += 0.25
	_box(Vector3(w, 1.35, d), Vector3(0, y, 0), "stone")
	_door(Vector3(-0.55, y, d / 2.0), 0.7, 1.1, Vector3.BACK)
	_door(Vector3(0.55, y, d / 2.0), 0.7, 1.1, Vector3.BACK)
	_door(Vector3(w / 2.0, y, 0.2), 0.7, 1.1, Vector3.RIGHT)
	y += 1.35
	_box(Vector3(w + 0.25, 0.1, d + 0.25), Vector3(0, y, 0), "trim")
	y += 0.1
	var uw := w + 0.2
	var ud := d + 0.2
	var upper_h := 1.45
	_box(Vector3(uw, upper_h, ud), Vector3(0, y, 0), "plaster")
	_timber_frame(uw, ud, y, upper_h)
	for z: float in [-0.95, 0.0, 0.95]:
		_window(Vector3(uw / 2.0, y + 0.65, z), Vector3.RIGHT)
	for x: float in [-1.25, 1.25]:
		_window(Vector3(x, y + 0.65, ud / 2.0), Vector3.BACK)
	# Cumba: ön yüzün ortasında dışa taşan kutu; ana çatının saçağı altında kalır, altında ahşap payandalar.
	var bay_w := 1.5
	var bay_d := 0.4
	var bay_z := ud / 2.0 + bay_d / 2.0
	_box(Vector3(bay_w + 0.06, 0.14, bay_d + 0.06), Vector3(0, y + 0.05, bay_z), "timber")
	_box(Vector3(bay_w, upper_h - 0.19, bay_d), Vector3(0, y + 0.19, bay_z), "plaster")
	_box(Vector3(bay_w + 0.06, 0.1, bay_d + 0.06), Vector3(0, y + upper_h - 0.1, bay_z), "timber")
	for x: float in [-0.4, 0.4]:
		_window(Vector3(x, y + 0.85, bay_z + bay_d / 2.0), Vector3.BACK, 0.28, 0.5)
	for x: float in [-0.6, 0.6]:
		_box(Vector3(0.1, 0.4, 0.1), Vector3(x, y - 0.35, ud / 2.0 + 0.08), "timber")
		_box(Vector3(0.1, 0.1, bay_d), Vector3(x, y - 0.05, bay_z), "timber")
	y += upper_h
	_roof(uw + 0.9, ud + 0.9, 1.15, y)
	for x: float in [-1.0, 1.0]:
		_box(Vector3(0.32, 1.0, 0.32), Vector3(x, y + 0.45, -0.75), "stone_dark")
	_top = y + 1.45
