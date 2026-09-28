class_name Simulation
extends RefCounted
## Durumu verilen ana kadar ilerletir. Hem canlı oyunda (saniyede birkaç kez) hem de
## çevrimdışı ilerlemede (saatler) aynı fonksiyon kullanılır.
##
## Olay adımlıdır: araya bir inşaat bitişi, birlik teslimi veya sefer varışı düşerse kaynaklar önce
## o ana kadar eski üretim/tüketimle hesaplanır, olay uygulanır, sonra yeni değerlerle devam edilir.

const EVENT_CONSTRUCTION_FINISHED := "construction_finished"
const EVENT_UNIT_TRAINED := "unit_trained"
const EVENT_TRAINING_FINISHED := "training_finished"
const EVENT_EXPEDITION := "expedition"


## Durumu `now` anına ilerletir. Olan olayları zaman sırasıyla döndürür:
##   {"type": EVENT_CONSTRUCTION_FINISHED, "time": float, "job": ConstructionJob}
##   {"type": EVENT_UNIT_TRAINED, "time": float, "unit_id": String}
##   {"type": EVENT_TRAINING_FINISHED, "time": float, "batch": TrainingBatch}
##   {"type": EVENT_EXPEDITION, "time": float, "result": Dictionary}  (bkz. Expeditions.arrive)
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
		var arrival_time := Expeditions.next_arrival_time(s)
		if arrival_time > now:
			arrival_time = INF
		var first := minf(job_time, minf(delivery_time, arrival_time))
		if first == INF:
			break
		var event_time := maxf(first, s.last)
		Economy.accumulate(db, s, event_time - s.last)
		s.last = event_time
		if job_time == first:
			Construction.complete(s, job)
			events.append({"type": EVENT_CONSTRUCTION_FINISHED, "time": event_time, "job": job})
		elif arrival_time == first:
			for result in Expeditions.arrive(db, s, Expeditions.next_arrival(s)):
				events.append({"type": EVENT_EXPEDITION, "time": event_time, "result": result})
		else:
			var unit_id: String = s.training_queue[0].unit_id
			var finished := Training.deliver_next(s)
			events.append({"type": EVENT_UNIT_TRAINED, "time": event_time, "unit_id": unit_id})
			if finished != null:
				events.append({"type": EVENT_TRAINING_FINISHED, "time": event_time, "batch": finished})
	Economy.accumulate(db, s, now - s.last)
	s.last = now
	return events
