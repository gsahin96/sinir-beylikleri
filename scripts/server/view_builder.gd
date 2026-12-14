class_name ViewBuilder
extends RefCounted
## Oyuncuya özel görüntü (çok oyunculu tasarım §7): dünyanın kayıt biçimi (SaveCodec), ama diğer oyuncuların
## yalnızca herkese açık bilgisi kalır (ad; köylerin kimliği, adı, konumu, başkent mi, arazi ve bina seviyeleri —
## nüfus sıralamada görünür; başlangıç korumasının bitişi; unvan; kahramanın adı ve deneyimi — istatistikler). Kaynaklar, birlikler, kuyruklar, seferler, raporlar, kahraman, araştırma gizlidir.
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
				"field_levels": vd["field_levels"], "building_levels": vd["building_levels"]})
	var hero: Dictionary = pd.get("hero", {})
	return {"id": pd["id"], "name": pd.get("name", ""), "civilization": pd.get("civilization", ""), "villages": villages,
			"protected_until": pd.get("protected_until", 0.0), "title_rank": pd.get("title_rank", 0),
			"raid": {"enabled": false},
			"hero": {"dead": true, "name": hero.get("name", ""), "xp": hero.get("xp", 0.0)},
			"guide": {"hidden": true, "help_seen": true}}
