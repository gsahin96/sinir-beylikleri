class_name March
extends RefCounted
## Yürüyüş (Görkem'in onayı, 2026-12-18; mimari tarama adayı 3, docs/mimari/ordu_harita_baskin.md §4.66): bir yolculuğun
## ne kadar sürdüğü ve bir ordunun ne kadar taşıdığı tek yerde. Saf fonksiyonlar.
##   seconds: her yolcunun ortak kısmı: nehirli yol uzaklığı (World.travel_distance) ÷ hız × 3600 ÷ oyun hızı × mevsim
##     (Seasons.travel_factor). Yolcu türleri yalnızca kendi hızını verir:
##       - oyuncu ordusu: army_speed (en yavaş birlik, kahraman, Medrese › Yol bilgisi, katılan hükümdarlar, medeniyet,
##         kahraman katılırsa ayakkabısı); seferler, ortak saldırı, desteklerin dönüşü, valinin yağması, önizlemeler.
##       - kervan: Caravans.speed (Yol bilgisi + Ulak; medeniyet hızı almaz).
##       - eşkıya baskını: raids.json › march_speed (sabit).
##       - beylik ordusu ve gözcüsü: slowest_speed (bonus yok).
##     Yolcuya göre farklar bugünkü kurallardır (Görkem: "sayılar aynı kalsın"); değiştirmek ayrı karar.
##   army_carry: ordunun yağma kapasitesi: birliklerin taşıması + kahramanınki (katılırsa), × taşıma çarpanı (Medrese ›
##     Heybe, medeniyet, kahraman katılırsa çantası). Önizleme ve gerçek yağma bunu kullanır.


## Birliklerin en yavaşının hızı (kare/sa; birlik yoksa INF).
static func slowest_speed(db: GameDb, troops: Dictionary[String, int]) -> float:
	var slowest := INF
	for unit_id: String in troops:
		if troops[unit_id] > 0:
			slowest = minf(slowest, db.units[unit_id].speed)
	return slowest


## `speed` kare/sa hızla (ax, ay)'dan (bx, by)'ye yolculuk süresi (gerçek saniye). Hız yoksa 0.
static func seconds(db: GameDb, s: GameStateData, ax: int, ay: int, bx: int, by: int, speed: float) -> float:
	if speed == INF or speed <= 0.0:
		return 0.0
	return World.travel_distance(db, s, ax, ay, bx, by) / speed * 3600.0 / maxf(s.speed, 0.001) \
			* Seasons.travel_factor(db, s)


## Bağlam oyuncusunun ordusunun hızı (kare/sa; birlik ve kahraman yoksa INF): en yavaş birlik (kahraman katılırsa
## onun hızı da), × (1 + march_bonus + kahraman katılırsa ayakkabısı). Hükümdarların hızı yalnızca katıldıkları orduya.
static func army_speed(db: GameDb, s: GameStateData, troops: Dictionary[String, int], with_hero: bool = false,
		rulers: Array[String] = []) -> float:
	var speed := slowest_speed(db, troops)
	if with_hero:
		speed = minf(speed, Hero.speed(db, s))
	if speed == INF or speed <= 0.0:
		return speed
	var army := Rulers.begin_army(s, rulers)
	speed *= 1.0 + march_bonus(db, s) + (hero_bonus(db, s) if with_hero else 0.0)
	Rulers.end_army(s, army)
	return speed


## Bağlam köyünden (x, y) karesine ordunun gidiş süresi (gerçek saniye). Birlik ve kahraman yoksa 0.
static func army_seconds(db: GameDb, s: GameStateData, troops: Dictionary[String, int], x: int, y: int,
		with_hero: bool = false, rulers: Array[String] = []) -> float:
	return seconds(db, s, s.village.x, s.village.y, x, y, army_speed(db, s, troops, with_hero, rulers))


## Ordu hızı artışı (oran): bonus_parts'ın toplamı.
static func march_bonus(db: GameDb, s: GameStateData) -> float:
	var total := 0.0
	for part in bonus_parts(db, s):
		total += float(part["value"])
	return total


## Ordu hızı artışının kaynakları (değer kaynakları, Görkem 2026-12-18; sıfırlar yok): {"key", "value"}: tree (Medrese ›
## Yol bilgisi), ruler (Yavuz / Caesar / Ragnar; yalnızca katıldığı ordu, Rulers.begin_army), civ (Vikingler).
## `if_joined` (Genel Bakış): ruler sahip olunan hükümdarlardan, ayrıca boots (kahraman katılırsa ayakkabısı).
static func bonus_parts(db: GameDb, s: GameStateData, if_joined: bool = false) -> Array[Dictionary]:
	return Combat.nonzero([["tree", ResearchTree.bonus(db, s, ResearchTree.MARCH_SPEED)],
			["ruler", Rulers.owned_bonus(db, s, RulersDef.MARCH_SPEED) if if_joined else Rulers.bonus(db, s, RulersDef.MARCH_SPEED)],
			["civ", Civilizations.bonus(db, s, "march_speed")], ["boots", hero_bonus(db, s) if if_joined else 0.0]])


## Kahramanın ayakkabısının ordu hızı artışı (army_speed_pct; Görkem, 2026-12-16): kahraman orduya katılınca ya da tek
## başına giderken.
static func hero_bonus(db: GameDb, s: GameStateData) -> float:
	return HeroItems.bonus(db, s, "army_speed_pct") if Hero.is_alive(s) else 0.0


## Bağlam oyuncusunun ordusunun yağma kapasitesi: birlikler + kahraman (katılırsa), × Combat.carry_factor (kahraman
## katılırsa çantası dahil).
static func army_carry(db: GameDb, s: GameStateData, troops: Dictionary[String, int], with_hero: bool = false) -> int:
	return Combat.carry_capacity(db, troops, Combat.carry_factor(db, s, with_hero), Hero.carry(db, s) if with_hero else 0)
