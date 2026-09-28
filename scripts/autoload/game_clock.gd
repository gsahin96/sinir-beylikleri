extends Node
## Zamanın tek kaynağı ve simülasyon adımı. Kare hızından bağımsız olarak sabit aralıklarla
## GameState'i Unix zaman damgasıyla ilerletir.

var _timer: Timer


## Şu anki Unix zaman damgası (saniye). Oyunda zaman her zaman buradan okunur.
func now() -> float:
	return Time.get_unix_time_from_system()


## Düzenli simülasyon adımlarını başlatır.
func start(interval_sec: float) -> void:
	if _timer == null:
		_timer = Timer.new()
		_timer.name = "TickTimer"
		_timer.timeout.connect(_on_tick)
		add_child(_timer)
	_timer.wait_time = interval_sec
	_timer.start()


func stop() -> void:
	if _timer != null:
		_timer.stop()


func _on_tick() -> void:
	GameState.advance(now())
