extends TestCase
## Yapay zekâ oyuncular (Bots): ekleme, vali ve otomatik geliştirme, rakip oyuncuya yağma, takım arkadaşına destek,
## kayıt ve sunucu.


## Çok oyunculu dünya: oyuncu 1 (insan) + `bots` yapay zekâ; koruma yok, baskın/macera/beylik/tur kapalı.
func _world(mode: String, bots: int, size: int = 25) -> GameStateData:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER, 1, size, "", mode, 0)
	Bots.add_bots(db, s, bots, 1000.0)
	for p in s.players:
		s.use_player(p)
		p.raid_enabled = false
		p.adventure_next = 0.0
		p.protected_until = 0.0
		Hero.die(s)
	s.use_player(s.players[0])
	for k: String in s.sites.keys():
		if s.sites[k].is_rival():
			s.sites.erase(k)
	s.regions.clear()
	s.round_over = true
	return s


func _bot(s: GameStateData, index: int = 0) -> PlayerState:
	var n := 0
	for p in s.players:
		if p.ai:
			if n == index:
				return p
			n += 1
	return null


func test_bots_fill_teams_and_get_governors() -> void:
	var db := real_db()
	var s := _world("2v2", 3)
	check_eq(s.players.size(), 4)
	check_eq(s.alliances[0].members.size(), 2, "kurucunun takımına bir yapay zekâ")
	check_eq(s.alliances[1].members.size(), 2)
	var bot := _bot(s)
	check(bot.name.ends_with(db.bots.name_suffix))
	check(bot.bot_check_at > 1000.0)
	var capital := bot.villages[0]
	check(capital.governor and capital.auto_develop, "vali ve otomatik geliştirme")
	check_eq(capital.auto_focus, db.bots.focus_cycle[0])
	check_eq(_bot(s, 1).villages[0].auto_focus, db.bots.focus_cycle[1 % db.bots.focus_cycle.size()])
	check_eq(Bots.add_bots(db, s, 2, 1000.0).size(), 0, "takımlar doluyken eklenmez")
	var ffa := _world(TeamsDef.FFA, 2)
	check_eq(ffa.players.size(), 3)
	check(ffa.alliances.is_empty())
	var single := new_state()
	check(Bots.add_bots(db, single, 1, 1000.0).is_empty(), "tek oyunculuda yapay zekâ yok")


func test_bot_develops_village() -> void:
	var db := real_db()
	var s := _world(TeamsDef.FFA, 1)
	var bot := _bot(s)
	var before := bot.villages[0].building_levels.duplicate()
	var fields_before: int = 0
	for level in bot.villages[0].field_levels:
		fields_before += level
	Simulation.advance(db, s, 1000.0 + 6 * 3600.0)
	var fields_after: int = 0
	for level in bot.villages[0].field_levels:
		fields_after += level
	check(fields_after > fields_before or bot.villages[0].building_levels != before, "vali bir şeyler yaptı")


func test_bot_attacks_weak_enemy_player() -> void:
	var db := real_db()
	var s := _world(TeamsDef.FFA, 1)
	var bot := _bot(s)
	var attacker := db.unit_for_role(bot.civilization, "kilic")
	bot.villages[0].troops[attacker] = 200
	var previous := s.use_player(bot)
	var results := Bots.tick(db, s, s.last)
	s.use_player(previous)
	check_eq(results.size(), 1, str(results))
	check_eq(results[0]["kind"], "attack")
	var move: Expedition = results[0]["move"]
	var human := s.players[0].villages[0]
	check_eq(Vector2i(move.x, move.y), Vector2i(human.x, human.y))
	check(move.troops.get(attacker, 0) <= 140, "keep_share köyde kalır")
	check(bot.bot_check_at > s.last, "sonraki karar zamanlandı")
	# Aynı anda en fazla max_active yağma.
	previous = s.use_player(bot)
	check(Bots.tick(db, s, s.last).filter(func(r: Dictionary) -> bool: return r["kind"] == "attack").is_empty())
	s.use_player(previous)


func test_bot_skips_strong_or_protected_targets() -> void:
	var db := real_db()
	var s := _world(TeamsDef.FFA, 1)
	var bot := _bot(s)
	bot.villages[0].troops[db.unit_for_role(bot.civilization, "kilic")] = 20
	s.players[0].villages[0].troops["mizrakci"] = 300
	var previous := s.use_player(bot)
	check(Bots.tick(db, s, s.last).is_empty(), "savunma çok güçlü")
	s.use_player(previous)
	s.players[0].villages[0].troops.clear()
	s.players[0].protected_until = s.last + 1000.0
	previous = s.use_player(bot)
	check(Bots.tick(db, s, s.last).is_empty(), "korumadaki oyuncuya saldırmaz")
	s.use_player(previous)


## Görkem (2026-12-21): YZ askersiz ama kahramanlı köye 2–4 askerle defalarca saldırıp kaybediyordu: savunma tahmini
## (estimate_defense) evdeki kahramanı saymıyordu.
func test_bot_counts_defending_hero() -> void:
	var db := real_db()
	var s := _world(TeamsDef.FFA, 1)
	var bot := _bot(s)
	# Savunma birlikleri yağmaya gitmez; 2 Kılıç Ustası → yağma payı 1 (kahramansız köye yeter, kahramanlıya yetmez).
	bot.villages[0].troops[db.unit_for_role(bot.civilization, "kilic")] = 2
	var human := s.players[0]
	var without := Bots.estimate_defense(db, s, human.villages[0])
	var previous := s.use_player(human)
	with_hero(s)
	s.hero_defends = true
	var hero_defense := Hero.defense(db, s)
	s.use_player(previous)
	var with := Bots.estimate_defense(db, s, human.villages[0])
	check(with.x >= without.x + hero_defense - 0.01, "kahraman sayılır: %s → %s" % [without, with])
	previous = s.use_player(bot)
	check(Bots.tick(db, s, s.last).filter(func(r: Dictionary) -> bool: return r["kind"] == "attack").is_empty(),
			"1 Kılıç Ustasıyla kahramanlı köye saldırmaz")
	s.use_player(previous)


## Görkem (2026-12-21): "YZ'leri hızlandıralım", seçimi lobide zorluk: YZ'lerin arazi üretimi × zorluk (Kolay 1,
## Normal 1,5, Zor 2); insanınki değişmez. YZ'ler biten görevlerin ödülünü de alır.
func test_difficulty_multiplies_bot_production_only() -> void:
	var db := real_db()
	var s := _world(TeamsDef.FFA, 1)
	var bot := _bot(s)
	var human := s.players[0]
	var previous := s.use_player(human)
	var human_rate := Economy.field_production_per_hour(db, s, 0)
	s.use_player(bot)
	s.use_village(bot.villages[0])
	var base := human_rate   # aynı seviye ve bonussuz başkent
	s.bot_difficulty = ""
	check_approx(Economy.field_production_per_hour(db, s, 0), base * float(db.bots.difficulty("")["production"]), 0.001,
			"varsayılan zorluk")
	for item: Dictionary in db.bots.difficulties:
		s.bot_difficulty = str(item["id"])
		check_approx(Economy.field_production_per_hour(db, s, 0), base * float(item["production"]), 0.001, str(item["id"]))
	s.use_player(human)
	check_approx(Economy.field_production_per_hour(db, s, 0), human_rate, 0.001, "insan oyuncu değişmez")
	s.use_player(previous)


func test_bot_claims_completed_quests() -> void:
	var db := real_db()
	var s := _world(TeamsDef.FFA, 1)
	var bot := _bot(s)
	var previous := s.use_player(bot)
	s.field_levels[0] = maxi(s.field_levels[0], 1)   # "İlk kereste" türünden ilk görevler tamamlansın
	check(Quests.claimable_count(db, s) > 0, "tamamlanmış görev var")
	Bots.tick(db, s, s.last)
	check(not bot.quests_claimed.is_empty(), "YZ ödülü aldı")
	check_eq(Quests.claimable_count(db, s), 0, "bekleyen ödül kalmadı")
	s.use_player(previous)


func test_bot_never_attacks_teammate() -> void:
	var db := real_db()
	var one := _world("2v2", 1)
	check(not Alliances.are_allied(one, _bot(one).id, 1), "tek yapay zekâ boş yeri çok olan rakip takıma")
	var s := _world("2v2", 3)
	var bot: PlayerState = null
	for p in s.players:
		if p.ai and Alliances.are_allied(s, p.id, 1):
			bot = p
	s.players[0].villages[0].troops.clear()
	for p in s.players:
		if p.ai and p != bot:
			p.protected_until = s.last + 1000.0   # rakipler korumada: hedef yalnızca takım arkadaşı kalırdı
	bot.villages[0].troops[db.unit_for_role(bot.civilization, "kilic")] = 200
	var previous := s.use_player(bot)
	check(Bots.tick(db, s, s.last).is_empty())
	s.use_player(previous)


func test_bot_supports_attacked_teammate() -> void:
	var db := real_db()
	var s := _world("2v2", 3)
	var mate: PlayerState = null
	var enemy: PlayerState = null
	for p in s.players:
		if p.ai and Alliances.are_allied(s, p.id, 1):
			mate = p
		elif p.ai and enemy == null and not Alliances.are_allied(s, p.id, 1):
			enemy = p
	var defender := db.unit_for_role(mate.civilization, "mizrakci")
	mate.villages[0].troops[defender] = 40
	var enemy_unit := db.unit_for_role(enemy.civilization, "kilic")
	enemy.villages[0].troops[enemy_unit] = 30
	var human := s.players[0].villages[0]
	var previous := s.use_player(enemy)
	s.use_village(enemy.villages[0])
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, human.x, human.y, {enemy_unit: 30} as Dictionary[String, int],
			s.last), Expeditions.RESULT_OK)
	s.use_player(mate)
	var results := Bots.tick(db, s, s.last)
	s.use_player(previous)
	var supports := results.filter(func(r: Dictionary) -> bool: return r["kind"] == "support")
	check_eq(supports.size(), 1, str(results))
	var move: Expedition = supports[0]["move"]
	check_eq(move.type, Expedition.TYPE_SUPPORT)
	check_eq(move.troops.get(defender, 0), 20, "savunma birliklerinin yarısı")
	check(move.end_time < enemy.moves[0].end_time, "yağmadan önce varır")


func test_ai_flag_is_saved() -> void:
	var db := real_db()
	var s := _world(TeamsDef.FFA, 1)
	var warnings := PackedStringArray()
	var restored := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check(warnings.is_empty(), str(warnings))
	check(not restored.players[0].ai)
	check(restored.players[1].ai)
	check_approx(restored.players[1].bot_check_at, _bot(s).bot_check_at)


func test_server_adds_bots_with_world() -> void:
	var core := ServerCore.new(real_db(), ServerAccounts.new(), null, 2, 25, "2v2", 3)
	var hello := {"t": "hello", "protocol": ServerCore.PROTOCOL, "data": core.db.fingerprint,
			"save_version": SaveCodec.CURRENT_VERSION, "name": "Onur", "password": "sifre1", "team": 1}
	core.handle_message(1, JSON.stringify(hello), 1000.0)
	check_eq(core.world.players.size(), 4)
	check_eq(Bots.bot_count(core.world), 3)
	check_eq(Alliances.of(core.world, 1), core.world.alliances[1], "kurucu seçtiği takımda")
	var info: Dictionary = core.info()
	check_eq((info["teams"][0]["members"] as Array).size(), 2)


## Görkem (2026-12-22, QA denemesi): YZ'lere eşkıya baskını gelmez, kahramanı köyü savunur; eski dünyalarda da.
func test_bot_has_no_bandit_raids_and_hero_defends() -> void:
	var db := real_db()
	var s := GameStateData.create_new(db, 1000.0, 42, GameStateData.MODE_MULTIPLAYER, 1, 25, "", "2v2", 0)
	var bot: PlayerState = Bots.add_bots(db, s, 1, 1000.0)[0]
	check(not bot.raid_enabled and bot.hero_defends)
	check(s.players[0].raid_enabled, "insan oyuncunun baskınları açık kalır")
	bot.raid_enabled = true
	bot.hero_defends = false
	var previous := s.use_player(bot)
	Bots.tick(db, s, s.last)
	s.use_player(previous)
	check(not bot.raid_enabled and bot.hero_defends, "eski dünyadaki YZ de ilk kararında")
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(JSON.stringify(SaveCodec.encode(s))), s.last, warnings)
	check(not loaded.player_by_id(bot.id).raid_enabled, "okumada YZ'nin baskınları yeniden açılmaz")


## Görkem (2026-12-22): destek köyün kendi savunmasının yetmediği yağmaya gider, saldırı kalmayınca geri çağrılır.
func test_bot_support_skips_small_raids_and_comes_home() -> void:
	var db := real_db()
	var s := _world("2v2", 3)
	var mate: PlayerState = null
	var enemy: PlayerState = null
	for p in s.players:
		if p.ai and Alliances.are_allied(s, p.id, 1):
			mate = p
		elif p.ai and enemy == null and not Alliances.are_allied(s, p.id, 1):
			enemy = p
	var defender := db.unit_for_role(mate.civilization, "mizrakci")
	mate.villages[0].troops[defender] = 40
	var human := s.players[0].villages[0]
	human.troops["mizrakci"] = 100
	var enemy_unit := db.unit_for_role(enemy.civilization, "kilic")
	enemy.villages[0].troops[enemy_unit] = 30
	var previous := s.use_player(enemy)
	s.use_village(enemy.villages[0])
	Expeditions.send(db, s, Expedition.TYPE_ATTACK, human.x, human.y, {enemy_unit: 5} as Dictionary[String, int], s.last)
	s.use_player(mate)
	check(Bots.tick(db, s, s.last).filter(func(r: Dictionary) -> bool: return r["kind"] == "support").is_empty(),
			"5 Kılıç Ustasına karşı 100 Mızrakçılı köye destek gitmez")
	# Destek orada dururken saldırı kalmadıysa geri çağrılır.
	enemy.moves.clear()
	Support.add(human, mate.id, mate.villages[0].id, {defender: 10} as Dictionary[String, int])
	Bots.tick(db, s, s.last)
	s.use_player(previous)
	check(Support.find(human, mate.id, mate.villages[0].id) == null, "destek geri çağrıldı")
	check(mate.moves.any(func(m: Expedition) -> bool: return m.type == Expedition.TYPE_RETURN), "eve dönüyor")


## Görkem (2026-12-22): YZ'ler hiç köy kurmuyordu. Köy hakkı ve Göçmen varsa başkentte Göçmen eğitir, eğitilince
## başkente en yakın boş kareye köy kurmaya yollar.
func test_bot_trains_settler_and_founds_village() -> void:
	var db := real_db()
	var s := _world(TeamsDef.FFA, 1)
	var bot := _bot(s)
	var capital := bot.villages[0]
	capital.building_levels["konak"] = 10
	capital.building_levels["kisla"] = 5
	capital.building_levels["depo"] = 10
	capital.building_levels["ambar"] = 10
	for res_id in capital.resources:
		capital.resources[res_id] = 10000.0
	bot.title_rank = 1   # Zaim: iki köy hakkı
	var settler := ""
	for unit_id in Villages.settler_units(db):
		if unit_id in db.units_of(bot.civilization):
			settler = unit_id
	var previous := s.use_player(bot)
	Bots.tick(db, s, s.last)
	check_eq(Training.queued_count(s, settler), 1, "Göçmen eğitiliyor")
	s.training_queue.clear()
	capital.troops[settler] = 1
	var results := Bots.tick(db, s, s.last)
	s.use_player(previous)
	var settles := results.filter(func(r: Dictionary) -> bool: return r["kind"] == "settle")
	check_eq(settles.size(), 1, str(results))
	var move: Expedition = settles[0]["move"]
	check_eq(move.type, Expedition.TYPE_SETTLE)
	check(maxi(absi(move.x - capital.x), absi(move.y - capital.y)) == 1, "önce bitişik kare (kasaba)")


## Görkem (2026-12-22): takımlı oyunda takım arkadaşları aynı bölgede başlar (bir takımın kümesine bir beylik merkezi).
func test_team_members_start_in_one_region() -> void:
	var db := real_db()
	for map_seed in [42, 7, 1234]:
		var s := GameStateData.create_new(db, 1000.0, map_seed, GameStateData.MODE_MULTIPLAYER, 2, 25, "", "3v3", 0)
		Bots.add_bots(db, s, 5, 1000.0)
		check(not s.regions.is_empty())
		for team in s.alliances:
			var region: Region = null
			for member_id in team.members:
				var capital := s.player_by_id(member_id).villages[0]
				var here := Victory.region_at(s, capital.x, capital.y)
				if region == null:
					region = here
				check_eq(here, region, "tohum %d, %s: üyeler aynı bölgede" % [map_seed, team.name])


## Görkem (2026-12-22): YZ'nin kahramanı altınsız dirilir (altını olmayan YZ'nin kahramanı hiç dirilemiyordu).
func test_bot_revives_hero_without_gold() -> void:
	var db := real_db()
	var s := _world(TeamsDef.FFA, 1)
	var bot := _bot(s)
	var previous := s.use_player(bot)
	s.use_village(bot.villages[0])
	for res_id in s.resources:
		s.resources[res_id] = 700.0
	s.gold = 0.0
	check(s.hero_dead)
	check_eq(Hero.revive_gold(db, s), 0, "YZ altın ödemez")
	Bots.tick(db, s, s.last)
	check(Hero.is_reviving(s), "diriltme başladı")
	s.use_player(s.players[0])
	check(Hero.revive_gold(db, s) > 0, "insan oyuncu öder")
	s.use_player(previous)
