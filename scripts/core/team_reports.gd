class_name TeamReports
extends RefCounted
## Takım arkadaşlarının raporları (Görkem'in isteği, 2026-12-15): çevrimiçi oyunda Raporlar › Takım sekmesi. Takım
## arkadaşlarının saldırı ve savunma raporları (paylaşılan kopyalar ve bakanın desteğinin katıldığı savunmalar hariç:
## onların destek kopyası zaten kendi raporlarında), en yenisi başta; her biri raporun
## sahibiyle ("team_owner", "team_owner_name"). Sunucu görüntüye koyar (ViewBuilder); istemci (s.remote)
## görüntüdekini gösterir.

const LIMIT := 40


## `player_id` oyuncusunun takım arkadaşlarının raporları.
static func collect(s: GameStateData, player_id: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for p in s.players:
		if p.id == player_id or not Alliances.are_allied(s, player_id, p.id):
			continue
		for report in p.reports:
			var kind := str(report.get("kind", ""))
			if kind not in [Expeditions.REPORT_ATTACK, Expeditions.REPORT_DEFENSE] \
					or report.get("support_copy", false) or report.get("ally_copy", false) \
					or _has_support_of(report, player_id):
				continue
			var copy := report.duplicate(true)
			copy["team_owner"] = p.id
			copy["team_owner_name"] = Pvp.display_name(p)
			result.append(copy)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["time"]) > float(b["time"]))
	if result.size() > LIMIT:
		result.resize(LIMIT)
	return result


static func _has_support_of(report: Dictionary, player_id: int) -> bool:
	for entry: Variant in report.get("support", []):
		if entry is Dictionary and int((entry as Dictionary).get("owner", 0)) == player_id:
			return true
	return false


## Bağlam oyuncusu için: istemcide sunucu görüntüsündeki, yerelde hesaplanan.
static func for_player(s: GameStateData) -> Array[Dictionary]:
	return s.team_reports_view if s.remote else collect(s, s.player.id)


## Takım sekmesi gösterilsin mi (çevrimiçi ve takım arkadaşı var).
static func has_team(s: GameStateData) -> bool:
	if not s.is_multiplayer():
		return false
	for p in s.players:
		if Alliances.are_allied(s, s.player.id, p.id):
			return true
	return false
