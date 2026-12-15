class_name Battle
extends RefCounted
## Süren bir turlu savaş (insan oyuncunun köyüne yapılan yağma; bkz. Battles, docs/TASARIM_TURLU_SAVAS.md).
## Saldıran gruplar: her biri bir seferden ({"owner": oyuncu, "move": Expedition sözlüğü (varıştaki hali), "troops":
## kalan birlikler, "sent": katıldığındaki birlikler, "lost": toplam kayıp, "joined": katıldığı tur (0 = ilk),
## "state": "active" | "retreated" | "beaten", "hero": {xp, health_lost, died, levels, level} özeti}).

const STATE_ACTIVE := "active"
const STATE_RETREATED := "retreated"
const STATE_BEATEN := "beaten"

var id: int = 0
## Savaşılan köy, sahibi (savunan oyuncu) ve karesi.
var village_id: int = 0
var defender: int = 0
var x: int = 0
var y: int = 0
## Başlangıç anı, turlar arası süre, tur sayısı, oynanan tur, sıradaki turun anı.
var start: float = 0.0
var interval: float = 0.0
var rounds: int = 1
var done: int = 0
var next_at: float = 0.0
var groups: Array[Dictionary] = []
## Savaşın başından beri ölenler (turun gücünde sayılır; Combat.fight).
var attacker_dead: Dictionary[String, int] = {}
var defender_dead: Dictionary[String, int] = {}
## Köyün kendi askerlerinin ilk turdaki hali ve toplam kaybı (savunma raporu); desteklerin ve kasabanın toplam
## kayıpları ("sahip|köy" → birim → adet).
var defenders_start: Dictionary[String, int] = {}
var defender_lost: Dictionary[String, int] = {}
var support_lost: Dictionary = {}
var town_lost: Dictionary = {}
## Koçbaşının ilk turda yıktığı Sur (rapor) ve turların özeti: [{round, attack, defense, attacker_won,
## attacker_losses, defender_losses, joined: [sahip], retreated: [sahip]}].
var siege: Dictionary = {}
var log: Array[Dictionary] = []
## Son turun savunma raporu (savaş çekilmeyle biterse savunanın raporu bundan kurulur).
var last_report: Dictionary = {}
## Savunanın kahramanının turlar boyunca özeti ve savunma puanı toplamı.
var defender_hero: Dictionary = {}
var defense_points: float = 0.0
## İlk turun güç dökümü (BattlePower; raporlarda: sonraki turlarda ölenler de güçte sayıldığından döküm ilk turdan).
var power: Dictionary = {}


func active_groups() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for g in groups:
		if str(g["state"]) == STATE_ACTIVE:
			result.append(g)
	return result


## Sahibin savaştaki etkin grubu (yoksa {}).
func group_of(owner: int) -> Dictionary:
	for g in groups:
		if int(g["owner"]) == owner and str(g["state"]) == STATE_ACTIVE:
			return g
	return {}


func to_dict() -> Dictionary:
	return {"id": id, "village": village_id, "defender": defender, "x": x, "y": y, "start": start,
			"interval": interval, "rounds": rounds, "done": done, "next_at": next_at, "groups": groups.duplicate(true),
			"attacker_dead": attacker_dead.duplicate(), "defender_dead": defender_dead.duplicate(),
			"defenders_start": defenders_start.duplicate(), "defender_lost": defender_lost.duplicate(),
			"support_lost": support_lost.duplicate(true), "town_lost": town_lost.duplicate(true),
			"siege": siege.duplicate(true), "log": log.duplicate(true), "last_report": last_report.duplicate(true),
			"defender_hero": defender_hero.duplicate(), "defense_points": defense_points, "power": power.duplicate(true)}


static func from_dict(d: Dictionary) -> Battle:
	for key: String in ["id", "village", "defender", "x", "y", "start", "interval", "rounds", "done", "next_at", "groups"]:
		if not d.has(key):
			return null
	if not d["groups"] is Array:
		return null
	var b := Battle.new()
	b.id = int(d["id"])
	b.village_id = int(d["village"])
	b.defender = int(d["defender"])
	b.x = int(d["x"])
	b.y = int(d["y"])
	b.start = float(d["start"])
	b.interval = maxf(0.0, float(d["interval"]))
	b.rounds = maxi(1, int(d["rounds"]))
	b.done = clampi(int(d["done"]), 0, b.rounds)
	b.next_at = float(d["next_at"])
	for entry: Variant in d["groups"]:
		if entry is Dictionary and (entry as Dictionary).has("owner") and (entry as Dictionary).get("move") is Dictionary:
			var g: Dictionary = (entry as Dictionary).duplicate(true)
			for key: String in ["troops", "sent", "lost"]:
				g[key] = _int_map(g.get(key, {}))
			g["owner"] = int(g["owner"])
			g["joined"] = int(g.get("joined", 0))
			g["state"] = str(g.get("state", STATE_ACTIVE))
			g["hero"] = g.get("hero", {}) if g.get("hero") is Dictionary else {}
			b.groups.append(g)
	b.attacker_dead = _int_map(d.get("attacker_dead", {}))
	b.defender_dead = _int_map(d.get("defender_dead", {}))
	b.defenders_start = _int_map(d.get("defenders_start", {}))
	b.defender_lost = _int_map(d.get("defender_lost", {}))
	b.support_lost = d.get("support_lost", {}) if d.get("support_lost") is Dictionary else {}
	b.town_lost = d.get("town_lost", {}) if d.get("town_lost") is Dictionary else {}
	b.siege = d.get("siege", {}) if d.get("siege") is Dictionary else {}
	for entry: Variant in (d.get("log") if d.get("log") is Array else []):
		if entry is Dictionary:
			b.log.append(entry)
	b.last_report = d.get("last_report", {}) if d.get("last_report") is Dictionary else {}
	b.defender_hero = d.get("defender_hero", {}) if d.get("defender_hero") is Dictionary else {}
	b.power = d.get("power", {}) if d.get("power") is Dictionary else {}
	b.defense_points = float(d.get("defense_points", 0.0)) if (d.get("defense_points") is float or d.get("defense_points") is int) else 0.0
	return b


static func _int_map(v: Variant) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	if v is Dictionary:
		for key: Variant in v:
			if (v[key] is int or v[key] is float) and int(v[key]) > 0:
				result[str(key)] = int(v[key])
	return result
