class_name Simulation
extends RefCounted
## Durumu verilen ana kadar ilerletir. Hem canlı oyunda (saniyede birkaç kez) hem de
## çevrimdışı ilerlemede (saatler) aynı fonksiyon kullanılır.
##
## Olay adımlıdır: araya bir inşaat bitişi veya birlik teslimi düşerse kaynaklar önce o ana
## kadar eski üretim/tüketimle hesaplanır, olay uygulanır, sonra yeni değerlerle devam edilir.

const EVENT_CONSTRUCTION_FINISHED := "construction_finished"
const EVENT_UNIT_TRAINED := "unit_trained"
const EVENT_TRAINING_FINISHED := "training_finished"


## Durumu `now` anına ilerletir. Olan olayları zaman sırasıyla döndürür:
##   {"type": EVENT_CONSTRUCTION_FINISHED, "time": float, "job": ConstructionJob}
##   {"type": EVENT_UNIT_TRAINED, "time": float, "unit_id": String}
##   {"type": EVENT_TRAINING_FINISHED, "time": float, "batch": TrainingBatch}
static func advance(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if now <= s.last:
		return events
	while true:
		var job := Construction.next_due_job(s, now)
		var job_time := job.end_time if job != null else INF
		var delivery_time := Training.next_delivery_time(s)
		if delivery_time > now:
			delivery_time = INF
		if job_time == INF and delivery_time == INF:
			break
		var event_time := maxf(minf(job_time, delivery_time), s.last)
		Economy.accumulate(db, s, event_time - s.last)
		s.last = event_time
		if job_time <= delivery_time:
			Construction.complete(s, job)
			events.append({"type": EVENT_CONSTRUCTION_FINISHED, "time": event_time, "job": job})
		else:
			var unit_id: String = s.training_queue[0].unit_id
			var finished := Training.deliver_next(s)
			events.append({"type": EVENT_UNIT_TRAINED, "time": event_time, "unit_id": unit_id})
			if finished != null:
				events.append({"type": EVENT_TRAINING_FINISHED, "time": event_time, "batch": finished})
	Economy.accumulate(db, s, now - s.last)
	s.last = now
	return events
