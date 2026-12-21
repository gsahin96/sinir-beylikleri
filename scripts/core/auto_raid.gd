class_name AutoRaid
extends RefCounted
## Valinin otomatik yağması (Saldırı odağı; docs/TASARIM_VALI_ODAK.md §2.4). Saf fonksiyonlar, bağlam köyü.
##   Hedefler: köye en fazla raid_radius kare uzaktaki eşkıya obaları ve vahalar (rakip beylikler ve oyuncular asla);
##   ilhaklı, tabi veya askeri sıfır (yeniden dolmamış) yer atlanır; köyden bu yere zaten vali yağması yoldaysa atlanır.
##   Savunma keşifsiz, yerin seviyesinden en kötü durumla (verideki en çok asker) hesaplanır. Gönderilebilen birlikler:
##   saldırısı savunmasından yüksek eğitilebilir birimler (Gözcü, Göçmen, Reis ve kahraman değil), her türün
##   raid_keep_share'i köyde kalır. Bunların en küçük eşit payı (%10 adımlarla) en kötü savunmanın raid_power_ratio
##   katı saldırıya ulaşırsa gönderilir; ulaşamazsa hedef atlanır. Seçim: tahmini ganimet ÷ yol süresi en büyük olan.
##   Köyden aynı anda en fazla raid_max_active vali yağması (gidiş; dönüş sayılmaz).

## %10 adımlarla ordunun payı.
const SHARE_STEPS := 10


static func is_active(db: GameDb, s: GameStateData) -> bool:
	return AutoBuild.is_active(s) and bool(AutoBuild.focus_rules(db, AutoBuild.focus(db, s)).get("raid", false))


## Yağmaya gönderilebilecek birlikler (köyde kalacak pay düşülmüş).
static func available(db: GameDb, s: GameStateData) -> Dictionary[String, int]:
	var keep := float(AutoBuild.focus_config(db).get("raid_keep_share", 0.0))
	var result: Dictionary[String, int] = {}
	for unit_id: String in s.troops:
		var unit: UnitDef = db.units.get(unit_id)
		if unit == null or not unit.trainable or unit.scout or unit.settler or unit.conqueror or not unit.siege.is_empty():
			continue   # kuşatma birimleri obada işe yaramaz, yavaştır
		if unit.attack <= maxi(unit.defense_infantry, unit.defense_cavalry):
			continue   # savunma birliği köyde kalır
		var n := floori(s.troops[unit_id] * (1.0 - keep))
		if n > 0:
			result[unit_id] = n
	return result


## Köyden yolda olan vali yağmaları (gidiş).
static func active_raids(s: GameStateData) -> Array[Expedition]:
	var result: Array[Expedition] = []
	for move in s.moves:
		if move.auto and not move.is_return() and s.village_or_capital(move.from_village) == s.village:
			result.append(move)
	return result


## Yerin en kötü durum savunması: Vector2(piyadeye, atlıya). Vahada hayvanların artışı (troop_growth) dahil.
static func worst_defense(db: GameDb, site: MapSite) -> Vector2:
	var rules := World.rules_for(db, site)
	var inf := 0.0
	var cav := 0.0
	for entry in rules.troops:
		if site.level < int(entry["min_level"]) or site.level > int(entry["max_level"]):
			continue
		var n := (float(entry["base"]) + float(entry["per_level"]) * site.level + maxf(0.0, float(entry["random"]) - 1.0)) \
				* maxf(1.0, site.troop_growth)
		var unit: UnitDef = db.units[str(entry["unit"])]
		inf += n * unit.defense_infantry
		cav += n * unit.defense_cavalry
	return Vector2(inf, cav)


## Bu savunmayı yenecek en küçük eşit pay ordu (yoksa boş). `power_ratio` < 0: valinin raid_power_ratio'su.
## `need_survivors`: savaş formülüne göre en az bir birlik sağ kalmalı (YZ; tek askerlik ordu hep ölüyordu).
static func army_for(db: GameDb, s: GameStateData, pool: Dictionary[String, int], defense: Vector2,
		power_ratio: float = -1.0, need_survivors: bool = false) -> Dictionary[String, int]:
	var ratio := power_ratio if power_ratio > 0.0 else float(AutoBuild.focus_config(db).get("raid_power_ratio", 2.0))
	for step in range(1, SHARE_STEPS + 1):
		var troops: Dictionary[String, int] = {}
		for unit_id: String in pool:
			var n := mini(pool[unit_id], ceili(pool[unit_id] * step / float(SHARE_STEPS)))
			if n > 0:
				troops[unit_id] = n
		var attack := 0.0
		var cavalry := 0.0
		for unit_id: String in troops:
			var a := db.units[unit_id].attack * troops[unit_id] * Research.battle_factor(db, s, unit_id, true)
			attack += a
			if db.units[unit_id].cavalry:
				cavalry += a
		if attack <= 0.0:
			continue
		var share := cavalry / attack
		var mixed := defense.x * (1.0 - share) + defense.y * share
		if attack < ratio * mixed:
			continue
		if need_survivors:
			var loss := pow(mixed / attack, db.balance.combat_loss_exponent)
			var left := 0
			for unit_id: String in troops:
				left += troops[unit_id] - roundi(troops[unit_id] * loss)
			if left <= 0:
				continue
		return troops
	return {}


## Uygun hedefler arasında en iyisi: {"site": MapSite, "troops": Dictionary} veya boş.
static func best_target(db: GameDb, s: GameStateData) -> Dictionary:
	var config := AutoBuild.focus_config(db)
	if active_raids(s).size() >= int(config.get("raid_max_active", 0)):
		return {}
	var pool := available(db, s)
	if pool.is_empty():
		return {}
	var targeted := {}
	for move in active_raids(s):
		targeted[Vector2i(move.x, move.y)] = true
	var radius := float(config.get("raid_radius", 0.0))
	var best := {}
	var best_score := -1.0
	for key: Variant in s.sites:
		var site: MapSite = s.sites[key]
		if not (site.is_camp() or site.is_oasis()) or site.annexed or not site.rival_owner.is_empty():
			continue   # beyliğin vahasını bekçileri korur (hayvan tablosu değil): rakip beyliklere yağma yok
		if site.troop_count() == 0 and site.respawn_at > s.last:
			continue   # yeniden dolmamış
		if targeted.has(Vector2i(site.x, site.y)) or World.village_distance(s, site.x, site.y) > radius:
			continue
		var troops := army_for(db, s, pool, worst_defense(db, site))
		if troops.is_empty():
			continue
		var travel := March.army_seconds(db, s, troops, site.x, site.y)
		var stash := 0.0
		for res_id: String in site.stash:
			stash += site.stash[res_id]
		var loot := minf(stash, March.army_carry(db, s, troops))
		var score := loot / maxf(travel, 1.0)
		if score > best_score:
			best_score = score
			best = {"site": site, "troops": troops}
	return best


## Bir sonraki yağma anı: gönderilebilecek hedef varsa şimdi, yoksa INF (birlik/sefer olayında yeniden bakılır).
static func next_action_time(db: GameDb, s: GameStateData) -> float:
	if not is_active(db, s) or s.village.auto_raid_hold >= s.last:
		return INF
	return s.last if not best_target(db, s).is_empty() else INF


## Yağmayı gönderir. Dönen: {"site": MapSite, "move": Expedition} veya boş (gönderilemedi; o an yeniden denenmez).
static func act(db: GameDb, s: GameStateData, now: float) -> Dictionary:
	var target := best_target(db, s)
	if target.is_empty():
		s.village.auto_raid_hold = now
		return {}
	var site: MapSite = target["site"]
	var troops: Dictionary[String, int] = target["troops"]
	if Expeditions.send(db, s, Expedition.TYPE_ATTACK, site.x, site.y, troops, now) != Expeditions.RESULT_OK:
		s.village.auto_raid_hold = now
		return {}
	var move: Expedition = s.moves[s.moves.size() - 1]
	move.auto = true
	return {"site": site, "move": move}
