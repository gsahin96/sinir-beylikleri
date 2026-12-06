class_name Towns
extends RefCounted
## Kasaba (Görkem'in isteği, 2026-12-06): aynı oyuncunun 8 yönde bitişik karelerdeki köyleri tek kasabadır
## (zincirleme: A-B-C hepsi). Saf fonksiyonlar.
##   Savunma: kasabadaki bir köye saldırılınca (eşkıya, beylik, oyuncu) kasabanın tüm köylerindeki askerler ve
##     oradaki müttefik destekleri birlikte savaşır; kayıplar her köye oranla düşer (Raids.defend). Ganimet
##     yalnızca saldırılan köyden.
##   Sur: kasabadaki en yüksek seviyeli savunma binası (Sur) tüm köyleri korur (village_defense_levels).
##   Görüntü: haritada bitişik köy karelerinin arasındaki sur kalkar, kasaba tek surla çevrilir (map_tile_model).


## `v`'nin kasabası (kendisi dahil; sahibinin köyleri arasında 8 yönde bitişik olanlar, zincirleme).
static func members(s: GameStateData, v: VillageState) -> Array[VillageState]:
	var result: Array[VillageState] = [v]
	var owner := s.owner_of(v)
	if owner == null:
		return result
	var i := 0
	while i < result.size():
		var current := result[i]
		for other in owner.villages:
			if other in result:
				continue
			if absi(other.x - current.x) <= 1 and absi(other.y - current.y) <= 1:
				result.append(other)
		i += 1
	return result


## `v`'nin kasabadaki diğer köyleri.
static func others(s: GameStateData, v: VillageState) -> Array[VillageState]:
	var result := members(s, v)
	result.erase(v)
	return result


## (dx, dy) yönlerinde bitişik kasaba köyleri (harita görüntüsü için; yalnız doğrudan komşular).
static func neighbor_directions(s: GameStateData, v: VillageState) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var owner := s.owner_of(v)
	if owner == null:
		return result
	for other in owner.villages:
		var d := Vector2i(other.x - v.x, other.y - v.y)
		if other != v and absi(d.x) <= 1 and absi(d.y) <= 1:
			result.append(d)
	return result


## Savunma binalarının kasabadaki en yüksek seviyeleri (bina kimliği → seviye).
static func defense_levels(db: GameDb, s: GameStateData, v: VillageState) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var town := members(s, v)
	for b in db.buildings_with_effect("defense"):
		var best := 0
		for member in town:
			best = maxi(best, int(member.building_levels.get(b.id, 0)))
		result[b.id] = best
	return result


## Bağlam köyünün kasabasındaki başka köylerde en yüksek savunma binası seviyesi (otomatik geliştirme Sur'u atlar).
static func wall_from_elsewhere(db: GameDb, s: GameStateData) -> int:
	var best := 0
	for member in others(s, s.village):
		for b in db.buildings_with_effect("defense"):
			best = maxi(best, int(member.building_levels.get(b.id, 0)))
	return best


## Kasabanın Sur'unu sağlayan köy (bağlam köyünün Sur'u daha düşükse en yüksek Sur'lu diğer köy; yoksa null).
static func wall_village(db: GameDb, s: GameStateData, v: VillageState) -> VillageState:
	var best: VillageState = null
	var best_level := 0
	for b in db.buildings_with_effect("defense"):
		best_level = maxi(best_level, int(v.building_levels.get(b.id, 0)))
	for member in others(s, v):
		for b in db.buildings_with_effect("defense"):
			var level := int(member.building_levels.get(b.id, 0))
			if level > best_level:
				best_level = level
				best = member
	return best
