class_name ViewBuilder
extends RefCounted
## Oyuncuya özel görüntü (çok oyunculu tasarım §7): dünyanın kayıt biçimi (SaveCodec), ama diğer oyuncuların
## yalnızca herkese açık bilgisi kalır (ad; köylerin kimliği, adı, konumu, başkent mi, arazi ve bina seviyeleri —
## nüfus sıralamada görünür; köylerin ZP'si ve savaş puanları — sıralama; başlangıç korumasının bitişi; unvan;
## kahramanın adı ve deneyimi — istatistikler). Kaynaklar, birlikler, kuyruklar, seferler, raporlar, kahraman, araştırma gizlidir.
## Görüntüyü alan oyuncu listenin ilk sırasındadır (istemcide okununca bağlam oyuncusu odur).

## `player_id` oyuncusunun görüntüsü (kayıt sözlüğü; istemcide SaveCodec.decode ile okunur).
## `encoded`: dünyanın SaveCodec.encode'u (aynı anda birden çok oyuncuya görüntü gidiyorsa bir kez kodlanıp verilir;
## değiştirilmez). Boşsa burada kodlanır.
static func build(s: GameStateData, player_id: int, encoded: Dictionary = {}) -> Dictionary:
	var d := (encoded if not encoded.is_empty() else SaveCodec.encode(s)).duplicate(false)
	var own: Dictionary = {}
	var others: Array = []
	for entry: Variant in d["players"]:
		var pd: Dictionary = entry
		if int(pd["id"]) == player_id:
			own = pd
		else:
			others.append(public_player(pd))
	# Başka oyuncuların köylerinde yalnızca bu oyuncunun destekleri görünür (tüketimi ve geri çağırma için).
	for i in others.size():
		others[i] = _with_own_support(d["players"], others[i], player_id)
	# Ortak saldırılar: takımınkiler tam; rakiplerin kampı görünür (yer, açan, durum) ama birlikleri ve hedefi
	# gizli (hedef 0).
	var joint_list: Array = []
	for entry: Variant in d.get("joint_attacks", []):
		var jd: Dictionary = entry
		var owner_id := int(jd["owner"])
		if owner_id == player_id or Alliances.are_allied(s, owner_id, player_id):
			joint_list.append(jd)
		elif str(jd["state"]) == JointAttack.STATE_GATHERING:
			var groups: Array = []
			for g: Variant in jd.get("groups", []):
				groups.append({"owner": (g as Dictionary)["owner"], "from": 0, "troops": {}, "hero": false})
			joint_list.append({"id": jd["id"], "owner": owner_id, "target": 0, "x": jd["x"], "y": jd["y"],
					"state": jd["state"], "opened": jd.get("opened", 0.0), "expires": 0.0, "groups": groups,
					"hidden": true})
	d["joint_attacks"] = joint_list
	# Turlu savaşlar: herkes görür (harita); birlik sayıları ve kayıplar yalnızca taraflarda (saldıran grupların
	# sahipleri, savunan ve takım arkadaşları).
	var battle_list: Array = []
	for entry: Variant in d.get("battles", []):
		var bd: Dictionary = entry
		var involved := int(bd["defender"]) == player_id or Alliances.are_allied(s, int(bd["defender"]), player_id)
		for g: Variant in bd.get("groups", []):
			var owner := int((g as Dictionary)["owner"])
			if owner == player_id or Alliances.are_allied(s, owner, player_id):
				involved = true
		if involved:
			battle_list.append(bd)
			continue
		var hidden := bd.duplicate(true)
		for g: Variant in hidden.get("groups", []):
			var gd: Dictionary = g
			for key: String in ["troops", "sent", "lost"]:
				gd[key] = {}
			(gd["move"] as Dictionary)["troops"] = {}
		for key: String in ["attacker_dead", "defender_dead", "defenders_start", "defender_lost"]:
			hidden[key] = {}
		for key: String in ["support_lost", "town_lost", "last_report", "power", "defender_hero"]:
			hidden[key] = {}
		hidden["log"] = []
		battle_list.append(hidden)
	d["battles"] = battle_list
	# Yerlerin keşif bilgisi: yalnızca bu oyuncununki (encoded paylaşılır: değişen yer kopyalanır).
	var own_key := str(player_id)
	var sites: Dictionary = {}
	for k: Variant in d.get("sites", {}):
		var sd: Dictionary = d["sites"][k]
		var intel: Dictionary = sd.get("intel", {})
		if intel.is_empty() or (intel.size() == 1 and intel.has(own_key)):
			sites[k] = sd
			continue
		var copy := sd.duplicate(false)
		copy["intel"] = {own_key: intel[own_key]} if intel.has(own_key) else {}
		sites[k] = copy
	d["sites"] = sites
	var players: Array = []
	if not own.is_empty():
		players.append(own)
	players.append_array(others)
	d["players"] = players
	# Takımlar ve takım modu herkese açık (to_dict'te olduğu gibi).
	var player := s.player_by_id(player_id)
	if player != null:
		var previous := s.use_player(player)
		d["incoming"] = Pvp.incoming(s)
		d["team_reports"] = TeamReports.collect(s, player_id)   # takım arkadaşlarının saldırı ve savunma raporları
		s.use_player(previous)
	return d


## Herkese açık kayda, o oyuncunun köylerinde duran `player_id`'nin desteklerini ekler.
static func _with_own_support(all_players: Array, public: Dictionary, player_id: int) -> Dictionary:
	for entry: Variant in all_players:
		var pd: Dictionary = entry
		if int(pd["id"]) != int(public["id"]):
			continue
		for i in public["villages"].size():
			var full: Dictionary = pd["villages"][i]
			var mine: Array = []
			for group: Variant in full.get("support", []):
				if int((group as Dictionary)["owner"]) == player_id:
					mine.append(group)
			public["villages"][i]["support"] = mine
	return public


## Başka bir oyuncunun herkese açık kaydı. İstemcinin yerel tahmini onun adına baskın/macera üretmesin diye
## baskınlar kapalı, kahraman ölü yazılır (bu oyuncunun olayları istemcide zaten gösterilmez).
static func public_player(pd: Dictionary) -> Dictionary:
	var villages: Array = []
	for entry: Variant in pd.get("villages", []):
		var vd: Dictionary = entry
		villages.append({"id": vd["id"], "name": vd["name"], "x": vd["x"], "y": vd["y"], "capital": vd["capital"],
				"field_levels": vd["field_levels"], "building_levels": vd["building_levels"], "vp": vd.get("vp", 0.0)})
	var hero: Dictionary = pd.get("hero", {})
	# ZP ve savaş puanları sıralamada herkese açık (istemci sıralamayı görüntüden hesaplar).
	return {"id": pd["id"], "name": pd.get("name", ""), "civilization": pd.get("civilization", ""), "villages": villages,
			"protected_until": pd.get("protected_until", 0.0), "title_rank": pd.get("title_rank", 0),
			"battle_points": pd.get("battle_points", {}),
			"raid": {"enabled": false},
			"hero": {"dead": true, "name": hero.get("name", ""), "xp": hero.get("xp", 0.0)},
			"guide": {"hidden": true, "help_seen": true}}
