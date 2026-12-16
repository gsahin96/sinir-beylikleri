class_name Weather
extends RefCounted
## Hava (yalnızca görüntü ve ses; Görkem'in isteği, 2026-12-16: "bütün mevsimlerde ara sıra yağmur yağsın, şimşekler
## çaksın"). Oyun durumunu değiştirmez. Her oyun günü tohumdan (map_seed + gün) belirlenir: mevsime göre `chance`
## olasılıkla o gün bir yağış penceresi vardır (başlangıç saati ve süresi rastgele, başı ve sonu `ramp_hours` boyunca
## yumuşar). Kışın yağış kardır; öteki mevsimlerde yağmurdur ve `storm_chance` olasılıkla fırtınadır (şimşek ve gök
## gürültüsü). Aynı oyun anı her görünümde, seste ve her makinede aynı havayı verir.
## Şimşek gerçek zamanla: Sound fırtınada ara sıra `strike()` çağırır (gök gürültüsü kısa süre sonra), SkyFx
## `flash()` ile ekranı aydınlatır. Sayılar visuals.json › ambience.params.sky.weather.

const DEFAULTS := {
	"enabled": true,
	"chance": {"ilkbahar": 0.45, "yaz": 0.25, "sonbahar": 0.5, "kis": 0.45},
	"hours": [2.0, 7.0], "ramp_hours": 0.75, "storm_chance": 0.45,
	"flash_interval": [7.0, 22.0], "thunder_delay": [0.3, 1.6],
	"rain_tint": "#9AA3B6", "snow_tint": "#E4E8F0", "cloud_boost": 0.22,
	"rain": {"amount": 3200, "speed": 15.0, "length": 0.8, "width": 0.04, "color": "#D2DDEA", "alpha": 0.6},
	"snow": {"amount": 1100, "speed": 1.4, "size": 0.11, "color": "#FFFFFF", "alpha": 0.9},
}
const SNOW_SEASON := "kis"

## Son şimşeğin gerçek anı (sn, Time.get_ticks_msec / 1000); −100 = yok.
static var flash_time := -100.0


static func params() -> Dictionary:
	var sky: Variant = Ambience.param("sky")
	var src: Variant = (sky as Dictionary).get("weather") if sky is Dictionary else null
	var result: Dictionary = DEFAULTS.duplicate(true)
	if src is Dictionary:
		result.merge(src, true)
	return result


## O anın havası: {"intensity": 0–1, "storm": bool, "snow": bool}. Oyun yoksa ya da hava kapalıysa yağış yok.
static func state(db: GameDb, s: GameStateData) -> Dictionary:
	var calm := {"intensity": 0.0, "storm": false, "snow": false}
	if db == null or s == null or db.seasons == null or db.seasons.seasons.is_empty():
		return calm
	var p := params()
	if not bool(p.get("enabled", true)):
		return calm
	var day := floori(s.round_elapsed_days)
	var hour := (s.round_elapsed_days - day) * 24.0
	var best := calm
	# Bugünün penceresi ve dünden taşan pencere.
	for offset in [0, -1]:
		var window := _window(p, db, s, day + offset)
		if window.is_empty():
			continue
		var t := hour - float(offset) * 24.0 - float(window["start"])
		var length := float(window["hours"])
		if t < 0.0 or t > length:
			continue
		var ramp := maxf(float(p["ramp_hours"]), 0.01)
		var intensity := clampf(minf(t, length - t) / ramp, 0.0, 1.0)
		if intensity > float(best["intensity"]):
			best = {"intensity": intensity, "storm": window["storm"], "snow": window["snow"]}
	return best


## Gün `day`'in yağış penceresi ({} = yağış yok): {"start": saat, "hours": süre, "storm", "snow"}.
static func _window(p: Dictionary, db: GameDb, s: GameStateData, day: int) -> Dictionary:
	if day < 0:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(s.map_seed, day, 7713))
	var season := _season_on(db, day)
	var chance := float((p["chance"] as Dictionary).get(season, 0.3))
	if rng.randf() >= chance:
		return {}
	var hours: Array = p["hours"]
	var start := rng.randf_range(0.0, 22.0)
	var length := rng.randf_range(float(hours[0]), float(hours[1]))
	var snow := season == SNOW_SEASON
	var storm := not snow and rng.randf() < float(p["storm_chance"])
	return {"start": start, "hours": length, "storm": storm, "snow": snow}


## Gün `day`'in mevsim kimliği (yıl seasons.json › year_days, paylar sırayla).
static func _season_on(db: GameDb, day: int) -> String:
	var f := fposmod((day + 0.5) / maxf(db.seasons.year_days, 1.0), 1.0)
	var edge := 0.0
	for season: Dictionary in db.seasons.seasons:
		edge += float(season["share"])
		if f < edge:
			return str(season["id"])
	return str(db.seasons.seasons[db.seasons.seasons.size() - 1]["id"])


## Şimşek çaktı (Sound çağırır).
static func strike() -> void:
	flash_time = Time.get_ticks_msec() / 1000.0


## Şimşeğin o anki parlaklığı (0–1): iki çakış, hızla söner.
static func flash() -> float:
	var t := Time.get_ticks_msec() / 1000.0 - flash_time
	if t < 0.0 or t > 1.5:
		return 0.0
	var first := exp(-t * 9.0)
	var second := exp(-maxf(t - 0.16, 0.0) * 7.0) * 0.8 if t >= 0.16 else 0.0
	return clampf(maxf(first, second), 0.0, 1.0)
