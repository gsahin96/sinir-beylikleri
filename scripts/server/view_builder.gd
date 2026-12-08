class_name ViewBuilder
extends RefCounted
## Oyuncuya özel görüntü (çok oyunculu tasarım §7): dünyanın kayıt biçimi (SaveCodec), ama diğer oyuncuların
## yalnızca herkese açık bilgisi kalır (ad; köylerin kimliği, adı, konumu, başkent mi, arazi ve bina seviyeleri —
## nüfus sıralamada görünür; başlangıç korumasının bitişi; unvan; kahramanın adı ve deneyimi — istatistikler). Kaynaklar, birlikler, kuyruklar, seferler, raporlar, kahraman, araştırma gizlidir.
## Görüntüyü alan oyuncu listenin ilk sırasındadır (istemcide okununca bağlam oyuncusu odur).

## `player_id` oyuncusunun görüntüsü (kayıt sözlüğü; istemcide SaveCodec.decode ile okunur).
static func build(s: GameStateData, player_id: int) -> Dictionary:
	var d := SaveCodec.encode(s)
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
	var players: Array = []
	if not own.is_empty():
		players.append(own)
	players.append_array(others)
	d["players"] = players
	# İttifaklar herkese açık; bekleyen davetleri yalnızca davet edilen ve ittifakın üyeleri görür.
	for entry: Variant in d.get("alliances", []):
		var ad: Dictionary = entry
		if player_id not in ad["members"]:
			ad["invites"] = [player_id] if player_id in ad["invites"] else []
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
			"alliance_cooldown_until": pd.get("alliance_cooldown_until", 0.0),
			"raid": {"enabled": false},
			"hero": {"dead": true, "name": hero.get("name", ""), "xp": hero.get("xp", 0.0)},
			"guide": {"hidden": true, "help_seen": true}}
