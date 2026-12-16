class_name VillagePlan
extends RefCounted
## Köy yerleşiminin geometrisi (yalnızca görsel; village_layout.json): binanın baktığı yön ve döndürülmüş arsanın
## kapladığı alan. Görkem'in isteği (2026-12-16): binalar sokağa ve meydana dönük, arsalar binaya göre büyük/küçük.
## Modellerin ön yüzü +z'dir (kapılar orada); yön y ekseni etrafında, +z'den +x'e doğru.

## Yol üzerinde örnek aralığı (m).
const SAMPLE_STEP := 0.25


## Binanın döndürülme açısı (radyan; slot.rotation.y). `facing`'te yazılıysa o; yoksa arsanın dışındaki en yakın yol
## noktasına bakar, `facing_snap` dereceye yuvarlanır. Yol yoksa 0.
static func facing(layout: VillageLayoutDef, id: String) -> float:
	if layout.facing.has(id):
		return deg_to_rad(layout.facing[id])
	var center: Vector2 = layout.plots.get(id, Vector2.ZERO)
	var half := layout.size_of(id) / 2.0 + 0.05
	var best := INF
	var target := Vector2.ZERO
	for road: PackedVector2Array in layout.roads:
		for i in road.size() - 1:
			var a := road[i]
			var b := road[i + 1]
			var n := maxi(1, ceili(a.distance_to(b) / SAMPLE_STEP))
			for k in n + 1:
				var q := a.lerp(b, float(k) / n)
				if absf(q.x - center.x) <= half and absf(q.y - center.y) <= half:
					continue
				var d := q.distance_squared_to(center)
				if d < best:
					best = d
					target = q
	if best == INF:
		return 0.0
	var angle := rad_to_deg(atan2(target.x - center.x, target.y - center.y))
	if layout.facing_snap > 0.0:
		angle = roundf(angle / layout.facing_snap + 0.0001) * layout.facing_snap
	return deg_to_rad(fposmod(angle, 360.0))


## Döndürülmüş arsanın eksenlere hizalı yarı genişliği (m).
static func half_extent(layout: VillageLayoutDef, id: String) -> float:
	var angle := facing(layout, id)
	return layout.size_of(id) / 2.0 * (absf(cos(angle)) + absf(sin(angle)))


## Arsanın kapladığı dikdörtgen (x, z), döndürme dahil.
static func plot_rect(layout: VillageLayoutDef, id: String) -> Rect2:
	var h := half_extent(layout, id)
	var c: Vector2 = layout.plots.get(id, Vector2.ZERO)
	return Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0)
