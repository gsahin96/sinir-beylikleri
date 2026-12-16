class_name VictoryDef
extends RefCounted
## Zafer Puanı ve tur kuralları. Kaynak: data/victory.json (açıklama orada).

## Turun uzunluğu (oyun günü).
var round_days: float = 30.0
## Bölgenin günlük ZP'si = bu değer × merkezindeki beyliğin başlangıç seviyesi (tek oyunculu).
var vp_per_day_per_level: float = 1.0
## Savaş puanı = Σ öldürülen × (saldırı + piyade savunması) / bu değer.
var battle_points_divisor: float = 10.0
## Çok oyunculu dünyada bölge değeri: merkezin (0,0)'a uzaklığı ≤ max_distance_ratio × harita yarıçapı olan ilk
## bandın vp_per_day'i ({"max_distance_ratio": float, "vp_per_day": float}, artan), hiçbiri değilse
## mp_region_vp_beyond.
var mp_region_vp_bands: Array[Dictionary] = []
var mp_region_vp_beyond: float = 1.0


static func parse(d: Dictionary, check: DataCheck) -> VictoryDef:
	check.check_keys(d, "", ["round_days", "vp_per_day_per_level", "battle_points_divisor", "multiplayer_region_vp"])
	var def := VictoryDef.new()
	def.round_days = check.get_number(d, "round_days", "", 0.01)
	def.vp_per_day_per_level = check.get_number(d, "vp_per_day_per_level", "", 0.0)
	def.battle_points_divisor = check.get_number(d, "battle_points_divisor", "", 0.001)
	var mp := check.get_dict(d, "multiplayer_region_vp", "")
	check.check_keys(mp, "multiplayer_region_vp", ["bands", "beyond"])
	var bands := check.get_array(mp, "bands", "multiplayer_region_vp")
	var previous := -INF
	for i in bands.size():
		var bp := "multiplayer_region_vp.bands[%d]" % i
		var src := check.as_dict(bands[i], bp)
		check.check_keys(src, bp, ["max_distance_ratio", "vp_per_day"])
		var band := {"max_distance_ratio": check.get_number(src, "max_distance_ratio", bp, 0.0),
				"vp_per_day": check.get_number(src, "vp_per_day", bp, 0.0)}
		if float(band["max_distance_ratio"]) <= previous:
			check.error(bp, "max_distance_ratio bantlarda artan sırada olmalı")
		previous = band["max_distance_ratio"]
		def.mp_region_vp_bands.append(band)
	def.mp_region_vp_beyond = check.get_number(mp, "beyond", "multiplayer_region_vp", 0.0)
	return def


## Çok oyunculu dünyada merkezi (0,0)'a `distance` uzakta olan bölgenin günlük ZP'si (harita yarıçapı `radius`).
func mp_region_vp(distance: float, radius: int) -> float:
	for band in mp_region_vp_bands:
		if distance <= float(band["max_distance_ratio"]) * radius:
			return band["vp_per_day"]
	return mp_region_vp_beyond
