class_name Villages
extends RefCounted
## Yeni köy kurma (birden çok köy, adım 3). Saf fonksiyonlar.
##   Köy hakkı: unvandan (Titles.village_slots; titles.json); yoldaki göç seferleri de hakkı kullanır.
##   Fethedilen köyler hakkı kullanmaz ve fetih hak istemez (Görkem'in kararı, 2026-12-10: hakkı Göçmenle dolduran
##   oyuncu fetih yapamıyor, bölgesiz de yeni unvan/hak alamıyordu — kısır döngü).
##   Göçmen (settler birimi) boş bir kareye (harita içinde, engelli arazi değil, yer/macera/köy yok) tek başına
##   gider (Expedition.TYPE_SETTLE); vardığında kare hâlâ boş ve hak varsa yeni köy kurulur (Göçmen köye dönüşür),
##   yoksa geri döner. Yeni köy yeni oyunun başlangıcı gibidir (VillageState.create), adı "Yeni Köy N".

const RESULT_OK := ""
const FAIL_TILE_OCCUPIED := "tile_occupied"
const FAIL_NO_SLOT := "no_village_slot"


## En fazla köy sayısı (unvandan, en az 1).
static func slots(db: GameDb, s: GameStateData) -> int:
	return maxi(1, Titles.village_slots(db, s))


## Yoldaki göç seferleri (kurulacak köyler).
static func pending(s: GameStateData) -> int:
	var n := 0
	for move in s.moves:
		if move.type == Expedition.TYPE_SETTLE:
			n += 1
	return n


## Köy kurulabilecek boş kare mi.
static func is_free_tile(db: GameDb, s: GameStateData, x: int, y: int) -> bool:
	return World.in_bounds(db, s, x, y) and World.tile_terrain(db, s, x, y) not in db.world.blocked_terrain \
			and s.site_at(x, y) == null and not Adventures.any_at(s, x, y) and s.any_village_at(x, y) == null


## Kullanılan köy hakkı: fetihle alınmamış köyler (başkent dahil) + yoldaki göçler.
static func used(_db: GameDb, s: GameStateData) -> int:
	var n := pending(s)
	for v in s.villages:
		if not v.conquered:
			n += 1
	return n


static func check_found(db: GameDb, s: GameStateData, x: int, y: int) -> String:
	if not is_free_tile(db, s, x, y):
		return FAIL_TILE_OCCUPIED
	if used(db, s) >= slots(db, s):
		return FAIL_NO_SLOT
	return RESULT_OK


## Göçmen birimleri (settler).
static func settler_units(db: GameDb) -> Array[String]:
	var result: Array[String] = []
	for unit_id in db.unit_ids:
		if db.units[unit_id].settler:
			result.append(unit_id)
	return result


## Göçmen mi (birlikler tam olarak bir göçmenden oluşuyor).
static func is_settler_party(db: GameDb, troops: Dictionary[String, int]) -> bool:
	return Combat.total(troops) == 1 and settler_units(db).any(func(u: String) -> bool: return troops.get(u, 0) == 1)


## Yeni köyü kurar (kontrol çağıranda). Kimlik = en büyük + 1.
static func found(db: GameDb, s: GameStateData, x: int, y: int) -> VillageState:
	var village := add_village(db, s, x, y)
	village.name = Civilizations.new_village_name(db, s, s.civilization, village.id)
	if Towns.members(s, village).size() > 1:
		raise_town_wall(db, village)
	return village


## Kasabaya (bitişik kendi köyler, Towns) kurulan köyün Suru doğrudan en üst seviye (Görkem, 2026-12-21: "yan yana
## kurulan köylerde ikinci köyün suru direk seviye 10 olsun").
static func raise_town_wall(db: GameDb, village: VillageState) -> void:
	for b in db.buildings_with_effect("defense"):
		village.building_levels[b.id] = maxi(int(village.building_levels.get(b.id, 0)), b.max_level)


## Bağlam oyuncusuna yeni (başkent olmayan) köyü başlangıç değerleriyle ekler. Kimlik dünyada tekil (en büyük + 1).
static func add_village(db: GameDb, s: GameStateData, x: int, y: int) -> VillageState:
	var village := VillageState.create(db, s.next_village_id(), x, y, false)
	s.villages.append(village)
	return village
