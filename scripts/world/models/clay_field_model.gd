extends FieldModel
## Kil Ocağı (Gemini arazi çizimlerine göre; Görkem'in isteği, 2026-12-12) — 0 çimen lekeli kızıl toprak, su birikintisi,
## 1 çimenli kenarlar arasında küçük kazı çukuru, kürek ve kazma, kil sepetleri, 2 basamaklı büyük çukur, merdivenler,
## kurutma rafları, el arabası, 3 basamaklı ocak + kiremit sundurmaları, kubbeli fırın, tuğla istifleri, kulübe.
## Çukur, ortası delik yükseltilmiş zeminle (_raised_ring) ve iç basamak halkalarıyla kurulur.


func _init() -> void:
	super()
	_plot_layer = "sand"   # arazinin üstü (§4.69)
	colors["plot"] = "#C48A62"
	colors["side_soil"] = "#A65A38"
	colors["side_soil_dark"] = "#83442A"
	colors["side_rock"] = "#6B5244"
	colors["side_stone"] = "#94786A"
	colors["side_grass"] = "#B26A42"
	colors["grass"] = "#7FA552"


func _build_stage(stage: int, y: float) -> void:
	match stage:
		0:
			for i in 5:
				var p := _hex_spot(70 + i, y, 0.3)
				if p.x < 90.0:
					_cylinder(p, lerpf(0.25, 0.4, _rand(i, 6)), 0.012, "clay_patch", 9)
			for i in 9:
				var p := _hex_spot(i, y, 0.3)
				if p.x < 90.0:
					_grass_patch(p, lerpf(0.25, 0.42, _rand(i, 5)), i)
			_cylinder(Vector3(0.1, y, 0.15), 0.3, 0.02, "clay_wall", 7)
			_cylinder(Vector3(0.1, y + 0.005, 0.15), 0.24, 0.02, "water", 7)
			for i in 3:
				_box(Vector3(0.02, 0.18, 0.02), Vector3(0.28 + i * 0.05, y, 0.0 + i * 0.03), "side_grass")
			for i in 4:
				var p := _hex_spot(20 + i, y, 0.3)
				if p.x < 90.0:
					_bush(p, 0.9, i)
			_top = 0.3
		1:
			var pit := Vector3(-0.15, y, -0.05)
			var h := 0.14
			_raised_ring(y, h, pit, 0.68, "plot", "clay_wall")
			_cylinder(pit, 0.7, 0.01, "clay_dark", 12)
			_step(pit, 0.4, 0.68, y, h * 0.5)
			var top := y + h
			for i in 7:
				var p := _hex_spot(i, top, 0.25, [[pit, 0.95, 0.95]])
				if p.x < 90.0:
					_grass_patch(p, lerpf(0.22, 0.35, _rand(i, 5)), i)
			_tools(Vector3(0.5, top, -0.65))
			for p: Vector3 in [Vector3(-0.85, top, -0.75), Vector3(0.75, top, 0.65)]:
				_basket(p)
			_planks_over(Vector3(0.3, top, 0.55), 1.2)
			_mound(Vector3(0.95, top, 0.15), 0.22, 0.14, "clay_light")
			_top = 0.6
		2:
			var pit := Vector3(-0.05, y, 0.0)
			var h := 0.24
			_raised_ring(y, h, pit, 1.12, "plot", "clay_wall")
			_cylinder(pit, 1.14, 0.01, "clay_dark", 14)
			_step(pit, 0.78, 1.12, y, h * 0.66)
			_step(pit, 0.45, 0.78, y, h * 0.33)
			var top := y + h
			_ladder(pit + Vector3(0.0, 0, 0.62), 0.0)
			_ladder(pit + Vector3(-0.6, 0, -0.1), 1.57)
			_mound(pit + Vector3(0.15, 0, -0.1), 0.2, 0.14, "clay_light")
			_barrow(pit + Vector3(-0.15, 0, 0.25))
			for p: Vector3 in [Vector3(-0.95, top, -0.75), Vector3(0.2, top, -1.25), Vector3(1.2, top, -0.25)]:
				_rack(p, 0.0)
			_rack(Vector3(1.05, top, 0.55), 1.57)
			_mound(Vector3(-1.05, top, 0.55), 0.2, 0.13, "clay_light")
			_tools(Vector3(0.55, top, 1.1))
			_top = 0.8
		3:
			var pit := Vector3(0.1, y, 0.1)
			var h := 0.24
			_raised_ring(y, h, pit, 0.85, "plot", "clay_wall")
			_cylinder(pit, 0.87, 0.01, "clay_dark", 14)
			_step(pit, 0.55, 0.85, y, h * 0.6)
			_step(pit, 0.3, 0.55, y, h * 0.3)
			var top := y + h
			_ladder(pit + Vector3(0.1, 0, 0.45), 0.0)
			_barrow(pit + Vector3(-0.1, 0, -0.05))
			# Arkada kiremit sundurması (raflı), solda ikinci sundurma, sağ arkada fırın, sağ önde kulübe.
			_brick_shed(Vector3(-0.35, top, -1.05), 1.0, 0.5)
			_brick_shed(Vector3(-1.1, top, 0.3), 0.5, 0.95)
			_kiln(Vector3(0.85, top, -0.75), 0.3)
			_chimney_stack(Vector3(1.05, top, -0.95))
			_cabin(Vector3(0.95, top, 0.7), 0.5, 0.42, 0.34, true)
			for p: Vector3 in [Vector3(1.2, top, 0.05), Vector3(0.3, top, 1.15), Vector3(-0.55, top, 1.05)]:
				_bricks_stack(p)
			_top = 1.0


## Yassı, düzensiz çimen lekesi (üst üste iki çokgen) ve kenarında ot.
func _grass_patch(c: Vector3, r: float, i: int) -> void:
	_cylinder(c, r, 0.025, "grass", 6)
	_cylinder(c + Vector3(r * 0.45, 0, r * 0.3), r * 0.6, 0.03, "grass", 5)
	_tuft(c + Vector3(-r * 0.3, 0.02, r * 0.2), i)


## Çukurun iç basamağı: `r_in`..`r_out` halkası, `y`'den `h` yüksekliğinde.
func _step(c: Vector3, r_in: float, r_out: float, y: float, h: float) -> void:
	var n := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_top := _color("clay_light")
	var c_wall := _color("clay_wall")
	for k in n:
		var a1 := TAU * k / n
		var a2 := TAU * (k + 1) / n
		var d1 := Vector3(sin(a1), 0, cos(a1))
		var d2 := Vector3(sin(a2), 0, cos(a2))
		var o1 := c + d1 * r_out + Vector3(0, h, 0)
		var o2 := c + d2 * r_out + Vector3(0, h, 0)
		var i1 := c + d1 * r_in + Vector3(0, h, 0)
		var i2 := c + d2 * r_in + Vector3(0, h, 0)
		o1.y = y + h
		o2.y = y + h
		i1.y = y + h
		i2.y = y + h
		for v: Vector3 in [o1, i2, o2, o1, i1, i2]:
			st.set_color(c_top)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
		var b1 := Vector3(i1.x, y, i1.z)
		var b2 := Vector3(i2.x, y, i2.z)
		var wn := -(d1 + d2).normalized()
		for v: Vector3 in [i1, b2, i2, i1, b1, b2]:
			st.set_color(c_wall)
			st.set_normal(wn)
			st.add_vertex(v)
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = _vertex_color_material()
	instance.set_meta(&"keep", true)
	_model.add_child(instance)


## Kürek ve kazma (toprağa saplı).
func _tools(g: Vector3) -> void:
	var handle := _part(_model, Vector3(0.03, 0.48, 0.03), g, _material("timber"))
	handle.rotation.z = 0.3
	_box(Vector3(0.11, 0.13, 0.02), g + Vector3(0.02, -0.02, 0), "iron")
	var pick := _part(_model, Vector3(0.03, 0.42, 0.03), g + Vector3(0.18, 0, 0.1), _material("timber"))
	pick.rotation.x = -0.3
	_box(Vector3(0.24, 0.035, 0.035), g + Vector3(0.18, 0.38, -0.02), "iron")


## Kil dolu hasır sepet.
func _basket(g: Vector3) -> void:
	_cylinder(g, 0.12, 0.13, "thatch", 8)
	_cylinder(g + Vector3(0, 0.1, 0), 0.1, 0.05, "clay_light", 8)


## Çukurun ağzına uzanan tahtalar.
func _planks_over(g: Vector3, length: float) -> void:
	for k in 3:
		var plank := _part(_model, Vector3(length * 0.45, 0.03, 0.1), g + Vector3(-k * 0.05, 0, k * 0.12 - 0.12),
				_material("plank" if k % 2 == 0 else "log"))
		plank.rotation.y = 0.55


## Basamağa dayalı merdiven (`yaw`).
func _ladder(g: Vector3, yaw: float) -> void:
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(dir.z, 0, -dir.x)
	for s: float in [-0.07, 0.07]:
		var rail := _part(_model, Vector3(0.025, 0.42, 0.025), g + side * s, _material("timber"))
		rail.rotation = Vector3(0.45 * (1.0 if yaw == 0.0 else 0.0), yaw, 0.45 * (0.0 if yaw == 0.0 else -1.0))
	for k in 4:
		var rung := _part(_model, Vector3(0.16, 0.02, 0.02), g + Vector3(0, 0.08 + k * 0.09, 0) - dir * (0.04 + k * 0.04),
				_material("timber"))
		rung.rotation.y = yaw


## Kil arabası.
func _barrow(g: Vector3) -> void:
	_box(Vector3(0.32, 0.12, 0.22), g + Vector3(0, 0.1, 0), "timber")
	_mound(g + Vector3(0, 0.22, 0), 0.13, 0.08, "clay_light")
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.07
	wheel.bottom_radius = 0.07
	wheel.height = 0.03
	wheel.radial_segments = 8
	var w := _mesh(_model, wheel, g + Vector3(0.2, 0.07, 0), _material("timber"))
	w.rotation.x = PI / 2.0
	for sz: float in [-0.07, 0.07]:
		_box(Vector3(0.28, 0.025, 0.025), g + Vector3(-0.28, 0.16, sz), "timber")


## Kurutma rafı: dört direk, üç kat raf, üstünde kerpiç/tuğla (`yaw` 0: x boyunca).
func _rack(g: Vector3, yaw: float) -> void:
	var w := 0.5
	var along := Vector3(cos(yaw), 0, -sin(yaw))
	var across := Vector3(sin(yaw), 0, cos(yaw))
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_box(Vector3(0.035, 0.42, 0.035), g + along * s * w / 2.0 + across * t * 0.09, "timber")
	for level: float in [0.12, 0.25, 0.38]:
		var shelf := _part(_model, Vector3(w + 0.04, 0.02, 0.2), g + Vector3(0, level, 0), _material("timber"))
		shelf.rotation.y = yaw
		for k in 4:
			var brick := _part(_model, Vector3(0.09, 0.04, 0.14), g + Vector3(0, level + 0.02, 0) + along * (k - 1.5) * 0.12,
					_material("brick" if k % 2 == 0 else "clay_light"))
			brick.rotation.y = yaw


## Kiremit çatılı açık sundurma, altında tuğla rafları.
func _brick_shed(c: Vector3, w: float, d: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.06, 0.48, 0.06), c + Vector3(sx * (w / 2.0 - 0.03), 0, sz * (d / 2.0 - 0.03)), "timber")
	_gable(w + 0.14, d + 0.14, 0.22, c.y + 0.48, Vector3(c.x, 0, c.z), d > w, "roof", "timber")
	var long_x := w >= d
	for k in 2:
		var offset := (k - 0.5) * (minf(w, d) * 0.45)
		_rack(c + (Vector3(0, 0, offset) if long_x else Vector3(offset, 0, 0)), 0.0 if long_x else 1.57)


## Fırının yanında tuğla baca (tüter).
func _chimney_stack(g: Vector3) -> void:
	_box(Vector3(0.16, 0.6, 0.16), g, "brick")
	_box(Vector3(0.2, 0.05, 0.2), g + Vector3(0, 0.6, 0), "clay_wall")
	_smoke(g + Vector3(0, 0.68, 0), 0.6)


## Palet üstünde tuğla istifi.
func _bricks_stack(g: Vector3) -> void:
	_box(Vector3(0.36, 0.04, 0.3), g, "timber")
	for k in 3:
		_box(Vector3(0.32 - k * 0.04, 0.07, 0.26 - k * 0.03), g + Vector3(0, 0.04 + k * 0.07, 0),
				"brick" if k % 2 == 0 else "clay_wall")
