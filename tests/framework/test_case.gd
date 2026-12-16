class_name TestCase
extends RefCounted
## Test dosyalarının temel sınıfı. `test_` ile başlayan her metot ayrı bir testtir
## ve her test için yeni bir örnek oluşturulur.

var failures: PackedStringArray = []

static var _db_cache: GameDb = null


## Gerçek data/ klasöründen yüklenmiş veri (testler arasında paylaşılır, değiştirilmemeli).
## Testlerin ortak verisi. Medeniyet bonusları kapalıdır (Osmanlı'nın yağma ve göçmen bonusu eski testlerin
## sayılarını değiştirmesin); medeniyet testleri civ_db() kullanır.
static func real_db() -> GameDb:
	if _db_cache == null:
		_db_cache = GameDb.load_from_dir("res://data")
		for civ in _db_cache.civilizations.ids:
			_db_cache.civilizations.bonuses[civ] = {}
	return _db_cache


## Gerçek veri, medeniyet bonuslarıyla (her çağrıda yeni).
static func civ_db() -> GameDb:
	return GameDb.load_from_dir("res://data")


## Test için yeni oyun durumu: hız ×1, zaman 1000, eşkıya baskınları kapalı
## (uzun ilerletmelerde araya baskın girmesin; baskın testleri kendileri açar) ve kahraman yok
## (tüketimi ve bonusları eski testlerin sayılarını değiştirmesin; kahraman testleri with_hero kullanır)
## ve maceralar kapalı (adventure_next 0; macera testleri kendileri kurar) ve rakip beylik yok
## (seviye atlama olayları eski testlerin olay sayılarını değiştirmesin; rakip testleri with_rivals kullanır), bölge yok
## ve tur kapalı (round_over; ZP birikmez, tur bitişi olay eklemez; ZP testleri açar), nehir ve gezgin tüccar yok.
static func new_state(now: float = 1000.0) -> GameStateData:
	var s := GameStateData.create_new(real_db(), now, 42)
	s.speed = 1
	s.raid_enabled = false
	Hero.die(s)
	s.adventure_next = 0.0
	s.bazaar_next = 0.0   # gezgin tüccarlar gelmez (olay sayıları değişmesin; çarşı testleri açar)
	for k: String in s.sites.keys():
		if s.sites[k].is_rival():
			s.sites.erase(k)
	s.regions.clear()
	s.round_over = true   # tur bitişi uzun ilerletmelere olay eklemesin; tur testleri açar
	var none: Array[Dictionary] = []
	Rivers.set_rivers(s, none)   # nehir yok: eski testlerin yol süreleri düz yol; nehir testleri kendileri kurar
	for animal: String in s.village.herd:
		s.village.herd[animal] = 0.0   # sürü yok: eski testlerin tahıl ve yağma sayıları değişmesin; hayvancılık testleri kurar
	return s


## Tarla yükseltmeleri için köye öküz verir (hayvancılık 2. sürüm: tarla yükseltmesi öküz harcar; new_state sürüsüzdür).
static func with_oxen(s: GameStateData, n: int = 200) -> GameStateData:
	s.village.herd["sigir"] = float(n)
	return s


## Süren turlu savaşları (Battles) sonuna kadar oynatır: her turun anına ilerler. Olayları döndürür.
static func finish_battles(s: GameStateData) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var guard := 0
	while not s.battles.is_empty() and guard < 100:
		guard += 1
		events.append_array(Simulation.advance(real_db(), s, Battles.next_time(s) + 0.001))
	return events


## Güncel kaydı v20 öncesi biçime çevirir (ilk oyuncunun alanları üst düzeyde): eski sürüm göç testleri için.
static func flatten_players(d: Dictionary) -> Dictionary:
	var players: Array = d.get("players", [])
	if players.is_empty():
		return d
	var p: Dictionary = players[0]
	for key: String in SaveCodec.PLAYER_KEYS:
		if p.has(key):
			d[key] = p[key]
	d.erase("players")
	return d


## Güncel kaydı v12 öncesi biçime çevirir (oyuncu ve tek köyün alanları üst düzeyde): eski sürüm göç testleri için.
static func flatten_villages(d: Dictionary) -> Dictionary:
	flatten_players(d)
	var list: Array = d.get("villages", [])
	if list.is_empty():
		return d
	var v: Dictionary = list[0]
	for old_key: String in SaveCodec.VILLAGE_KEYS:
		var new_key: String = SaveCodec.VILLAGE_KEYS[old_key]
		if v.has(new_key):
			d[old_key] = v[new_key]
	d.erase("villages")
	return d


## Duruma tohumdan rakip beylikleri ekler (şu anki hız ve s.last ile).
static func with_rivals(s: GameStateData) -> GameStateData:
	Rivals.ensure(real_db(), s, s.last)
	Victory.ensure_regions(real_db(), s)
	return s


## Durumdaki kahramanı canlandırır: köyde, tam can.
## Sıradaki eşkıya baskınının bağlam oyuncusunun köyüne varacağı an. Baskın ordusu varıştan (raid_next) yürüyüş
## süresi önce yola çıkar; o an geçmişteyse şimdi çıkar ve daha geç varır (testlerde hız ×1, yürüyüş uzun).
static func raid_arrival(db: GameDb, s: GameStateData) -> float:
	if s.raid_march != null:
		return s.raid_march.end_time
	var camp := Raids.source(db, s, s.raid_next)
	if camp == null:
		return s.raid_next
	return maxf(s.raid_next, maxf(Raids.departure_time(db, s), s.last)
			+ Raids.march_seconds(db, s, camp, Raids.target(s)))


## İbadethaneyi `level` seviyeye kurar ve köyün tüm güçlendirmelerini o seviyeye getirir (Blessings; v41'den önce
## güçlendirmeler binanın seviyesinden kendiliğinden geliyordu). `v` yoksa bağlam köyü; medeniyet bağlam oyuncusunun.
static func bless(db: GameDb, s: GameStateData, level: int, v: VillageState = null) -> void:
	var village := v if v != null else s.village
	var b := Blessings.building(db)
	village.building_levels[b.id] = level
	for id in Blessings.ids(db, s.civilization):
		village.blessing_levels[id] = level


## Oyuncuları elle bir takıma koyar (herkes tek dünyada eski ittifak gibi; takım kurallarını sınamak için).
static func make_team(s: GameStateData, members: Array[int], team_name: String = "Kayılar",
		tag: String = "KAY") -> Alliance:
	var team := Alliance.new()
	team.id = s.take_id()
	team.name = team_name
	team.tag = tag
	team.members = members
	s.alliances.append(team)
	return team


## Rakip bu köyü `t` anında keşfetmiş olsun (RivalMind: bilgi taze olunca keşif atlanır, doğrudan karar verir).
static func rival_knows(s: GameStateData, site: MapSite, v: VillageState, t: float) -> void:
	var previous_player := s.use_player(s.owner_of(v))
	var previous_village := s.use_village(v)
	var intel := RivalMind.read_village(real_db(), s, v)
	s.use_village(previous_village)
	s.use_player(previous_player)
	intel["time"] = t
	site.scouted[str(v.id)] = intel


static func with_hero(s: GameStateData) -> GameStateData:
	Hero.complete_revive(real_db(), s)
	s.hero_deaths = 0   # new_state'in kaldırması ölüm sayılmaz
	return s


func check(condition: bool, message: String = "koşul sağlanmadı") -> void:
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if typeof(actual) != typeof(expected) and not (_is_number(actual) and _is_number(expected)):
		failures.append("%s beklenen: %s (%s), bulunan: %s (%s)" % [
				_prefix(message), expected, type_string(typeof(expected)), actual, type_string(typeof(actual))])
	elif actual != expected:
		failures.append("%s beklenen: %s, bulunan: %s" % [_prefix(message), expected, actual])


func check_approx(actual: float, expected: float, tolerance: float = 0.0001, message: String = "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s beklenen: ~%s, bulunan: %s" % [_prefix(message), expected, actual])


## Hata listesinde, verilen parçaların hepsini içeren en az bir satır olmalı.
func check_error_contains(errors: PackedStringArray, parts: Array[String]) -> void:
	for e in errors:
		var all_found := true
		for part in parts:
			if not e.contains(part):
				all_found = false
				break
		if all_found:
			return
	failures.append("şu parçaları içeren hata bekleniyordu: %s\n      bulunan hatalar:\n        %s" % [
			parts, "\n        ".join(errors) if not errors.is_empty() else "(hiç yok)"])


func _prefix(message: String) -> String:
	return message + ":" if not message.is_empty() else ""


static func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT
