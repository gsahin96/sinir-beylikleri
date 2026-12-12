extends SceneTree
## Ağ duman testi (oyuna dahil değil): çalışan bir sunucuya iki istemciyle bağlanır, davet koduyla hesap açar,
## görüntü alır, komut gönderir, sonucu ve yeni görüntüyü bekler; ikinci istemci kendi koduyla katılır ve
## birinci istemci yeni köyü görür. Başarıda çıkış kodu 0.
##   godot --headless --path . -s res://tools/net_smoke.gd -- ws://127.0.0.1:7777 KOD1 KOD2

const TIMEOUT_SEC := 20.0

var url := "ws://127.0.0.1:7777"
var codes: PackedStringArray = []
var clients: Array[Dictionary] = []
var elapsed := 0.0
var step := 0
var db: GameDb


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3:
		url = args[0]
		codes = [args[1], args[2]]
	db = GameDb.load_from_dir("res://data")
	clients.append(_client("Onur", "sifre1", codes[0]))


func _client(name: String, password: String, invite: String) -> Dictionary:
	var ws := WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 24
	ws.connect_to_url(url)
	return {"ws": ws, "name": name, "password": password, "invite": invite, "sent_hello": false, "inbox": []}


func _process(delta: float) -> bool:
	elapsed += delta
	if elapsed > TIMEOUT_SEC:
		print("[smoke] ZAMAN AŞIMI, adım %d" % step)
		quit(1)
		return true
	for c in clients:
		var ws: WebSocketPeer = c["ws"]
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED and not c["sent_hello"]:
			ws.connect_to_url(url)   # sunucu henüz açılmadıysa yeniden dene
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			if not c["sent_hello"]:
				c["sent_hello"] = true
				ws.send_text(JSON.stringify({"t": "hello", "protocol": ServerCore.PROTOCOL, "data": db.fingerprint,
						"save_version": SaveCodec.CURRENT_VERSION, "name": c["name"], "password": c["password"],
						"invite": c["invite"]}))
			while ws.get_available_packet_count() > 0:
				var msg: Dictionary = JSON.parse_string(ws.get_packet().get_string_from_utf8())
				(c["inbox"] as Array).append(msg)
				print("[smoke] %s ← %s%s" % [c["name"], msg["t"], " " + str(msg.get("code", "")) if msg["t"] == "error" else ""])
	return _advance_steps()


func _take(c: Dictionary, type: String) -> Dictionary:
	var inbox: Array = c["inbox"]
	for i in inbox.size():
		if inbox[i]["t"] == type:
			return inbox.pop_at(i)
	return {}


func _advance_steps() -> bool:
	match step:
		0:
			var welcome := _take(clients[0], "welcome")
			if not welcome.is_empty():
				print("[smoke] 1. oyuncu kimliği %d" % int(welcome["player_id"]))
				step = 1
		1:
			var view := _take(clients[0], "view")
			if not view.is_empty():
				var warnings := PackedStringArray()
				var s := SaveCodec.decode(db, view["state"], float(view["server_time"]), warnings)
				print("[smoke] görüntü: %d oyuncu, köy %s, hız ×%d" % [s.players.size(), s.capital().name, s.speed])
				(clients[0]["ws"] as WebSocketPeer).send_text(JSON.stringify({"t": "cmd", "id": 1,
						"cmd": "upgrade_field", "args": {"index": 0}}))
				step = 2
		2:
			var result := _take(clients[0], "result")
			if not result.is_empty():
				print("[smoke] komut sonucu: ", result["result"])
				if not result["result"]["ok"]:
					quit(1)
					return true
				clients.append(_client("Ali", "sifre2", codes[1]))
				step = 3
		3:
			if not _take(clients[1], "welcome").is_empty():
				step = 4
		4:
			# Birinci istemci, ikinci oyuncunun köyünü içeren bir görüntü almalı.
			var view := _take(clients[0], "view")
			# (Dünyada yapay zekâ oyuncular da olabilir: ikinci oyuncu adıyla aranır.)
			if not view.is_empty() and (view["state"]["players"] as Array).any(
					func(pd: Dictionary) -> bool: return str(pd.get("name", "")) == "Ali"):
				var queued: bool = (view["state"]["players"][0]["villages"][0]["queue"] as Dictionary).has("field")
				print("[smoke] 1. oyuncu yeni oyuncuyu gördü; inşaatı sunucuda: %s" % queued)
				print("[smoke] BAŞARILI")
				quit(0 if queued else 1)
				return true
	return false
