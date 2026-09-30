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
const EVENT_RAID := "raid"
const EVENT_DESERTION := "desertion"
const EVENT_RESEARCH_FINISHED := "research_finished"
const EVENT_GOVERNOR := "governor"
const EVENT_HERO_REVIVED := "hero_revived"
const EVENT_ADVENTURE := "adventure"
const EVENT_RIVAL := "rival"
const EVENT_RIVAL_ATTACK := "rival_attack"
const EVENT_VASSAL := "vassal"


## Durumu `now` anına ilerletir. Olan olayları zaman sırasıyla döndürür:
##   {"type": EVENT_CONSTRUCTION_FINISHED, "time": float, "job": ConstructionJob}
##   {"type": EVENT_UNIT_TRAINED, "time": float, "unit_id": String}
##   {"type": EVENT_TRAINING_FINISHED, "time": float, "batch": TrainingBatch}
##   {"type": EVENT_EXPEDITION, "time": float, "result": Dictionary}  (bkz. Expeditions.arrive)
##   {"type": EVENT_RAID, "time": float, "report": Dictionary}         eşkıya baskını sonuçlandı
##   {"type": EVENT_DESERTION, "time": float, "unit_id": String}        açlıktan bir birlik köyü terk etti
##   {"type": EVENT_RESEARCH_FINISHED, "time": float, "job": ResearchJob} donanım araştırması bitti
##   {"type": EVENT_GOVERNOR, "time": float, "result": Dictionary}     vali bir işi başlattı/düşürdü (bkz. Governor.act)
##   {"type": EVENT_HERO_REVIVED, "time": float}                       kahraman dirildi
##   {"type": EVENT_ADVENTURE, "time": float, "result": Dictionary}     macera çıktı/kayboldu (bkz. Adventures.tick)
##   {"type": EVENT_RIVAL, "time": float, "site": MapSite, "level": int} rakip beylik seviye atladı
##   {"type": EVENT_RIVAL_ATTACK, "time": float, "result": Dictionary} rakip ordusu yola çıktı/vardı (bkz. Rivals.attack_tick)
##   {"type": EVENT_VASSAL, "time": float, "result": Dictionary}  tabi beylik huzursuz / isyan etti / sadık kaldı (bkz. Rivals.vassal_tick)
static func advance(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if now <= s.last:
		return events
	while true:
		var job := Construction.next_due_job(s, now)
		var job_time := job.end_time if job != null else INF
		var delivery_time := Training.next_delivery_time(db, s)
		if delivery_time > now:
			delivery_time = INF
		var arrival_time := Expeditions.next_arrival_time(s)
		if arrival_time > now:
			arrival_time = INF
		var raid_time := s.raid_next if s.raid_enabled and s.raid_next <= now else INF
		var research_time := Research.next_time(s)
		if research_time > now:
			research_time = INF
		var governor_time := Governor.next_action_time(db, s)
		if governor_time > now:
			governor_time = INF
		var revive_time := Hero.revive_due_time(s)
		if revive_time > now:
			revive_time = INF
		var adventure_time := Adventures.next_event_time(s)
		if adventure_time > now:
			adventure_time = INF
		var rival_time := Rivals.next_event_time(db, s)
		if rival_time > now:
			rival_time = INF
		var rival_attack_time := Rivals.next_attack_event_time(s)
		if rival_attack_time > now:
			rival_attack_time = INF
		var vassal_time := Rivals.next_vassal_event_time(db, s)
		if vassal_time > now:
			vassal_time = INF
		var first := minf(minf(minf(job_time, delivery_time), minf(arrival_time, raid_time)),
				minf(minf(minf(research_time, governor_time), minf(revive_time, adventure_time)),
				minf(minf(rival_time, rival_attack_time), vassal_time)))
		if first == INF:
			break
		var event_time := maxf(first, s.last)
		_accumulate(db, s, event_time, events)
		if raid_time == first:
			events.append({"type": EVENT_RAID, "time": event_time, "report": Raids.resolve(db, s, event_time, now)})
		elif job_time == first:
			Construction.complete(s, job)
			events.append({"type": EVENT_CONSTRUCTION_FINISHED, "time": event_time, "job": job})
		elif research_time == first:
			events.append({"type": EVENT_RESEARCH_FINISHED, "time": event_time, "job": Research.complete(s)})
		elif adventure_time == first:
			for result in Adventures.tick(db, s, event_time):
				events.append({"type": EVENT_ADVENTURE, "time": event_time, "result": result})
		elif rival_time == first:
			for result in Rivals.tick(db, s, event_time):
				events.append({"type": EVENT_RIVAL, "time": event_time, "site": result["site"], "level": result["level"]})
		elif vassal_time == first:
			for result in Rivals.vassal_tick(db, s, event_time):
				events.append({"type": EVENT_VASSAL, "time": event_time, "result": result})
		elif rival_attack_time == first:
			for result in Rivals.attack_tick(db, s, event_time, now):
				events.append({"type": EVENT_RIVAL_ATTACK, "time": event_time, "result": result})
		elif revive_time == first:
			Hero.complete_revive(db, s)
			events.append({"type": EVENT_HERO_REVIVED, "time": event_time})
		elif governor_time == first:
			for result in Governor.act(db, s, event_time):
				events.append({"type": EVENT_GOVERNOR, "time": event_time, "result": result})
		elif arrival_time == first:
			for result in Expeditions.arrive(db, s, Expeditions.next_arrival(s)):
				events.append({"type": EVENT_EXPEDITION, "time": event_time, "result": result})
		else:
			var unit_id: String = Training.next_batch(db, s).unit_id
			var finished := Training.deliver_next(db, s)
			events.append({"type": EVENT_UNIT_TRAINED, "time": event_time, "unit_id": unit_id})
			if finished != null:
				events.append({"type": EVENT_TRAINING_FINISHED, "time": event_time, "batch": finished})
	_accumulate(db, s, now, events)
	Raids.postpone_if_disabled(db, s, now)
	return events


## Kaynakları `t` anına biriktirir; açlıktan köyü terk eden birlikleri olay olarak ekler.
static func _accumulate(db: GameDb, s: GameStateData, t: float, events: Array[Dictionary]) -> void:
	for unit_id in Economy.accumulate(db, s, t - s.last):
		events.append({"type": EVENT_DESERTION, "time": t, "unit_id": unit_id})
	Hero.regenerate(db, s, t - s.last)
	s.last = t
