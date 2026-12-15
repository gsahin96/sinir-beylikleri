class_name Seasons
extends RefCounted
## Mevsimler (Görkem, 2026-12-15; data/seasons.json): yıl year_days oyun günü, tur ilkbaharda başlar
## (s.round_elapsed_days). Etkiler: kaynak üretimi (Economy.production_bonus, tüm köylerde) ve yolculuk süresi
## (ordu, eşkıya, beylik, kervan; gönderildiği anki mevsim). Gün doğumu / batımı ve beş vakit yılın içindeki yere göre
## yaz ve kış gündönümü arasında yumuşakça değişir (görüntünün gün tonu, ezan saatleri).


## Yılın içindeki yer (0 = ilkbaharın ilk günü, 0,25 yaz, 0,5 sonbahar, 0,75 kış; 1'e dolanır).
static func year_fraction(db: GameDb, s: GameStateData) -> float:
	return fposmod(s.round_elapsed_days / db.seasons.year_days, 1.0)


## Şu anki mevsimin sırası.
static func index(db: GameDb, s: GameStateData) -> int:
	var f := year_fraction(db, s)
	var edge := 0.0
	for k in db.seasons.seasons.size():
		edge += float(db.seasons.seasons[k]["share"])
		if f < edge - 0.000001:
			return k
	return db.seasons.seasons.size() - 1


static func current(db: GameDb, s: GameStateData) -> Dictionary:
	return db.seasons.seasons[index(db, s)]


## Bu mevsimin bitmesine kalan oyun günü.
static func days_left(db: GameDb, s: GameStateData) -> float:
	var f := year_fraction(db, s)
	var edge := 0.0
	for k in index(db, s) + 1:
		edge += float(db.seasons.seasons[k]["share"])
	return maxf(0.0, (edge - f) * db.seasons.year_days)


## Kaynak → üretim bonusu (eksi olabilir).
static func production_bonus(db: GameDb, s: GameStateData) -> Dictionary:
	return current(db, s)["production"]


## Yolculuk süresi çarpanı (1 = etkisiz).
static func travel_factor(db: GameDb, s: GameStateData) -> float:
	return float(current(db, s)["travel_time"])


## Günün bir anının saati (sunrise, sunset, imsak, ogle, ikindi, aksam, yatsi): yaz gündönümünde (yılın 0,25'i)
## summer, kış gündönümünde (0,75) winter; arada kosinüsle.
static func day_time(db: GameDb, s: GameStateData, key: String) -> float:
	var summer := float(db.seasons.day["summer"][key])
	var winter := float(db.seasons.day["winter"][key])
	var w := 0.5 + 0.5 * cos(TAU * (year_fraction(db, s) - 0.25))
	return lerpf(winter, summer, w)
