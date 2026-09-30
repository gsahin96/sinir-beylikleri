class_name Villages
extends RefCounted
## Yeni köy kurma (birden çok köy, adım 3). Saf fonksiyonlar.
##   Köy hakkı: village_slots etkili binalar için base + taban(tüm köylerdeki seviyeler toplamı / levels_per_slot)
##   (Konak: 1 + taban(Σ Konak / 10)); yoldaki göç seferleri de hakkı kullanır. Unvanlar gelince onlara bağlanacak.
##   Göçer (settler birimi) boş bir kareye (harita içinde, engelli arazi değil, yer/macera/köy yok) tek başına
##   gider (Expedition.TYPE_SETTLE); vardığında kare hâlâ boş ve hak varsa yeni köy kurulur (Göçer köye dönüşür),
##   yoksa geri döner. Yeni köy yeni oyunun başlangıcı gibidir (VillageState.create), adı "Yeni Köy N".

const RESULT_OK := ""
const FAIL_TILE_OCCUPIED := "tile_occupied"
const FAIL_NO_SLOT := "no_village_slot"


## En fazla köy sayısı (en az 1).
static func slots(db: GameDb, s: GameStateData) -> int:
	var total := 0
	for b in db.buildings_with_effect("village_slots"):
		var fx: Dictionary = b.effects["village_slots"]
		var levels := 0
		for v in s.villages:
			levels += v.building_levels.get(b.id, 0)
		total += int(fx["base"]) + floori(levels / float(fx["levels_per_slot"]))
	return maxi(1, total)


## Yoldaki göç seferleri (kurulacak köyler).
static func pending(s: GameStateData) -> int:
	var n := 0
	for move in s.moves:
		if move.type == Expedition.TYPE_SETTLE:
			n += 1
	return n


## Köy kurulabilecek boş kare mi.
static func is_free_tile(db: GameDb, s: GameStateData, x: int, y: int) -> bool:
	return World.in_bounds(db, x, y) and World.terrain(db, s.map_seed, x, y) not in db.world.blocked_terrain \
			and s.site_at(x, y) == null and Adventures.at(s, x, y) == null and s.village_at(x, y) == null


static func check_found(db: GameDb, s: GameStateData, x: int, y: int) -> String:
	if not is_free_tile(db, s, x, y):
		return FAIL_TILE_OCCUPIED
	if s.villages.size() + pending(s) >= slots(db, s):
		return FAIL_NO_SLOT
	return RESULT_OK


## Göçer birimleri (settler).
static func settler_units(db: GameDb) -> Array[String]:
	var result: Array[String] = []
	for unit_id in db.unit_ids:
		if db.units[unit_id].settler:
			result.append(unit_id)
	return result


## Göçer mi (birlikler tam olarak bir göçerden oluşuyor).
static func is_settler_party(db: GameDb, troops: Dictionary[String, int]) -> bool:
	return Combat.total(troops) == 1 and settler_units(db).any(func(u: String) -> bool: return troops.get(u, 0) == 1)


## Yeni köyü kurar (kontrol çağıranda). Kimlik = en büyük + 1.
static func found(db: GameDb, s: GameStateData, x: int, y: int) -> VillageState:
	var next_id := 1
	for v in s.villages:
		next_id = maxi(next_id, v.id + 1)
	var village := VillageState.create(db, next_id, x, y, false)
	village.name = "Yeni Köy %d" % next_id
	s.villages.append(village)
	return village
