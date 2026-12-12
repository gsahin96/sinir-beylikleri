class_name PlayerColors
extends RefCounted
## Oyuncuların harita rengi (köy bayrağı, bölge sınırı). Görseldir: renkler visuals.json › map_tile.params'ta.
## Bağlam oyuncusu (kendisi) her zaman home_color (mavi); takım arkadaşları ally_color (yeşil); takımlı dünyada rakip
## takımdakiler enemy_color (kırmızı); herkes tekte diğer oyuncular player_colors listesinden kimliğe göre.

const VISUAL_ID := "map_tile"


static func of(db: GameDb, s: GameStateData, player_id: int) -> Color:
	var params := db.visuals.params_for(VISUAL_ID, 0)
	var home := Color(str(params.get("home_color", "#1F4E9C")))
	if s.player != null and player_id == s.player.id:
		return home
	if s.player != null and Alliances.are_allied(s, s.player.id, player_id) and params.has("ally_color"):
		return Color(str(params["ally_color"]))
	if s.player != null and Alliances.has_teams(db, s) and params.has("enemy_color"):
		return Color(str(params["enemy_color"]))
	var list: Array = params.get("player_colors", [])
	if list.is_empty():
		return home
	return Color(str(list[posmod(player_id - 1, list.size())]))


## Oyuncunun görünen adı (adsızsa başkentinin adı).
static func display_name(p: PlayerState) -> String:
	return Pvp.display_name(p)
