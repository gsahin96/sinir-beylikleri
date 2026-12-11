extends SceneTree
## Takımların ve destek birliklerinin ağ denemesi (oyuna dahil değil). İki aşama:
##   1) Deneme dünyası yaz (sunucu kapalıyken):
##        godot --headless --path . -s res://tools/net_team_smoke.gd -- prepare <klasör>
##      Çok oyunculu 2'ye 2 dünya, hız ×100, üç oyuncu: Onur/sifre1 ve Ali/sifre2 1. takımda, Veli/sifre3 2. takımda;
##      korumasız, eşkıya ve beylik saldırıları kapalı. Onur'un başkentinde gözcü ve kılıç ustası; Ali'nin Onur'un
##      yanında "Komşu" köyü; Veli'nin Komşu'nun yanında kılıç ustalı "Karakol" köyü (yol süreleri kısa olsun).
##      Ayrıca kullanılmamış davet kodu INVITE (Ayşe için).
##   2) Sunucuyu o klasörle başlat (--data <klasör>) ve denemeyi çalıştır:
##        godot --headless --path . -s res://tools/net_team_smoke.gd -- run ws://127.0.0.1:7777
##      Takımları soran bilgi mesajı (giriş yok) iki takımı ve üyelerini döndürür; Ayşe davet koduyla 2. takıma girer;
##      Onur'un takım arkadaşı Ali'ye keşfi reddedilir; Onur Komşu'ya destek gönderir; Veli Karakol'dan Komşu'ya
##      saldırır, destekle püskürtülür (Ali'nin raporunda destek, Onur'a destek kopyası); Onur desteği geri çağırır,
##      birlikler eve döner. Başarıda çıkış kodu 0.

const TIMEOUT_SEC := 120.0
const SPEED := 100
const SUPPORT := 20
const ATTACKERS := 10
const INVITE := "AYSE2026"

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
var info_ws: WebSocketPeer = null
var info := {}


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
	var s := GameStateData.create_new(db, now, 4243, GameStateData.MODE_MULTIPLAYER, SPEED, 25, "", "2v2", 0)
	s.rival_attacks_enabled = false
	for team in [0, 1]:
		var tile := World.spawn_tile(db, s, team)
		var p := GameStateData.add_player(db, s, tile.x, tile.y, now)
		Alliances.join(db, s, p.id, team)
	var names := ["Onur", "Ali", "Veli"]
	for i in s.players.size():
		var p := s.players[i]
		p.name = names[i]
		p.protected_until = 0.0
		p.raid_enabled = false
		p.adventure_next = 0.0
	var onur := s.players[0]
	var home := onur.villages[0]
	home.troops["gozcu"] = 2
	home.troops["kilic"] = SUPPORT
	var spots := _free_near(s, home.x, home.y, 2)
	if spots.size() < 2:
		printerr("[takım] boş kare bulunamadı")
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
	accounts.invites[INVITE] = ""
	if not ServerStorage.save_world(s, "%s/world.json" % dir) or not accounts.save_file("%s/accounts.json" % dir):
		printerr("[takım] yazılamadı: ", dir)
		return 1
	print("[takım] deneme dünyası yazıldı: %s · Onur %s · Komşu %s · Karakol %s" % [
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
		print("[takım] ZAMAN AŞIMI, adım %d" % step)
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
					"save_version": SaveCodec.CURRENT_VERSION, "name": c["name"], "password": c["password"],
					"invite": c.get("invite", ""), "team": c.get("team", -1)}))
		while ws.get_available_packet_count() > 0:
			var msg: Dictionary = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			match str(msg.get("t", "")):
				"view":
					views[c["name"]] = msg["state"]
				"error":
					print("[takım] %s ← hata %s" % [c["name"], msg.get("code", "")])
					quit(1)
					return true
				"result":
					var result: Dictionary = msg["result"]
					if not expected_failure.is_empty() and str(result.get("code", "")) == expected_failure:
						print("[takım] %s ← beklenen ret: %s" % [c["name"], expected_failure])
						expected_failure = ""
						refused = true
					elif not result.get("ok", false):
						print("[takım] %s ← beklenmeyen sonuç %s" % [c["name"], result])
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


## `viewer`'ın görüntüsünde `name` adlı oyuncunun takımının sırası (yoksa −1).
func _team_of(viewer: String, name: String) -> int:
	var pid := _player_id(viewer, name)
	var list := _alliances(viewer)
	for i in list.size():
		if pid in (list[i]["members"] as Array).map(func(m: Variant) -> int: return int(m)):
			return i
	return -1


func _steps() -> bool:
	match step:
		0:
			if views.has("Onur") and views.has("Ali") and views.has("Veli"):
				komsu = _village("Onur", "Komşu")
				karakol = _village("Veli", "Karakol")
				check_or_fail(views["Onur"].get("team_mode", "") == "2v2", "dünyanın modu 2v2")
				check_or_fail(_team_of("Onur", "Ali") == 0 and _team_of("Onur", "Veli") == 1, "takımlar")
				print("[takım] üç oyuncu bağlandı; takımlar soruluyor (giriş yok)")
				info_ws = WebSocketPeer.new()
				info_ws.connect_to_url(url)
				step = 1
		1:
			info_ws.poll()
			if info_ws.get_ready_state() == WebSocketPeer.STATE_OPEN and info.is_empty():
				if not info_ws.has_meta("asked"):
					info_ws.set_meta("asked", true)
					info_ws.send_text(JSON.stringify({"t": "info"}))
				while info_ws.get_available_packet_count() > 0:
					info = JSON.parse_string(info_ws.get_packet().get_string_from_utf8())
			if not info.is_empty():
				info_ws.close()
				var teams: Array = info["teams"]
				print("[takım] bilgi: %s · %s" % [info["mode_name"], ", ".join(teams.map(func(e: Dictionary) -> String:
						return "%s %s" % [e["name"], e["members"]]))])
				check_or_fail(teams.size() == 2 and (teams[0]["members"] as Array).size() == 2
						and (teams[1]["members"] as Array).size() == 1, "takım bilgisi")
				var ayse := _client("Ayşe", "sifre4")
				ayse["invite"] = INVITE
				ayse["team"] = 1
				clients.append(ayse)
				step = 2
		2:
			if views.has("Ayşe") and _team_of("Ayşe", "Ayşe") == 1:
				print("[takım] Ayşe davet koduyla 2. takıma girdi; takım arkadaşına keşif deneniyor")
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
				print("[takım] destek Komşu'ya vardı: %s" % host["support"][0]["troops"])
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
			print("[takım] Ali: savunma %s, destek %s, kayıp %s; Onur destek kopyası aldı" % [
					"tuttu" if defenses[0]["win"] else "düştü", entry["troops"], entry["losses"]])
			if not defenses[0]["win"]:
				print("[takım] BAŞARISIZ: destekle savunma tutmalıydı")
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
				print("[takım] destek geri çağrıldı, %d kılıç ustası eve döndü · BAŞARILI" % back)
				quit(0)
				return true
	return false


func check_or_fail(condition: bool, what: String) -> void:
	if not condition:
		print("[takım] BAŞARISIZ: %s" % what)
		quit(1)
