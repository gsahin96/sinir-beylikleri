class_name Hero
extends RefCounted
## Kahraman kuralları. Saf fonksiyonlar. Sayılar data/hero.json'dan (HeroDef).
##   Seviye toplam deneyimden hesaplanır: L seviyesine ulaşmak için xp_per_level × L × (L − 1) / 2.
##   Toplam puan = points_per_level × seviye; dağıtılan puanlar s.hero_points'te.
##   Köyde: yaşıyor ve bir seferde değil. Seferdeyken Expedition.hero true.
##   Savaşta kahraman piyade gibi saldırı/savunma gücü ekler; saldırıda ordunun saldırısını,
##   köydeyken köyün savunma bonusunu artırır. Kahramanın tarafının kayıp oranı kadar can kaybı;
##   can 0'a inerse ölür. Diriltme bedelli ve süreli; seviye ve puanlar korunur.

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
const FAIL_NO_POINTS := "no_points"
const FAIL_NOT_DEAD := "not_dead"
const FAIL_BUSY := "busy"
const FAIL_CAPACITY := "capacity"
const FAIL_RESOURCES := "resources"
## Çantada canlandırma parşömeni yok.
const FAIL_NO_REVIVE_SCROLL := "no_revive_scroll"
## Çantada sıfırlama parşömeni yok / sıfırlanacak puan yok.
const FAIL_NO_RESET_SCROLL := "no_reset_scroll"
const FAIL_NOTHING_TO_RESET := "nothing_to_reset"

## Can bunun altına inerse kahraman ölmüş sayılır (kayan nokta payı).
const DEATH_EPSILON := 0.0001


# --- Seviye, deneyim, puanlar ---

## L seviyesine ulaşmak için gereken toplam deneyim (seviye 1: 0).
static func xp_for_level(db: GameDb, level: int) -> float:
	return db.hero.xp_per_level * level * (level - 1) / 2.0


static func level(db: GameDb, s: GameStateData) -> int:
	return level_for_xp(db, s.hero_xp)


## Toplam deneyimden seviye (herhangi bir oyuncunun kahramanı için; istatistikler).
static func level_for_xp(db: GameDb, xp: float) -> int:
	var lvl := 1
	while lvl < db.hero.max_level and xp >= xp_for_level(db, lvl + 1):
		lvl += 1
	return lvl


static func total_points(db: GameDb, s: GameStateData) -> int:
	return db.hero.points_per_level * level(db, s)


static func spent_points(s: GameStateData) -> int:
	var n := 0
	for key: String in s.hero_points:
		n += s.hero_points[key]
	return n


static func free_points(db: GameDb, s: GameStateData) -> int:
	return maxi(0, total_points(db, s) - spent_points(s))


static func points(s: GameStateData, key: String) -> int:
	return s.hero_points.get(key, 0)


static func assign_point(db: GameDb, s: GameStateData, key: String) -> String:
	if key not in HeroDef.POINT_KEYS:
		return FAIL_INVALID
	if free_points(db, s) <= 0:
		return FAIL_NO_POINTS
	s.hero_points[key] = points(s, key) + 1
	return RESULT_OK


## Sıfırlama parşömeniyle puanları geri alır (Görkem, 2026-12-18): dağıtılmış puan olmalı, çantada parşömen olmalı.
static func check_scroll_reset(_db: GameDb, s: GameStateData) -> String:
	if s.hero_resets <= 0:
		return FAIL_NO_RESET_SCROLL
	if spent_points(s) <= 0:
		return FAIL_NOTHING_TO_RESET
	return RESULT_OK


## Bir sıfırlama parşömeni harcar: bütün puanlar dağıtılmamış olur (seviye ve deneyim aynı).
static func scroll_reset(db: GameDb, s: GameStateData) -> String:
	var result := check_scroll_reset(db, s)
	if result != RESULT_OK:
		return result
	HeroItems.add_resets(s, -1)
	s.hero_points.clear()
	return RESULT_OK


## Deneyim ekler. Kazanılan seviye sayısını döndürür.
static func gain_xp(db: GameDb, s: GameStateData, amount: float) -> int:
	if amount <= 0.0:
		return 0
	var before := level(db, s)
	s.hero_xp += amount
	return level(db, s) - before


## Öldürülen düşmanlardan deneyim: Σ adet × (saldırı + piyade savunması) / xp_divisor.
static func xp_from_kills(db: GameDb, killed: Dictionary[String, int]) -> float:
	var xp := 0.0
	for unit_id: String in killed:
		if db.units.has(unit_id):
			var u := db.units[unit_id]
			xp += killed[unit_id] * (u.attack + u.defense_infantry)
	return xp / db.hero.xp_divisor


# --- Savaş değerleri ---

## Eşyasız saldırı: taban + güç puanları.
static func base_attack(db: GameDb, s: GameStateData) -> float:
	return db.hero.attack + db.hero.point_values[HeroDef.POINT_STRENGTH] * points(s, HeroDef.POINT_STRENGTH)


static func base_defense(db: GameDb, s: GameStateData) -> float:
	return db.hero.defense + db.hero.point_values[HeroDef.POINT_STRENGTH] * points(s, HeroDef.POINT_STRENGTH)


## Saldırı = (taban + güç puanları) × (1 + eşyaların yüzdesi) + eşyaların düz eki (HeroItems).
static func attack(db: GameDb, s: GameStateData) -> float:
	return base_attack(db, s) * (1.0 + HeroItems.bonus(db, s, "attack_pct")) + HeroItems.bonus(db, s, "attack")


static func defense(db: GameDb, s: GameStateData) -> float:
	return base_defense(db, s) * (1.0 + HeroItems.bonus(db, s, "defense_pct")) + HeroItems.bonus(db, s, "defense")


## Yağma kapasitesi (taşıma çarpanı hariç; Görkem 2026-12-15): taban + seviye × carry_per_level + binek (artısıyla).
static func carry(db: GameDb, s: GameStateData) -> int:
	return db.hero.carry + db.hero.carry_per_level * level(db, s) + roundi(HeroItems.bonus(db, s, "carry"))


## Hız (kare/sa, oyun hızı hariç): taban + binek.
static func speed(db: GameDb, s: GameStateData) -> float:
	return db.hero.speed + HeroItems.bonus(db, s, "speed")


## Katıldığı seferde ordunun saldırısına eklenen oran (0.05 = +%5).
static func attack_bonus(db: GameDb, s: GameStateData) -> float:
	return db.hero.point_values[HeroDef.POINT_ATTACK_BONUS] * points(s, HeroDef.POINT_ATTACK_BONUS)


## Köydeyken köyün savunma bonusuna eklenen oran.
static func defense_bonus(db: GameDb, s: GameStateData) -> float:
	return db.hero.point_values[HeroDef.POINT_DEFENSE_BONUS] * points(s, HeroDef.POINT_DEFENSE_BONUS)


## Yaşıyorken tüm kaynak üretimine eklenen oran.
static func production_bonus(db: GameDb, s: GameStateData) -> float:
	if not is_alive(s):
		return 0.0
	return db.hero.point_values[HeroDef.POINT_PRODUCTION] * points(s, HeroDef.POINT_PRODUCTION)


## Yaşıyorsa saatlik tahıl tüketimi (oyun hızı hariç).
static func upkeep(db: GameDb, s: GameStateData) -> float:
	return db.hero.upkeep if is_alive(s) else 0.0


# --- Durum ---

static func is_alive(s: GameStateData) -> bool:
	return not s.hero_dead


static func is_away(s: GameStateData) -> bool:
	for move in s.moves:
		if move.hero:
			return true
	return JointAttacks.hero_away(s)   # ortak saldırının kampında veya yürüyen ordusunda


## Bağlam köyünde mi (yaşıyor, seferde değil, köyü bu köy): buradan sefere gönderilebilir, baskında savunur.
static func is_home(s: GameStateData) -> bool:
	return is_alive(s) and not is_away(s) and s.hero_home_village() == s.village


## Kahramanın köyü bağlam köyü mü (tüketim ve üretim bonusu o köye; seferdeyken de).
static func belongs_here(s: GameStateData) -> bool:
	return s.hero_home_village() == s.village


## Baskını savunur mu: köyde ve oyuncu "baskınlarda savunsun" seçeneğini açmış.
## Kasabada (Towns) bitişik başka bir köydeyse de savunur.
static func defends_raid(s: GameStateData) -> bool:
	if not s.hero_defends or not is_alive(s) or is_away(s):
		return false
	return s.hero_home_village() in Towns.members(s, s.village)


## Kahramanın tarafı `loss_ratio` (0..1) kayıp verdi: o oranda can kaybı. Öldüyse true.
static func take_damage(db: GameDb, s: GameStateData, loss_ratio: float) -> bool:
	return lose_health(s, clampf(loss_ratio, 0.0, 1.0) * db.hero.max_health)


## Doğrudan can kaybı (macera). Öldüyse true.
static func lose_health(s: GameStateData, amount: float) -> bool:
	s.hero_health = maxf(0.0, s.hero_health - maxf(0.0, amount))
	if s.hero_health <= DEATH_EPSILON:
		die(s)
		return true
	return false


static func die(s: GameStateData) -> void:
	if not s.hero_dead:
		s.hero_deaths += 1
	s.hero_dead = true
	s.hero_health = 0.0


## Saniyede iyileşme (oyun hızı dahil).
static func regen_per_second(db: GameDb, s: GameStateData) -> float:
	return db.hero.regen_per_hour * ResearchTree.factor(db, s, ResearchTree.HERO_REGEN) \
			* (1.0 + HeroItems.bonus(db, s, "regen")) * civ_regen_factor(db, s) * s.speed / 3600.0


## Templum › Tanrıların lütfu: iyileşme çarpanı (oyuncunun en yüksek seviyeli köyünden).
static func civ_regen_factor(db: GameDb, s: GameStateData) -> float:
	return 1.0 + CivEffects.best(db, s, CivEffects.HERO_REGEN)


## `dt` saniye boyunca iyileşir (yaşıyorsa; seferde de).
static func regenerate(db: GameDb, s: GameStateData, dt: float) -> void:
	if s.hero_dead or dt <= 0.0:
		return
	s.hero_health = minf(db.hero.max_health, s.hero_health + regen_per_second(db, s) * dt)


# --- Diriltme ---

static func revive_cost(db: GameDb, s: GameStateData) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		var cost := roundi(db.hero.revive_cost_per_level * (level(db, s) + 1) * civ_revive_factor(db, s) * revive_factor(db, s))
		result[res_id] = mini(cost, Economy.capacity(db, s, res_id))   # depoya sığmazsa kırpılır
	return result


## Ölüm sayısına göre diriltme çarpanı (Görkem, 2026-12-15): ilk diriltme ×1, sonra her ölümde + death_step, en çok
## max_factor. Bedele, altına ve süreye uygulanır.
static func revive_factor(db: GameDb, s: GameStateData) -> float:
	return minf(1.0 + db.hero.revive_death_step * maxi(0, s.hero_deaths - 1), db.hero.revive_max_factor)


## Diriltmenin altın bedeli (hazineden). YZ oyuncuda yok (Görkem, 2026-12-22: altını olmayan YZ'nin kahramanı
## savunurken ölünce hiç dirilemiyordu).
static func revive_gold(db: GameDb, s: GameStateData) -> int:
	if s.player != null and s.player.ai:
		return 0
	return roundi(db.hero.revive_gold_per_level * level(db, s) * civ_revive_factor(db, s) * revive_factor(db, s))


## Templum › Tanrıların lütfu: diriltme süresi ve bedeli çarpanı (oyuncunun en yüksek seviyeli köyünden).
static func civ_revive_factor(db: GameDb, s: GameStateData) -> float:
	return CivEffects.reduction(CivEffects.best(db, s, CivEffects.HERO_REVIVE))


static func revive_time(db: GameDb, s: GameStateData) -> float:
	return db.hero.revive_time_sec * (1.0 + db.hero.revive_time_per_level * level(db, s)) \
			* ResearchTree.reduction(db, s, ResearchTree.REVIVE_TIME) * civ_revive_factor(db, s) * revive_factor(db, s) / s.speed   # Medrese › Hekimlik


static func is_reviving(s: GameStateData) -> bool:
	return s.hero_revive_end > 0.0


static func check_revive(db: GameDb, s: GameStateData) -> String:
	if not s.hero_dead:
		return FAIL_NOT_DEAD
	if is_reviving(s):
		return FAIL_BUSY
	var cost := revive_cost(db, s)
	if not Economy.fits_capacity(db, s, cost):
		return FAIL_CAPACITY
	if not Economy.can_afford(s, cost):
		return FAIL_RESOURCES
	if not Gold.can_pay(s, revive_gold(db, s)):
		return Gold.FAIL_GOLD
	return RESULT_OK


static func start_revive(db: GameDb, s: GameStateData, now: float) -> String:
	var result := check_revive(db, s)
	if result != RESULT_OK:
		return result
	var cost := revive_cost(db, s)
	Gold.pay(s, revive_gold(db, s))
	Economy.pay(s, cost)
	s.hero_village = s.village.id   # bedeli ödenen köyde dirilir
	s.hero_revive_cost = cost
	s.hero_revive_start = now
	s.hero_revive_end = now + revive_time(db, s)
	return RESULT_OK


## Süren diriltmenin bitiş anı; yoksa INF.
static func revive_due_time(s: GameStateData) -> float:
	return s.hero_revive_end if is_reviving(s) else INF


## Canlandırma parşömeniyle diriltme (Görkem, 2026-12-16) yapılabilir mi: kahraman ölü, bedelli diriltme sürmüyor,
## çantada parşömen var.
static func check_scroll_revive(_db: GameDb, s: GameStateData) -> String:
	if not s.hero_dead:
		return FAIL_NOT_DEAD
	if is_reviving(s):
		return FAIL_BUSY
	if s.hero_revives <= 0:
		return FAIL_NO_REVIVE_SCROLL
	return RESULT_OK


## Bir canlandırma parşömeni harcar: kahraman bedelsiz, anında, tam canla bağlam köyünde dirilir (ölüm sayısı ölümde
## artmıştır).
static func scroll_revive(db: GameDb, s: GameStateData) -> String:
	var result := check_scroll_revive(db, s)
	if result != RESULT_OK:
		return result
	HeroItems.add_revives(s, -1)
	s.hero_village = s.village.id
	complete_revive(db, s)
	return RESULT_OK


## Diriltmeyi tamamlar: kahraman tam canla köyde.
static func complete_revive(db: GameDb, s: GameStateData) -> void:
	s.hero_dead = false
	s.hero_health = db.hero.max_health
	s.hero_revive_start = 0.0
	s.hero_revive_end = 0.0
	s.hero_revive_cost = {}


# --- Savaş sonrası ---

## Kahramanın katıldığı savaştan sonra: deneyim ve can kaybı. Rapora yazılacak özeti döndürür:
## {present: true, xp: float, health_lost: float, died: bool, levels: int, level: int}
static func after_battle(db: GameDb, s: GameStateData, killed: Dictionary[String, int], loss_ratio: float) -> Dictionary:
	var xp := xp_from_kills(db, killed)
	var levels := gain_xp(db, s, xp)
	var before := s.hero_health
	var died := take_damage(db, s, loss_ratio)
	return {"present": true, "xp": xp, "health_lost": before - s.hero_health, "died": died,
			"levels": levels, "level": level(db, s)}
