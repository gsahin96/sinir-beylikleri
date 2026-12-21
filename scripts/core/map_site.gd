class_name MapSite
extends RefCounted
## Haritadaki bir yer: eşkıya obası, vaha veya rakip beylik. Birlikleri, ganimeti, yeniden dolma zamanı,
## oyuncunun son keşif bilgisi, (vahalar için) ilhak durumu, (rakipler için) ad, renk, büyüme ve toparlanma.

const KIND_CAMP := "camp"
const KIND_OASIS := "oasis"
const KIND_RIVAL := "rival"

var x: int = 0
var y: int = 0
var kind: String = ""
var level: int = 1
## Vahanın kaynağı (obalarda boş).
var resource: String = ""
## Tam güçteki birlikler (yeniden dolunca bu değerlere döner).
var base_troops: Dictionary[String, int] = {}
var troops: Dictionary[String, int] = {}
## Biriken ganimet (kesirli büyür).
var stash: Dictionary[String, float] = {}
## Büyümenin en son hesaplandığı an.
var last: float = 0.0
## Savunanlar sıfırlandıysa yeniden dolacağı an (0 = beklemiyor).
var respawn_at: float = 0.0
## Oyuncuların son bilgisi, oyuncuya göre (v58; önceden tek: çevrimiçinde birinin keşfini herkes görüyordu, QA raporu
## 2026-12-18): oyuncu kimliği metni → {"time": float, "troops": {birim: adet}, "stash": {kaynak: int}}. Okuma intel_of.
var intel: Dictionary = {}
var annexed: bool = false
## İlhaklı vahanın veya tabi beyliğin bağlı olduğu köyün kimliği (0 = başkent; eski kayıtlar).
var owner_village: int = 0
## Rakip beylik: adı, bayrak rengi ("#rrggbb"), bir sonraki seviyeye geçeceği an (0 = en yüksek seviyede),
## toparlanmadaki kesirli birlikler (birim → 0..1).
var name: String = ""
var color: String = ""
## Rakibin medeniyeti (civilizations.json; "" = varsayılan). Birlikleri ve haritadaki görünümü buna göre.
var civ: String = ""
var next_level_at: float = 0.0
## Vaha ve damarda hayvanların günlük artış çarpanı (tam güç = base_troops × bu; Görkem 2026-12-21) ve sıradaki artış
## anı (0 = kurulmadı).
var troop_growth: float = 1.0
var troop_growth_at: float = 0.0
var regen: Dictionary[String, float] = {}
## Rakibin sıradaki saldırı denemesinin anı (0 = kurulmadı).
var next_attack_at: float = 0.0
## Tabi mi; sıradaki isyan kontrolünün anı; bu kontrol için "huzursuz" uyarısı verildi mi.
var vassal: bool = false
var rebellion_check_at: float = 0.0
var rebellion_warned: bool = false
## Rakibin sadakati (0..loyalty_max; Reis düşürür, saatte toparlanır; 0'da fethedilir). Okumada eksikse -1
## (SaveCodec tam sadakate çevirir).
var loyalty: float = 0.0
## Rakibin savaş puanları (sıralama; yalnızca oyuncuyla savaşlardan, bkz. Victory.battle_points).
var attack_points: float = 0.0
var defense_points: float = 0.0
## Beylik yerinde biriken Zafer Puanı (Görkem, 2026-12-16; Victory). Fethedilince köye geçer.
var vp: float = 0.0
## Rakibin koçbaşıyla yıkılan sur seviyeleri ve yıkım anı (onarım bu andan sayılır; bkz. Siege.rival_damage_at).
var wall_damage: int = 0
var wall_damage_time: float = 0.0
## Rakibin akıl (Görkem, 2026-12-14; bkz. Rivals): keşfettiği oyuncu köyleri (köy kimliği metni → {time, inf, cav,
## flat, bonus, wall}: savunanların piyade/atlı savunma toplamı (donanımlı), köyün sabit savunması, çarpanı ve Sur
## seviyesi) ve kin tuttuğu oyuncular (oyuncu kimliği metni → bu ana kadar; onu keşfeden ya da ona saldıran).
var scouted: Dictionary = {}
var grudges: Dictionary = {}
## Rakip: oyuncuya ayak uydurma çarpanı (Rivals.update_pace; dolacağı askerler seviye tablosu × pace) ve üst üste
## "savunma güçlü, bekle" kararı sayısı (attacks.patience'ta bütün orduyla saldırır).
var pace: float = 1.0
var holds: int = 0
## Beyliklerin gelişmesi (RivalGrowth; 2026-12-16): bağlı olduğu ana beyliğin kare anahtarı ("" = bağımsız), sıradaki
## gelişme denemesi ve köy kurma anı; vahada onu tutan beyliğin anahtarı ("" = sahipsiz).
var parent: String = ""
var next_expand_at: float = 0.0
var next_found_at: float = 0.0
var rival_owner: String = ""


func key() -> String:
	return MapSite.key_of(x, y)


static func key_of(p_x: int, p_y: int) -> String:
	return "%d,%d" % [p_x, p_y]


func is_camp() -> bool:
	return kind == KIND_CAMP


func is_oasis() -> bool:
	return kind == KIND_OASIS


func is_rival() -> bool:
	return kind == KIND_RIVAL


func troop_count() -> int:
	var total := 0
	for unit_id: String in troops:
		total += troops[unit_id]
	return total


## Bu oyuncunun bu yer hakkındaki son bilgisi ({} = hiç keşfetmedi ya da saldırmadı).
func intel_of(player_id: int) -> Dictionary:
	return intel.get(str(player_id), {})


func to_dict() -> Dictionary:
	return {
		"x": x, "y": y, "kind": kind, "level": level, "resource": resource,
		"base_troops": base_troops.duplicate(), "troops": troops.duplicate(), "stash": stash.duplicate(),
		"last": last, "respawn_at": respawn_at, "intel": intel.duplicate(true), "annexed": annexed,
		"name": name, "color": color, "civ": civ, "next_level_at": next_level_at, "regen": regen.duplicate(),
		"next_attack_at": next_attack_at, "vassal": vassal, "rebellion_check_at": rebellion_check_at,
		"rebellion_warned": rebellion_warned, "owner": owner_village, "loyalty": loyalty,
		"attack_points": attack_points, "defense_points": defense_points, "vp": vp,
		"wall_damage": {"levels": wall_damage, "time": wall_damage_time},
		"scouted": scouted.duplicate(true), "grudges": grudges.duplicate(), "pace": pace, "holds": holds,
		"parent": parent, "next_expand_at": next_expand_at, "next_found_at": next_found_at, "rival_owner": rival_owner,
		"troop_growth": troop_growth, "troop_growth_at": troop_growth_at,
	}


## Kayıttan okur. Biçim bozuksa null döner.
static func from_dict(d: Dictionary) -> MapSite:
	for k: String in ["x", "y", "kind", "level", "base_troops", "troops", "stash", "last"]:
		if not d.has(k):
			return null
	if not (d["base_troops"] is Dictionary and d["troops"] is Dictionary and d["stash"] is Dictionary):
		return null
	var site := MapSite.new()
	site.x = int(d["x"])
	site.y = int(d["y"])
	site.kind = str(d["kind"])
	site.level = int(d["level"])
	site.resource = str(d.get("resource", ""))
	site.base_troops = _int_map(d["base_troops"])
	site.troops = _int_map(d["troops"])
	var stash_src: Dictionary = d["stash"]
	for res_id: Variant in stash_src:
		site.stash[str(res_id)] = float(stash_src[res_id])
	site.last = float(d["last"])
	site.respawn_at = float(d.get("respawn_at", 0.0))
	if d.get("intel") is Dictionary:
		for who: Variant in d["intel"]:
			var known: Variant = d["intel"][who]
			if known is Dictionary and typeof((known as Dictionary).get("time")) in [TYPE_INT, TYPE_FLOAT]:
				site.intel[str(who)] = known
	site.annexed = bool(d.get("annexed", false))
	site.owner_village = int(d.get("owner", 0)) if typeof(d.get("owner")) in [TYPE_INT, TYPE_FLOAT] else 0
	site.name = str(d.get("name", ""))
	site.color = str(d.get("color", ""))
	site.civ = str(d.get("civ", "")) if d.get("civ") is String else ""
	site.next_level_at = float(d.get("next_level_at", 0.0))
	site.troop_growth = maxf(1.0, float(d["troop_growth"])) if typeof(d.get("troop_growth")) in [TYPE_INT, TYPE_FLOAT] else 1.0
	site.troop_growth_at = float(d["troop_growth_at"]) if typeof(d.get("troop_growth_at")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	site.next_attack_at = float(d.get("next_attack_at", 0.0))
	site.pace = maxf(1.0, float(d["pace"])) if typeof(d.get("pace")) in [TYPE_INT, TYPE_FLOAT] else 1.0
	site.holds = maxi(0, int(d["holds"])) if typeof(d.get("holds")) in [TYPE_INT, TYPE_FLOAT] else 0
	site.parent = str(d.get("parent", "")) if d.get("parent") is String else ""
	site.next_expand_at = float(d.get("next_expand_at", 0.0)) if typeof(d.get("next_expand_at")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	site.next_found_at = float(d.get("next_found_at", 0.0)) if typeof(d.get("next_found_at")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	site.rival_owner = str(d.get("rival_owner", "")) if d.get("rival_owner") is String else ""
	site.vassal = d.get("vassal") is bool and d["vassal"]
	site.rebellion_check_at = float(d.get("rebellion_check_at", 0.0))
	site.rebellion_warned = d.get("rebellion_warned") is bool and d["rebellion_warned"]
	site.loyalty = float(d["loyalty"]) if typeof(d.get("loyalty")) in [TYPE_INT, TYPE_FLOAT] else -1.0
	site.attack_points = maxf(0.0, float(d["attack_points"])) if typeof(d.get("attack_points")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	site.defense_points = maxf(0.0, float(d["defense_points"])) if typeof(d.get("defense_points")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	site.vp = maxf(0.0, float(d["vp"])) if typeof(d.get("vp")) in [TYPE_INT, TYPE_FLOAT] else 0.0
	var wall_src: Dictionary = d.get("wall_damage") if d.get("wall_damage") is Dictionary else {}
	if typeof(wall_src.get("levels")) in [TYPE_INT, TYPE_FLOAT] and typeof(wall_src.get("time")) in [TYPE_INT, TYPE_FLOAT]:
		site.wall_damage = clampi(int(wall_src["levels"]), 0, maxi(0, site.level))
		site.wall_damage_time = float(wall_src["time"])
	if d.get("scouted") is Dictionary:
		for key: Variant in d["scouted"]:
			if d["scouted"][key] is Dictionary and typeof(d["scouted"][key].get("time")) in [TYPE_INT, TYPE_FLOAT]:
				site.scouted[str(key)] = (d["scouted"][key] as Dictionary).duplicate(true)
	if d.get("grudges") is Dictionary:
		for key: Variant in d["grudges"]:
			if typeof(d["grudges"][key]) in [TYPE_INT, TYPE_FLOAT]:
				site.grudges[str(key)] = float(d["grudges"][key])
	var regen_src: Dictionary = d.get("regen", {}) if d.get("regen") is Dictionary else {}
	for unit_id: Variant in regen_src:
		site.regen[str(unit_id)] = clampf(float(regen_src[unit_id]), 0.0, 0.999)
	return site


static func _int_map(src: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	for k: Variant in src:
		result[str(k)] = int(src[k])
	return result
