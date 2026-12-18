extends TestCase
## Olay canlandırmaları (EventFx; CLAUDE.md §4.52). Testler kare beklemez: yalnızca eşzamanlı kısım denetlenir.


## Düşüş sürerken gelen ikinci inşaat bitişi yer konumunu havadaki konumdan almaz (Görkem, 2026-12-18: kil arazisi
## 1,6 m havada kalmıştı). Canlandırmanın sonu (kareler) testte görülemez; yer konumu bir kez saklanır.
func test_second_build_done_keeps_ground_position() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var parent := Node3D.new()
	tree.root.add_child(parent)
	var slot := Node3D.new()
	slot.position = Vector3(3.0, 0.0, -2.0)
	parent.add_child(slot)
	EventFx.build_done(parent, slot, 2.0)
	check_approx(slot.position.y, EventFx.SETTLE_DROP, 0.001, "ilk bitiş: kaldırıldı")
	EventFx.build_done(parent, slot, 2.0)   # ilk düşüş bitmeden
	check_approx(EventFx.rest_position(slot).y, 0.0, 0.001, "yer konumu havadaki değil")
	check_approx(slot.position.y, EventFx.SETTLE_DROP, 0.001, "ikinci bitiş de yerin 1,6 m üstünden başlar")
	parent.free()
