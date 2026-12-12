class_name Alliances
extends RefCounted
## Takımlar (eski adıyla ittifaklar; yalnızca çevrimiçi oyun). Saf fonksiyonlar. Takım modu oyun kurulurken seçilir
## (`GameStateData.team_mode`, data/teams.json) ve değişmez; takımlar dünya kurulurken boş açılır
## (`create_teams`), oyuncu katılırken boş yeri olan takımı seçer (`join`; takımdan ayrılma/çıkarma yok). Herkes tek
## modunda takım yoktur. v42 öncesi kayıtlarda Elçilik'le kurulmuş ittifaklar aynı kurallarla takım gibi kalır.
##   Takım arkadaşına keşif, yağma ve fetih gönderilemez (Pvp.check_target → Pvp.FAIL_ALLIED), destek birliği
##   gönderilebilir (Support), oyuncu saldırısına karşı savunma raporunun kopyası takım arkadaşlarına gider
##   (`share_report`), tur sonunda takımın ZP'si toplanır ve takım birlikte kazanır (Victory.team_standings).

const RESULT_OK := ""
const FAIL_SINGLE_PLAYER := "single_player"
const FAIL_UNKNOWN_PLAYER := "unknown_player"
## Dünyanın takım modunda takım yok (herkes tek).
const FAIL_NO_TEAMS := "no_teams"
const FAIL_UNKNOWN_TEAM := "unknown_team"
const FAIL_IN_TEAM := "in_team"
const FAIL_FULL := "full"


## Oyuncunun takımı (yoksa null).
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


## İki farklı oyuncu aynı takımda mı.
static func are_allied(s: GameStateData, a: int, b: int) -> bool:
	if a == b:
		return false
	var alliance := of(s, a)
	return alliance != null and b in alliance.members


## Dünyanın takım modunun tanımı ({id, name, teams, team_size}); team_size haritaya göre çözülmüş.
static func mode(db: GameDb, s: GameStateData) -> Dictionary:
	var m := db.teams.mode(s.team_mode).duplicate()
	var rules := db.world.size_def(s.map_size)
	m["team_size"] = db.teams.layout(s.team_mode, rules.spawn_order.size() if rules != null else 0).y
	return m


## Dünyada takım var mı (çok oyunculu ve takımlı mod).
static func has_teams(db: GameDb, s: GameStateData) -> bool:
	return s.is_multiplayer() and int(mode(db, s)["teams"]) > 0


## Takım başına en fazla oyuncu.
static func capacity(db: GameDb, s: GameStateData) -> int:
	return int(mode(db, s)["team_size"])


## Takımlı modda eksik takımları boş açar (dünya kurulurken; sıra = takım sırası).
static func create_teams(db: GameDb, s: GameStateData) -> void:
	if not has_teams(db, s):
		return
	for i in range(s.alliances.size(), int(mode(db, s)["teams"])):
		var team := Alliance.new()
		team.id = s.take_id()
		team.name = db.teams.team_names[i] if i < db.teams.team_names.size() else "%d. Takım" % (i + 1)
		team.tag = db.teams.team_tags[i] if i < db.teams.team_tags.size() else "T%d" % (i + 1)
		s.alliances.append(team)


## Takımın sırası (yoksa −1); doğma yerleri bu sıraya göre (World.team_slots).
static func index_of(s: GameStateData, alliance_id: int) -> int:
	for i in s.alliances.size():
		if s.alliances[i].id == alliance_id:
			return i
	return -1


## `index`. takım (yoksa null).
static func at_index(s: GameStateData, index: int) -> Alliance:
	return s.alliances[index] if index >= 0 and index < s.alliances.size() else null


## Takımda boş yer var mı.
static func has_room(db: GameDb, s: GameStateData, team: Alliance) -> bool:
	return team != null and team.members.size() < capacity(db, s)


## Yeni oyuncu `index`. takıma girebilir mi (oyuncu henüz eklenmemiş olabilir).
static func check_join_index(db: GameDb, s: GameStateData, index: int) -> String:
	if not s.is_multiplayer():
		return FAIL_SINGLE_PLAYER
	if not has_teams(db, s):
		return FAIL_NO_TEAMS
	var team := at_index(s, index)
	if team == null:
		return FAIL_UNKNOWN_TEAM
	if not has_room(db, s, team):
		return FAIL_FULL
	return RESULT_OK


## Oyuncuyu `index`. takıma koyar.
static func join(db: GameDb, s: GameStateData, player_id: int, index: int) -> String:
	var result := check_join_index(db, s, index)
	if result != RESULT_OK:
		return result
	if s.player_by_id(player_id) == null:
		return FAIL_UNKNOWN_PLAYER
	if of(s, player_id) != null:
		return FAIL_IN_TEAM
	at_index(s, index).members.append(player_id)
	return RESULT_OK


## Boş yeri olan ilk takımın sırası (yoksa −1); takım seçmeyen oyuncu için.
static func first_open_index(db: GameDb, s: GameStateData) -> int:
	for i in s.alliances.size():
		if has_room(db, s, s.alliances[i]):
			return i
	return -1


## Katılma ekranı için takımlar: [{index, name, tag, size, members (adlar)}] (oyuncu adları `Pvp.display_name`).
static func choices(db: GameDb, s: GameStateData) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in s.alliances.size():
		var team := s.alliances[i]
		var names := []
		for member_id in team.members:
			var p := s.player_by_id(member_id)
			if p != null:
				names.append(Pvp.display_name(p))
		result.append({"index": i, "name": team.name, "tag": team.tag, "size": capacity(db, s), "members": names})
	return result


## Henüz kurulmamış dünyanın takımları (sunucu, ilk oyuncudan önce): adlar veriden, üyeler boş.
static func choices_for_mode(db: GameDb, mode_id: String, max_players: int = 0) -> Array[Dictionary]:
	var l := db.teams.layout(mode_id, max_players)
	var result: Array[Dictionary] = []
	for i in l.x:
		result.append({"index": i, "name": db.teams.team_names[i] if i < db.teams.team_names.size() else "",
				"tag": db.teams.team_tags[i] if i < db.teams.team_tags.size() else "",
				"size": l.y, "members": []})
	return result


## Oyuncu saldırısına karşı savunma raporunun kopyası takımın diğer üyelerine (bağlam: savunan oyuncu; rapor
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
