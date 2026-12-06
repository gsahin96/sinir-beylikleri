class_name AdventuresDef
extends RefCounted
## Macera kuralları. Kaynak: data/hero.json › adventures (açıklama dosyanın _aciklama alanında).
## Süreler OYUN saatidir (oyun hızına bölünür).

## Yeni oyuncunun ilk macerası: kaç oyun saati sonra (0 = hemen) ve köye en fazla kaç kare uzakta.
var first_after_hours: float = 0.0
var first_max_distance: float = 3.0
var interval_hours: float = 8.0
var max_active: int = 3
var lifetime_hours: float = 24.0
## Maceranın çıkabileceği arazi türleri (world.json › terrain).
var terrains: Array[String] = []
var health_base: float = 0.0
## Can kaybına eklenen rastgele tam sayı: 0..health_random (dahil).
var health_random: int = 0
var health_per_distance: float = 0.0
var xp_base: float = 0.0
var xp_per_distance: float = 0.0
var reward_base: float = 0.0
var reward_per_distance: float = 0.0


static func parse(d: Dictionary, path: String, check: DataCheck, terrain_ids: Array[String]) -> AdventuresDef:
	check.check_keys(d, path, ["first_after_hours", "first_max_distance", "interval_hours", "max_active", "lifetime_hours", "terrains", "health_base",
			"health_random", "health_per_distance", "xp_base", "xp_per_distance", "reward_base", "reward_per_distance"])
	var def := AdventuresDef.new()
	def.first_after_hours = check.get_number(d, "first_after_hours", path, 0.0)
	def.first_max_distance = check.get_number(d, "first_max_distance", path, 1.0)
	def.interval_hours = check.get_number(d, "interval_hours", path, 0.001)
	def.max_active = check.get_int(d, "max_active", path, 0)
	def.lifetime_hours = check.get_number(d, "lifetime_hours", path, 0.001)
	def.terrains = check.get_string_list(d, "terrains", path, terrain_ids, 1)
	def.health_base = check.get_number(d, "health_base", path, 0.0)
	def.health_random = check.get_int(d, "health_random", path, 0)
	def.health_per_distance = check.get_number(d, "health_per_distance", path, 0.0)
	def.xp_base = check.get_number(d, "xp_base", path, 0.0)
	def.xp_per_distance = check.get_number(d, "xp_per_distance", path, 0.0)
	def.reward_base = check.get_number(d, "reward_base", path, 0.0)
	def.reward_per_distance = check.get_number(d, "reward_per_distance", path, 0.0)
	return def
