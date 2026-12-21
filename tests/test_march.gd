extends TestCase
## Yürüyüş (Görkem'in onayı, 2026-12-18; core/March): yolculuk süresinin ortak kısmı tek yerde, ordunun hızı ve taşıması;
## önizlemedeki taşıma gerçek yağmayla aynı.


func _troops(d: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in d:
		result[str(k)] = int(d[k])
	return result


## (3,0)'da savunanı olmayan, ganimeti bol bir oba.
func _state_with_rich_camp() -> GameStateData:
	var s := new_state(1000.0)
	s.building_levels["kisla"] = 1
	var camp := MapSite.new()
	camp.kind = MapSite.KIND_CAMP
	camp.level = 1
	camp.x = 3
	camp.y = 0
	camp.base_troops = {"eskiya": 10}
	camp.troops = {}
	camp.respawn_at = 1.0e12
	camp.stash = {"wood": 99999.0, "clay": 99999.0, "iron": 99999.0, "crop": 99999.0}
	camp.last = 1000.0
	s.sites = {camp.key(): camp}
	return s


func test_seconds_is_distance_over_speed_scaled_by_game_speed() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	s.speed = 10
	check_approx(March.seconds(db, s, 0, 0, 3, 4, 5.0), 5.0 / 5.0 * 3600.0 / 10.0)
	check_eq(March.seconds(db, s, 0, 0, 3, 4, INF), 0.0, "yolcu yok")
	check_eq(March.seconds(db, s, 0, 0, 3, 4, 0.0), 0.0, "hız yok")


func test_every_traveller_shares_the_winter_factor() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	s.round_over = false
	var other := Villages.add_village(db, s, 3, 2)
	var camp := MapSite.new()
	camp.kind = MapSite.KIND_CAMP
	camp.x = 4
	camp.y = 1
	var army := _troops({"mizrakci": 3})
	var spring := [March.army_seconds(db, s, army, 3, 0), Caravans.travel_time(db, s, s.village, other),
			March.seconds(db, s, camp.x, camp.y, 0, 0, db.raids.march_speed)]
	s.round_elapsed_days = 25.0   # kış
	var winter := [March.army_seconds(db, s, army, 3, 0), Caravans.travel_time(db, s, s.village, other),
			March.seconds(db, s, camp.x, camp.y, 0, 0, db.raids.march_speed)]
	for i in spring.size():
		check_approx(float(winter[i]), float(spring[i]) * 1.25, 0.01, "kış ×1,25 (%d)" % i)


func test_army_speed_takes_hero_and_boots_only_when_hero_marches() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	s.hero_dead = false
	var troops := _troops({"akinci": 2})
	var plain := March.army_speed(db, s, troops)
	check_approx(plain, db.units["akinci"].speed * (1.0 + March.march_bonus(db, s)))
	check_approx(March.army_speed(db, s, troops, true), minf(db.units["akinci"].speed, Hero.speed(db, s))
			* (1.0 + March.march_bonus(db, s)), 0.0001, "kahraman yavaşsa onun hızı")
	s.hero_equipped["boots"] = "akinci_cizmesi"
	check_approx(March.army_speed(db, s, troops), plain, 0.0001, "kahramansız ordu ayakkabıdan etkilenmez")
	check_approx(March.army_speed(db, s, troops, true), minf(db.units["akinci"].speed, Hero.speed(db, s))
			* (1.0 + March.march_bonus(db, s) + 0.25), 0.0001, "kahraman katılınca +%25")


func test_army_carry_adds_hero_and_bag_when_hero_marches() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	s.hero_dead = false
	var troops := _troops({"mizrakci": 10})
	var base := Combat.carry_capacity(db, troops, Combat.carry_factor(db, s))
	check_eq(March.army_carry(db, s, troops), base)
	s.hero_equipped["bag"] = "ganimet_heybesi"
	check_eq(March.army_carry(db, s, troops), base, "kahramansız ordu çantadan etkilenmez")
	check_eq(March.army_carry(db, s, troops, true), floori((10 * db.units["mizrakci"].carry + Hero.carry(db, s))
			* (Combat.carry_factor(db, s) + 0.3) + 0.0001), "kahraman ve çantası")


## Görkem'in onayıyla düzeltilen kayma: gönderme penceresi taşımayı kahraman ve çanta olmadan gösteriyordu. Önizlemenin
## söylediği (March.army_carry) gerçek yağmada alınan ganimete eşit olmalı.
## Görkem (2026-12-21): "askerlerin hareket hızı oyun hızıyla nasıl artıyorsa taşıma kapasitelerini de arttır"; seçimi
## oyuncu orduları ve kahraman, eşkıya ve beylik orduları, kervanlar; aynı gün tam hızdan karekökü ile çarpmaya.
func test_carry_grows_with_game_speed() -> void:
	var db := real_db()
	var s := new_state(1000.0)
	var troops := _troops({"mizrakci": 10})
	var at_one := March.army_carry(db, s, troops, false)
	s.speed = 25
	check_eq(March.army_carry(db, s, troops, false), at_one * 5, "oyuncunun ordusu ×√25")
	s.speed = 4
	var outcome := Raids.defend(db, s, s.last, _troops({"eskiya": 3}), null)
	check_eq(Combat.total(outcome["stolen"]), 3 * db.units["eskiya"].carry * 2, "eşkıya baskını ×√4 çalar")


func test_preview_carry_equals_actual_loot() -> void:
	var db := real_db()
	var s := _state_with_rich_camp()
	s.hero_dead = false
	s.hero_health = db.hero.max_health
	s.hero_village = s.village.id
	s.hero_equipped["bag"] = "sirma_heybe"
	s.troops["mizrakci"] = 10
	var troops := _troops({"mizrakci": 10})
	var preview := March.army_carry(db, s, troops, true)
	var old_preview := Combat.carry_capacity(db, troops, Combat.carry_factor(db, s))   # eski pencere: kahramansız
	var travel := March.army_seconds(db, s, troops, 3, 0, true)
	check_eq(Expeditions.send(db, s, Expedition.TYPE_ATTACK, 3, 0, troops, 1000.0, true), Expeditions.RESULT_OK)
	Simulation.advance(db, s, 1000.0 + travel + 1.0)
	var report: Dictionary = {}
	for r: Dictionary in s.reports:
		if r.get("kind") == Expeditions.REPORT_ATTACK:
			report = r
	check(not report.is_empty(), "yağma raporu")
	check(report.get("win", false), "zafer")
	# Ganimet kaynaklara orantılı bölünüp her biri aşağı yuvarlanır (Combat.take_loot): kaynak sayısı kadar eksik olabilir.
	var loot := Combat.total(report["loot"])
	check(loot <= preview and loot >= preview - db.resource_ids.size(), "önizleme %d ≈ gerçek ganimet %d" % [preview, loot])
	check(loot > old_preview, "eski önizleme (%d) kahramanı ve çantayı saymıyordu" % old_preview)
	# Raporda yazan kapasite de kahramanı ve çantayı sayar (Görkem 2026-12-21: "taşıma kapasitesi 983, taşıdıkları
	# 2.417"; 19 samuray + kahraman). Üstüne gelince kırılım.
	var shown := ReportsPage._capacity(db, report["sent"], report["lost"], report)
	check_eq(shown, preview, "rapordaki kapasite = önizleme")
	var breakdown := ReportsPage.capacity_breakdown(db, report["sent"], report["lost"], report)
	check(breakdown.contains("Kahraman %s" % UiText.number(Hero.carry(db, s))), breakdown)
	check(breakdown.contains("çantası"), breakdown)
	# Kayda yazılıp okunan rapor da aynı (carry_parts JSON'dan türsüz dizi olarak döner).
	var back: Dictionary = JSON.parse_string(JSON.stringify(report))
	check_eq(ReportsPage._capacity(db, back["sent"], back["lost"], back), preview, "kayıttan okunan rapor")
	check_eq(ReportsPage.capacity_breakdown(db, back["sent"], back["lost"], back), breakdown)
