extends SceneTree
## Oyuncular arası savaşın ağ denemesi (oyuna dahil değil; çok oyunculu adım 4e). İki aşama:
##   1) Deneme dünyası yaz (sunucu kapalıyken):
##        godot --headless --path . -s res://tools/net_pvp_smoke.gd -- prepare <klasör>
##      Çok oyunculu dünya, hız ×100, iki oyuncu (Onur/sifre1, Ali/sifre2), korumasız, eşkıya ve beylik saldırıları
##      kapalı; Ali'nin Onur'un başkentinin yanında sadakati düşük ikinci köyü ("Sınır") var; Onur'un başkentinde
##      gözcü, kılıç ustası ve Reis, iki köy hakkı.
##   2) Sunucuyu o klasörle başlat (--data <klasör>) ve denemeyi çalıştır:
##        godot --headless --path . -s res://tools/net_pvp_smoke.gd -- run ws://127.0.0.1:7777
##      Onur Sınır'a keşif, sonra Reis'li yağma gönderir. Beklenen: Onur'a keşif raporu ve fetih raporu, köy
##      sayısı 2; Ali yol boyunca yaklaşan saldırı uyarısını görür, savaş turlu sürer (Ali görüntüsünde savaşı görür,
##      raporlarda turlar), sonra fetih notlu savunma raporu, köy sayısı 1.
##      Başarıda çıkış kodu 0.

const TIMEOUT_SEC := 90.0
const SPEED := 100

var db: GameDb
var url := "ws://127.0.0.1:7777"
var clients: Array[Dictionary] = []
var elapsed := 0.0
var step := 0
var target := Vector2i.ZERO
var views: Dictionary = {}
## Ali yaklaşan saldırı uyarısını gördü mü (görüntüde "incoming").
var ali_warned := false
## Turlu savaş (2026-12-15): Ali savaş sürerken onu görüntüsünde gördü mü (tur sayısıyla).
var ali_saw_battle := false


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


func _prepare(dir: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	var now := Time.get_unix_time_from_system()
	var s := GameStateData.create_new(db, now, 4242, GameStateData.MODE_MULTIPLAYER)
	s.speed = SPEED
	s.rival_attacks_enabled = false
	var tile := World.spawn_tile(db, s)
	GameStateData.add_player(db, s, tile.x, tile.y, now)
	var onur := s.players[0]
	var ali := s.players[1]
	onur.name = "Onur"
	ali.name = "Ali"
	for p in s.players:
		p.protected_until = 0.0
		p.raid_enabled = false
		p.adventure_next = 0.0
	var home := onur.villages[0]
	var spot := World.NO_TILE
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
		if Villages.is_free_tile(db, s, home.x + d.x, home.y + d.y):
			spot = Vector2i(home.x + d.x, home.y + d.y)
			break
	if spot == World.NO_TILE:
		printerr("[pvp] boş kare bulunamadı")
		return 1
	var border := VillageState.create(db, s.next_village_id(), spot.x, spot.y, false)
	border.name = "Sınır"
	border.loyalty = 5.0
	border.loyalty_time = now
	border.troops["mizrakci"] = 8   # turlu savaş birkaç tur sürsün (savunansız köy ilk turda düşer)
	ali.villages.append(border)
	onur.title_rank = 1
	home.troops["gozcu"] = 3
	home.troops["kilic"] = 40
	home.troops["subasi"] = 2
	var accounts := ServerAccounts.new()
	accounts.register("Onur", "sifre1", onur.id)
	accounts.register("Ali", "sifre2", ali.id)
	if not ServerStorage.save_world(s, "%s/world.json" % dir) or not accounts.save_file("%s/accounts.json" % dir):
		printerr("[pvp] yazılamadı: ", dir)
		return 1
	print("[pvp] deneme dünyası yazıldı: %s · Onur %s · Sınır %s" % [ProjectSettings.globalize_path(dir),
			UiText.coord(home.x, home.y), UiText.coord(spot.x, spot.y)])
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
		print("[pvp] ZAMAN AŞIMI, adım %d" % step)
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
					if c["name"] == "Ali" and not ali_warned and not (msg["state"].get("incoming", []) as Array).is_empty():
						ali_warned = true
						print("[pvp] Ali yaklaşan saldırıyı gördü: %s" % msg["state"]["incoming"][0]["attacker"])
					if c["name"] == "Ali" and not ali_saw_battle and not (msg["state"].get("battles", []) as Array).is_empty():
						ali_saw_battle = true
						var bd: Dictionary = msg["state"]["battles"][0]
						print("[pvp] Ali köyünde savaşı gördü: tur %d / %d" % [int(bd["done"]), int(bd["rounds"])])
				"error":
					print("[pvp] %s ← hata %s" % [c["name"], msg.get("code", "")])
					quit(1)
					return true
				"result":
					print("[pvp] %s ← sonuç %s" % [c["name"], msg["result"]])
					if not msg["result"].get("ok", false):
						quit(1)
						return true
	return _steps()


func _send(name: String, cmd: String, args: Dictionary) -> void:
	for c in clients:
		if c["name"] == name:
			(c["ws"] as WebSocketPeer).send_text(JSON.stringify({"t": "cmd", "id": step, "cmd": cmd, "args": args}))


func _own(name: String) -> Dictionary:
	return views[name]["players"][0] if views.has(name) else {}


func _player_reports(name: String, kind: String) -> Array:
	return (_own(name).get("reports", []) as Array).filter(func(r: Dictionary) -> bool:
		return r.get("kind") == kind and r.get("site_kind") == Pvp.SITE_KIND_PLAYER)


func _steps() -> bool:
	match step:
		0:
			if views.has("Onur") and views.has("Ali"):
				for pd: Dictionary in views["Onur"]["players"]:
					if pd["name"] == "Ali":
						for vd: Dictionary in pd["villages"]:
							if not vd["capital"]:
								target = Vector2i(int(vd["x"]), int(vd["y"]))
				print("[pvp] iki oyuncu bağlandı; hedef Sınır %s" % UiText.coord(target.x, target.y))
				_send("Onur", "send", {"type": "scout", "x": target.x, "y": target.y, "troops": {"gozcu": 1}, "with_hero": false})
				step = 1
		1:
			if not _player_reports("Onur", Expeditions.REPORT_SCOUT).is_empty():
				var report: Dictionary = _player_reports("Onur", Expeditions.REPORT_SCOUT)[0]
				print("[pvp] keşif raporu: savunanlar %s, çalınabilir %s" % [report["defenders"], report["stash"]])
				_send("Onur", "send", {"type": "attack", "x": target.x, "y": target.y,
						"troops": {"kilic": 30, "subasi": 2}, "with_hero": false})
				step = 2
		2:
			var attacks := _player_reports("Onur", Expeditions.REPORT_ATTACK)
			var defenses := _player_reports("Ali", Expeditions.REPORT_DEFENSE)
			var onur_villages: int = (_own("Onur").get("villages", []) as Array).size()
			var ali_villages: int = (_own("Ali").get("villages", []) as Array).size()
			if attacks.is_empty() or defenses.is_empty() or onur_villages != 2 or ali_villages != 1:
				return false
			print("[pvp] Onur: %s, ganimet %s, fetih %s" % ["zafer" if attacks[0]["win"] else "yenilgi",
					attacks[0]["loot"], attacks[0].get("conquest", {})])
			print("[pvp] Ali: savunma raporu, saldıran %s, fetih %s" % [defenses[0]["site_name"],
					defenses[0].get("conquest", {})])
			var ok: bool = attacks[0].get("conquest", {}).get("result", "") == "conquered" \
					and defenses[0].get("conquest", {}).get("result", "") == "conquered" and ali_warned and ali_saw_battle \
					and attacks[0].has("rounds")
			print("[pvp] köyler: Onur %d, Ali %d · %s" % [onur_villages, ali_villages, "BAŞARILI" if ok else "BAŞARISIZ"])
			quit(0 if ok else 1)
			return true
	return false
