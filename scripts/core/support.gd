class_name Support
extends RefCounted
## Destek birlikleri (docs/TASARIM_ITTIFAK.md §4). Saf fonksiyonlar.
##   Gönderme: müttefik bir oyuncunun köyüne (Expedition.TYPE_SUPPORT); kahraman, Göçer ve Subaşı gönderilemez.
##   Varış: hâlâ müttefikse birlikler ev sahibi köyün `support` listesine girer (aynı köyden gelenler birleşir);
##     değilse geri döner.
##   Savunma (Raids.defend): köydeki birliklerle birlikte savaşırlar. Her birimin donanım çarpanı adet ağırlıklı
##     ortalamadır (toplam güç birebir aynı). Kayıp oranı herkese aynı, her bölüm ayrı yuvarlanır; Hamam iyileşmesi
##     ev sahibinin Hamam'ıyla. Savunma puanı birlik sayısı payına göre bölünür. Destek sahiplerine raporun bir
##     kopyası gider (share_report).
##   Tüketim: tahıllarını çıktıkları köy öder (Economy.army_upkeep).
##   Dönüş: sahibi geri çağırır (recall), ev sahibi geri yollar (send_back); ittifaktan ayrılınca iki yöndeki
##     destekler (separate), köy fethedilince oradaki destekler evine döner. Dönüş normal dönüş seferidir.

const RESULT_OK := ""
const FAIL_NOT_ALLY := "not_ally"
const FAIL_UNIT := "support_unit"
const FAIL_NO_GROUP := "no_group"


## Destek olarak gönderilebilen birim (eğitilebilir, Göçer ve Subaşı değil).
static func is_supportable(db: GameDb, unit_id: String) -> bool:
	if not db.units.has(unit_id):
		return false
	var unit := db.units[unit_id]
	return unit.trainable and not unit.settler and not unit.conqueror


## Gönderme denetimi (bağlam: gönderen oyuncunun çıkış köyü).
static func check_send(db: GameDb, s: GameStateData, x: int, y: int, troops: Dictionary[String, int],
		with_hero: bool) -> String:
	var target := s.any_village_at(x, y)
	if target == null or s.player.villages.has(target):
		return Expeditions.FAIL_INVALID_TARGET
	if not Alliances.are_allied(s, s.player.id, s.owner_of(target).id):
		return FAIL_NOT_ALLY
	if with_hero:
		return FAIL_UNIT
	if Combat.total(troops) <= 0:
		return Expeditions.FAIL_NO_TROOPS
	for unit_id: String in troops:
		if not db.units.has(unit_id) or troops[unit_id] < 0:
			return Expeditions.FAIL_NO_TROOPS
		if not is_supportable(db, unit_id):
			return FAIL_UNIT
		if troops[unit_id] > s.troops.get(unit_id, 0):
			return Expeditions.FAIL_NOT_ENOUGH
	return RESULT_OK


## Destek seferinin varışı (bağlam: gönderen ve çıkış köyü).
static func arrive(s: GameStateData, move: Expedition) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var target := s.any_village_at(move.x, move.y)
	var host := s.owner_of(target) if target != null else null
	if host == null or not Alliances.are_allied(s, s.player.id, host.id):
		Expeditions.send_back(s, move, move.troops, {}, false)
		results.append({"kind": "bounced", "move": move})
		return results
	add(target, s.player.id, move.from_village, move.troops)
	results.append({"kind": "supported", "move": move, "village": target, "host": host.id})
	return results


## Birlikleri ev sahibi köyün destek listesine ekler (aynı sahibin aynı köyden gelenleri birleşir).
static func add(host: VillageState, owner: int, from_village: int, troops: Dictionary[String, int]) -> void:
	var group := find(host, owner, from_village)
	if group == null:
		group = SupportGroup.new()
		group.owner = owner
		group.from_village = from_village
		host.support.append(group)
	for unit_id: String in troops:
		if troops[unit_id] > 0:
			group.troops[unit_id] = group.troops.get(unit_id, 0) + troops[unit_id]


static func find(host: VillageState, owner: int, from_village: int) -> SupportGroup:
	for group in host.support:
		if group.owner == owner and group.from_village == from_village:
			return group
	return null


## Oyuncunun başka köylerde duran destekleri: [[ev sahibi köy, grup], ...]. `from_village` > 0 ise yalnızca o
## köyden çıkanlar.
static func abroad(s: GameStateData, owner: int, from_village: int = 0) -> Array[Array]:
	var result: Array[Array] = []
	for v in s.all_villages():
		for group in v.support:
			if group.owner == owner and (from_village <= 0 or group.from_village == from_village):
				result.append([v, group])
	return result


## Grubu evine yollar: ev sahibi köyden çıkar, sahibinin çıkış köyüne dönüş seferi kurar (sahibi yoksa birlikler
## kaybolur). Bağlamlar geri konur.
static func send_home(db: GameDb, s: GameStateData, host: VillageState, group: SupportGroup, now: float) -> void:
	host.support.erase(group)
	var owner := s.player_by_id(group.owner)
	if owner == null or Combat.total(group.troops) <= 0:
		return
	var previous_player := s.use_player(owner)
	var from := s.village_or_capital(group.from_village)
	var previous_village := s.use_village(from)
	var back := Expedition.new()
	back.id = s.take_id()
	back.type = Expedition.TYPE_RETURN
	back.x = host.x
	back.y = host.y
	back.troops = group.troops.duplicate()
	back.from_village = from.id
	back.start_time = now
	back.end_time = now + Expeditions.travel_time(db, s, group.troops, host.x, host.y)
	s.moves.append(back)
	s.use_village(previous_village)
	s.use_player(previous_player)


## Sahibi geri çağırır (bağlam: sahibinin çıkış köyü).
static func recall(db: GameDb, s: GameStateData, host_village_id: int, now: float) -> String:
	var host := s.any_village_by_id(host_village_id)
	var group := find(host, s.player.id, s.village.id) if host != null else null
	if group == null:
		return FAIL_NO_GROUP
	send_home(db, s, host, group, now)
	return RESULT_OK


## Ev sahibi geri yollar (bağlam: ev sahibi köy); `from_village` grubun çıktığı köy (köy kimlikleri dünyada tekil).
static func send_back(db: GameDb, s: GameStateData, from_village: int, now: float) -> String:
	for group in s.village.support:
		if group.from_village == from_village:
			send_home(db, s, s.village, group, now)
			return RESULT_OK
	return FAIL_NO_GROUP


## İttifaktan ayrılan/çıkarılan oyuncu ile kalan üyeler arasındaki destekler iki yönde evine döner.
static func separate(db: GameDb, s: GameStateData, removed: int, remaining: Array[int], now: float) -> void:
	for v in s.all_villages():
		var host := s.owner_of(v)
		if host == null:
			continue
		for group in v.support.duplicate():
			if (host.id == removed and group.owner in remaining) or (host.id in remaining and group.owner == removed):
				send_home(db, s, v, group, now)


## Köydeki tüm destekler evine döner (ör. köy fethedildi).
static func send_all_home(db: GameDb, s: GameStateData, host: VillageState, now: float) -> void:
	for group in host.support.duplicate():
		send_home(db, s, host, group, now)


## Savunanların birim başına güç çarpanı (bağlam: ev sahibi): köydekiler ev sahibinin, destekler sahiplerinin
## donanımıyla; aynı birimde adet ağırlıklı ortalama.
static func defender_factors(db: GameDb, s: GameStateData, home: Dictionary[String, int],
		groups: Array[SupportGroup]) -> Dictionary[String, float]:
	var weighted: Dictionary[String, float] = {}
	var counts: Dictionary[String, int] = {}
	var parts: Array[Array] = [[s.player, home]]
	for group in groups:
		parts.append([s.player_by_id(group.owner), group.troops])
	var previous := s.player
	for part: Array in parts:
		var troops: Dictionary[String, int] = part[1]
		if part[0] != null:
			s.use_player(part[0])
		var f := Research.factors(db, s, troops, false)
		s.use_player(previous)
		for unit_id: String in troops:
			weighted[unit_id] = weighted.get(unit_id, 0.0) + troops[unit_id] * float(f.get(unit_id, 1.0))
			counts[unit_id] = counts.get(unit_id, 0) + troops[unit_id]
	var result: Dictionary[String, float] = {}
	for unit_id: String in counts:
		result[unit_id] = weighted[unit_id] / counts[unit_id] if counts[unit_id] > 0 else 1.0
	return result


## Bir savunan bölümünün kaybı (Combat.fight'ın kuralıyla: savunan yenildiyse hepsi, değilse adet × oran).
static func part_losses(troops: Dictionary[String, int], fight: Dictionary) -> Dictionary[String, int]:
	var losses: Dictionary[String, int] = {}
	var ratio := float(fight["defender_ratio"])
	for unit_id: String in troops:
		losses[unit_id] = troops[unit_id] if fight["attacker_won"] else roundi(troops[unit_id] * ratio)
	return losses


## Savunma raporunun kopyasını destek sahiplerine yazar (rapor bitince çağrılır; "support" listesindeki her sahip
## bir kez, kendi kazandığı savunma puanıyla). Bağlam geri konur.
static func share_report(db: GameDb, s: GameStateData, report: Dictionary) -> void:
	var entries: Array = report.get("support", [])
	if entries.is_empty():
		return
	var host_name := Pvp.display_name(s.player)
	var gains := {}
	for entry: Dictionary in entries:
		gains[int(entry["owner"])] = float(gains.get(int(entry["owner"]), 0.0)) + float(entry.get("points", 0.0))
	var previous := s.player
	for owner_id: int in gains:
		var p := s.player_by_id(owner_id)
		if p == null or p == previous:
			continue
		var copy := report.duplicate(true)
		copy["support_copy"] = true
		copy["host_name"] = host_name
		copy["points"] = {"defense": roundi(gains[owner_id])}
		copy.erase("read")
		s.use_player(p)
		Expeditions.add_report(db, s, copy)
		s.use_player(previous)
