extends Node
## Çok oyunculu sunucu (scenes/server.tscn; ekransız çalışır). Ağ katmanı: TCPServer + WebSocketPeer; mantık
## ServerCore'da. Dünya ve hesaplar `--data` klasöründe (varsayılan user://server): world.json (her
## AUTOSAVE_SEC'de ve kapanışta), saatlik yedekler (world.<zaman>.json, son BACKUP_KEEP), accounts.json.
##   godot --headless --path . res://scenes/server.tscn -- [--port 7777] [--speed 2] [--map 25] [--teams 2v2] [--invite N]
##       [--new-world] [--data klasör]
##   (veya oyunun kendisi: <oyun> --headless -- --server [...], bkz. main.gd; oyunun "Oyun kur" ekranı da böyle açar)
## --speed / --map / --teams: kurulacak dünyanın hızı, harita boyutu ve takım modu (ffa, 2v2, 3v3; data/teams.json;
## settings.json'da saklanır; dünya kurulduysa etkisiz). --bots N: dünya kurulurken N yapay zekâ oyuncu (deneme için;
## takımlı modda boş yerleri doldurur; bkz. Bots).
## --new-world: kayıtlı dünyayı ve hesapları yedek adıyla kenara alır, yeni dünya kurulur (herkes davetle girer).
## --invite N: N yeni davet kodu üretip yazar (sunucu çalışmaya devam eder).
## --lobby: dünya yoksa oyun öncesi lobi (ServerLobby): oyuncular toplanır, takım seçer, kurucu başlatır.
## --players: oyuncuları listeler. --reset-password AD --new-password ŞİFRE: unutulan şifreyi değiştirir.

const TICK_SEC := 0.25
const AUTOSAVE_SEC := 10.0
const BACKUP_SEC := 3600.0
const BACKUP_KEEP := 48
const BUFFER_BYTES := 1 << 24

var core: ServerCore
var data_dir := "user://server"
var port := 7777
var _tcp := TCPServer.new()
var _peers: Dictionary = {}
var _next_conn := 1
var _tick_acc := 0.0
var _save_acc := 0.0
var _backup_acc := 0.0
## Kapatılacak bağlantılar → kapatma anı (ms); hata mesajı önce gitsin diye (CLOSE_DELAY_MS).
var _closing: Dictionary = {}
const CLOSE_DELAY_MS := 500


func _ready() -> void:
	var args := _parse_args(OS.get_cmdline_user_args())
	port = int(args.get("port", "7777"))
	data_dir = str(args.get("data", "user://server"))
	DirAccess.make_dir_recursive_absolute(data_dir)
	var db := GameData.db
	if not GameData.is_valid():
		printerr("[Sunucu] Veri hatalı: ", db.errors)
		get_tree().quit(1)
		return
	var warnings := PackedStringArray()
	var settings := ServerSettings.resolve(db, args, ServerSettings.load_file(_path(ServerSettings.FILE)), warnings)
	for warning in warnings:
		printerr("[Sunucu] ", warning)
	ServerSettings.save_file(_path(ServerSettings.FILE), settings)
	if args.has("new-world"):
		var moved := ServerSettings.retire_world(data_dir)
		print("[Sunucu] Yeni dünya kurulacak%s." % (": eski dosyalar yedeklendi (%s)" % ", ".join(moved)
				if not moved.is_empty() else ""))
	var now := Time.get_unix_time_from_system()
	var accounts := ServerAccounts.load_file(_path("accounts.json"))
	var world := ServerStorage.load_world(db, _path("world.json"), now)
	if world != null:
		now = Pause.game_time(world, now, world.clock_offset)   # dünyanın saati (durdurulmuşsa durduğu an)
	# Kayıtlı dünyada yapay zekâ eksikse (--bots N, deneme için) açılışta eklenir (takımlı modda boş yerlere).
	if world != null and args.has("bots"):
		var missing := int(settings["bots"]) - Bots.bot_count(world)
		if missing > 0:
			var added := Bots.add_bots(db, world, missing, now)
			if not added.is_empty():
				ServerStorage.save_world(world, _path("world.json"))
				print("[Sunucu] %d yapay zekâ oyuncu eklendi." % added.size())
	core = ServerCore.new(db, accounts, world, int(settings["speed"]), int(settings["map_size"]),
			str(settings["team_mode"]), int(settings["bots"]))
	if args.has("lobby"):
		core.enable_lobby()   # "Oyun kur": dünya oyuncular lobide toplanıp kurucu başlatınca kurulur
	if args.has("invite"):
		var codes := accounts.create_invites(maxi(1, int(args["invite"])))
		accounts.save_file(_path("accounts.json"))
		print("[Sunucu] Yeni davet kodları: ", ", ".join(codes))
	if args.has("reset-password"):
		var reset := accounts.set_password(str(args["reset-password"]), str(args.get("new-password", "")))
		if reset == ServerAccounts.RESULT_OK:
			accounts.save_file(_path("accounts.json"))
			print("[Sunucu] %s adlı hesabın şifresi değiştirildi." % accounts.display_name(str(args["reset-password"])))
		else:
			printerr("[Sunucu] Şifre değiştirilemedi (%s): hesap yok veya şifre %d karakterden kısa." % [
					reset, ServerAccounts.PASSWORD_MIN])
	if args.has("players"):
		_print_players(db, world, accounts, now)
	var unused := PackedStringArray()
	for code: String in accounts.invites:
		if str(accounts.invites[code]) == "":
			unused.append(code)
	print("[Sunucu] Kullanılmamış davet kodları: ", ", ".join(unused) if not unused.is_empty() else "yok")
	# Kapalıyken geçen süre bağlantı kabul edilmeden önce işlenir (bağlanan oyuncu beklerken zaman aşımına düşmesin).
	if core.world != null and not Pause.is_paused(core.world):
		var gap_hours := (Pause.game_time(core.world, Time.get_unix_time_from_system(), core.world.clock_offset)
				- core.world.last) / 3600.0
		if gap_hours > 0.05:
			print("[Sunucu] Kapalıyken geçen süre işleniyor: %.1f saat (×%d hızda ≈ %.0f oyun günü; biraz sürebilir)…" % [
					gap_hours, core.world.speed, gap_hours * core.world.speed / 24.0])
			var started := Time.get_ticks_msec()
			core.catch_up(Time.get_unix_time_from_system())
			print("[Sunucu] İşlendi (%.1f sn)." % ((Time.get_ticks_msec() - started) / 1000.0))
			_save()
	var err := _tcp.listen(port)
	if err != OK:
		printerr("[Sunucu] %d portu dinlenemedi: %s" % [port, error_string(err)])
		get_tree().quit(1)
		return
	print("[Sunucu] Hazır: ws://<adres>:%d  ·  dünya %s  ·  veri %s" % [port,
			"%d oyuncu, hız ×%d, %d×%d, %s" % [world.players.size(), world.speed, world.map_size, world.map_size,
					db.teams.mode(world.team_mode)["name"]]
					if world != null else "henüz yok (ilk oyuncu kurar: hız ×%d, %d×%d, %s)" % [settings["speed"],
					settings["map_size"], settings["map_size"], db.teams.mode(settings["team_mode"])["name"]],
			ProjectSettings.globalize_path(data_dir)])


func _process(delta: float) -> void:
	if core == null:
		return
	var now := Time.get_unix_time_from_system()
	while _tcp.is_connection_available():
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = BUFFER_BYTES
		ws.outbound_buffer_size = BUFFER_BYTES
		ws.accept_stream(_tcp.take_connection())
		_peers[_next_conn] = ws
		_next_conn += 1
	for conn: int in _peers.keys():
		var ws: WebSocketPeer = _peers[conn]
		ws.poll()
		match ws.get_ready_state():
			WebSocketPeer.STATE_OPEN:
				while ws.get_available_packet_count() > 0:
					_send(core.handle_message(conn, ws.get_packet().get_string_from_utf8(), now))
			WebSocketPeer.STATE_CLOSED:
				_send(core.on_disconnect(conn))
				_peers.erase(conn)
	for conn: int in _closing.keys():
		if Time.get_ticks_msec() >= int(_closing[conn]):
			if _peers.has(conn):
				(_peers[conn] as WebSocketPeer).close()
			_closing.erase(conn)
	# Yeni hesap (ve ilk kayıtta yeni dünya) hemen diske: pencere hemen kapatılırsa kaybolmasın. Durdurma da.
	if core.pause_changed:
		core.pause_changed = false
		_save_acc = 0.0
		_save()
	if core.accounts_changed:
		_save_acc = 0.0
		_save()
	_tick_acc += delta
	if _tick_acc >= TICK_SEC:
		_tick_acc = 0.0
		_send(core.tick(now))
	_save_acc += delta
	if _save_acc >= AUTOSAVE_SEC:
		_save_acc = 0.0
		_save()
	_backup_acc += delta
	if _backup_acc >= BACKUP_SEC and core.world != null:
		_backup_acc = 0.0
		ServerStorage.backup_world(core.world, data_dir, BACKUP_KEEP)


func _send(out: Array[Dictionary]) -> void:
	for item in out:
		var ws: WebSocketPeer = _peers.get(int(item["conn"]), null)
		if ws == null:
			continue
		if item.get("close", false):
			# Hemen kapatınca az önce yollanan hata mesajı istemciye ulaşmıyordu: kısa bir süre sonra kapatılır.
			_closing[int(item["conn"])] = Time.get_ticks_msec() + CLOSE_DELAY_MS
		elif ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			ws.send_text(JSON.stringify(item["msg"]))


func _save() -> void:
	if core.world != null:
		ServerStorage.save_world(core.world, _path("world.json"))
	if core.accounts_changed:
		core.accounts_changed = false
		core.accounts.save_file(_path("accounts.json"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and core != null:
		_save()
		print("[Sunucu] Kapanışta kaydedildi.")


## Oyuncu listesi: kimlik, hesap adı, köy sayısı, toplam nüfus, başkent, başlangıç koruması.
static func _print_players(db: GameDb, world: GameStateData, accounts: ServerAccounts, now: float) -> void:
	if world == null:
		print("[Sunucu] Henüz dünya yok.")
		return
	var account_of := {}
	for key: String in accounts.users:
		account_of[int(accounts.users[key]["player_id"])] = str(accounts.users[key]["name"])
	print("[Sunucu] %d oyuncu (hız ×%d, turun %d. günü):" % [world.players.size(), world.speed,
			floori(world.round_elapsed_days) + 1])
	for p in world.players:
		var population := 0
		var capital := ""
		for v in p.villages:
			population += Economy.village_population(db, v)
			if v.capital:
				capital = "%s (%d|%d)" % [v.name, v.x, v.y]
		print("  #%d %s · %d köy · nüfus %d · başkent %s%s" % [p.id, account_of.get(p.id, "(hesapsız)"),
				p.villages.size(), population, capital,
				" · korumada %d sa" % ceili((p.protected_until - now) / 3600.0) if p.protected_until > now else ""])


func _path(file_name: String) -> String:
	return "%s/%s" % [data_dir, file_name]


## "--ad değer" çiftleri (değersiz bayraklar "1").
static func _parse_args(args: PackedStringArray) -> Dictionary:
	var result := {}
	var i := 0
	while i < args.size():
		var key := args[i]
		if key.begins_with("--"):
			var value := "1"
			if i + 1 < args.size() and not args[i + 1].begins_with("--"):
				value = args[i + 1]
				i += 1
			result[key.substr(2)] = value
		i += 1
	return result
