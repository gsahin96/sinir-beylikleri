class_name Simulation
extends RefCounted
## Durumu verilen ana kadar ilerletir. Hem canlı oyunda (saniyede birkaç kez) hem de
## çevrimdışı ilerlemede (saatler) aynı fonksiyon kullanılır.
##
## Olay adımlıdır: araya bir inşaatın bitişi düşerse kaynaklar önce o ana kadar eski
## üretimle hesaplanır, iş tamamlanır, sonra yeni üretim ve kapasiteyle devam edilir.

const EVENT_CONSTRUCTION_FINISHED := "construction_finished"


## Durumu `now` anına ilerletir. Olan olayları sırayla döndürür:
##   {"type": EVENT_CONSTRUCTION_FINISHED, "time": float, "job": ConstructionJob}
static func advance(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if now <= s.last:
		return events
	while true:
		var job := Construction.next_due_job(s, now)
		if job == null:
			break
		var event_time := maxf(job.end_time, s.last)
		Economy.accumulate(db, s, event_time - s.last)
		s.last = event_time
		Construction.complete(s, job)
		events.append({"type": EVENT_CONSTRUCTION_FINISHED, "time": event_time, "job": job})
	Economy.accumulate(db, s, now - s.last)
	s.last = now
	return events
