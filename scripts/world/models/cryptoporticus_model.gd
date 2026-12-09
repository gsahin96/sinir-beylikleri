extends RomanModel
## Cryptoporticus (Roma'da Sığınak): eşkıyadan saklanan mal için yer altı dehlizi. Referans:
## assets/buildings/roma/siginak_1..3.png. Aşamalar: 1 çimenli höyük, ahşap kapak, sandık; 2 taş çerçeveli inen
## merdiven ve kapı, tepede küçük havalandırma; 3 büyük taş kaide, kemerli giriş ve merdiven, kemerli havalandırma
## sırası, tepede küçük tapınakçık, fıçılar.


func _build_stage(stage: int, y: float) -> void:
	match stage:
		1:
			_build_hatch(y)
		2:
			_build_stair(y)
		3:
			_build_crypt(y)


func _build_hatch(y: float) -> void:
	_mound(Vector3(-0.2, y, -0.2), 1.45, 0.55, "grass")
	# Ön yamaçta, yamaca yaslı ahşap kapak.
	var hatch := _part(_model, Vector3(0.85, 0.07, 0.7), Vector3(0.1, y + 0.36, 0.72), _material("timber"))
	hatch.rotation.x = 0.45
	for i in 3:
		var plank := _part(_model, Vector3(0.87, 0.03, 0.05), Vector3(0.1, y + 0.47 - i * 0.12, 0.5 + i * 0.24),
				_material("door"))
		plank.rotation.x = 0.45
	_crates([Vector3(1.1, y, 0.5)], 0.32, "timber")
	_top = 0.65


func _build_stair(y: float) -> void:
	# Alçak taş duvarla çevrili höyük.
	var h := 0.5
	_box(Vector3(2.8, h, 2.4), Vector3(-0.15, y, -0.4), "stone")
	_box(Vector3(2.9, 0.06, 2.5), Vector3(-0.15, y + h, -0.4), "stone_dark")
	_mound(Vector3(-0.2, y + h, -0.45), 1.25, 0.45, "grass")
	# Önde taş çerçeveli kemerli kapı, önünde basamaklar ve korkuluk.
	var gate := Vector3(0.3, y, 0.8)
	_box(Vector3(0.95, 0.85, 0.22), gate, "marble")
	_arch(gate + Vector3(0, 0, 0.11), 0.46, 0.7, Vector3.BACK, "door")
	_steps(gate + Vector3(0, 0, 0.7), 0.7, 2, 0.06, 0.2)
	_box(Vector3(0.06, 0.45, 0.06), gate + Vector3(0.55, 0, 0.55), "timber")
	_box(Vector3(0.06, 0.06, 0.6), gate + Vector3(0.55, 0.42, 0.3), "timber")
	# Tepede kare havalandırma bacası.
	_box(Vector3(0.34, 0.32, 0.34), Vector3(-0.55, y + h + 0.3, -0.7), "stone")
	_box(Vector3(0.44, 0.06, 0.44), Vector3(-0.55, y + h + 0.62, -0.7), "stone_dark")
	_gable(0.46, 0.46, 0.14, y + h + 0.68, Vector3(-0.55, 0, -0.7), true, "roof", "stone")
	_amphora(Vector3(1.15, y, 1.0))
	_amphora(Vector3(1.35, y, 0.75))
	_top = 1.0


func _build_crypt(y: float) -> void:
	var h := 0.85
	# Taş kaide (yarısı toprağa gömülü dehliz), üstü çimenli.
	_box(Vector3(3.0, h, 2.4), Vector3(-0.1, y, -0.35), "stone")
	_box(Vector3(2.7, 0.08, 2.1), Vector3(-0.1, y + h, -0.35), "grass")
	_box(Vector3(3.1, 0.08, 2.5), Vector3(-0.1, y + h - 0.12, -0.35), "stone_dark")
	# Önde kemerli giriş ve yukarı çıkan merdiven.
	_box(Vector3(1.0, 1.15, 0.3), Vector3(0.3, y, 0.9), "marble")
	_arch(Vector3(0.3, y, 1.05), 0.5, 0.85, Vector3.BACK, "door")
	_steps(Vector3(0.3, y, 1.55), 0.8, 3, 0.08, 0.16)
	# Kemerli havalandırma sırası (ön ve sağ yüz).
	for x: float in [-1.2, -0.6]:
		_arch(Vector3(x, y + 0.3, 0.85), 0.22, 0.32, Vector3.BACK, "glass")
	for z: float in [-1.1, -0.4]:
		_arch(Vector3(1.4, y + 0.3, z), 0.22, 0.32, Vector3.RIGHT, "glass")
	# Köşe payeleri ve tepede kemerli havalandırma başlıkları.
	for p: Vector3 in [Vector3(-1.55, y, 0.8), Vector3(1.35, y, 0.8), Vector3(1.35, y, -1.5)]:
		_box(Vector3(0.3, h + 0.25, 0.3), p, "stone_dark")
	for p: Vector3 in [Vector3(0.3, y + h + 0.08, -0.4), Vector3(0.9, y + h + 0.08, -1.0)]:
		_box(Vector3(0.36, 0.22, 0.3), p, "stone")
		_arch(p + Vector3(0, 0, 0.15), 0.2, 0.2, Vector3.BACK, "glass")
	# Tepede küçük tapınakçık.
	var shrine := Vector3(-0.6, y + h + 0.08, -0.9)
	_box(Vector3(0.7, 0.08, 0.6), shrine, "marble")
	_colonnade(shrine + Vector3(-0.26, 0.08, 0.22), shrine + Vector3(0.26, 0.08, 0.22), 2, 0.45, 0.05)
	_box(Vector3(0.55, 0.45, 0.3), shrine + Vector3(0, 0.08, -0.1), "marble")
	_gable(0.75, 0.65, 0.22, shrine.y + 0.53, Vector3(shrine.x, 0, shrine.z), true, "roof", "marble")
	for p: Vector3 in [Vector3(1.15, y, 1.2), Vector3(1.45, y, 0.95)]:
		_barrel(p)
	_amphora(Vector3(-0.6, y, 1.25))
	_top = h + 0.85
