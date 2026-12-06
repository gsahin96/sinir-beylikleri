extends SceneTree
## İttifak ve destek birliklerinin ağ denemesi (oyuna dahil değil; docs/TASARIM_ITTIFAK.md adım 5). İki aşama:
##   1) Deneme dünyası yaz (sunucu kapalıyken):
##        godot --headless --path . -s res://tools/net_alliance_smoke.gd -- prepare <klasör>
##      Çok oyunculu dünya, hız ×100, üç oyuncu (Onur/sifre1, Ali/sifre2, Veli/sifre3), korumasız, eşkıya ve beylik
##      saldırıları kapalı. Onur'un başkentinde Elçilik 3, gözcü ve kılıç ustası; Ali'nin Elçilik 1'i ve Onur'un
##      yanında "Komşu" köyü; Veli'nin Komşu'nun yanında kılıç ustalı "Karakol" köyü (yol süreleri kısa olsun).
##   2) Sunucuyu o klasörle başlat (--data <klasör>) ve denemeyi çalıştır:
##        godot --headless --path . -s res://tools/net_alliance_smoke.gd -- run ws://127.0.0.1:7777
##      Onur ittifak kurar, Ali'yi davet eder, Ali kabul eder; Onur'un Ali'ye keşfi reddedilir (müttefik); Onur
##      Komşu'ya destek gönderir; Veli Karakol'dan Komşu'ya saldırır, destekle püskürtülür (Ali'nin raporunda destek,
##      Onur'a destek kopyası); Onur desteği geri çağırır, birlikler eve döner. Başarıda çıkış kodu 0.

const TIMEOUT_SEC := 120.0
const SPEED := 100
const SUPPORT := 20
const ATTACKERS := 10

var db: GameDb
var url := "ws://127.0.0.1:7777"
var clients: Array[Dictionary] = []
var elapsed := 0.0
var step := 0
var views: Dictionary = {}
## Beklenen sonuç kodu (komut reddedilmeliyse); boşsa her sonuç başarılı olmalı.
var expected_failure := ""
var refused := false
var komsu := {}
var karakol := {}


func _initialize() -> void:
	db = GameDb.load_from_dir("res://data")
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2 and args[0] == "prepare":
		quit(_prepare(args[1]))
		return
	if args.size() >= 2 and args[0] == "run":
		url = args[1]
	clients.append(_client("Onur", "sifre1"))
	clients.append(_client("Ali", "sifre2"))
	clients.append(_client("Veli", "sifre3"))


func _prepare(dir: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	var now := Time.get_unix_time_from_system()
	var s := GameStateData.create_new(db, now, 4243, GameStateData.MODE_MULTIPLAYER)
	s.speed = SPEED
	s.rival_attacks_enabled = false
	for i in 2:
		var tile := World.spawn_tile(db, s)
		GameStateData.add_player(db, s, tile.x, tile.y, now)
	var names := ["Onur", "Ali", "Veli"]
	for i in s.players.size():
		var p := s.players[i]
		p.name = names[i]
		p.protected_until = 0.0
		p.raid_enabled = false
		p.adventure_next = 0.0
	var onur := s.players[0]
	var home := onur.villages[0]
	home.building_levels["elcilik"] = 3
	home.troops["gozcu"] = 2
	home.troops["kilic"] = SUPPORT
	s.players[1].villages[0].building_levels["elcilik"] = 1
	var spots := _free_near(s, home.x, home.y, 2)
	if spots.size() < 2:
		printerr("[ittifak] boş kare bulunamadı")
		return 1
	var near := VillageState.create(db, s.next_village_id(), spots[0].x, spots[0].y, false)
	near.name = "Komşu"
	s.players[1].villages.append(near)
	var outpost := VillageState.create(db, s.next_village_id(), spots[1].x, spots[1].y, false)
	outpost.name = "Karakol"
	outpost.troops["kilic"] = ATTACKERS
	s.players[2].villages.append(outpost)
	var accounts := ServerAccounts.new()
	var codes := accounts.create_invites(3)
	for i in 3:
		accounts.register(codes[i], names[i], "sifre%d" % (i + 1), s.players[i].id)
	if not ServerStorage.save_world(s, "%s/world.json" % dir) or not accounts.save_file("%s/accounts.json" % dir):
		printerr("[ittifak] yazılamadı: ", dir)
		return 1
	print("[ittifak] deneme dünyası yazıldı: %s · Onur %s · Komşu %s · Karakol %s" % [
			ProjectSettings.globalize_path(dir), UiText.coord(home.x, home.y), UiText.coord(near.x, near.y),
			UiText.coord(outpost.x, outpost.y)])
	return 0


## (x, y) çevresinde boş karelerden `count` tane (yakından uzağa).
func _free_near(s: GameStateData, x: int, y: int, count: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for r in range(1, 4):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) == r and Villages.is_free_tile(db, s, x + dx, y + dy) \
						and result.size() < count:
					result.append(Vector2i(x + dx, y + dy))
					s.players[0].villages.append(VillageState.create(db, -1 - result.size(), x + dx, y + dy, false))
	# Doluluk denetimi için geçici eklenen köyler çıkarılır.
	for v in s.players[0].villages.duplicate():
		if v.id < 0:
			s.players[0].villages.erase(v)
	return result


func _client(name: String, password: String) -> Dictionary:
	var ws := WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 24
	ws.connect_to_url(url)
	return {"ws": ws, "name": name, "password": password, "sent_hello": false}


func _process(delta: float) -> bool:
	if clients.is_empty():
		return false
	elapsed += delta
	if elapsed > TIMEOUT_SEC:
		print("[ittifak] ZAMAN AŞIMI, adım %d" % step)
		quit(1)
		return true
	for c in clients:
		var ws: WebSocketPeer = c["ws"]
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED and not c["sent_hello"]:
			ws.connect_to_url(url)
		if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			continue
		if not c["sent_hello"]:
			c["sent_hello"] = true
			ws.send_text(JSON.stringify({"t": "hello", "protocol": ServerCore.PROTOCOL, "data": db.fingerprint,
					"save_version": SaveCodec.CURRENT_VERSION, "name": c["name"], "password": c["password"]}))
		while ws.get_available_packet_count() > 0:
			var msg: Dictionary = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			match str(msg.get("t", "")):
				"view":
					views[c["name"]] = msg["state"]
				"error":
					print("[ittifak] %s ← hata %s" % [c["name"], msg.get("code", "")])
					quit(1)
					return true
				"result":
					var result: Dictionary = msg["result"]
					if not expected_failure.is_empty() and str(result.get("code", "")) == expected_failure:
						print("[ittifak] %s ← beklenen ret: %s" % [c["name"], expected_failure])
						expected_failure = ""
						refused = true
					elif not result.get("ok", false):
						print("[ittifak] %s ← beklenmeyen sonuç %s" % [c["name"], result])
						quit(1)
						return true
	return _steps()


func _send(name: String, cmd: String, args: Dictionary) -> void:
	for c in clients:
		if c["name"] == name:
			(c["ws"] as WebSocketPeer).send_text(JSON.stringify({"t": "cmd", "id": step, "cmd": cmd, "args": args}))


func _own(name: String) -> Dictionary:
	return views[name]["players"][0] if views.has(name) else {}


func _player_id(viewer: String, name: String) -> int:
	for pd: Dictionary in views[viewer]["players"]:
		if pd["name"] == name:
			return int(pd["id"])
	return 0


## `viewer`'ın görüntüsünde `name` adlı köyün kaydı (kendi veya başka oyuncunun).
func _village(viewer: String, name: String) -> Dictionary:
	for pd: Dictionary in views[viewer]["players"]:
		for vd: Dictionary in pd["villages"]:
			if vd["name"] == name:
				return vd
	return {}


func _alliances(viewer: String) -> Array:
	return views[viewer].get("alliances", []) if views.has(viewer) else []


func _steps() -> bool:
	match step:
		0:
			if views.has("Onur") and views.has("Ali") and views.has("Veli"):
				komsu = _village("Onur", "Komşu")
				karakol = _village("Veli", "Karakol")
				print("[ittifak] üç oyuncu bağlandı; Onur ittifak kuruyor")
				_send("Onur", "found_alliance", {"name": "Kayılar", "tag": "KAY"})
				step = 1
		1:
			if not _alliances("Onur").is_empty():
				_send("Onur", "invite_to_alliance", {"player_id": _player_id("Onur", "Ali")})
				step = 2
		2:
			for ad: Dictionary in _alliances("Ali"):
				if _player_id("Ali", "Ali") in (ad["invites"] as Array).map(func(m: Variant) -> int: return int(m)):
					print("[ittifak] Ali daveti gördü: %s [%s]" % [ad["name"], ad["tag"]])
					_send("Ali", "accept_alliance", {"alliance_id": int(ad["id"])})
					step = 3
		3:
			for ad: Dictionary in _alliances("Onur"):
				if (ad["members"] as Array).size() == 2:
					print("[ittifak] Ali katıldı; müttefike keşif deneniyor")
					expected_failure = Pvp.FAIL_ALLIED
					_send("Onur", "send", {"type": "scout", "x": int(komsu["x"]), "y": int(komsu["y"]),
							"troops": {"gozcu": 1}, "with_hero": false})
					step = 4
		4:
			if refused:
				_send("Onur", "send", {"type": "support", "x": int(komsu["x"]), "y": int(komsu["y"]),
						"troops": {"kilic": SUPPORT}, "with_hero": false})
				step = 5
		5:
			var host := _village("Ali", "Komşu")
			if not (host.get("support", []) as Array).is_empty():
				print("[ittifak] destek Komşu'ya vardı: %s" % host["support"][0]["troops"])
				_send("Veli", "send", {"type": "attack", "x": int(komsu["x"]), "y": int(komsu["y"]),
						"troops": {"kilic": ATTACKERS}, "with_hero": false, "village": int(karakol["id"])})
				step = 6
		6:
			var defenses := (_own("Ali").get("reports", []) as Array).filter(func(r: Dictionary) -> bool:
				return r.get("kind") == Expeditions.REPORT_DEFENSE and r.has("support"))
			var copies := (_own("Onur").get("reports", []) as Array).filter(func(r: Dictionary) -> bool:
				return r.get("support_copy", false))
			if defenses.is_empty() or copies.is_empty():
				return false
			var entry: Dictionary = defenses[0]["support"][0]
			print("[ittifak] Ali: savunma %s, destek %s, kayıp %s; Onur destek kopyası aldı" % [
					"tuttu" if defenses[0]["win"] else "düştü", entry["troops"], entry["losses"]])
			if not defenses[0]["win"]:
				print("[ittifak] BAŞARISIZ: destekle savunma tutmalıydı")
				quit(1)
				return true
			_send("Onur", "recall_support", {"host_village": int(komsu["id"]),
					"village": int(_own("Onur")["villages"][0]["id"])})
			step = 7
		7:
			var home: Dictionary = _own("Onur")["villages"][0]
			var host := _village("Onur", "Komşu")
			var back := int(home["troops"].get("kilic", 0))
			if (host.get("support", []) as Array).is_empty() and back > 0 \
					and (_own("Onur").get("moves", []) as Array).is_empty():
				print("[ittifak] destek geri çağrıldı, %d kılıç ustası eve döndü · BAŞARILI" % back)
				quit(0)
				return true
	return false
