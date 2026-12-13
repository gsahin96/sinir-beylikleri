class_name LoginCheck
extends Node
## Katılma formunun bağlanmadan önceki denetimi (Görkem'in isteği, 2026-12-13: "ad ve şifre doğruysa Bağlan çıksın,
## değilse ad mı şifre mi yanlış söylesin"). Yazı bitince (kısa bir gecikmeyle) sunucuya kısa bir bağlantıyla
## {"t": "check"} sorar (ServerCore.check) ve sonucu `checked` ile bildirir. Sonuçlar ServerCore'un check sonuçları,
## ayrıca UNREACHABLE (sunucuya ulaşılamadı) ve OLD_SERVER (sunucu bu soruyu bilmiyor: eski sürüm).

signal checked(result: String, lobby: bool)

const DELAY_SEC := 0.6
const TIMEOUT_SEC := 6.0
const UNREACHABLE := "unreachable"
const OLD_SERVER := "old_server"

var _net: NetClient = null
var _timer := Timer.new()
var _request: Dictionary = {}
var _serial := 0
var _waiting := false


func _ready() -> void:
	_timer.one_shot = true
	_timer.timeout.connect(_send)
	add_child(_timer)


## Denetimi `delay` saniye sonra başlatır (öncekini iptal eder). `url` tamamlanmış adres.
func request(url: String, player_name: String, password: String, delay: float = DELAY_SEC) -> void:
	cancel()
	_request = {"url": url, "name": player_name, "password": password}
	if delay <= 0.0:
		_send()
	else:
		_timer.start(delay)


## Bekleyen veya süren denetimi bırakır (sonucu gelmez).
func cancel() -> void:
	_serial += 1
	_timer.stop()
	_waiting = false
	if _net != null:
		_net.close()


func is_busy() -> bool:
	return _waiting or not _timer.is_stopped()


func _send() -> void:
	if _net == null:
		_net = NetClient.new()
		add_child(_net)
		_net.connected.connect(func() -> void:
			_net.send({"t": "check", "protocol": ServerCore.PROTOCOL, "data": GameState.db.fingerprint,
					"save_version": SaveCodec.CURRENT_VERSION, "name": _request.get("name", ""),
					"password": _request.get("password", "")}))
		_net.message_received.connect(_on_message)
		_net.closed.connect(func(_code: int, _reason: String) -> void:
			if _waiting:
				_finish(UNREACHABLE, false))
	_serial += 1
	var serial := _serial
	_waiting = true
	if _net.open(str(_request.get("url", ""))) != OK:
		_finish(UNREACHABLE, false)
		return
	get_tree().create_timer(TIMEOUT_SEC).timeout.connect(func() -> void:
		if serial == _serial and _waiting:
			_finish(UNREACHABLE, false))


func _on_message(msg: Dictionary) -> void:
	if not _waiting:
		return
	match str(msg.get("t", "")):
		"check":
			_finish(str(msg.get("result", "")), bool(msg.get("lobby", false)))
		"error":
			# Eski sunucu "check"i bilmez ("bad_message"); sürüm hataları olduğu gibi.
			var code := str(msg.get("code", ""))
			_finish(OLD_SERVER if code == ServerCore.FAIL_BAD_MESSAGE else code, false)


func _finish(result: String, lobby: bool) -> void:
	_waiting = false
	if _net != null:
		_net.close()
	checked.emit(result, lobby)
