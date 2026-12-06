class_name Alliances
extends RefCounted
## İttifaklar (docs/TASARIM_ITTIFAK.md; yalnızca çok oyunculu dünyada). Saf fonksiyonlar; `actor` komutu veren
## oyuncunun kimliğidir (bağlamdan bağımsız: ittifaklar dünyaya aittir).
##   Kurma: ittifakı olmayan, bekleme süresi bitmiş, Elçilik'i (alliance etkili bina) found_level'a ulaşmış oyuncu;
##     ad ve kısaltma boş olmamalı, uzunlukları sınırlı, başka bir ittifakınkiyle aynı olmamalı (büyük/küçük harf
##     fark etmez). Kuran kurucu ve ilk üyedir.
##   Davet: yalnızca kurucu; davet edilen ittifakın üyesi olmamalı, en fazla max_invites bekleyen davet.
##   Katılma: davet edilen, ittifakı yokken, bekleme süresi bitmişken, Elçilik'i join_level'dayken ve ittifakta yer
##     varken kabul eder; tüm bekleyen davetleri silinir; yeni müttefikler arasındaki yoldaki keşif/yağma seferleri
##     geri döner.
##   Çıkarma (kurucu) ve ayrılma: oyuncu leave_cooldown_days oyun günü yeni ittifaka katılamaz/kuramaz. Kurucu
##     ayrılırsa kuruculuk en eski üyeye geçer; son üye ayrılınca ittifak dağılır.
##   Müttefike keşif, yağma ve fetih gönderilemez (Pvp.check_target → Pvp.FAIL_ALLIED); yoldayken ittifak
##     kurulduysa sefer varınca savaşmadan döner (Expeditions._arrive).

const RESULT_OK := ""
const FAIL_SINGLE_PLAYER := "single_player"
const FAIL_UNKNOWN_PLAYER := "unknown_player"
const FAIL_UNKNOWN_ALLIANCE := "unknown_alliance"
const FAIL_EMBASSY := "embassy"
const FAIL_IN_ALLIANCE := "in_alliance"
const FAIL_NOT_IN_ALLIANCE := "not_in_alliance"
const FAIL_NOT_FOUNDER := "not_founder"
const FAIL_COOLDOWN := "cooldown"
const FAIL_BAD_NAME := "bad_name"
const FAIL_NAME_TAKEN := "name_taken"
const FAIL_FULL := "full"
const FAIL_NOT_INVITED := "not_invited"
const FAIL_ALREADY_INVITED := "already_invited"
const FAIL_TOO_MANY_INVITES := "too_many_invites"
const FAIL_SELF := "self"


## Oyuncunun ittifakı (yoksa null).
static func of(s: GameStateData, player_id: int) -> Alliance:
	for alliance in s.alliances:
		if player_id in alliance.members:
			return alliance
	return null


static func by_id(s: GameStateData, alliance_id: int) -> Alliance:
	for alliance in s.alliances:
		if alliance.id == alliance_id:
			return alliance
	return null


## İki farklı oyuncu aynı ittifakta mı.
static func are_allied(s: GameStateData, a: int, b: int) -> bool:
	if a == b:
		return false
	var alliance := of(s, a)
	return alliance != null and b in alliance.members


## `player_id`'yi davet eden ittifaklar.
static func invitations_for(s: GameStateData, player_id: int) -> Array[Alliance]:
	var result: Array[Alliance] = []
	for alliance in s.alliances:
		if player_id in alliance.invites:
			result.append(alliance)
	return result


## İttifak kuralını taşıyan bina (Elçilik; yoksa null).
static func building(db: GameDb) -> BuildingDef:
	var list := db.buildings_with_effect("alliance")
	return list[0] if not list.is_empty() else null


static func join_level(db: GameDb) -> int:
	var b := building(db)
	return int(b.effects["alliance"]["join_level"]) if b != null else 0


static func found_level(db: GameDb) -> int:
	var b := building(db)
	return int(b.effects["alliance"]["found_level"]) if b != null else 0


## Oyuncunun köylerindeki en yüksek Elçilik seviyesi.
static func embassy_level(db: GameDb, p: PlayerState) -> int:
	var b := building(db)
	if b == null or p == null:
		return 0
	var best := 0
	for v in p.villages:
		best = maxi(best, int(v.building_levels.get(b.id, 0)))
	return best


## Ayrılan/çıkarılan oyuncunun bekleme süresi (gerçek saniye).
static func cooldown_seconds(db: GameDb, s: GameStateData) -> float:
	return db.alliances.leave_cooldown_days * 86400.0 / maxf(s.speed, 0.001)


## Kurma denetimi (ad ve kısaltma dahil).
static func check_found(db: GameDb, s: GameStateData, actor: int, alliance_name: String, tag: String,
		now: float) -> String:
	var base := check_free(db, s, actor, found_level(db), now)
	if base != RESULT_OK:
		return base
	var clean_name := alliance_name.strip_edges()
	var clean_tag := tag.strip_edges()
	if clean_name.is_empty() or clean_tag.is_empty() or clean_name.length() > db.alliances.name_max_length \
			or clean_tag.length() > db.alliances.tag_max_length:
		return FAIL_BAD_NAME
	for other in s.alliances:
		if other.name.to_lower() == clean_name.to_lower() or other.tag.to_lower() == clean_tag.to_lower():
			return FAIL_NAME_TAKEN
	return RESULT_OK


static func found(db: GameDb, s: GameStateData, actor: int, alliance_name: String, tag: String,
		now: float) -> String:
	var result := check_found(db, s, actor, alliance_name, tag, now)
	if result != RESULT_OK:
		return result
	var alliance := Alliance.new()
	alliance.id = s.take_id()
	alliance.name = alliance_name.strip_edges()
	alliance.tag = tag.strip_edges()
	alliance.founder = actor
	alliance.members = [actor]
	alliance.created = now
	s.alliances.append(alliance)
	_clear_invites_of(s, actor)
	return RESULT_OK


static func invite(db: GameDb, s: GameStateData, actor: int, target: int) -> String:
	var alliance := _founded_by(s, actor)
	if alliance == null:
		return FAIL_NOT_FOUNDER if of(s, actor) != null else FAIL_NOT_IN_ALLIANCE
	if s.player_by_id(target) == null:
		return FAIL_UNKNOWN_PLAYER
	if target == actor or target in alliance.members:
		return FAIL_SELF
	if target in alliance.invites:
		return FAIL_ALREADY_INVITED
	if alliance.invites.size() >= db.alliances.max_invites:
		return FAIL_TOO_MANY_INVITES
	alliance.invites.append(target)
	return RESULT_OK


static func cancel_invite(s: GameStateData, actor: int, target: int) -> String:
	var alliance := _founded_by(s, actor)
	if alliance == null:
		return FAIL_NOT_FOUNDER
	if target not in alliance.invites:
		return FAIL_NOT_INVITED
	alliance.invites.erase(target)
	return RESULT_OK


## Kabul denetimi (davet, ittifaksızlık, bekleme, Elçilik, yer).
static func check_accept(db: GameDb, s: GameStateData, actor: int, alliance_id: int, now: float) -> String:
	var alliance := by_id(s, alliance_id)
	if alliance == null:
		return FAIL_UNKNOWN_ALLIANCE
	if actor not in alliance.invites:
		return FAIL_NOT_INVITED
	var base := check_free(db, s, actor, join_level(db), now)
	if base != RESULT_OK:
		return base
	if alliance.members.size() >= db.alliances.max_members:
		return FAIL_FULL
	return RESULT_OK


static func accept(db: GameDb, s: GameStateData, actor: int, alliance_id: int, now: float) -> String:
	var result := check_accept(db, s, actor, alliance_id, now)
	if result != RESULT_OK:
		return result
	var alliance := by_id(s, alliance_id)
	alliance.members.append(actor)
	_clear_invites_of(s, actor)
	_turn_back_allied_moves(s, alliance, actor, now)
	return RESULT_OK


static func decline(s: GameStateData, actor: int, alliance_id: int) -> String:
	var alliance := by_id(s, alliance_id)
	if alliance == null:
		return FAIL_UNKNOWN_ALLIANCE
	if actor not in alliance.invites:
		return FAIL_NOT_INVITED
	alliance.invites.erase(actor)
	return RESULT_OK


static func kick(db: GameDb, s: GameStateData, actor: int, target: int, now: float) -> String:
	var alliance := _founded_by(s, actor)
	if alliance == null:
		return FAIL_NOT_FOUNDER
	if target == actor:
		return FAIL_SELF
	if target not in alliance.members:
		return FAIL_NOT_IN_ALLIANCE
	_remove_member(db, s, alliance, target, now)
	return RESULT_OK


static func leave(db: GameDb, s: GameStateData, actor: int, now: float) -> String:
	if not s.is_multiplayer():
		return FAIL_SINGLE_PLAYER
	var alliance := of(s, actor)
	if alliance == null:
		return FAIL_NOT_IN_ALLIANCE
	_remove_member(db, s, alliance, actor, now)
	return RESULT_OK


## Ortak denetim (kurma ve katılma): çok oyunculu, ittifaksız, bekleme bitmiş, Elçilik yeterli.
static func check_free(db: GameDb, s: GameStateData, actor: int, needed_level: int, now: float) -> String:
	if not s.is_multiplayer():
		return FAIL_SINGLE_PLAYER
	var p := s.player_by_id(actor)
	if p == null:
		return FAIL_UNKNOWN_PLAYER
	if of(s, actor) != null:
		return FAIL_IN_ALLIANCE
	if p.alliance_cooldown_until > now:
		return FAIL_COOLDOWN
	if building(db) == null or embassy_level(db, p) < needed_level:
		return FAIL_EMBASSY
	return RESULT_OK


static func _founded_by(s: GameStateData, actor: int) -> Alliance:
	if not s.is_multiplayer():
		return null
	var alliance := of(s, actor)
	return alliance if alliance != null and alliance.founder == actor else null


static func _clear_invites_of(s: GameStateData, player_id: int) -> void:
	for alliance in s.alliances:
		alliance.invites.erase(player_id)


static func _remove_member(db: GameDb, s: GameStateData, alliance: Alliance, player_id: int, now: float) -> void:
	alliance.members.erase(player_id)
	Support.separate(db, s, player_id, alliance.members, now)
	var p := s.player_by_id(player_id)
	if p != null:
		p.alliance_cooldown_until = now + cooldown_seconds(db, s)
	if alliance.members.is_empty():
		s.alliances.erase(alliance)
	elif alliance.founder == player_id:
		alliance.founder = alliance.members[0]


## Oyuncu saldırısına karşı savunma raporunun kopyası ittifakın diğer üyelerine (bağlam: savunan oyuncu; rapor
## bitince çağrılır). Destek kopyası alanlar (Support.share_report) ikinci kez almaz. Bağlam geri konur.
static func share_report(db: GameDb, s: GameStateData, report: Dictionary) -> void:
	var alliance := of(s, s.player.id)
	if alliance == null:
		return
	var skip := {s.player.id: true}
	for entry: Variant in report.get("support", []):
		if entry is Dictionary:
			skip[int(entry.get("owner", 0))] = true
	var host_name := Pvp.display_name(s.player)
	var previous := s.player
	for member_id in alliance.members:
		var p := s.player_by_id(member_id)
		if p == null or skip.has(member_id):
			continue
		var copy := report.duplicate(true)
		copy["ally_copy"] = true
		copy["host_name"] = host_name
		copy["points"] = {}
		copy.erase("read")
		s.use_player(p)
		Expeditions.add_report(db, s, copy)
		s.use_player(previous)


## Yeni üye ile eski üyeler arasında, birbirinin köyüne yoldaki keşif/yağma seferleri bulundukları yerden döner.
static func _turn_back_allied_moves(s: GameStateData, alliance: Alliance, newcomer: int, now: float) -> void:
	var previous := s.player
	for member_id in alliance.members:
		var p := s.player_by_id(member_id)
		if p == null:
			continue
		s.use_player(p)
		for move in p.moves.duplicate():
			if move.type != Expedition.TYPE_ATTACK and move.type != Expedition.TYPE_SCOUT:
				continue
			var target := s.any_village_at(move.x, move.y)
			var owner := s.owner_of(target) if target != null else null
			if owner == null:
				continue
			if (member_id == newcomer and owner.id in alliance.members) or (member_id != newcomer and owner.id == newcomer):
				Expeditions.turn_back(s, move, now)
	s.use_player(previous)
