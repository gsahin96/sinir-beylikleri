class_name TeamsDef
extends RefCounted
## Takım modları (yalnızca çevrimiçi oyun). Kaynak: data/teams.json (açıklama orada). Her mod bir sözlük:
## {id, name, teams, team_size}; teams 0 = herkes tek.

const FFA := "ffa"

var modes: Array[Dictionary] = []
var default_id: String = FFA
var team_names: Array[String] = []
var team_tags: Array[String] = []
var team_spacing: float = 4.0
## Ortak saldırı (docs/TASARIM_ORTAK_SALDIRI.md): "Saldır" denmezse kamp bu kadar oyun saati sonra dağılır; kamp
## hedefe en az bu kadar kare uzakta olmalı.
var joint_camp_hours: float = 24.0
var joint_min_distance: float = 2.0


static func parse(d: Dictionary, check: DataCheck) -> TeamsDef:
	check.check_keys(d, "", ["modes", "default", "team_names", "team_tags", "team_spacing", "joint_attack"])
	var def := TeamsDef.new()
	var most_teams := 0
	var ids := {}
	for i in check.get_array(d, "modes", "").size():
		var p := "modes[%d]" % i
		var src: Variant = d["modes"][i]
		if not (src is Dictionary):
			check.error(p, "sözlük olmalı")
			continue
		check.check_keys(src, p, ["id", "name", "teams", "team_size"])
		var id := check.get_string(src, "id", p)
		if ids.has(id):
			check.error(p, "yinelenen kimlik: %s" % id)
		ids[id] = true
		var teams := check.get_int(src, "teams", p, 0)
		var size := check.get_int(src, "team_size", p, 0)
		if teams == 1:
			check.error(p + ".teams", "0 (herkes tek) veya en az 2 olmalı")
		most_teams = maxi(most_teams, teams)
		def.modes.append({"id": id, "name": check.get_string(src, "name", p), "teams": teams, "team_size": size})
	def.default_id = check.get_string(d, "default", "")
	if not ids.has(def.default_id):
		check.error("default", "bilinmeyen mod: %s" % def.default_id)
	if not ids.has(FFA):
		check.error("modes", "\"%s\" (herkes tek) modu olmalı" % FFA)
	for key in ["team_names", "team_tags"]:
		var list: Array[String] = def.team_names if key == "team_names" else def.team_tags
		for value: Variant in check.get_array(d, key, ""):
			list.append(str(value))
		if list.size() < most_teams:
			check.error(key, "en az %d ad gerekir" % most_teams)
	def.team_spacing = check.get_number(d, "team_spacing", "", 1.0)
	var joint := check.get_dict(d, "joint_attack", "")
	check.check_keys(joint, "joint_attack", ["camp_hours", "min_distance"])
	def.joint_camp_hours = check.get_number(joint, "camp_hours", "joint_attack", 0.1)
	def.joint_min_distance = check.get_number(joint, "min_distance", "joint_attack", 0.0)
	return def


## Modun tanımı (bilinmeyen kimlikte herkes tek).
func mode(id: String) -> Dictionary:
	for m in modes:
		if m["id"] == id:
			return m
	return {"id": FFA, "name": "", "teams": 0, "team_size": 1}


func has_mode(id: String) -> bool:
	for m in modes:
		if m["id"] == id:
			return true
	return false


## Modun takım sayısı ve takım başına oyuncu: Vector2i(takımlar, boy). team_size 0 ise haritanın en fazla oyuncusu
## (`max_players`) takımlara bölünür. Herkes tekte (0, 1).
func layout(id: String, max_players: int) -> Vector2i:
	var m := mode(id)
	var teams := int(m["teams"])
	var size := int(m["team_size"])
	if teams > 0 and size <= 0:
		size = maxi(1, max_players / teams)
	return Vector2i(teams, maxi(size, 1))


## Modun toplam oyuncu sayısı (herkes tek: 0 = haritanın sınırı).
func player_count(id: String, max_players: int = 0) -> int:
	var l := layout(id, max_players)
	return l.x * l.y


## Haritada oynanabilen modlar (toplam oyuncu, haritanın en fazla oyuncusunu aşmaz).
func modes_for(max_players: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m in modes:
		if player_count(str(m["id"]), max_players) <= max_players:
			result.append(m)
	return result
