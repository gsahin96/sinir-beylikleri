extends SceneTree
## Ortak saldırının ağ denemesi (oyuna dahil değil; docs/TASARIM_ORTAK_SALDIRI.md). İki aşama:
##   1) Deneme dünyası yaz (sunucu kapalıyken):
##        godot --headless --path . -s res://tools/net_joint_smoke.gd -- prepare <klasör>
##      Çok oyunculu 2'ye 2 dünya, hız ×100: Onur/sifre1 ve Ali/sifre2 1. takımda, Veli/sifre3 2. takımda; korumasız,
##      eşkıya ve beylik saldırıları kapalı. Onur'un ve Ali'nin başkentinde kılıç ustası; Veli'nin Onur'un yanında
##      mızrakçılı "Hedef" köyü.
##   2) Sunucuyu o klasörle başlat (--data <klasör>) ve denemeyi çalıştır:
##        godot --headless --path . -s res://tools/net_joint_smoke.gd -- run ws://127.0.0.1:7777
##      Onur Hedef'e ortak saldırı açar (oyunun önerdiği kamp); Veli kampı görür ama hedefini göremez; Onur ve Ali
##      kampa kılıç ustası yollar; ikisi de varınca Onur "Saldır" der; ordu varınca Veli'ye ortak saldırının savunma
##      raporu, Onur'a ve Ali'ye ortak saldırı raporu gelir. Başarıda çıkış kodu 0.

const TIMEOUT_SEC := 150.0
const SPEED := 100
const ONUR_TROOPS := 20
const ALI_TROOPS := 15
const DEFENDERS := 8

var db: GameDb
var url := "ws://127.0.0.1:7777"
var clients: Array[Dictionary] = []
var elapsed := 0.0
var step := 0
var views: Dictionary = {}
var camp := Vector2i.ZERO
var target := {}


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
	s.players[0].villages[0].troops["kilic"] = ONUR_TROOPS
	s.players[1].villages[0].troops["kilic"] = ALI_TROOPS
	var home := s.players[0].villages[0]
	var spot := Vector2i(home.x, home.y)
	for r in range(4, 8):
		if Villages.is_free_tile(db, s, home.x + r, home.y):
			spot = Vector2i(home.x + r, home.y)
			break
	if spot == Vector2i(home.x, home.y):
		printerr("[ortak] boş kare bulunamadı")
		return 1
	var goal := VillageState.create(db, s.next_village_id(), spot.x, spot.y, false)
	goal.name = "Hedef"
	goal.troops["mizrakci"] = DEFENDERS
	s.players[2].villages.append(goal)
	var accounts := ServerAccounts.new()
	for i in 3:
		accounts.register(names[i], "sifre%d" % (i + 1), s.players[i].id)
	if not ServerStorage.save_world(s, "%s/world.json" % dir) or not accounts.save_file("%s/accounts.json" % dir):
		printerr("[ortak] yazılamadı: ", dir)
		return 1
	print("[ortak] deneme dünyası yazıldı: %s · Onur %s · Hedef %s" % [ProjectSettings.globalize_path(dir),
			UiText.coord(home.x, home.y), UiText.coord(goal.x, goal.y)])
	return 0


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
		print("[ortak] ZAMAN AŞIMI, adım %d" % step)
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
					print("[ortak] %s ← hata %s" % [c["name"], msg.get("code", "")])
					quit(1)
					return true
				"result":
					var result: Dictionary = msg["result"]
					if not result.get("ok", false):
						print("[ortak] %s ← beklenmeyen sonuç %s" % [c["name"], result])
						quit(1)
						return true
	return _steps()


func _send(name: String, cmd: String, args: Dictionary) -> void:
	for c in clients:
		if c["name"] == name:
			(c["ws"] as WebSocketPeer).send_text(JSON.stringify({"t": "cmd", "id": step, "cmd": cmd, "args": args}))


func _joints(viewer: String) -> Array:
	return views[viewer].get("joint_attacks", []) if views.has(viewer) else []


func _reports(viewer: String) -> Array:
	return views[viewer]["players"][0].get("reports", []) if views.has(viewer) else []


func _steps() -> bool:
	if views.size() < 3:
		return false
	match step:
		0:
			# Onur'un görüntüsünden önerilen kamp (istemcideki gibi).
			var s := SaveCodec.decode(db, views["Onur"], Time.get_unix_time_from_system(), PackedStringArray())
			var goal: VillageState = null
			for v in s.all_villages():
				if v.name == "Hedef":
					goal = v
			if goal == null:
				print("[ortak] Hedef köyü görüntüde yok")
				quit(1)
				return true
			target = {"x": goal.x, "y": goal.y}
			camp = JointAttacks.suggest_camp(db, s, goal.x, goal.y)
			print("[ortak] Onur ortak saldırı açıyor: hedef %s, kamp %s" % [UiText.coord(goal.x, goal.y),
					UiText.coord(camp.x, camp.y)])
			_send("Onur", "open_joint_attack", {"target_x": goal.x, "target_y": goal.y, "camp_x": camp.x,
					"camp_y": camp.y})
			step = 1
		1:
			if _joints("Onur").is_empty() or _joints("Ali").is_empty() or _joints("Veli").is_empty():
				return false
			var hidden: Dictionary = _joints("Veli")[0]
			if int(hidden["target"]) != 0 or not bool(hidden.get("hidden", false)):
				print("[ortak] BAŞARISIZ: Veli kampın hedefini görmemeli: %s" % hidden)
				quit(1)
				return true
			print("[ortak] Ali ve Veli kampı görüyor (Veli hedefsiz); Onur ve Ali kampa yürüyor")
			_send("Onur", "send", {"type": Expedition.TYPE_JOIN, "x": camp.x, "y": camp.y,
					"troops": {"kilic": ONUR_TROOPS}, "with_hero": false})
			_send("Ali", "send", {"type": Expedition.TYPE_JOIN, "x": camp.x, "y": camp.y,
					"troops": {"kilic": ALI_TROOPS}, "with_hero": false})
			step = 2
		2:
			var joints := _joints("Onur")
			if joints.is_empty() or (joints[0]["groups"] as Array).size() < 2:
				return false
			print("[ortak] iki grup kampta; Onur saldırıyor")
			_send("Onur", "launch_joint_attack", {"joint_id": int(joints[0]["id"])})
			step = 3
		3:
			# İki insan oyuncu arasında ortak ordunun savaşı turludur (2026-12-15): raporlarda "joint" yerine turlar
			# ("rounds") ve savunanda saldıran gruplar ("attackers").
			var defense := {}
			for report: Dictionary in _reports("Veli"):
				if report.has("joint") or report.has("rounds"):
					defense = report
			var mine := _reports("Onur").filter(func(r: Dictionary) -> bool: return r.has("joint") or r.has("rounds"))
			var ali := _reports("Ali").filter(func(r: Dictionary) -> bool: return r.has("joint") or r.has("rounds"))
			if defense.is_empty() or mine.is_empty() or ali.is_empty():
				return false
			var groups := (defense["joint"]["groups"] as Array).size() if defense.has("joint") \
					else (defense.get("attackers", []) as Array).size()
			if defense.has("rounds"):
				print("[ortak] turlu savaş: %d tur" % (defense["rounds"] as Array).size())
			print("[ortak] savaş: saldıran %s, Veli'nin raporunda %d grup, Onur ganimeti %d, Ali ganimeti %d" % [
					"kazandı" if mine[0]["win"] else "yenildi", groups,
					(mine[0]["loot"] as Dictionary).values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0),
					(ali[0]["loot"] as Dictionary).values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)])
			if groups != 2 or not _joints("Onur").is_empty():
				print("[ortak] BAŞARISIZ: 2 grup ve biten ortak saldırı bekleniyordu")
				quit(1)
				return true
			print("[ortak] BAŞARILI")
			quit(0)
			return true
	return false
