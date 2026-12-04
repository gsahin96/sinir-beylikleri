class_name Simulation
extends RefCounted
## Durumu verilen ana kadar ilerletir. Hem canlı oyunda (saniyede birkaç kez) hem de
## çevrimdışı ilerlemede (saatler) aynı fonksiyon kullanılır.
##
## Olay adımlıdır: araya bir inşaat bitişi, birlik teslimi veya sefer varışı düşerse kaynaklar önce
## o ana kadar eski üretim/tüketimle hesaplanır, olay uygulanır, sonra yeni değerlerle devam edilir.
## Birden çok köy: köy olayları (inşaat, eğitim, vali, açlık) her köy için o köyün bağlamında; küresel olaylar
## (seferler, baskınlar, araştırma, kahraman, maceralar, rakipler) başkent bağlamında (adım 2'de hedef köye
## göre). Biriktirme her köy için ayrı. Çağıranın bağlam köyü sonunda geri konur. Köy olaylarında "village"
## (köy kimliği) alanı bulunur.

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
const EVENT_ROUND_END := "round_end"
const EVENT_TITLE := "title"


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
##   {"type": EVENT_ROUND_END, "time": float, "standings": Array[Dictionary]} tur bitti (bkz. Victory.finish)
##   {"type": EVENT_TITLE, "time": float, "rank": int}  oyuncu yeni unvan aldı (her olaydan sonra denetlenir)
static func advance(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if now <= s.last:
		return events
	var context := s.village
	while true:
		# Köy olayları: her türün tüm köylerdeki en erkeni (eşitlikte köy sırası).
		var job: ConstructionJob = null
		var job_time := INF
		var job_village: VillageState = null
		var delivery_time := INF
		var delivery_village: VillageState = null
		var governor_time := INF
		var governor_village: VillageState = null
		for v in s.villages:
			s.village = v
			var due := Construction.next_due_job(s, now)
			if due != null and due.end_time < job_time:
				job = due
				job_time = due.end_time
				job_village = v
			var delivery := Training.next_delivery_time(db, s)
			if delivery <= now and delivery < delivery_time:
				delivery_time = delivery
				delivery_village = v
			var action := Governor.next_action_time(db, s)
			if action <= now and action < governor_time:
				governor_time = action
				governor_village = v
		s.village = s.capital()
		var arrival_time := Expeditions.next_arrival_time(s)
		if arrival_time > now:
			arrival_time = INF
		var raid_time := s.raid_next if s.raid_enabled and s.raid_next <= now else INF
		var research_time := Research.next_time(s)
		if research_time > now:
			research_time = INF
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
		var round_time := Victory.end_time(db, s)
		if round_time > now:
			round_time = INF
		var first := minf(minf(minf(job_time, delivery_time), minf(arrival_time, raid_time)),
				minf(minf(minf(research_time, governor_time), minf(revive_time, adventure_time)),
				minf(minf(rival_time, rival_attack_time), minf(vassal_time, round_time))))
		if first == INF:
			break
		var event_time := maxf(first, s.last)
		_accumulate(db, s, event_time, events)
		if round_time == first:
			events.append({"type": EVENT_ROUND_END, "time": event_time, "standings": Victory.finish(db, s)})
		elif raid_time == first:
			events.append({"type": EVENT_RAID, "time": event_time, "report": Raids.resolve(db, s, event_time, now)})
		elif job_time == first:
			s.village = job_village
			Construction.complete(s, job)
			events.append({"type": EVENT_CONSTRUCTION_FINISHED, "time": event_time, "job": job, "village": job_village.id})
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
			s.village = governor_village
			for result in Governor.act(db, s, event_time):
				events.append({"type": EVENT_GOVERNOR, "time": event_time, "result": result, "village": governor_village.id})
		elif arrival_time == first:
			for result in Expeditions.arrive(db, s, Expeditions.next_arrival(s)):
				events.append({"type": EVENT_EXPEDITION, "time": event_time, "result": result})
		else:
			s.village = delivery_village
			var unit_id: String = Training.next_batch(db, s).unit_id
			var finished := Training.deliver_next(db, s)
			events.append({"type": EVENT_UNIT_TRAINED, "time": event_time, "unit_id": unit_id, "village": delivery_village.id})
			if finished != null:
				events.append({"type": EVENT_TRAINING_FINISHED, "time": event_time, "batch": finished,
						"village": delivery_village.id})
		var promoted := Titles.update(db, s)
		if promoted >= 0:
			events.append({"type": EVENT_TITLE, "time": event_time, "rank": promoted})
	_accumulate(db, s, now, events)
	Raids.postpone_if_disabled(db, s, now)
	s.village = context if context != null and s.villages.has(context) else s.capital()
	return events


## Her köyün kaynaklarını `t` anına biriktirir; açlıktan köyü terk eden birlikleri olay olarak ekler.
static func _accumulate(db: GameDb, s: GameStateData, t: float, events: Array[Dictionary]) -> void:
	var context := s.village
	for v in s.villages:
		s.village = v
		for unit_id in Economy.accumulate(db, s, t - s.last):
			events.append({"type": EVENT_DESERTION, "time": t, "unit_id": unit_id, "village": v.id})
	s.village = context
	Hero.regenerate(db, s, t - s.last)
	Victory.accumulate(db, s, t - s.last)
	s.last = t
