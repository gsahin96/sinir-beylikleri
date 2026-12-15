class_name HeroDef
extends RefCounted
## Kahraman kuralları. Kaynak: data/hero.json (açıklamalar dosyanın _aciklama alanında).

## Puan türleri (anahtarlar sabittir; anlamları Hero'da uygulanır).
const POINT_STRENGTH := "strength"
const POINT_ATTACK_BONUS := "attack_bonus"
const POINT_DEFENSE_BONUS := "defense_bonus"
const POINT_PRODUCTION := "production"
const POINT_KEYS: Array[String] = [POINT_STRENGTH, POINT_ATTACK_BONUS, POINT_DEFENSE_BONUS, POINT_PRODUCTION]

var name: String = ""
var attack: float = 0.0
var defense: float = 0.0
var speed: float = 1.0
var upkeep: float = 0.0
var carry: int = 0
## Seviye başına taşıma (Hero.carry).
var carry_per_level: int = 0
var max_health: float = 100.0
var regen_per_hour: float = 0.0
var xp_divisor: float = 1.0
var xp_per_level: float = 1.0
var max_level: int = 1
var points_per_level: int = 0
## Puan türü → görünen ad.
var point_names: Dictionary[String, String] = {}
## Puan türü → puan başına etki.
var point_values: Dictionary[String, float] = {}
var revive_cost_per_level: int = 0
var revive_time_sec: float = 0.0
var revive_time_per_level: float = 0.0
## Her ölümde diriltme çarpanı artışı ve üst sınırı; seviye başına diriltme altını (Görkem, 2026-12-15).
var revive_death_step: float = 0.0
var revive_max_factor: float = 1.0
var revive_gold_per_level: int = 0
var defends_raids_by_default: bool = false
var adventures: AdventuresDef = AdventuresDef.new()
var items: HeroItemsDef = HeroItemsDef.new()


static func parse(d: Dictionary, check: DataCheck, terrain_ids: Array[String]) -> HeroDef:
	check.check_keys(d, "", ["name", "attack", "defense", "speed", "upkeep", "carry", "carry_per_level", "max_health",
			"regen_per_hour", "xp_divisor", "xp_per_level", "max_level", "points_per_level", "points", "revive",
			"defends_raids_by_default", "adventures", "items"])
	var def := HeroDef.new()
	def.name = check.get_string(d, "name", "")
	def.attack = check.get_number(d, "attack", "", 0.0)
	def.defense = check.get_number(d, "defense", "", 0.0)
	def.speed = check.get_number(d, "speed", "", 0.001)
	def.upkeep = check.get_number(d, "upkeep", "", 0.0)
	def.carry = check.get_int(d, "carry", "", 0)
	def.carry_per_level = check.get_int(d, "carry_per_level", "", 0) if d.has("carry_per_level") else 0
	def.max_health = check.get_number(d, "max_health", "", 1.0)
	def.regen_per_hour = check.get_number(d, "regen_per_hour", "", 0.0)
	def.xp_divisor = check.get_number(d, "xp_divisor", "", 0.001)
	def.xp_per_level = check.get_number(d, "xp_per_level", "", 0.001)
	def.max_level = check.get_int(d, "max_level", "", 1)
	def.points_per_level = check.get_int(d, "points_per_level", "", 0)

	var points := check.get_dict(d, "points", "")
	check.check_keys(points, "points", POINT_KEYS)
	for key in POINT_KEYS:
		var p := DataCheck.join("points", key)
		if not points.has(key):
			check.error(p, "alan eksik")
			continue
		var src := check.as_dict(points[key], p)
		check.check_keys(src, p, ["name", "per_point"])
		def.point_names[key] = check.get_string(src, "name", p)
		def.point_values[key] = check.get_number(src, "per_point", p, 0.0)

	var revive := check.get_dict(d, "revive", "")
	check.check_keys(revive, "revive", ["cost_per_level", "time_sec", "time_per_level", "death_step", "max_factor",
			"gold_per_level"])
	def.revive_cost_per_level = check.get_int(revive, "cost_per_level", "revive", 0)
	def.revive_time_sec = check.get_number(revive, "time_sec", "revive", 0.001)
	def.revive_time_per_level = check.get_number(revive, "time_per_level", "revive", 0.0)
	def.revive_death_step = check.get_number(revive, "death_step", "revive", 0.0)
	def.revive_max_factor = check.get_number(revive, "max_factor", "revive", 1.0)
	def.revive_gold_per_level = check.get_int(revive, "gold_per_level", "revive", 0)
	def.defends_raids_by_default = check.get_bool(d, "defends_raids_by_default", "")
	def.adventures = AdventuresDef.parse(check.get_dict(d, "adventures", ""), "adventures", check, terrain_ids)
	def.items = HeroItemsDef.parse(check.get_dict(d, "items", ""), "items", check)
	return def
