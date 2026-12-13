extends SceneTree
## Oyun öncesi lobinin ağ denemesi (oyuna dahil değil). Çalışan, lobili bir sunucuya (`--lobby`, iki davet kodu)
## iki istemciyle bağlanır: kurucu (Onur) ve Ali lobiye girer, Ali Takım 1'e geçer, kurucu Takım 2'ye bir yapay zekâ
## ekler ve oyunu başlatır; ikisi de welcome + görüntü almalı, dünyada 3 oyuncu (biri yapay zekâ) olmalı.
##   godot --headless --path . -s res://tools/net_lobby_smoke.gd -- ws://127.0.0.1:7777 KOD1 KOD2 [--no-bots]
## --no-bots: yapay zekâ eklenmez, iki oyunculu dünya beklenir (yayın sürümünde test_tools false: YZ eklenemez).
## Davet kodu 2026-12-13'ten beri yok; KOD1 KOD2 yerine herhangi iki sözcük yazılır.
## Başarıda çıkış kodu 0.

const TIMEOUT_SEC := 30.0

var db: GameDb
var url := "ws://127.0.0.1:7777"
var codes := PackedStringArray()
var clients: Array[Dictionary] = []
var elapsed := 0.0
var step := 0
var lobby := {}
var views := {}
var no_bots := false


func _initialize() -> void:
	db = GameDb.load_from_dir("res://data")
	var args := OS.get_cmdline_user_args()
	no_bots = "--no-bots" in args
	if args.size() >= 3:
		url = args[0]
		codes = PackedStringArray([args[1], args[2]])
	clients.append(_client("Onur", "sifre1", codes[0]))


func _client(name: String, password: String, invite: String) -> Dictionary:
	var ws := WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 24
	ws.connect_to_url(url)
	return {"ws": ws, "name": name, "password": password, "invite": invite, "sent": false, "welcome": false}


func _send(name: String, msg: Dictionary) -> void:
	for c in clients:
		if c["name"] == name:
			(c["ws"] as WebSocketPeer).send_text(JSON.stringify(msg))


func _process(delta: float) -> bool:
	elapsed += delta
	if elapsed > TIMEOUT_SEC:
		print("[lobi] ZAMAN AŞIMI, adım %d" % step)
		quit(1)
		return true
	for c in clients:
		var ws: WebSocketPeer = c["ws"]
		ws.poll()
		if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			continue
		if not c["sent"]:
			c["sent"] = true
			ws.send_text(JSON.stringify({"t": "hello", "protocol": ServerCore.PROTOCOL, "data": db.fingerprint,
					"save_version": SaveCodec.CURRENT_VERSION, "name": c["name"], "password": c["password"],
					"invite": c["invite"], "civ": "roma" if c["name"] == "Ali" else "japon"}))
		while ws.get_available_packet_count() > 0:
			var msg: Dictionary = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			match str(msg.get("t", "")):
				"lobby":
					lobby[c["name"]] = msg
				"lobby_error", "error":
					print("[lobi] %s ← hata %s" % [c["name"], msg.get("code", "")])
					quit(1)
					return true
				"welcome":
					c["welcome"] = true
				"view":
					views[c["name"]] = msg["state"]
	match step:
		0:
			if lobby.has("Onur") and lobby["Onur"]["is_host"]:
				print("[lobi] kurucu lobide; Ali bağlanıyor")
				clients.append(_client("Ali", "sifre2", codes[1]))
				step = 1
		1:
			if lobby.has("Ali") and (lobby["Onur"]["members"] as Array).size() == 2:
				print("[lobi] Ali lobide (takım %d); Takım 1'e geçiyor" % int(lobby["Ali"]["members"][1]["team"]))
				_send("Ali", {"t": "lobby_cmd", "cmd": "set_team", "args": {"team": 0}})
				step = 2
		2:
			if int(lobby["Onur"]["members"][1]["team"]) == 0 and no_bots:
				print("[lobi] yapay zekâsız; başlatılıyor")
				_send("Onur", {"t": "lobby_cmd", "cmd": "start", "args": {}})
				step = 4
			elif int(lobby["Onur"]["members"][1]["team"]) == 0:
				print("[lobi] kurucu Takım 2'ye yapay zekâ ekliyor")
				_send("Onur", {"t": "lobby_cmd", "cmd": "add_bot", "args": {"team": 1}})
				step = 3
		3:
			if (lobby["Ali"]["members"] as Array).size() == 3:
				print("[lobi] lobide 3 üye: %s; başlatılıyor" % ", ".join((lobby["Ali"]["members"] as Array).map(
						func(m: Dictionary) -> String: return "%s/T%d" % [m["name"], int(m["team"]) + 1])))
				_send("Onur", {"t": "lobby_cmd", "cmd": "start", "args": {}})
				step = 4
		4:
			if clients.all(func(c: Dictionary) -> bool: return c["welcome"]) and views.has("Onur") and views.has("Ali"):
				var players: Array = views["Ali"]["players"]
				var ai := players.filter(func(p: Dictionary) -> bool: return p.get("ai", false)).size()
				print("[lobi] ikisi de oyunda: %d oyuncu görünüyor, mod %s" % [players.size(),
						views["Ali"].get("team_mode", "")])
				var expected := 2 if no_bots else 3
				if players.size() != expected:
					print("[lobi] BAŞARISIZ: %d oyuncu bekleniyordu" % expected)
					quit(1)
					return true
				print("[lobi] BAŞARILI (%d yapay zekâ görünüyor)" % ai)
				quit(0)
				return true
	return false
