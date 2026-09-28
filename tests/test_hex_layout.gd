extends TestCase
## Altıgen yerleşim: halka sırası prototiple aynı olmalı (alan numaraları aynı konumlara düşsün).


func test_first_ring_matches_prototype_order() -> void:
	# Prototip: hexRing(1) → (-1,1), (0,1), (1,0), (1,-1), (0,-1), (-1,0)
	var expected: Array[Vector2i] = [Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, -1),
			Vector2i(0, -1), Vector2i(-1, 0)]
	check_eq(HexLayout.ring(1), expected)


func test_two_rings_have_eighteen_unique_cells() -> void:
	var cells := HexLayout.rings(2)
	check_eq(cells.size(), 18)
	var seen := {}
	for c in cells:
		check(not seen.has(c), "tekrarlanan hücre %s" % c)
		seen[c] = true
	for i in 6:
		check_eq(HexLayout.distance(cells[i], Vector2i.ZERO), 1, "iç halka %d" % i)
	for i in range(6, 18):
		check_eq(HexLayout.distance(cells[i], Vector2i.ZERO), 2, "dış halka %d" % i)


func test_second_ring_starts_bottom_left() -> void:
	check_eq(HexLayout.ring(2)[0], Vector2i(-2, 2))
	check_eq(HexLayout.ring(0), [Vector2i.ZERO] as Array[Vector2i])


func test_world_positions() -> void:
	var r := 2.0
	check_eq(HexLayout.to_world(Vector2i.ZERO, r), Vector2.ZERO)
	var right := HexLayout.to_world(Vector2i(1, 0), r)
	check_approx(right.x, 2.0 * sqrt(3.0))
	check_approx(right.y, 0.0)
	var down_left := HexLayout.to_world(Vector2i(-1, 1), r)
	check_approx(down_left.x, -sqrt(3.0))
	check_approx(down_left.y, 3.0)
	# Komşu merkezler arası mesafe = √3 · yarıçap (bitişik altıgenler).
	for c in HexLayout.ring(1):
		check_approx(HexLayout.to_world(c, r).length(), sqrt(3.0) * r)


func test_rings_for_field_count() -> void:
	check_eq(FieldsLayoutDef.rings_for(6), 1)
	check_eq(FieldsLayoutDef.rings_for(18), 2)
	check_eq(FieldsLayoutDef.rings_for(36), 3)
	check_eq(FieldsLayoutDef.rings_for(17), -1)
	check_eq(FieldsLayoutDef.rings_for(20), -1)
