class_name NetClient
extends Node
## Sunucu bağlantısı (WebSocket, JSON metin mesajları; protokol ServerCore'da). GameState çevrimiçi kipte kullanır.

signal connected
signal message_received(msg: Dictionary)
signal closed(code: int, reason: String)

const BUFFER_BYTES := 1 << 24

var _ws: WebSocketPeer = null
var _last_state := WebSocketPeer.STATE_CLOSED


func open(url: String) -> Error:
	close()
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = BUFFER_BYTES
	_ws.outbound_buffer_size = BUFFER_BYTES
	_last_state = WebSocketPeer.STATE_CONNECTING
	return _ws.connect_to_url(url)


func send(msg: Dictionary) -> void:
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(msg))


func close() -> void:
	if _ws != null:
		_ws.close()
		_ws = null
	_last_state = WebSocketPeer.STATE_CLOSED


func is_open() -> bool:
	return _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN


func _process(_delta: float) -> void:
	if _ws == null:
		return
	_ws.poll()
	var state := _ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if _last_state != WebSocketPeer.STATE_OPEN:
			connected.emit()
		while _ws != null and _ws.get_available_packet_count() > 0:
			var json := JSON.new()
			if json.parse(_ws.get_packet().get_string_from_utf8()) == OK and json.data is Dictionary:
				message_received.emit(json.data)
	elif state == WebSocketPeer.STATE_CLOSED and _last_state != WebSocketPeer.STATE_CLOSED:
		var code := _ws.get_close_code()
		var reason := _ws.get_close_reason()
		_ws = null
		_last_state = WebSocketPeer.STATE_CLOSED
		closed.emit(code, reason)
		return
	_last_state = state
