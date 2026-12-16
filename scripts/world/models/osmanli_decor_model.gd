extends OttomanModel
## Osmanlı köyünün meydan ve sokak dekorları (2026-12-16; visuals.json › village_town.params.decor; BuildingModel
## build_decor): taş bilezikli çıkrıklı kuyu, çizgili tenteli tezgâh, ahşap sedir, demir fener; öbür türler ortak.


func _decor_well(_item: Dictionary) -> void:
	_box(Vector3(0.9, 0.06, 0.9), Vector3.ZERO, "stone")   # taş döşeme
	_well(Vector3(0, 0.06, 0))
	_bench(Vector3(0, 0.06, 0.38), true, 0.45)


func _decor_bench(_item: Dictionary) -> void:
	_bench(Vector3.ZERO, true, 0.75)
