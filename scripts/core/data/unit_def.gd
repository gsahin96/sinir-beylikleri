class_name UnitDef
extends RefCounted
## Bir birlik türü. Kaynak: data/units.json (player_units veya npc_units)

var id: String = ""
var name: String = ""
var description: String = ""
## Oyuncu eğitebilir mi (player_units).
var trainable: bool = false
## Medeniyet (civilizations.json) ve varsayılan medeniyetteki karşılığı (rol). NPC'lerde boş. GameDb doldurur
## ve doğrular: medeniyeti yazılmayan birim varsayılan medeniyetin, rolü yazılmayan birimin rolü kendi kimliği.
var civ: String = ""
var role: String = ""
var attack: int = 0
var defense_infantry: int = 0
var defense_cavalry: int = 0
## Kare/saat (oyun hızıyla çarpılır). NPC'lerde 0.
var speed: float = 0.0
var carry: int = 0
## Saatlik tahıl tüketimi (oyun hızıyla çarpılır). NPC'lerde 0.
var upkeep: int = 0
var cost: Dictionary[String, int] = {}
## Birim başına altın bedeli (seçkin birlikler; Gold, hazineden).
var gold: int = 0
## Eğitimde harcanan hayvanlar: hayvan kimliği → birim başına adet (atlılar at, kuşatma makineleri sığır; Livestock).
var animals: Dictionary[String, int] = {}
var train_time_sec: float = 0.0
## Bina kimliği → gereken en düşük seviye.
var requires: Dictionary[String, int] = {}
## Gereken unvan (titles.json; "" = yok). GameDb doğrular.
var requires_title: String = ""
var cavalry: bool = false
var scout: bool = false
## Gözleme gücü (keşifte gözcüler bununla karşılaşır; bkz. Scouting). Yalnızca keşif birimlerinde.
var scout_power: float = 0.0
## Göçmen mi: boş kareye tek başına gidip yeni köy kurar (bkz. Villages).
var settler: bool = false
## Fetih birimi mi (Reis): rakip beyliğin sadakatini düşürür (bkz. Rivals, rivals.json › conquest).
var conqueror: bool = false
## Kuşatma birimi (Görkem'in isteği, 2026-12-14; bkz. Siege): SIEGE_WALL koçbaşı (savaştan önce Suru yıkar),
## SIEGE_BUILDING mancınık (kazanılan saldırıdan sonra bir binayı vurur); "" değil.
var siege: String = ""
const SIEGE_WALL := "wall"
const SIEGE_BUILDING := "building"
## NPC hayvanı (kurt, domuz, ayı): Genel Bakış'ta "Doğa" grubunda; diğer NPC'ler "Eşkıyalar".
var animal: bool = false


static func parse_player(p_id: String, d: Dictionary, path: String, check: DataCheck,
		resource_ids: Array[String], building_ids: Array[String], animal_ids: Array[String] = []) -> UnitDef:
	check.check_keys(d, path, ["name", "description", "attack", "defense_infantry", "defense_cavalry",
			"speed", "carry", "upkeep", "cost", "train_time_sec", "requires", "cavalry", "scout", "settler", "conqueror", "requires_title",
			"civ", "role", "scout_power", "siege", "gold", "animals"])
	var def := _parse_common(p_id, d, path, check)
	def.trainable = true
	def.civ = check.get_string(d, "civ", path) if d.has("civ") else ""
	def.role = check.get_string(d, "role", path) if d.has("role") else p_id
	def.description = check.get_string(d, "description", path, true)
	def.speed = check.get_number(d, "speed", path, 0.01)
	def.upkeep = check.get_int(d, "upkeep", path, 0)
	def.cost = check.get_amounts(d, "cost", path, resource_ids)
	def.gold = check.get_int(d, "gold", path, 0) if d.has("gold") else 0
	if d.has("animals"):
		def.animals = check.get_id_int_map(d, "animals", path, animal_ids, 1)
	def.train_time_sec = check.get_number(d, "train_time_sec", path, 0.001)
	def.requires = check.get_id_int_map(d, "requires", path, building_ids, 1)
	def.requires_title = check.get_string(d, "requires_title", path) if d.has("requires_title") else ""
	def.cavalry = check.get_bool(d, "cavalry", path)
	def.scout = check.get_bool(d, "scout", path)
	def.scout_power = check.get_number(d, "scout_power", path, 0.0) if d.has("scout_power") else 0.0
	if def.scout and def.scout_power <= 0.0:
		check.error(DataCheck.join(path, "scout_power"), "keşif birimi gözleme gücü (scout_power) ister")
	def.settler = check.get_bool(d, "settler", path) if d.has("settler") else false
	def.conqueror = check.get_bool(d, "conqueror", path) if d.has("conqueror") else false
	if def.settler and def.conqueror:
		check.error(path, "bir birim hem settler hem conqueror olamaz")
	def.siege = check.get_string(d, "siege", path) if d.has("siege") else ""
	if not def.siege.is_empty() and def.siege not in [SIEGE_WALL, SIEGE_BUILDING]:
		check.error(DataCheck.join(path, "siege"), "'%s' geçersiz. Geçerli değerler: %s, %s" % [def.siege, SIEGE_WALL,
				SIEGE_BUILDING])
	if not def.siege.is_empty() and (def.scout or def.settler or def.conqueror or def.cavalry):
		check.error(path, "kuşatma birimi keşif, göçmen, fetih ya da atlı olamaz")
	return def


## Donanım (Silahhane) araştırılabilir mi: göçmen ve fetih birimleri araştırılmaz.
func upgradable() -> bool:
	return trainable and not settler and not conqueror


static func parse_npc(p_id: String, d: Dictionary, path: String, check: DataCheck) -> UnitDef:
	check.check_keys(d, path, ["name", "description", "attack", "defense_infantry", "defense_cavalry", "carry", "animal"])
	var def := _parse_common(p_id, d, path, check)
	def.description = check.get_string(d, "description", path, true) if d.has("description") else ""
	def.animal = check.get_bool(d, "animal", path) if d.has("animal") else false
	return def


static func _parse_common(p_id: String, d: Dictionary, path: String, check: DataCheck) -> UnitDef:
	var def := UnitDef.new()
	def.id = p_id
	def.name = check.get_string(d, "name", path)
	def.attack = check.get_int(d, "attack", path, 0)
	def.defense_infantry = check.get_int(d, "defense_infantry", path, 0)
	def.defense_cavalry = check.get_int(d, "defense_cavalry", path, 0)
	def.carry = check.get_int(d, "carry", path, 0)
	return def
