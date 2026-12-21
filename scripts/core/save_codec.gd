class_name SaveCodec
extends RefCounted
## GameStateData ↔ kayıt sözlüğü dönüşümü ve sürüm göçü (migration).
##
## Kayıt biçimi değiştiğinde:
##   1. CURRENT_VERSION'ı bir artır.
##   2. _migrate_step'e eski sürümden yenisine çeviren bir dal ekle.
## Eski kayıtlar silinmez, açılışta adım adım güncel sürüme taşınır.
##
## Okuma hoşgörülüdür: eksik veya bozuk alanlar yeni oyunun varsayılanlarıyla doldurulur,
## verideki değişiklikler (yeni bina, farklı alan sayısı) kaydı bozmaz. Her düzeltme
## `warnings` listesine yazılır.

## Sürüm geçmişi:
##   1: Faz 1 (kaynaklar, alanlar, binalar, inşaat kuyruğu)
##   2: Faz 3 (köydeki birlikler, eğitim kuyruğu)
##   3: Faz 4 (harita yerleri, seferler, raporlar, işaretler, kimlik sayacı)
##   4: Faz 5 (baskın zamanlayıcısı, açlık sayacı, alınan görev ödülleri)
##   5: Silahhane (birlik donanım seviyeleri, süren araştırma)
##   6: Vali (atandı mı, inşaat sırası)
##   7: Kahraman (ad, deneyim, puanlar, can, ölüm/diriltme; seferlerde kahraman bayrağı)
##   8: Maceralar (harita maceraları, sonraki çıkış, üreteç; macera seferinin hedef kimliği)
##   9: Rakip beylikler (yerlerde "rival" türü: ad, renk, sonraki seviye anı, toparlanma)
##   10: Rakip saldırıları (rakipte sıradaki saldırı anı; açık mı, yoldaki rakip orduları, üreteç)
##   11: Tabi etme (rakipte tabi mi, sıradaki isyan kontrolü, uyarı verildi mi)
##   12: Birden çok köy (köye ait alanlar "villages" listesinde; her köyün kimliği, adı, konumu, başkent mi)
##   13: Konumlu seferler (seferin çıkış köyü, kahramanın köyü, baskın hedefi, vaha/tabi beyliğin bağlı köyü)
##   14: Yeni köy (etkin köy; göç seferleri)
##   15: Fetih (rakipte sadakat)  16: Bölgeler + ZP  17: Unvanlar  18: Sıralama (savaş puanları)  19: Rehber
##   20: Oyuncular (oyuncuya ait alanlar "players" listesinde; çok oyunculu tasarım §4)
##   21: Dünya kipi ("mode": tek oyunculu / çok oyunculu; büyük harita ve doğma halkası)
##   22: Başlangıç koruması (oyuncuda "protected_until")
##   23: Oyuncu köylerinde sadakat (köyde "loyalty": {value, time})
##   24: İttifaklar (dünyada "alliances"; oyuncuda "alliance_cooldown_until")
##   25: Destek birlikleri (köyde "support": [{owner, from, troops}]; sefer türü "support")
##   26: Otomatik geliştirme (köyün "governor" kaydında "auto")
##   27: Kervanlar (köyde "auto_supply", oyuncuda "caravan_check_at", sefer türü "caravan")
##   28: Köy emri: sürekli birlik üretimi (köyde "auto_train")
##   29: Kervan yedek oranı (köyde "supply_reserve")
##   30: Medrese araştırma ağacı (oyuncuda "tree": {levels, job})
##   31: Kahraman eşyaları (kahramanda "items", "equipped", "item_rng")
##   32: Macera sırası (oyuncunun "adventures" kaydında "queue")
##   33: Valinin odağı (köyün "governor" kaydında "focus"; seferde "auto": vali yağması)
##   34: Pazar enflasyonu (oyuncuda "market_pressure": kaynak → {value, time})
##   40: Nehirler (dünyada "rivers": [{tiles, bridges}]; eski kayıtlarda yok: okurken mevcut köylerin ve yerlerin
##       üstünden geçmeyecek biçimde tohumdan üretilir)
##   39: Hükümdar (oyuncuda "ruler": {id, job}; eski kayıtlarda yok)
##   41: Hükümdarlar listesi (oyuncuda "ruler": {owned, job}) ve ibadethane güçlendirmeleri (köyde "blessings":
##       {levels, job}; v40'tan göçte hepsi ibadethanenin seviyesinde)
##   35: Harita boyutu (dünyada "map_size": kenar uzunluğu; eski dünyalar tek oyunculuda 15, çok oyunculuda 25)
##   42: Takım modu (dünyada "team_mode"; eski kayıtlarda "ffa"); Elçilik kaldırıldı (bina okumada atılır),
##       ittifaklar takım oldu (kurucu, davet ve bekleme süresi atılır; eski ittifaklar takım gibi kalır)
##   43: Hükümdarlar orduyla yürür (seferde isteğe bağlı "rulers"; eski seferlerde hükümdar yok); oyunu durdurma
##       (dünyada "paused_at": durduğu oyun anı, 0 = akıyor) ve çevrimiçi kurucu ("host_player"); eskilerde yok.
##       Sonradan, sürüm değişmeden: "player_started" (oyuncunun kendi kurduğu oyun; eskilerde yok = false)
##   44: Ortak saldırılar (dünyada "joint_attacks": kamp, hedef, gruplar; sefer türü "join"; eskilerde yok)
##   45: Kuşatma (seferde isteğe bağlı "siege_target": mancınık hedefi; rakipte "wall_damage": {levels, time}; eskilerde
##       yok: hedef rastgele, sur sağlam)
##   46: Rakip aklı (yerde "scouted", "grudges"; rival_attacks.scouts; sefer türü "rival_scout"); obalar
##       büyür ("next_level_at" obada da); eskilerde yok
##   47: + basma (kahramanda "scrolls"; eşya kimliğinde "+N" artısı); eskilerde yok
##   51: Turlu savaşlar (dünyada "battles": süren savaşlar; çevrimiçi, insan oyuncular arası); eskilerde yok
##   50: Dereceli parşömenler (kahramanda "scrolls": derece başına sayılar; çarşıda mal "scroll:<derece>"); eski tek
##       sayaç Genel, eski "scroll" malı Genel parşömen olur
##   49: Çarşı (dünyada "bazaar": {listings, next, rng}; oyuncuda "bazaar_log"); eskilerde yok (tüccarlar hemen gelir)
##   48: Altın (oyuncuda "gold"; vaha kaynağı "gold" = altın damarı; yer birikimlerinde ve ganimette "gold"); eski
##       dünyalara okurken damarlar tohumdan yerleştirilir
##   53: Beyliklerin gelişmesi (yerlerde "parent", "next_expand_at", "next_found_at", vahada "rival_owner"); eskilerde yok
##   54: Hayvancılık (köyde "herd": hayvan → adet; seferlerin ganimetinde ve raporlarda hayvan anahtarları); eskilerde
##       yok: köyler başlangıç sürüsüyle (livestock.json › start)
##   55: Hayvancılık 2. sürüm (köyde "products" ve "workshop": {craft, cook}; kahramanda "foods"); eskilerde boş
##   56: Bölgeyi nüfus tutar (Görkem, 2026-12-16): ZP köyde ("vp") ve beylik yerinde ("vp"), bölgede "holder"; eski
##       kayıtta bölgenin "vp"si merkezdeki köye ya da beyliğe aktarılır
##   57: Kahramanda "revives" (canlandırma parşömeni), köy atölyesinde "scribe" (Medrese yazımı); eskilerde yok
##   58: Yerlerin "intel"i oyuncuya göre (oyuncu kimliği metni → son bilgi); eski tek bilgi ilk oyuncunun sayılır.
##       Silahhane ve Medrese araştırmasında bedeli ödeyen köy ("village"; eskilerde 0 = başkent)
##   52: Kahramanın ölüm sayısı (kahramanda "deaths"; diriltme her ölümde pahalanır); eskilerde ölüyse 1, değilse 0
##   59: Kahramanda "resets" (puan sıfırlama parşömeni); eskilerde yok (0). Medrese yazımının hedefi "reset" olabilir
##   60: Yerlerde "troop_growth" ve "troop_growth_at" (vaha ve damarda hayvanların günlük artışı); eskilerde 1 ve 0
##       (artış ilk ilerlemede başlar)
##   61: Dünyada "bot_difficulty" (YZ zorluğu); eskilerde yok (varsayılan, bots.json › default_difficulty)
##   63: Tabi etme kalktı (Görkem, 2026-12-21): eski kayıtta tabi olan beylik ("vassal") yeniden bağımsız
##       (Rivals.resume_former_vassal); beylik yerinde "defense_boost" (savunma birliklerinin çarpanı; eskilerde 1)
##   62: Yalnızca başkentte kurulan binalar (capital_only: Saray, Medrese, İbadethane, Ağıl, Tabakhane, Aşhane): eski
##       kayıtta başkent dışındaki kopyalar kalkar, bedelleri ve süren işleri o köye iade edilir; kasabadaki sonraki
##       köylerin Suru en üst seviyeye çıkar (_capital_only_and_town_walls)
const CURRENT_VERSION := 63

## v20'de oyuncuya taşınan üst düzey alanlar (adları aynı kalır).
const PLAYER_KEYS: Array[String] = ["villages", "active_village", "unit_levels", "research", "hero", "adventures", "moves",
		"reports", "flags", "raid", "quests_claimed", "title_rank", "battle_points", "guide"]

## v12'de köye taşınan üst düzey alanlar (eski ad → köydeki ad).
const VILLAGE_KEYS := {
	"village_name": "name", "resources": "resources", "field_levels": "field_levels",
	"building_levels": "building_levels", "queue": "queue", "troops": "troops",
	"training_queue": "training_queue", "governor": "governor", "starvation": "starvation",
}


static func encode(s: GameStateData) -> Dictionary:
	var d := s.to_dict()
	d["version"] = CURRENT_VERSION
	return d


## Kayıt sözlüğünden durum kurar. Kullanılamıyorsa (ör. daha yeni bir sürüm) null döner.
static func decode(db: GameDb, src: Dictionary, now: float, warnings: PackedStringArray) -> GameStateData:
	var version := int(src.get("version", 0)) if _is_number(src.get("version")) else 0
	if version > CURRENT_VERSION:
		warnings.append("Kayıt daha yeni bir oyun sürümüne ait (v%d, bu sürüm v%d); açılamadı." % [version, CURRENT_VERSION])
		return null
	var d := migrate(src.duplicate(true), version)

	var s := GameStateData.create_new(db, now, 0)
	# Kip önce: harita sınırları (köy, yer, macera denetimleri) ona bağlı.
	s.mode = GameStateData.MODE_MULTIPLAYER if str(d.get("mode", "")) == GameStateData.MODE_MULTIPLAYER \
			else GameStateData.MODE_SINGLE
	# Harita boyutu da önce (sınırlar). Veride olmayan bir boyut da açılır (yalnızca tek sayı ve en az 5).
	var size := int(d.get("map_size", 0)) if _is_number(d.get("map_size")) else 0
	if size >= 5 and size % 2 == 1:
		s.map_size = size
	else:
		s.map_size = db.world.default_size(s.mode)
		if d.has("map_size"):
			warnings.append("Geçersiz harita boyutu (%s), varsayılana (%d) dönüldü." % [d.get("map_size"), s.map_size])
	# Takım modu da önce (takımlar ve doğma yerleri ona bağlı); tek oyunculuda hep herkes tek.
	var team_mode := str(d.get("team_mode", TeamsDef.FFA))
	s.team_mode = team_mode if s.is_multiplayer() and db.teams.has_mode(team_mode) else TeamsDef.FFA
	if s.is_multiplayer() and team_mode != s.team_mode:
		warnings.append("Bilinmeyen takım modu (%s), herkes tek sayıldı." % team_mode)
	var difficulty := str(d.get("bot_difficulty", ""))
	s.bot_difficulty = difficulty if db.bots.has_difficulty(difficulty) else ""   # v61; boş = varsayılan

	if _is_number(d.get("clock_offset")):
		s.clock_offset = float(d["clock_offset"])
	if _is_number(d.get("paused_at")):
		s.paused_at = maxf(0.0, float(d["paused_at"]))
	if _is_number(d.get("host_player")):
		s.host_player = int(d["host_player"])
	s.player_started = d.get("player_started") is bool and bool(d["player_started"])
	if _is_number(d.get("map_seed")):
		s.map_seed = int(d["map_seed"])
	else:
		s.map_seed = randi()
		warnings.append("map_seed eksikti, yeni tohum üretildi.")

	var speed := int(d.get("speed", 0)) if _is_number(d.get("speed")) else 0
	if speed in db.balance.speed_options:
		s.speed = speed
	else:
		warnings.append("Geçersiz oyun hızı (%s), varsayılana (×%d) dönüldü." % [d.get("speed"), s.speed])

	if _is_number(d.get("last")) and float(d["last"]) > 0.0:
		s.last = float(d["last"])
	else:
		warnings.append("Son kayıt zamanı eksikti; çevrimdışı ilerleme hesaplanmayacak.")

	# Oyuncular (köyler önce: yerlerin bağlı köyleri ve rakip orduları köy kimliklerine başvurur).
	var player_list: Array = d.get("players") if d.get("players") is Array else []
	s.players.clear()
	var used_player_ids := {}
	var used_village_ids := {}
	var used_tiles := {}
	for entry: Variant in player_list:
		if not entry is Dictionary:
			warnings.append("Kayıttaki bir oyuncu okunamadı, kaldırıldı.")
			continue
		_decode_player(db, s, entry, now, warnings, used_player_ids, used_village_ids, used_tiles)
	if s.players.is_empty():
		warnings.append("Kayıtta oyuncu yoktu, başlangıç oyuncusu kuruldu.")
		GameStateData.add_player(db, s, 0, 0, now)
	s.player = s.players[0]

	var former_vassals := _former_vassals(d) if version < 63 else ([] as Array[String])
	_decode_sites(db, s, d, now, warnings)
	_decode_rival_attacks(db, s, d, now, warnings)
	_decode_rival_scouts(db, s, d, warnings)
	_decode_alliances(db, s, d, warnings)
	_fix_support(db, s, warnings)
	_decode_joint_attacks(db, s, d, warnings)
	_decode_bazaar(db, s, d, now)
	_decode_battles(db, s, d)
	_fix_next_id(s, d)
	Alliances.create_teams(db, s)
	# v9 öncesi kayıtlarda rakip yok: tohumdan eklenir (obalara, vahalara, maceralara dokunmadan).
	if version < 9:
		Rivals.ensure(db, s, now)
	# v16 öncesi kayıtlarda rakip sayısı veriden az olabilir (3 → 6): eksikler eklenir.
	if version < 16:
		Rivals.top_up(db, s, now)
	_decode_victory(db, s, d, warnings)
	_revive_dead_camps(db, s, now)
	if version < 62:
		_capital_only_and_town_walls(db, s, warnings)
	for key in former_vassals:
		if s.sites.has(key) and (s.sites[key] as MapSite).is_rival():
			Rivals.resume_former_vassal(db, s, s.sites[key], now)
	if s.is_multiplayer():   # çevrimiçinde baskınlar kapatılamaz (Görkem, 2026-12-15): eski dünyalarda kapalıysa açılır
		for p in s.players:
			if not p.raid_enabled and not p.ai:   # YZ'lerde kapalı kalır (Görkem, 2026-12-22)
				var previous_player := s.use_player(p)
				Raids.set_enabled(db, s, true, now)
				s.use_player(previous_player)
	s.incoming_view.clear()
	var incoming: Array = d.get("incoming") if d.get("incoming") is Array else []
	for entry: Variant in incoming:
		if entry is Dictionary and _is_number(entry.get("end_time")) and _is_number(entry.get("x")):
			s.incoming_view.append(entry)
	s.team_reports_view.clear()
	for entry: Variant in (d.get("team_reports") if d.get("team_reports") is Array else []):
		if entry is Dictionary and _is_number(entry.get("time")):
			s.team_reports_view.append(entry)
	# Unvan: kayıttaki (okundu) ile şu an hak edilenin büyüğü (bölgeler okunduktan sonra).
	for p in s.players:
		s.player = p
		Titles.update(db, s)
	s.player = s.players[0]
	# Nehirler: kayıttaki; yoksa (v40 öncesi) dolu karelerin üstünden geçmeyecek biçimde üretilir.
	var rivers: Variant = Rivers.from_list(db, s, d.get("rivers"))
	if rivers == null:
		if version >= 40:
			warnings.append("Nehirler okunamadı, yeniden üretildi.")
		Rivers.generate(db, s)
	else:
		var list: Array[Dictionary] = []
		list.assign(rivers)
		Rivers.set_rivers(s, list)
	if version < 48:
		Gold.place_veins(db, s, now)   # v48 öncesi dünyada altın damarı yok
	s.use_village(s.village_or_capital(s.active_village))
	return s


## Bir oyuncu (bağlam o oyuncu): köyler, araştırma, kahraman, seferler, raporlar, işaretler, maceralar, baskın,
## görevler, unvan, puanlar, rehber. Kimlikler ve köy kareleri dünyada tekil olmalı (paylaşılan sözlükler).
static func _decode_player(db: GameDb, s: GameStateData, pd: Dictionary, now: float, warnings: PackedStringArray,
		used_player_ids: Dictionary, used_village_ids: Dictionary, used_tiles: Dictionary) -> void:
	var p := GameStateData.add_player(db, s, 0, 0, now)   # yeni oyuncu varsayılanları; köyler aşağıda değişir
	var wanted := int(pd["id"]) if _is_number(pd.get("id")) else 0
	if wanted > 0 and not used_player_ids.has(wanted):
		p.id = wanted
	elif wanted > 0:
		warnings.append("Kayıtta aynı kimlikli iki oyuncu vardı; ikincisine yeni kimlik verildi.")
	while used_player_ids.has(p.id):
		p.id += 1
	used_player_ids[p.id] = true
	p.name = str(pd.get("name", "")) if pd.get("name") is String else ""
	var civ := str(pd.get("civilization", "")) if pd.get("civilization") is String else ""
	if not civ.is_empty() and not db.civilizations.has(civ):
		warnings.append("Kayıttaki medeniyet (%s) bilinmiyor; %s sayıldı." % [civ, db.civilizations.names[db.civilizations.default_id]])
	p.civilization = db.civilizations.valid_or_default(civ)
	# Altın köylerden önce: köy okunurken yapılan altınlı iadeler (geçersiz iş, eğitim) üzerine yazılmasın.
	p.gold = maxf(0.0, float(pd["gold"])) if _is_number(pd.get("gold")) else 0.0
	var previous := s.use_player(p)
	_decode_villages(db, s, pd, warnings, used_village_ids, used_tiles)
	s.active_village = s.village_or_capital(int(pd["active_village"]) if _is_number(pd.get("active_village")) else 0).id
	s.use_village(s.capital())
	_decode_research(db, s, pd, warnings)
	_decode_tree(db, s, pd, warnings)
	_decode_ruler(db, s, pd, warnings)
	_decode_hero(db, s, pd, warnings)
	_decode_player_world(db, s, pd, now, warnings)
	s.title_rank = clampi(int(pd["title_rank"]), 0, db.titles.titles.size() - 1) \
			if _is_number(pd.get("title_rank")) else 0
	var points: Dictionary = pd.get("battle_points") if pd.get("battle_points") is Dictionary else {}
	s.attack_points = maxf(0.0, float(points["attack"])) if _is_number(points.get("attack")) else 0.0
	s.defense_points = maxf(0.0, float(points["defense"])) if _is_number(points.get("defense")) else 0.0
	var guide: Dictionary = pd.get("guide") if pd.get("guide") is Dictionary else {}
	s.guide_hidden = guide.get("hidden") is bool and guide["hidden"]
	# Rehberden önceki kayıtlarda oyuncu oyunu biliyor: yardım kendiliğinden açılmaz.
	s.help_seen = guide["help_seen"] if guide.get("help_seen") is bool else true
	p.protected_until = maxf(0.0, float(pd["protected_until"])) if _is_number(pd.get("protected_until")) else 0.0
	for entry: Variant in (pd.get("bazaar_log") if pd.get("bazaar_log") is Array else []):
		if entry is Dictionary and p.bazaar_log.size() < Bazaar.LOG_SIZE and _is_number(entry.get("price")):
			var e: Dictionary = entry
			p.bazaar_log.append({"time": float(e.get("time", 0.0)) if _is_number(e.get("time")) else 0.0,
					"good": str(e.get("good", "")), "price": int(e["price"]),
					"income": int(e.get("income", 0)) if _is_number(e.get("income")) else 0,
					"buyer": str(e.get("buyer", ""))})
	p.caravan_check_at = maxf(0.0, float(pd["caravan_check_at"])) if _is_number(pd.get("caravan_check_at")) else 0.0
	p.ai = pd.get("ai") is bool and pd["ai"] and s.is_multiplayer()
	p.bot_check_at = maxf(0.0, float(pd["bot_check_at"])) if _is_number(pd.get("bot_check_at")) else 0.0
	var pressure: Dictionary = pd.get("market_pressure") if pd.get("market_pressure") is Dictionary else {}
	for res_id: Variant in pressure:
		var entry: Variant = pressure[res_id]
		if str(res_id) in db.resource_ids and entry is Dictionary and _is_number(entry.get("value")) \
				and _is_number(entry.get("time")):
			p.market_pressure[str(res_id)] = {"value": maxf(0.0, float(entry["value"])), "time": float(entry["time"])}
	_fix_hero_moves(s, warnings)
	_fix_ruler_moves(s, warnings)
	s.use_player(previous)


## Bölgeler ve tur. Merkezinde ne beylik ne oyuncu köyü olan bölge atılır; bölgesi olmayan beyliklere bölge kurulur.
## Tutanların payları okununca hesaplanır (Victory.refresh).
static func _decode_victory(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	s.regions.clear()
	var used := {}
	var list: Array = d.get("regions") if d.get("regions") is Array else []
	for entry: Variant in list:
		var region: Region = Region.from_dict(entry) if entry is Dictionary else null
		if region == null or used.has(region.key()) or used.has(region.id) or not _center_occupied(s, region):
			warnings.append("Kayıttaki bir bölge geçersizdi, kaldırıldı.")
			continue
		used[region.key()] = true
		used[region.id] = true
		if region.legacy_vp > 0.0:   # v56 öncesi: ZP merkezde birikirdi; merkezdeki köye ya da beyliğe geçer
			var village := s.any_village_at(region.x, region.y)
			var site := s.site_at(region.x, region.y)
			if village != null:
				village.vp += region.legacy_vp
			elif site != null and site.is_rival():
				site.vp += region.legacy_vp
			region.legacy_vp = 0.0
		s.regions.append(region)
	Victory.ensure_regions(db, s)
	# Bölge merkezindeki (başkent olmayan) köy ancak fethedilmiş bir beylik olabilir (Göçmen oraya köy kuramaz):
	# "conquered" işaretinden önceki kayıtlarda böyle işaretlenir.
	for v in s.all_villages():
		if not v.capital and Victory.region_with_center(s, v.x, v.y) != null:
			v.conquered = true
	var round_src: Dictionary = d.get("round") if d.get("round") is Dictionary else {}
	s.round_elapsed_days = clampf(float(round_src["elapsed_days"]), 0.0, db.victory.round_days) \
			if _is_number(round_src.get("elapsed_days")) else 0.0
	s.round_over = round_src.get("over") is bool and round_src["over"]
	s.round_result.clear()
	var result: Array = round_src.get("result") if round_src.get("result") is Array else []
	for entry: Variant in result:
		if entry is Dictionary and _is_number(entry.get("vp")) and entry.get("kind") is String:
			s.round_result.append(entry)
	# Sonucu olmayan "bitmiş tur" doldurulmaz (2026-12-13): sonucu olan tur oyunu bitirir (Victory.is_finished), testlerin
	# "tur kapalı" durumu (round_over, sonuç yok) kayıttan geçince bitmiş oyuna dönmesin. Turu bitiren her sürüm sonucu
	# kaydeder.
	# Takım sonucu (ittifaklardan sonra eklendi; eski kayıtlarda yok: kazanan bireysel sonuçtan).
	s.round_teams.clear()
	var teams: Array = round_src.get("teams") if round_src.get("teams") is Array else []
	for entry: Variant in teams:
		if entry is Dictionary and _is_number(entry.get("vp")) and entry.get("kind") is String:
			s.round_teams.append(entry)
	Victory.refresh(db, s)   # tutanların payları (kayıtta yok)


## Bölge merkezinde bir köy ya da beylik var mı (merkezler beyliklerin başlangıç kareleridir; fetihle köy ve beylik
## yer değiştirir, kare hiç boşalmaz). Boşsa bölge bozuk kayıttır.
static func _center_occupied(s: GameStateData, region: Region) -> bool:
	var site := s.site_at(region.x, region.y)
	return s.any_village_at(region.x, region.y) != null or (site != null and site.is_rival())


## Köyler. Her köy yeni köy varsayılanlarıyla kurulur, kayıttakiyle doldurulur (bağlam o köy). Hiç geçerli köy
## yoksa başlangıç köyü kurulur; tam olarak bir başkent olur (yoksa ilk köy).
static func _decode_villages(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray,
		used_ids: Dictionary, used_tiles: Dictionary) -> void:
	var list: Array = d.get("villages") if d.get("villages") is Array else []
	var villages: Array[VillageState] = []
	for entry: Variant in list:
		if not entry is Dictionary:
			warnings.append("Kayıttaki bir köy okunamadı, kaldırıldı.")
			continue
		var vd: Dictionary = entry
		var v_id := int(vd["id"]) if _is_number(vd.get("id")) else 0
		var x := int(vd["x"]) if _is_number(vd.get("x")) else 0
		var y := int(vd["y"]) if _is_number(vd.get("y")) else 0
		if v_id <= 0 or used_ids.has(v_id) or used_tiles.has(MapSite.key_of(x, y)) or not World.in_bounds(db, s, x, y):
			warnings.append("Kayıttaki bir köyün kimliği veya konumu geçersizdi, köy kaldırıldı.")
			continue
		used_ids[v_id] = true
		used_tiles[MapSite.key_of(x, y)] = true
		var v := VillageState.create(db, v_id, x, y, vd.get("capital") is bool and vd["capital"])
		v.conquered = not v.capital and vd.get("conquered") is bool and vd["conquered"]
		s.use_village(v)
		_decode_village(db, s, vd, warnings)
		villages.append(v)
	if villages.is_empty():
		warnings.append("Kayıtta köy yoktu, başlangıç köyü kuruldu.")
		var new_id := 1
		while used_ids.has(new_id):
			new_id += 1
		used_ids[new_id] = true
		villages.append(VillageState.create(db, new_id, 0, 0, true))
	var capitals := villages.filter(func(v: VillageState) -> bool: return v.capital)
	if capitals.size() != 1:
		if not capitals.is_empty():
			warnings.append("Kayıtta birden çok başkent vardı, ilki başkent sayıldı.")
		for v in villages:
			v.capital = false
		(capitals[0] if not capitals.is_empty() else villages[0]).capital = true
	s.villages = villages


## Tek köyün alanları (bağlam köyü `s.village`; `d` köyün kaydı).
static func _decode_village(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	if d.get("name") is String and not str(d["name"]).strip_edges().is_empty():
		s.village_name = d["name"]

	var loyalty: Dictionary = d.get("loyalty") if d.get("loyalty") is Dictionary else {}
	s.village.loyalty = clampf(float(loyalty["value"]), 0.0, db.rivals.loyalty_max) \
			if _is_number(loyalty.get("value")) else db.rivals.loyalty_max
	s.village.loyalty_time = float(loyalty["time"]) if _is_number(loyalty.get("time")) else 0.0
	s.village.vp = maxf(0.0, float(d["vp"])) if _is_number(d.get("vp")) else 0.0
	s.village.auto_supply = d.get("auto_supply") is bool and d["auto_supply"]
	var reserve := float(d["supply_reserve"]) if _is_number(d.get("supply_reserve")) else -1.0
	s.village.supply_reserve = reserve if reserve in Caravans.reserve_options(db) else -1.0
	var order := str(d.get("auto_train", "")) if d.get("auto_train") is String else ""
	s.village.auto_train = order if AutoTrain.is_orderable(db, order) else ""
	var threshold := float(d["auto_train_threshold"]) if _is_number(d.get("auto_train_threshold")) else 0.0
	s.village.auto_train_threshold = 0.0
	for option in db.balance.auto_train_thresholds:
		if is_equal_approx(option, threshold):
			s.village.auto_train_threshold = option
	var last: Dictionary = d.get("auto_train_last") if d.get("auto_train_last") is Dictionary else {}
	for unit_id: Variant in last:
		if AutoTrain.is_orderable(db, str(unit_id)) and _is_number(last[unit_id]):
			s.village.auto_train_last[str(unit_id)] = float(last[unit_id])
	# Destekler burada ham okunur; sahipleri ve köyleri tüm oyuncular okununca denetlenir (_fix_support).
	s.village.support.clear()
	for entry: Variant in (d.get("support") if d.get("support") is Array else []):
		if entry is Dictionary:
			var group := SupportGroup.from_dict(entry)
			group.troops = _known_units(db, group.troops)
			s.village.support.append(group)

	var resources: Dictionary = d.get("resources") if d.get("resources") is Dictionary else {}
	for res_id in db.resource_ids:
		if _is_number(resources.get(res_id)):
			s.resources[res_id] = maxf(0.0, float(resources[res_id]))
		else:
			warnings.append("Kaynak '%s' kayıtta yoktu, başlangıç değeri kullanıldı." % res_id)

	var fields: Array = d.get("field_levels") if d.get("field_levels") is Array else []
	if fields.size() != s.field_levels.size():
		warnings.append("Kayıttaki alan sayısı (%d) veriyle (%d) uyuşmuyor; eksikler başlangıç seviyesinde." % [
				fields.size(), s.field_levels.size()])
	for i in mini(fields.size(), s.field_levels.size()):
		if _is_number(fields[i]):
			s.field_levels[i] = clampi(int(fields[i]), 0, db.fields.max_level)

	var buildings: Dictionary = d.get("building_levels") if d.get("building_levels") is Dictionary else {}
	for building_id in db.building_ids:
		if _is_number(buildings.get(building_id)):
			s.building_levels[building_id] = clampi(int(buildings[building_id]), 0, db.buildings[building_id].max_level)
	for building_id: Variant in buildings:
		if str(building_id) not in db.building_ids:
			warnings.append("Kayıttaki '%s' binası artık tanımlı değil, yok sayıldı." % building_id)

	var queue: Dictionary = d.get("queue") if d.get("queue") is Dictionary else {}
	for slot in GameStateData.SLOTS:
		if not queue.has(slot):
			continue
		var job: ConstructionJob = ConstructionJob.from_dict(queue[slot]) if queue[slot] is Dictionary else null
		if job == null or job.slot != slot or not _is_job_valid(db, s, job):
			warnings.append("'%s' kuyruğundaki iş geçersizdi, kaldırıldı." % slot)
			if job != null:
				Economy.gain(db, s, _known_amounts(db, job.cost))
			continue
		s.queue[slot] = job

	var troops: Dictionary = d.get("troops") if d.get("troops") is Dictionary else {}
	for unit_id in db.unit_ids:
		if _is_number(troops.get(unit_id)):
			s.troops[unit_id] = maxi(0, int(troops[unit_id]))
	for unit_id: Variant in troops:
		if str(unit_id) not in db.unit_ids:
			warnings.append("Kayıttaki '%s' birliği artık tanımlı değil, yok sayıldı." % unit_id)

	var training: Array = d.get("training_queue") if d.get("training_queue") is Array else []
	for entry: Variant in training:
		var batch: TrainingBatch = TrainingBatch.from_dict(entry) if entry is Dictionary else null
		if batch == null or not _is_batch_valid(db, batch):
			warnings.append("Eğitim kuyruğundaki bir sipariş geçersizdi, kaldırıldı.")
			if batch != null and batch.remaining > 0:
				var refund: Dictionary[String, int] = {}
				for res_id: String in _known_amounts(db, batch.unit_cost):
					refund[res_id] = batch.unit_cost[res_id] * batch.remaining
				Economy.gain(db, s, refund)
			continue
		s.training_queue.append(batch)

	_decode_governor(db, s, d, warnings)
	if _is_number(d.get("starvation")):
		s.starvation = maxf(0.0, float(d["starvation"]))
	_decode_herd(db, s, d)
	_decode_blessings(db, s, d, warnings)


## Sürü (v54): eksikse (eski kayıt) başlangıç sürüsü; bilinmeyen hayvan atılır, eksi adet 0. Ürünler ve Tabakhane /
## Aşhane işleri (v55): eksikse yok; geçersiz iş atılır ve bedeli iade edilir.
static func _decode_herd(db: GameDb, s: GameStateData, d: Dictionary) -> void:
	s.village.herd = Livestock.start_herd(db)
	if d.get("herd") is Dictionary:
		var src: Dictionary = d["herd"]
		for id in db.livestock.ids:
			s.village.herd[id] = maxf(0.0, float(src[id])) if _is_number(src.get(id)) else 0.0
	s.village.products.clear()
	if d.get("products") is Dictionary:
		var products: Dictionary = d["products"]
		for id in db.livestock.product_ids:
			if _is_number(products.get(id)):
				s.village.products[id] = maxf(0.0, float(products[id]))
	var shop: Dictionary = d.get("workshop") if d.get("workshop") is Dictionary else {}
	for kind: String in WorkshopJob.KINDS:
		var job: WorkshopJob = WorkshopJob.from_dict(shop[kind]) if shop.get(kind) is Dictionary else null
		if job == null:
			continue
		var valid := job.kind == kind
		match kind:
			WorkshopJob.KIND_CRAFT:
				valid = valid and HeroItems.item(db, job.target).size() > 0
			WorkshopJob.KIND_COOK:
				valid = valid and db.livestock.foods.has(job.target)
			_:
				valid = valid and job.target in [Workshop.SCRIBE_TARGET, Workshop.SCRIBE_RESET] \
						and Workshop.scribe_enabled(db, job.target)
		if not valid:
			Workshop.refund(db, s, _known_amounts(db, job.cost))
			continue
		Workshop._set_job(s, kind, job)


## İbadethane güçlendirmeleri (v41): bilinmeyen kimlik atılır, seviye ibadethaneyle sınırlı; geçersiz araştırmanın
## bedeli iade edilir. v41'den önceki kayıtlarda güçlendirmeler binanın seviyesinden kendiliğinden geliyordu: hepsi
## ibadethanenin o anki seviyesinde başlar (göç işareti `blessings_from_level`).
static func _decode_blessings(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	var b := Blessings.building(db)
	s.village.blessing_levels.clear()
	s.village.blessing_job = null
	if b == null:
		return
	var valid := Blessings.ids(db, s.civilization)
	var building_level := s.building_level(b.id)
	if d.get("blessings_from_level", false):
		for id in valid:
			if building_level > 0:
				s.village.blessing_levels[id] = building_level
		return
	var src: Dictionary = d.get("blessings") if d.get("blessings") is Dictionary else {}
	var levels: Dictionary = src.get("levels") if src.get("levels") is Dictionary else {}
	for id: Variant in levels:
		if str(id) in valid and _is_number(levels[id]) and int(levels[id]) > 0:
			s.village.blessing_levels[str(id)] = clampi(int(levels[id]), 0, building_level)
	if not (src.get("job") is Dictionary):
		return
	var job := BlessingJob.from_dict(src["job"])
	var bad := job == null or job.blessing not in valid
	if not bad:
		bad = job.to_level != Blessings.level(db, s, job.blessing) + 1 or job.to_level > building_level
	if bad:
		warnings.append("İbadethanede süren güçlendirme araştırması geçersizdi, kaldırıldı.")
		if job != null:
			Economy.gain(db, s, _known_amounts(db, job.cost))
		return
	s.village.blessing_job = job


## Birlik donanım seviyeleri ve süren araştırma. Geçersiz araştırmanın bedeli iade edilir.
static func _decode_research(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	var levels: Dictionary = d.get("unit_levels") if d.get("unit_levels") is Dictionary else {}
	for unit_id in db.unit_ids:
		if _is_number(levels.get(unit_id)):
			s.unit_levels[unit_id] = clampi(int(levels[unit_id]), 0, Research.max_level(db))
	if not (d.get("research") is Dictionary):
		return
	var job := ResearchJob.from_dict(d["research"])
	if job == null or not db.unit_ids.has(job.unit_id) or job.to_level != Research.level(s, job.unit_id) + 1 \
			or job.to_level > Research.max_level(db):
		warnings.append("Süren araştırma geçersizdi, kaldırıldı.")
		if job != null:
			Economy.gain(db, s, _known_amounts(db, job.cost))
		return
	s.research = job


## Hükümdar: bilinmeyen veya başka medeniyetin hükümdarı atılır; geçersiz eğitimin bedeli başkente iade edilir.
static func _decode_ruler(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	var src: Dictionary = d.get("ruler") if d.get("ruler") is Dictionary else {}
	var valid := Rulers.ids(db, s)
	# v41'den önce tek hükümdar ("id"); şimdi sahip olunanlar ("owned").
	var owned: Array = src.get("owned") if src.get("owned") is Array else []
	if owned.is_empty() and not str(src.get("id", "")).is_empty():
		owned = [str(src["id"])]
	for value: Variant in owned:
		var id := str(value)
		if id in valid and id not in s.rulers:
			s.rulers.append(id)
		elif id not in valid:
			warnings.append("Hükümdar '%s' tanınmadı, kaldırıldı." % id)
	if not (src.get("job") is Dictionary):
		return
	var job := RulerJob.from_dict(src["job"])
	if job == null or job.ruler_id not in valid or job.ruler_id in s.rulers:
		warnings.append("Süren hükümdar eğitimi geçersizdi, kaldırıldı.")
		if job != null:
			var previous := s.use_village(s.capital())
			Economy.gain(db, s, _known_amounts(db, job.cost))
			s.use_village(previous)
		return
	s.ruler_job = job


## Araştırma ağacı: bilinmeyen düğümler atılır, seviyeler sınırlanır; geçersiz araştırmanın bedeli iade edilir.
static func _decode_tree(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	var tree: Dictionary = d.get("tree") if d.get("tree") is Dictionary else {}
	var levels: Dictionary = tree.get("levels") if tree.get("levels") is Dictionary else {}
	for node_id: Variant in levels:
		var id := str(node_id)
		if db.research_tree.nodes.has(id) and _is_number(levels[node_id]):
			var value := clampi(int(levels[node_id]), 0, db.research_tree.nodes[id].max_level)
			if value > 0:
				s.tree_levels[id] = value
	if not (tree.get("job") is Dictionary):
		return
	var job := TreeJob.from_dict(tree["job"])
	if job == null or not db.research_tree.nodes.has(job.node_id) \
			or job.to_level != ResearchTree.level(s, job.node_id) + 1 \
			or job.to_level > db.research_tree.nodes[job.node_id].max_level:
		warnings.append("Süren Medrese araştırması geçersizdi, kaldırıldı.")
		if job != null:
			Economy.gain(db, s, _known_amounts(db, job.cost))
		return
	s.tree_job = job


## Vali ve sırası. Geçersiz işler (bilinmeyen bina, yanlış yuva) atılır; kaynak ayrılmadığı için iade yoktur.
static func _decode_governor(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	var src: Dictionary = d.get("governor") if d.get("governor") is Dictionary else {}
	s.governor = src.get("appointed") is bool and src["appointed"] and Governor.building(db) != null
	if not s.governor:
		return
	s.village.auto_develop = src.get("auto") is bool and src["auto"]
	var focus := str(src.get("focus", "")) if src.get("focus") is String else ""
	s.village.auto_focus = focus if AutoBuild.focus_rules(db, focus).size() > 0 else ""
	var items: Array = src.get("plan") if src.get("plan") is Array else []
	for entry: Variant in items:
		var item: PlanItem = PlanItem.from_dict(entry) if entry is Dictionary else null
		var valid := item != null and ((item.slot == GameStateData.SLOT_FIELD and item.building_id.is_empty()
				and Construction.is_valid_field(s, item.field_index))
				or (item.slot == GameStateData.SLOT_VILLAGE and item.field_index < 0 and db.buildings.has(item.building_id))
				or _valid_other_plan_item(db, s, item))
		if not valid:
			warnings.append("Valinin sırasındaki bir iş geçersizdi, kaldırıldı.")
			continue
		s.plan.append(item)


## Araştırma ağacı, donanım, güçlendirme ve eğitim işi kayıtta geçerli mi (Governor.PLAN_SLOTS).
static func _valid_other_plan_item(db: GameDb, s: GameStateData, item: PlanItem) -> bool:
	if item.building_id != "" or item.field_index >= 0:
		return false
	match item.slot:
		Governor.SLOT_TREE:
			return db.research_tree.nodes.has(item.target)
		Governor.SLOT_RESEARCH:
			return db.units.has(item.target) and db.units[item.target].upgradable() 					and item.target in Civilizations.units(db, s)
		Governor.SLOT_BLESSING:
			return item.target in Blessings.ids(db, s.civilization)
	return false


## Kahraman. Eksik alanlar yeni oyunun varsayılanlarıyla kalır (create_new). Seferlerdeki kahraman
## bayrağı _decode_world'de okunur; burada tutarlılık sağlanır (ölüyse veya birden çok seferdeyse).
static func _decode_hero(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	var src: Dictionary = d.get("hero") if d.get("hero") is Dictionary else {}
	if src.get("name") is String and not str(src["name"]).strip_edges().is_empty():
		s.hero_name = src["name"]
	if _is_number(src.get("xp")):
		s.hero_xp = maxf(0.0, float(src["xp"]))
	var points: Dictionary = src.get("points") if src.get("points") is Dictionary else {}
	for key in HeroDef.POINT_KEYS:
		if _is_number(points.get(key)) and int(points[key]) > 0:
			s.hero_points[key] = int(points[key])
	if Hero.spent_points(s) > Hero.total_points(db, s):
		warnings.append("Kahramanın dağıtılmış puanları seviyesini aşıyordu, puanlar sıfırlandı.")
		s.hero_points.clear()
	if _is_number(src.get("health")):
		s.hero_health = clampf(float(src["health"]), 0.0, db.hero.max_health)
	if src.get("defends") is bool:
		s.hero_defends = src["defends"]
	s.hero_village = s.village_or_capital(int(src["village"]) if _is_number(src.get("village")) else 0).id
	s.hero_dead = src.get("dead") is bool and src["dead"]
	s.hero_deaths = maxi(0, int(src["deaths"])) if _is_number(src.get("deaths")) else (1 if s.hero_dead else 0)
	if s.hero_dead:
		s.hero_health = 0.0
		if _is_number(src.get("revive_end")) and float(src["revive_end"]) > 0.0:
			s.hero_revive_end = float(src["revive_end"])
			s.hero_revive_start = float(src.get("revive_start", 0.0)) if _is_number(src.get("revive_start")) else 0.0
			var cost_src: Dictionary = src.get("revive_cost") if src.get("revive_cost") is Dictionary else {}
			for res_id: Variant in cost_src:
				if str(res_id) in db.resource_ids and _is_number(cost_src[res_id]):
					s.hero_revive_cost[str(res_id)] = int(cost_src[res_id])
	elif s.hero_health <= Hero.DEATH_EPSILON:
		s.hero_health = db.hero.max_health
	_decode_hero_items(db, s, src, warnings)


## Kahramanın eşyaları: bilinmeyen eşya atılır, yanlış yuvadaki takılı eşya çantaya döner, çanta sınırı aşılırsa
## fazlası atılır (uyarıyla).
static func _decode_hero_items(db: GameDb, s: GameStateData, src: Dictionary, warnings: PackedStringArray) -> void:
	var rules := db.hero.items
	if _is_number(src.get("item_rng")):
		s.hero_item_rng = int(src["item_rng"]) & SeededRandom.MASK
	if _is_number(src.get("scrolls")):   # v50 öncesi: tek sayaç = Genel parşömen
		HeroItems.add_scrolls(s, 0, maxi(0, int(src["scrolls"])))
	elif src.get("scrolls") is Array:
		var list: Array = src["scrolls"]
		for tier in mini(list.size(), db.hero.items.scroll_tiers()):
			if _is_number(list[tier]) and int(list[tier]) > 0:
				HeroItems.add_scrolls(s, tier, int(list[tier]))
	s.hero_revives = maxi(0, int(src["revives"])) if _is_number(src.get("revives")) else 0   # v57: canlandırma parşömeni
	s.hero_resets = maxi(0, int(src["resets"])) if _is_number(src.get("resets")) else 0   # v59: sıfırlama parşömeni
	if src.get("foods") is Dictionary:   # v55: Aşhane yemekleri; bilinmeyen yemek atılır
		var foods: Dictionary = src["foods"]
		for food_id: Variant in foods:
			if db.livestock.foods.has(str(food_id)) and _is_number(foods[food_id]) and int(foods[food_id]) > 0:
				Workshop.add_food(s, str(food_id), int(foods[food_id]))
	var bag: Array[String] = []
	var list: Array = src.get("items") if src.get("items") is Array else []
	for entry: Variant in list:
		if entry is String and not HeroItems.item(db, entry).is_empty():
			bag.append(entry)
		else:
			warnings.append("Kahramanın çantasında bilinmeyen bir eşya vardı, atıldı.")
	var equipped: Dictionary = src.get("equipped") if src.get("equipped") is Dictionary else {}
	for slot: Variant in equipped:
		var item_id := str(equipped[slot])
		if HeroItems.item(db, item_id).is_empty():
			warnings.append("Kahramanın takılı bilinmeyen bir eşyası vardı, atıldı.")
		elif HeroItems.item(db, item_id)["slot"] != str(slot):
			bag.append(item_id)
		else:
			s.hero_equipped[str(slot)] = item_id
	if bag.size() > rules.bag_size:
		warnings.append("Kahramanın çantası doluydu, fazla eşyalar atıldı.")
		bag.resize(rules.bag_size)
	s.hero_items = bag
	# 2026-12-15'ten beri birleştirme el ile (HeroItems.combine): okumada birleşme yok.


## Maceralar. Kayıtta yoksa (eski kayıt) ilk macera şimdiden bir aralık sonra çıkar.
static func _decode_adventures(db: GameDb, s: GameStateData, d: Dictionary, now: float,
		warnings: PackedStringArray) -> void:
	var src: Dictionary = d.get("adventures") if d.get("adventures") is Dictionary else {}
	var items: Array = src.get("list") if src.get("list") is Array else []
	for entry: Variant in items:
		var a: Adventure = Adventure.from_dict(entry) if entry is Dictionary else null
		if a == null or not World.in_bounds(db, s, a.x, a.y) or Adventures.at(s, a.x, a.y) != null:
			warnings.append("Kayıttaki bir macera geçersizdi, kaldırıldı.")
			continue
		s.adventures.append(a)
	s.adventure_next = float(src["next"]) if _is_number(src.get("next")) and float(src["next"]) > 0.0 \
			else now + Adventures.interval_sec(db, s)
	s.adventure_rng = int(src["rng"]) & SeededRandom.MASK if _is_number(src.get("rng")) \
			else GameStateData.adventure_seed(s.map_seed)
	# Macera sırası: yalnızca var olan, tekrarsız maceralar.
	var queue: Array = src.get("queue") if src.get("queue") is Array else []
	for entry: Variant in queue:
		if _is_number(entry) and Adventures.by_id(s, int(entry)) != null and int(entry) not in s.adventure_queue \
				and s.adventure_queue.size() < db.hero.adventures.max_active:
			s.adventure_queue.append(int(entry))


## Seferlerdeki hükümdarlar: yalnızca sahip olunanlar, her biri en fazla bir seferde.
static func _fix_ruler_moves(s: GameStateData, warnings: PackedStringArray) -> void:
	var seen: Array[String] = []
	for move in s.moves:
		var kept: Array[String] = []
		for ruler_id in move.rulers:
			if ruler_id in s.rulers and ruler_id not in seen:
				kept.append(ruler_id)
				seen.append(ruler_id)
			else:
				warnings.append("Bir seferde tutarsız hükümdar vardı, seferden çıkarıldı.")
		move.rulers = kept


## Seferlerdeki kahraman bayrağını tutarlı kılar: kahraman ölüyse hiçbirinde, değilse en fazla birinde.
static func _fix_hero_moves(s: GameStateData, warnings: PackedStringArray) -> void:
	var seen := false
	for move in s.moves:
		if not move.hero:
			continue
		if s.hero_dead or seen:
			move.hero = false
			warnings.append("Kahraman bir seferde tutarsız görünüyordu, seferden çıkarıldı.")
		seen = true
	s.moves = s.moves.filter(func(m: Expedition) -> bool:
		return (m.hero or (m.type != Expedition.TYPE_ADVENTURE and Combat.total(m.troops) > 0)
				or (m.type == Expedition.TYPE_CARAVAN and not m.loot.is_empty())))


## Harita yerleri (dünya). Kayıtta yer yoksa (eski kayıt) tohumdan üretilir. İlhaklı vaha / tabi beyliğin bağlı
## köyü herhangi bir oyuncunun köyü olabilir (yoksa ilk oyuncunun başkenti).
static func _decode_sites(db: GameDb, s: GameStateData, d: Dictionary, now: float, warnings: PackedStringArray) -> void:
	var sites: Dictionary = d.get("sites") if d.get("sites") is Dictionary else {}
	s.sites.clear()
	for k: Variant in sites:
		var site: MapSite = MapSite.from_dict(sites[k]) if sites[k] is Dictionary else null
		if site == null or site.kind not in [MapSite.KIND_CAMP, MapSite.KIND_OASIS, MapSite.KIND_RIVAL] \
				or not World.in_bounds(db, s, site.x, site.y) or (site.is_rival() and site.name.is_empty()):
			warnings.append("Kayıttaki '%s' harita yeri geçersizdi, kaldırıldı." % k)
			continue
		site.base_troops = _known_units(db, site.base_troops)
		site.troops = _known_units(db, site.troops)
		if site.annexed:
			site.owner_village = World.owner_id(s, site)
		else:
			site.owner_village = 0
		if site.is_rival():
			_fix_rival(db, s, site, now)
		s.sites[site.key()] = site
	if s.sites.is_empty():
		s.sites = World.generate_sites(db, s.map_seed, now, s.mode, World.size_rules(db, s), s.team_mode)


## Bağlam oyuncusunun seferleri, raporları, işaretleri, maceraları, baskın zamanlayıcısı ve alınmış görevleri.
static func _decode_player_world(db: GameDb, s: GameStateData, d: Dictionary, now: float,
		warnings: PackedStringArray) -> void:
	var moves: Array = d.get("moves") if d.get("moves") is Array else []
	for entry: Variant in moves:
		var move: Expedition = Expedition.from_dict(entry) if entry is Dictionary else null
		if move == null or move.type not in [Expedition.TYPE_ATTACK, Expedition.TYPE_SCOUT, Expedition.TYPE_RETURN,
				Expedition.TYPE_ADVENTURE, Expedition.TYPE_REINFORCE, Expedition.TYPE_SETTLE, Expedition.TYPE_SUPPORT,
				Expedition.TYPE_CARAVAN, Expedition.TYPE_JOIN] or (move.type == Expedition.TYPE_ADVENTURE and not move.hero):
			warnings.append("Kayıttaki bir sefer geçersizdi, kaldırıldı.")
			continue
		move.troops = _known_units(db, move.troops)
		move.loot = _known_amounts(db, move.loot)
		move.from_village = s.village_or_capital(move.from_village).id
		if Combat.total(move.troops) > 0 or move.hero or (move.type == Expedition.TYPE_CARAVAN and not move.loot.is_empty()):
			s.moves.append(move)

	var reports: Array = d.get("reports") if d.get("reports") is Array else []
	for report: Variant in reports:
		if report is Dictionary and s.reports.size() < db.world.max_reports:
			s.reports.append(report)

	var flags: Dictionary = d.get("flags") if d.get("flags") is Dictionary else {}
	for k: Variant in flags:
		s.flags[str(k)] = bool(flags[k])
	var counters: Dictionary = d.get("counters") if d.get("counters") is Dictionary else {}
	for k: Variant in counters:
		s.counters[str(k)] = maxi(0, int(counters[k]))

	_decode_adventures(db, s, d, now, warnings)

	# Baskın zamanlayıcısı: kayıtta yoksa (eski kayıt) yeni oyundaki gibi kurulur (add_player).
	var raid: Dictionary = d.get("raid") if d.get("raid") is Dictionary else {}
	if raid.get("enabled") is bool:
		s.raid_enabled = raid["enabled"]
	if _is_number(raid.get("next")):
		s.raid_next = float(raid["next"])
	else:
		s.raid_next = now + Raids.first_delay(db, s)   # kayıttaki hızla
	if _is_number(raid.get("count")):
		s.raid_count = maxi(0, int(raid["count"]))
	if _is_number(raid.get("rng")):
		s.raid_rng = int(raid["rng"]) & SeededRandom.MASK
	s.raid_target = s.village_or_capital(int(raid["target"]) if _is_number(raid.get("target")) else 0).id
	# Yoldaki baskın ordusu (v38): bozuksa veya birliksizse atılır; hedef köy artık yoksa başkente yürür.
	var march: Expedition = Expedition.from_dict(raid["march"]) if raid.get("march") is Dictionary else null
	if march != null and Combat.total(march.troops) > 0 and march.end_time > march.start_time:
		march.type = Expedition.TYPE_BANDIT_RAID
		march.target_id = s.village_or_capital(march.target_id).id
		s.raid_march = march
	elif raid.get("march") is Dictionary:
		warnings.append("baskın ordusu okunamadı, atıldı")

	var claimed: Dictionary = d.get("quests_claimed") if d.get("quests_claimed") is Dictionary else {}
	for k: Variant in claimed:
		if bool(claimed[k]):
			s.quests_claimed[str(k)] = true


## Rakip orduları (dünya): hedef köy herhangi bir oyuncunun köyü olabilir (yoksa ilk oyuncunun başkenti).
static func _decode_rival_attacks(db: GameDb, s: GameStateData, d: Dictionary, now: float,
		warnings: PackedStringArray) -> void:
	var rival_src: Dictionary = d.get("rival_attacks") if d.get("rival_attacks") is Dictionary else {}
	if rival_src.get("enabled") is bool:
		s.rival_attacks_enabled = rival_src["enabled"]
	if _is_number(rival_src.get("rng")):
		s.rival_rng = int(rival_src["rng"]) & SeededRandom.MASK
	var armies: Array = rival_src.get("armies") if rival_src.get("armies") is Array else []
	for entry: Variant in armies:
		var army: Expedition = Expedition.from_dict(entry) if entry is Dictionary else null
		if army == null or army.type != Expedition.TYPE_RIVAL_ATTACK or Rivals.site_of(s, army) == null:
			warnings.append("Kayıttaki bir rakip ordusu geçersizdi, kaldırıldı.")
			continue
		army.troops = _known_units(db, army.troops)
		if s.any_village_by_id(army.target_id) == null:
			army.target_id = s.players[0].villages[0].id if s.players[0].villages.size() > 0 else 0
			for v in s.players[0].villages:
				if v.capital:
					army.target_id = v.id
		if Combat.total(army.troops) > 0:
			s.rival_attacks.append(army)
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival() and site.next_attack_at <= 0.0:
			site.next_attack_at = now + Rivals.first_attack_seconds(db, s)


## Ortak saldırılar (dünya): açanı ve hedef köyü var olmalı; grupların sahibi var olan oyuncu, birimleri bilinen,
## çıkış köyü yoksa sahibinin başkenti. Kampa yürüyen katılma seferi olmayan ve grubu kalmayan toplanan kamp da
## kalır (açan bekleyebilir); yürüyen ama grubu kalmayan ordu silinir.
## Turlu savaşlar: savaşılan köy ya da savunan yoksa savaş atılır (saldıranların birlikleri kaybolmasın diye
## gruplar eve döndürülmez: bozuk kayıt); bilinmeyen birimler ve sahibi olmayan gruplar düşer.
static func _decode_battles(db: GameDb, s: GameStateData, d: Dictionary) -> void:
	s.battles.clear()
	for entry: Variant in (d.get("battles") if d.get("battles") is Array else []):
		var b: Battle = Battle.from_dict(entry) if entry is Dictionary else null
		if b == null or s.any_village_by_id(b.village_id) == null or s.player_by_id(b.defender) == null:
			continue
		var kept: Array[Dictionary] = []
		for g in b.groups:
			if s.player_by_id(int(g["owner"])) == null:
				continue
			g["troops"] = _known_units(db, g["troops"])
			g["sent"] = _known_units(db, g["sent"])
			g["lost"] = _known_units(db, g["lost"])
			kept.append(g)
		b.groups = kept
		b.attacker_dead = _known_units(db, b.attacker_dead)
		b.defender_dead = _known_units(db, b.defender_dead)
		if not b.groups.is_empty():
			s.battles.append(b)


## Çarşı: geçersiz mal, fiyat veya satıcı atılır (satıcının malı geri verilmez: bozuk kayıt). Kayıtta yoksa (v49
## öncesi) ilk tüccarlar hemen gelir.
static func _decode_bazaar(db: GameDb, s: GameStateData, d: Dictionary, now: float) -> void:
	s.bazaar_listings.clear()
	var src: Dictionary = d.get("bazaar") if d.get("bazaar") is Dictionary else {}
	for entry: Variant in (src.get("listings") if src.get("listings") is Array else []):
		if not entry is Dictionary:
			continue
		var e: Dictionary = entry
		if not (_is_number(e.get("id")) and _is_number(e.get("seller")) and _is_number(e.get("price"))):
			continue
		var good := str(e.get("good", ""))
		if good == Bazaar.GOOD_SCROLL:
			good = Bazaar.scroll_good(0)   # v50 öncesi parşömen: Genel
		var seller := int(e["seller"])
		if not Bazaar.valid_good(db, good) \
				or (seller != Bazaar.MERCHANT and s.player_by_id(seller) == null):
			continue
		s.bazaar_listings.append({"id": int(e["id"]), "seller": seller, "good": good,
				"price": clampi(int(e["price"]), db.bazaar.min_price, db.bazaar.max_price),
				"listed": float(e.get("listed", now)) if _is_number(e.get("listed")) else now,
				"expires": maxf(0.0, float(e.get("expires", 0.0))) if _is_number(e.get("expires")) else 0.0,
				"buy_at": maxf(0.0, float(e.get("buy_at", 0.0))) if _is_number(e.get("buy_at")) else 0.0})
	s.bazaar_next = float(src["next"]) if _is_number(src.get("next")) else now
	s.bazaar_rng = int(src["rng"]) & SeededRandom.MASK if _is_number(src.get("rng")) \
			else (s.map_seed * 4241 + 77) & SeededRandom.MASK


static func _decode_joint_attacks(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	s.joint_attacks.clear()
	for entry: Variant in (d.get("joint_attacks") if d.get("joint_attacks") is Array else []):
		var joint: JointAttack = JointAttack.from_dict(entry) if entry is Dictionary else null
		if joint == null or s.player_by_id(joint.owner) == null \
				or (not joint.hidden and s.any_village_by_id(joint.target_village) == null):
			warnings.append("Kayıttaki bir ortak saldırı geçersizdi, kaldırıldı.")
			continue
		for group in joint.groups.duplicate():
			var owner := s.player_by_id(group.owner)
			group.troops = _known_units(db, group.troops)
			if owner == null or (Combat.total(group.troops) <= 0 and not group.hero and not joint.hidden):
				joint.groups.erase(group)
				continue
			if not joint.hidden and not owner.villages.any(func(v: VillageState) -> bool: return v.id == group.from_village):
				for v in owner.villages:
					if v.capital:
						group.from_village = v.id
		if joint.is_marching() and joint.groups.is_empty():
			continue
		s.joint_attacks.append(joint)


## Rakip gözcüleri (dünya; rival_attacks.scouts): rakibi ve hedef köyü var olmalı.
static func _decode_rival_scouts(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	s.rival_scouts.clear()
	var src: Dictionary = d.get("rival_attacks") if d.get("rival_attacks") is Dictionary else {}
	for entry: Variant in (src.get("scouts") if src.get("scouts") is Array else []):
		var scout: Expedition = Expedition.from_dict(entry) if entry is Dictionary else null
		if scout == null or scout.type != Expedition.TYPE_RIVAL_SCOUT or Rivals.site_of(s, scout) == null \
				or s.any_village_by_id(scout.target_id) == null:
			warnings.append("Kayıttaki bir rakip gözcüsü geçersizdi, kaldırıldı.")
			continue
		scout.troops = _known_units(db, scout.troops)
		if Combat.total(scout.troops) > 0:
			s.rival_scouts.append(scout)


## Kimlik sayacı: kayıttaki ile tüm oyuncuların sefer, macera ve rapor kimliklerinin büyüğünden sonrası.
## Takımlar (yalnızca çok oyunculu dünyada): üyeler var olan oyuncular ve her oyuncu en fazla bir takımda; adsız
## veya kimliği yinelenen takım atılır; takımlı modda takımlar (boş olsalar da) kalır, eksikleri açılır ve üye sayısı
## takımın sınırına kırpılır; herkes tek modunda (eski kayıtların ittifakları) üyesiz takım atılır.
static func _decode_alliances(db: GameDb, s: GameStateData, d: Dictionary, warnings: PackedStringArray) -> void:
	s.alliances.clear()
	var list: Array = d.get("alliances") if d.get("alliances") is Array else []
	if not s.is_multiplayer():
		if not list.is_empty():
			warnings.append("Tek oyunculu dünyada takım olmaz; kayıttaki takımlar atıldı.")
		return
	var teamed := Alliances.has_teams(db, s)
	var limit := Alliances.capacity(db, s) if teamed else 1 << 30
	var used_ids := {}
	var members_seen := {}
	for entry: Variant in list:
		var ad: Dictionary = entry if entry is Dictionary else {}
		var alliance := Alliance.new()
		alliance.id = int(ad["id"]) if _is_number(ad.get("id")) else 0
		alliance.name = str(ad.get("name", "")).strip_edges() if ad.get("name") is String else ""
		alliance.tag = str(ad.get("tag", "")).strip_edges() if ad.get("tag") is String else ""
		if alliance.id <= 0 or used_ids.has(alliance.id) or alliance.name.is_empty() or alliance.tag.is_empty():
			warnings.append("Kayıttaki bir takım okunamadı (kimlik/ad), kaldırıldı.")
			continue
		for raw: Variant in (ad.get("members") if ad.get("members") is Array else []):
			var pid := int(raw) if _is_number(raw) else 0
			if s.player_by_id(pid) == null or members_seen.has(pid) or alliance.members.size() >= limit:
				warnings.append("%s takımında geçersiz, başka takımda olan veya fazla üye atıldı." % alliance.name)
				continue
			members_seen[pid] = true
			alliance.members.append(pid)
		if alliance.members.is_empty() and not teamed:
			continue
		used_ids[alliance.id] = true
		s.alliances.append(alliance)
	if teamed:
		var count := int(Alliances.mode(db, s)["teams"])
		if s.alliances.size() > count:
			warnings.append("Takım modundakinden fazla takım vardı; fazlası atıldı.")
			s.alliances.resize(count)


## Destek birlikleri: sahibi var olan başka bir oyuncu, ev sahibiyle müttefik ve birlikleri destek olabilecek
## türde olmalı; çıkış köyü sahibinin değilse sahibinin başkenti olur; aynı sahip ve köyden gelenler birleşir.
## Müttefik olmayanların destekleri anında çıkış köyüne geri konur (dönüş seferi kurulmaz).
static func _fix_support(db: GameDb, s: GameStateData, warnings: PackedStringArray) -> void:
	for host_player in s.players:
		for v in host_player.villages:
			var raw := v.support.duplicate()
			v.support.clear()
			for group: SupportGroup in raw:
				var owner := s.player_by_id(group.owner)
				var clean: Dictionary[String, int] = {}
				for unit_id: String in group.troops:
					if Support.is_supportable(db, unit_id) and group.troops[unit_id] > 0:
						clean[unit_id] = group.troops[unit_id]
				if owner == null or owner == host_player or clean.is_empty():
					warnings.append("%s köyündeki geçersiz bir destek kaldırıldı." % v.name)
					continue
				var from: VillageState = null
				for own in owner.villages:
					if own.id == group.from_village:
						from = own
				if from == null:
					for own in owner.villages:
						if own.capital:
							from = own
				if not Alliances.are_allied(s, owner.id, host_player.id):
					warnings.append("%s köyündeki destek takım arkadaşından değildi, evine döndü." % v.name)
					for unit_id: String in clean:
						from.troops[unit_id] = from.troops.get(unit_id, 0) + clean[unit_id]
					continue
				Support.add(v, owner.id, from.id, clean)


static func _fix_next_id(s: GameStateData, d: Dictionary) -> void:
	var highest := 0
	for p in s.players:
		for move in p.moves:
			highest = maxi(highest, move.id)
		for a in p.adventures:
			highest = maxi(highest, a.id)
		for report in p.reports:
			highest = maxi(highest, int(report.get("id", 0)))
	for army in s.rival_attacks:
		highest = maxi(highest, army.id)
	for alliance in s.alliances:
		highest = maxi(highest, alliance.id)
	for listing in s.bazaar_listings:
		highest = maxi(highest, int(listing["id"]))
	for battle in s.battles:
		highest = maxi(highest, battle.id)
	var next_id := int(d.get("next_id", 1)) if _is_number(d.get("next_id")) else 1
	s.next_id = maxi(next_id, highest + 1)


## Yalnızca tanımlı birlik türlerini ve pozitif adetleri bırakır.
static func _known_units(db: GameDb, troops: Dictionary[String, int]) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for unit_id: String in troops:
		if db.units.has(unit_id) and troops[unit_id] > 0:
			result[unit_id] = troops[unit_id]
	return result


## Eski sürümdeki bir kaydı adım adım güncel sürüme taşır.
static func migrate(d: Dictionary, from_version: int) -> Dictionary:
	var version := from_version
	while version < CURRENT_VERSION:
		d = _migrate_step(d, version)
		version += 1
	d["version"] = CURRENT_VERSION
	return d


## v63 öncesi kayıtta tabi olan beyliklerin kare anahtarları (tabi etme kalktı; okununca bağımsız olurlar).
static func _former_vassals(d: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var sites: Dictionary = d.get("sites") if d.get("sites") is Dictionary else {}
	for k: Variant in sites:
		if sites[k] is Dictionary and (sites[k] as Dictionary).get("vassal") is bool and sites[k]["vassal"]:
			result.append(str(k))
	return result


## v62 (Görkem, 2026-12-21): başkent dışındaki köylerde yalnızca başkentte kurulan binalar kalkar; bina seviyelerinin
## bedeli, o binalardaki inşaat ve zanaat/güçlendirme işlerinin bedeli o köye iade edilir (depoya sığdığı kadar), valinin
## sırasındaki işleri düşer. Kasabada (bitişik köyler) kimliği en küçük olmayan köylerin Suru en üst seviyeye çıkar.
static func _capital_only_and_town_walls(db: GameDb, s: GameStateData, warnings: PackedStringArray) -> void:
	var context := s.player
	for p in s.players:
		s.use_player(p)
		var previous := s.village
		for v in p.villages:
			s.use_village(v)
			if not v.capital:
				var refund: Dictionary[String, int] = {}
				var removed := PackedStringArray()
				for building_id: String in v.building_levels.keys().duplicate():
					if not db.buildings.has(building_id) or not db.buildings[building_id].capital_only:
						continue
					for level in int(v.building_levels[building_id]):
						refund = Combat.plus(refund, Construction.building_cost_at(db, building_id, level))
					if int(v.building_levels[building_id]) > 0:
						removed.append(db.buildings[building_id].name)
					v.building_levels[building_id] = 0
				var job: ConstructionJob = v.queue.get(GameStateData.SLOT_VILLAGE)
				if job != null and not job.is_field() and db.buildings.has(job.building_id) \
						and db.buildings[job.building_id].capital_only:
					refund = Combat.plus(refund, job.cost)
					v.queue.erase(GameStateData.SLOT_VILLAGE)
				for workshop: WorkshopJob in [v.craft_job, v.cook_job, v.scribe_job]:
					if workshop != null:
						Workshop.refund(db, s, workshop.cost)   # ürünler (deri, et) köye, kaynaklar depoya
				v.craft_job = null
				v.cook_job = null
				v.scribe_job = null
				if v.blessing_job != null:
					refund = Combat.plus(refund, v.blessing_job.cost)
					v.blessing_job = null
				v.plan.assign(v.plan.filter(func(item: PlanItem) -> bool:
					return item.is_field() or not db.buildings.has(item.building_id) or not db.buildings[item.building_id].capital_only))
				Economy.gain(db, s, refund)
				if not removed.is_empty():
					warnings.append("%s: yalnızca başkentte kurulan binalar kaldırıldı, bedelleri iade edildi (%s)." % [
							v.name, ", ".join(removed)])
			for other in Towns.members(s, v):
				if other.id < v.id:
					Villages.raise_town_wall(db, v)
					break
		s.use_village(previous)
	s.use_player(context)


## Askersiz kalıp yeniden dolma zamanı kurulmamış obalar (baskın ordusu obadan çıkıp yok olunca oluşuyordu; 2026-12-15'e
## kadar Raids zamanlayıcıyı kurmuyordu, Görkem'in çevrimiçi dünyasında 28 obanın hepsi boştu ve baskınlar durmuştu)
## hemen dolar.
static func _revive_dead_camps(_db: GameDb, s: GameStateData, now: float) -> void:
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_camp() and site.troop_count() == 0 and site.respawn_at <= 0.0 and not site.base_troops.is_empty():
			site.respawn_at = now


static func _migrate_step(d: Dictionary, from_version: int) -> Dictionary:
	match from_version:
		62:
			pass  # v62 → v63: tabi beylikler okumada bağımsız (Rivals.resume_former_vassal), defense_boost varsayılan.
		61:
			pass  # v61 → v62: başkent binaları ve kasaba Suru okumada (_capital_only_and_town_walls).
		60:
			pass  # v60 → v61: YZ zorluğu; okumada varsayılan.
		59:
			pass  # v59 → v60: vaha hayvanlarının artışı; okumada varsayılan (MapSite.from_dict).
		57:
			# v57 → v58: yerin tek "intel"i ilk oyuncunun (tek oyunculuda oyuncu, çevrimiçinde kurucu; kimin keşfettiği
			# kayıtlı değildi).
			var first := "1"
			if d.get("players") is Array and not d["players"].is_empty() and d["players"][0] is Dictionary:
				first = str(int(d["players"][0].get("id", 1)))
			if d.get("sites") is Dictionary:
				for k: Variant in d["sites"]:
					var sd: Variant = d["sites"][k]
					if sd is Dictionary and sd.get("intel") is Dictionary and (sd["intel"] as Dictionary).has("time"):
						sd["intel"] = {first: sd["intel"]}
		56:
			pass  # v56 → v57: çanta/ayakkabı yuvaları, canlandırma parşömeni, Medrese yazımı; okumada boş.
		55:
			pass  # v55 → v56: ZP köyde; bölgenin eski "vp"si okumada merkezdekine aktarılır (_decode_victory).
		54:
			pass  # v54 → v55: hayvancılık 2. sürüm (ürünler, Tabakhane/Aşhane işleri, yemekler); okumada boş.
		53:
			pass  # v53 → v54: hayvancılık; okumada köyler başlangıç sürüsüyle.
		52:
			pass  # v52 → v53: beyliklerin gelişmesi; okumada varsayılan.
		51:
			pass  # v51 → v52: kahramanın ölüm sayısı; okumada varsayılan.
		50:
			pass  # v50 → v51: turlu savaşlar; eskilerde yok.
		49:
			pass  # v49 → v50: dereceli parşömenler; okumada çevrilir.
		48:
			pass  # v48 → v49: çarşı; eskilerde yok.
		47:
			pass  # v47 → v48: altın; eskilerde yok (hazine 0, damarlar okumada yerleşir).
		46:
			pass  # v46 → v47: + basma (parşömen sayacı, artılı eşyalar); eskilerde yok.
		45:
			pass  # v45 → v46: rakip aklı ve oba büyümesi; eski kayıtlarda yok (oba zamanlayıcısı okumada kurulur).
		44:
			pass  # v44 → v45: kuşatma (mancınık hedefi, rakibin yıkık suru); eski kayıtlarda yok.
		43:
			pass  # v43 → v44: ortak saldırılar ("joint_attacks"); eski kayıtlarda yok.
		42:
			pass  # v42 → v43: seferlerde hükümdar ("rulers"); eski seferlerde yok, hükümdarlar başkentte.
		41:
			pass  # v41 → v42: takım modu (eksikse herkes tek); Elçilik ve ittifak davetleri okumada atılır.
		40:
			# v40 → v41: hükümdarlar listesi (okumada "id" → "owned"); ibadethane güçlendirmeleri araştırılır olur:
			# o ana kadar binanın seviyesinden geliyorlardı, okumada hepsi o seviyede başlar.
			for player: Variant in d.get("players", []):
				if player is Dictionary:
					for village: Variant in player.get("villages", []):
						if village is Dictionary and not village.has("blessings"):
							village["blessings_from_level"] = true
		39:
			pass  # v39 → v40: nehirler; okumada (decode sonunda) üretilir.
		38:
			pass  # v38 → v39: hükümdar (Saray); eski kayıtlarda hükümdar yok.
		37:
			pass  # v37 → v38: yoldaki eşkıya baskın ordusu (raid.march); eski kayıtlarda yolda ordu yok.
		36:
			pass  # v36 → v37: rakibin medeniyeti; eski rakipler varsayılan (beylik).
		35:
			pass  # v35 → v36: medeniyet; eski oyuncular varsayılan medeniyette (Osmanlı).
		34:
			# v34 → v35: harita boyutu; eski dünyalar kipin eski boyutunda (tek oyunculu 15×15, çok oyunculu 25×25).
			if not d.has("map_size"):
				d["map_size"] = 25 if str(d.get("mode", "")) == GameStateData.MODE_MULTIPLAYER else 15
		33:
			pass  # v33 → v34: Pazar enflasyonu; eski oyuncularda baskı yok.
		32:
			pass  # v32 → v33: valinin odağı; eski köylerde veri varsayılanı (Ekonomi).
		31:
			pass  # v31 → v32: macera sırası; eski kayıtlarda boş.
		30:
			pass  # v30 → v31: kahraman eşyaları; eski kahramanlarda çanta boş.
		29:
			pass  # v29 → v30: araştırma ağacı; eski oyuncularda boş.
		28:
			pass  # v28 → v29: kervan yedek oranı; eski köylerde veri varsayılanı.
		27:
			pass  # v27 → v28: köy emri; eski köylerde yok.
		26:
			pass  # v26 → v27: kervanlar; eski köylerde kapalı.
		25:
			pass  # v25 → v26: otomatik geliştirme; eski köylerde kapalı.
		24:
			pass  # v24 → v25: destek birlikleri; eski köylerde destek yok.
		23:
			pass  # v23 → v24: ittifaklar; eski dünyalarda ittifak yok.
		22:
			pass  # v22 → v23: köy sadakati; eski köylerde tam.
		21:
			pass  # v21 → v22: başlangıç koruması; eski oyuncular korumasız.
		20:
			# v20 → v21: dünya kipi; eski dünyalar tek oyunculu (sunucuda kurulanlar da 15×15 kalır).
			if not d.has("mode"):
				d["mode"] = GameStateData.MODE_SINGLE
		0:
			pass  # Sürüm alanı olmayan kayıt: biçim v1 ile aynı kabul edilir.
		1:
			# v1 → v2: ordu ve eğitim kuyruğu eklendi, eski kayıtlarda boş başlar.
			if not d.has("troops"):
				d["troops"] = {}
			if not d.has("training_queue"):
				d["training_queue"] = []
		2:
			# v2 → v3: harita (yerler tohumdan üretilir), seferler, raporlar, işaretler.
			for key: String in ["sites", "flags"]:
				if not d.has(key):
					d[key] = {}
			for key: String in ["moves", "reports"]:
				if not d.has(key):
					d[key] = []
		3:
			# v3 → v4: baskın zamanlayıcısı, açlık sayacı ve görevler. Baskın zamanlayıcısı
			# kayıtta olmadığından okuma sırasında yeni oyundaki gibi (şimdiden ilk baskın süresi) kurulur.
			if not d.has("starvation"):
				d["starvation"] = 0.0
			if not d.has("quests_claimed"):
				d["quests_claimed"] = {}
		4:
			# v4 → v5: birlik donanımı (Silahhane). Eski kayıtlarda tüm birlikler seviye 0, araştırma yok.
			if not d.has("unit_levels"):
				d["unit_levels"] = {}
			if not d.has("research"):
				d["research"] = null
		5:
			# v5 → v6: vali. Eski kayıtlarda vali atanmamış, sıra boş.
			if not d.has("governor"):
				d["governor"] = {"appointed": false, "plan": []}
		6:
			# v6 → v7: kahraman. Eski kayıtlarda yeni oyundaki gibi (seviye 1, tam can) köyde başlar.
			if not d.has("hero"):
				d["hero"] = {}
		7:
			# v7 → v8: maceralar. Eski kayıtlarda macera yok; ilk macera okumada şimdiden bir aralık sonra kurulur.
			if not d.has("adventures"):
				d["adventures"] = {}
		8:
			pass  # v8 → v9: rakip beylikler; okumada tohumdan eklenir (decode, Rivals.ensure).
		9:
			pass  # v9 → v10: rakip saldırıları; okumada açık (varsayılan), ilk deneme şimdiden first_after sonra.
		10:
			pass  # v10 → v11: tabi etme; eski kayıtlarda tabi beylik yok (alanlar varsayılanla okunur).
		19:
			# v19 → v20: oyuncular. Oyuncuya ait üst düzey alanlar tek oyuncuya (kimlik 1) taşınır.
			if not d.has("players"):
				var player := {"id": 1, "name": ""}
				for key: String in PLAYER_KEYS:
					if d.has(key):
						player[key] = d[key]
						d.erase(key)
				d["players"] = [player]
		18:
			pass  # v18 → v19: rehber kartı; eski kayıtlarda görünür.
		17:
			pass  # v17 → v18: sıralama; savaş puanları eski kayıtlarda 0 başlar.
		16:
			pass  # v16 → v17: unvanlar; okumada o anki nüfus ve bölgelerden hesaplanır (kazanılan düşmez).
		15:
			pass  # v15 → v16: bölgeler + ZP; okumada eksik rakipler tamamlanır, bölgeler kurulur, tur şimdi başlar.
		14:
			pass  # v14 → v15: fetih; rakiplerde sadakat (eksikse okumada tam).
		13:
			pass  # v13 → v14: yeni köy; etkin köy yoksa başkent.
		12:
			pass  # v12 → v13: konumlu seferler; eksik köy bağlantıları (0) okumada/kurallarda başkent sayılır.
		11:
			# v11 → v12: birden çok köy. Köye ait üst düzey alanlar tek köye (başkent, 0,0) taşınır.
			if not d.has("villages"):
				var v := {"id": 1, "x": 0, "y": 0, "capital": true}
				for old_key: String in VILLAGE_KEYS:
					if d.has(old_key):
						v[VILLAGE_KEYS[old_key]] = d[old_key]
						d.erase(old_key)
				d["villages"] = [v]
	return d


## Rakibin seviyesi ve birlikleri veriye uydurulur (veri değişmiş olabilir): tam güç seviyeden yeniden
## hesaplanır, seviye tablosunda olmayan birlik atılır, sayılar beyliğin ulaşabileceği en büyük güce (Rivals.max_troops)
## kırpılır, seviye atlama zamanı eksikse kurulur. (2026-12-22'ye kadar tabana kırpılıyordu: ayak uydurma ve savunma
## artışıyla büyümüş ordu her açılışta, sunucu yeniden başlayınca ve çevrimiçi görüntüde küçülüyordu.)
static func _fix_rival(db: GameDb, s: GameStateData, site: MapSite, now: float) -> void:
	site.level = clampi(site.level, 1, db.rivals.max_level)
	if not site.civ.is_empty() and not db.civilizations.has(site.civ):
		site.civ = ""
	site.base_troops = Rivals.base_troops(db, site.level, site.civ)
	var most := Rivals.max_troops(db, site)
	for unit_id: String in site.troops.keys():
		site.troops[unit_id] = mini(site.troops[unit_id], most.get(unit_id, 0))
		if site.troops[unit_id] <= 0:
			site.troops.erase(unit_id)
	if site.loyalty < 0.0 or site.loyalty > db.rivals.loyalty_max:
		site.loyalty = db.rivals.loyalty_max
	if site.level >= db.rivals.max_level:
		site.next_level_at = 0.0
	elif site.next_level_at <= 0.0:
		site.next_level_at = now + Rivals.level_up_seconds(db, site.level, s.speed)


static func _is_batch_valid(db: GameDb, batch: TrainingBatch) -> bool:
	return db.units.has(batch.unit_id) and db.units[batch.unit_id].trainable \
			and batch.count > 0 and batch.remaining > 0 and batch.remaining <= batch.count \
			and batch.each_sec > 0.0


static func _is_job_valid(db: GameDb, s: GameStateData, job: ConstructionJob) -> bool:
	if job.slot == GameStateData.SLOT_FIELD:
		if not Construction.is_valid_field(s, job.field_index):
			return false
		return job.to_level == s.field_levels[job.field_index] + 1 and job.to_level <= db.fields.max_level
	if not db.buildings.has(job.building_id):
		return false
	return job.to_level == s.building_level(job.building_id) + 1 \
			and job.to_level <= db.buildings[job.building_id].max_level


static func _known_amounts(db: GameDb, amounts: Dictionary[String, int]) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for res_id: String in amounts:
		if res_id in db.resource_ids or res_id == Gold.ID or Livestock.is_animal(db, res_id) \
				or db.livestock.products.has(res_id):
			result[res_id] = amounts[res_id]
	return result


static func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT
