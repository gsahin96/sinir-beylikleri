extends Node
## Zamanın tek kaynağı ve simülasyon adımı. Kare hızından bağımsız olarak sabit aralıklarla
## GameState'i Unix zaman damgasıyla ilerletir.

var _timer: Timer


## Çevrimiçi kipte sunucu saatiyle fark (sunucu − yerel; girişte ölçülür). Tek oyunculuda 0.
var offset: float = 0.0
## Anasayfadayken (tek oyunculu) oyunun saati durur (Görkem'in isteği, 2026-12-15): donduğu an; 0 = akıyor.
## Anasayfadan "Devam et" ile dönülünce saat bu andan sürer. Yeni durum yüklenince çözülür.
var _frozen_at: float = 0.0


func _ready() -> void:
	EventBus.state_loaded.connect(func() -> void: _frozen_at = 0.0)


## Şu anki Unix zaman damgası (saniye). Oyunda zaman her zaman buradan okunur. Oyun durdurulmuşsa durduğu an
## (bkz. Pause; çevrimiçide görüntüdeki durma anı).
func now() -> float:
	var s: GameStateData = GameState.data
	if s != null and s.paused_at > 0.0:
		return s.paused_at
	if _frozen_at > 0.0:
		return _frozen_at
	return Time.get_unix_time_from_system() + offset


## Oyunun saatini dondurur (anasayfaya dönüş; çevrimiçide sunucunun saati sürer, dondurulmaz).
func freeze() -> void:
	if _frozen_at <= 0.0 and GameState.is_running() and not GameState.online:
		_frozen_at = now()


## Donmuş saati çözer: oyun donduğu andan sürer.
func unfreeze() -> void:
	if _frozen_at > 0.0:
		offset = _frozen_at - Time.get_unix_time_from_system()
		_frozen_at = 0.0


## Donmayı yok sayar (başka bir oyun yüklenirken: donmuş an önceki oyunun saatidir).
func clear_freeze() -> void:
	_frozen_at = 0.0


func is_frozen() -> bool:
	return _frozen_at > 0.0


## Kayda yazılacak saat kayması: donukken, kaydedilen oyun donduğu andan sürsün.
func saved_offset() -> float:
	return _frozen_at - Time.get_unix_time_from_system() if _frozen_at > 0.0 else offset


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
