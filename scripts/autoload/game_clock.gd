extends Node
## Zamanın tek kaynağı ve simülasyon adımı. Kare hızından bağımsız olarak sabit aralıklarla
## GameState'i Unix zaman damgasıyla ilerletir.

var _timer: Timer


## Çevrimiçi kipte sunucu saatiyle fark (sunucu − yerel; girişte ölçülür). Tek oyunculuda 0.
var offset: float = 0.0


## Şu anki Unix zaman damgası (saniye). Oyunda zaman her zaman buradan okunur. Oyun durdurulmuşsa durduğu an
## (bkz. Pause; çevrimiçide görüntüdeki durma anı).
func now() -> float:
	var s: GameStateData = GameState.data
	if s != null and s.paused_at > 0.0:
		return s.paused_at
	return Time.get_unix_time_from_system() + offset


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
