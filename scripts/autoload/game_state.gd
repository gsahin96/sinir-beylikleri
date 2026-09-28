extends Node
## Tek oyun durumu nesnesi ve komutlar.
## Arayüz durumu yalnızca okur (`GameState.data`); değişiklikleri buradaki `request_*`
## komutlarıyla ister. Kuralların kendisi `scripts/core/` altındaki saf sınıflardadır;
## bu düğüm onları çağırır ve sonuçları EventBus sinyallerine çevirir.

## Çevrimdışı dönüşte "sen yokken" özeti için en az bu kadar süre geçmiş olmalı (saniye).
const AWAY_SUMMARY_MIN_SEC := 60.0

var data: GameStateData = null

var db: GameDb:
	get:
		return GameData.db


func is_running() -> bool:
	return data != null


## Oyunu başlatır: kayıt varsa onu kullanır ve çevrimdışı geçen süreyi işler, yoksa yeni oyun kurar.
func boot(loaded: GameStateData, now: float) -> void:
	if loaded == null:
		data = GameStateData.create_new(db, now, randi())
		print("[GameState] Yeni oyun: %s (hız ×%d)" % [data.village_name, data.speed])
		EventBus.state_loaded.emit()
		EventBus.notification_posted.emit("Yeni oyun başladı: %s" % data.village_name, "info")
		return

	data = loaded
	var away := now - data.last
	var events := Simulation.advance(db, data, now)
	print("[GameState] Kayıt yüklendi: %s, %s çevrimdışı, %d inşaat tamamlandı" % [
			data.village_name, UiText.duration(maxf(away, 0.0)), events.size()])
	EventBus.state_loaded.emit()
	if away >= AWAY_SUMMARY_MIN_SEC:
		var summary := "Hoş geldin! Sen yokken %s geçti." % UiText.duration(away)
		if not events.is_empty():
			summary += " %d inşaat tamamlandı." % events.size()
		EventBus.notification_posted.emit(summary, "info")


## Yeni oyun kurar (mevcut durumu siler).
func new_game(now: float) -> void:
	boot(null, now)


## Simülasyonu `now` anına ilerletir (GameClock düzenli çağırır).
func advance(now: float) -> void:
	if data == null:
		return
	var events := Simulation.advance(db, data, now)
	for event in events:
		_handle_event(event)
	EventBus.simulation_advanced.emit(now)
	EventBus.resources_changed.emit()


# --- Komutlar ---

func request_upgrade_field(index: int) -> bool:
	return _run_construction_command(GameStateData.SLOT_FIELD,
			func(now: float) -> String: return Construction.start_field_upgrade(db, data, index, now))


func request_upgrade_building(building_id: String) -> bool:
	return _run_construction_command(GameStateData.SLOT_VILLAGE,
			func(now: float) -> String: return Construction.start_building_upgrade(db, data, building_id, now))


func request_cancel_construction(slot: String) -> bool:
	if data == null:
		return false
	advance(GameClock.now())
	if not Construction.cancel(db, data, slot):
		return false
	EventBus.construction_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("İnşaat iptal edildi, kaynaklar iade edildi", "info")
	return true


func request_set_speed(speed: int) -> bool:
	if data == null or speed not in db.balance.speed_options or speed == data.speed:
		return false
	advance(GameClock.now())
	data.speed = speed
	EventBus.game_speed_changed.emit(speed)
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Oyun hızı ×%d" % speed, "info")
	return true


# --- İç işler ---

func _run_construction_command(slot: String, command: Callable) -> bool:
	if data == null:
		return false
	var now := GameClock.now()
	advance(now)
	var result: String = command.call(now)
	if result != Construction.RESULT_OK:
		EventBus.notification_posted.emit(UiText.construction_failure(result, slot), "error")
		return false
	EventBus.construction_changed.emit()
	EventBus.resources_changed.emit()
	return true


func _handle_event(event: Dictionary) -> void:
	match event["type"]:
		Simulation.EVENT_CONSTRUCTION_FINISHED:
			var job: ConstructionJob = event["job"]
			if job.is_field():
				EventBus.field_level_changed.emit(job.field_index, job.to_level)
			else:
				EventBus.building_level_changed.emit(job.building_id, job.to_level)
			EventBus.construction_changed.emit()
			EventBus.notification_posted.emit("%s seviye %d tamamlandı" % [
					UiText.job_target_name(db, job), job.to_level], "success")
