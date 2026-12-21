class_name Simulation
extends RefCounted
## Durumu verilen ana kadar ilerletir. Hem canlı oyunda (saniyede birkaç kez) hem de
## çevrimdışı ilerlemede (saatler) aynı fonksiyon kullanılır.
##
## Olay adımlıdır: araya bir inşaat bitişi, birlik teslimi veya sefer varışı düşerse kaynaklar önce
## o ana kadar eski üretim/tüketimle hesaplanır, olay uygulanır, sonra yeni değerlerle devam edilir.
## Birden çok köy ve oyuncu: köy olayları (inşaat, eğitim, vali, açlık) her oyuncunun her köyünde o oyuncu ve köyün
## bağlamında; oyuncu olayları (seferler, baskınlar, araştırma, kahraman, maceralar) o oyuncunun bağlamında (köy:
## başkent; seferler kendi çıkış köyüne geçer); dünya olayları (rakipler, tabi beylikler, rakip orduları, tur)
## dünyada (gerekirse ilgili oyuncuya geçerler). Biriktirme her köy için ayrı. Çağıranın bağlam oyuncusu ve her
## oyuncunun bağlam köyü sonunda geri konur. Olaylarda "player" (oyuncu kimliği; dünya olaylarında ilgili oyuncu
## varsa) ve köy olaylarında "village" (köy kimliği) bulunur.

const EVENT_CONSTRUCTION_FINISHED := "construction_finished"
const EVENT_UNIT_TRAINED := "unit_trained"
const EVENT_TRAINING_FINISHED := "training_finished"
const EVENT_EXPEDITION := "expedition"
const EVENT_RAID := "raid"
## Eşkıya baskın ordusu yola çıktı veya yolda oyuncu seferiyle savaştı (sonuç Raids.tick).
const EVENT_RAID_MARCH := "raid_march"
const EVENT_DESERTION := "desertion"
## Açlıktan hayvanlar öldü (kışın tahıl bitince; bkz. Livestock.starve).
const EVENT_HERD_STARVED := "herd_starved"
## Tabakhane ya da Aşhane işi bitti (bkz. Workshop.complete).
const EVENT_WORKSHOP := "workshop"
const EVENT_RESEARCH_FINISHED := "research_finished"
const EVENT_GOVERNOR := "governor"
const EVENT_HERO_REVIVED := "hero_revived"
const EVENT_ADVENTURE := "adventure"
const EVENT_RIVAL := "rival"
const EVENT_RIVAL_ATTACK := "rival_attack"
const EVENT_ROUND_END := "round_end"
const EVENT_TITLE := "title"
## Kervan denetimi: kaynak bekleyen köylere kervan yollandı (bkz. Caravans.tick).
const EVENT_CARAVAN := "caravan"
## Yapay zekâ oyuncunun kararı (yağma veya destek gönderdi; bkz. Bots.tick).
const EVENT_BOT := "bot"
## Köy emri: sürekli üretim bir sipariş verdi (bkz. AutoTrain.act; "unit_id", "count").
const EVENT_AUTO_TRAIN := "auto_train"
## Vali yağmaya gönderdi (Saldırı odağı; bkz. AutoRaid.act; "site", "move").
const EVENT_AUTO_RAID := "auto_raid"
## Medrese araştırması bitti ("job": TreeJob; bkz. ResearchTree).
const EVENT_TREE_FINISHED := "tree_finished"
const EVENT_BLESSING_FINISHED := "blessing_finished"
const EVENT_RULER := "ruler"
## Ortak saldırı: kamp dağıldı, ordu vardı ve savaştı (bkz. JointAttacks.tick; olayda "result" ve ilgili "player").
const EVENT_JOINT_ATTACK := "joint_attack"
## Çarşı: {"type", "time", "result": Bazaar.tick sonucu, "player": satıcı (0 = herkes: tüccarlar)}.
const EVENT_BAZAAR := "bazaar"
## Turlu savaşta bir tur oynandı (savaş sürüyor): {"type", "time", "result": {"kind": "battle_round", "battle_id"}}.
## Savaşın açılışı ve bitişi EVENT_EXPEDITION sonuçlarıdır (battle_started, report, defended …).
const EVENT_BATTLE := "battle"


## Durumu `now` anına ilerletir. Olan olayları zaman sırasıyla döndürür:
##   {"type": EVENT_CONSTRUCTION_FINISHED, "time": float, "job": ConstructionJob}
##   {"type": EVENT_UNIT_TRAINED, "time": float, "unit_id": String}
##   {"type": EVENT_TRAINING_FINISHED, "time": float, "batch": TrainingBatch}
##   {"type": EVENT_EXPEDITION, "time": float, "result": Dictionary}  (bkz. Expeditions.arrive)
##   {"type": EVENT_RAID, "time": float, "report": Dictionary}         eşkıya baskını sonuçlandı
##   {"type": EVENT_RAID_MARCH, "time": float, "result": Dictionary}   baskın ordusu yola çıktı / yolda savaştı
##   {"type": EVENT_DESERTION, "time": float, "unit_id": String}        açlıktan bir birlik köyü terk etti
##   {"type": EVENT_HERD_STARVED, "time": float, "animals": {hayvan: adet}, "village": int, "player": int}
##   {"type": EVENT_WORKSHOP, "time": float, "results": [{kind, target, delivered}], "village": int, "player": int}
##   {"type": EVENT_RESEARCH_FINISHED, "time": float, "job": ResearchJob} donanım araştırması bitti
##   {"type": EVENT_TREE_FINISHED, "time": float, "job": TreeJob}        Medrese araştırması bitti
##   {"type": EVENT_BLESSING_FINISHED, "time": float, "job": BlessingJob, "village": int}   ibadethane güçlendirmesi
##   {"type": EVENT_RULER, "time": float, "job": RulerJob}   Yeni hükümdar (Saray; sahip olunanlara katılır)
##   {"type": EVENT_GOVERNOR, "time": float, "result": Dictionary}     vali bir işi başlattı/düşürdü (bkz. Governor.act)
##   {"type": EVENT_HERO_REVIVED, "time": float}                       kahraman dirildi
##   {"type": EVENT_ADVENTURE, "time": float, "result": Dictionary}     macera çıktı/kayboldu/sıradan gönderildi (bkz. Adventures.tick)
##   {"type": EVENT_RIVAL, "time": float, "site": MapSite, "level": int} rakip beylik seviye atladı
##   {"type": EVENT_RIVAL_ATTACK, "time": float, "result": Dictionary} rakip ordusu yola çıktı/vardı (bkz. Rivals.attack_tick)
##   {"type": EVENT_ROUND_END, "time": float, "standings": Array[Dictionary]} tur bitti (bkz. Victory.finish)
##   {"type": EVENT_TITLE, "time": float, "rank": int}  oyuncu yeni unvan aldı (her olaydan sonra denetlenir)
## Bir advance çağrısında en çok bu kadar olay işlenir: ilerlemesiz bir döngü (aynı ana yeniden kurulan olay) sunucuyu
## dondurmasın, hata yazılıp çıkılır; sonraki çağrı kaldığı yerden sürer (2026-12-22, QA denemesinde 25. günde takılma).
const MAX_EVENTS_PER_ADVANCE := 200000


static func advance(db: GameDb, s: GameStateData, now: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if now <= s.last:
		return events
	if Victory.is_finished(s):
		s.last = now   # biten oyun durur: üretim, inşaat, seferler, rakipler işlemez (yalnızca saat)
		return events
	var context_player := s.player
	var contexts := _village_contexts(s)
	# Valinin "sıradaki an"ı bu çağrı boyunca köy başına saklanır; bir olaydan sonra yalnızca o olayın oyuncusunun
	# köylerinde (başka oyuncuyu da etkileyebilen olaylarda hepsinde) yeniden hesaplanır. Tek oyunculuda her olay
	# oyuncunun olduğu için davranış aynıdır; çok oyunculuda bir olay patlamasında (ör. ×200, 6 oyuncu) her olayda tüm
	# köylerin valisi baştan hesaplanıyordu (sunucu tick'inde 200–600 ms takılmalar).
	var governor_cache: Dictionary = {}   # VillageState → float
	# Köy emrinin (AutoTrain) "sıradaki an"ı da aynı biçimde saklanır (her olayda 7 köyde ~1 ms'ydi; 2026-12-13).
	var order_cache: Dictionary = {}   # VillageState → float
	var raid_order_cache: Dictionary = {}   # VillageState → float (AutoRaid)
	# Köyün net üretimi ve kapasiteleri (_accumulate her olayda 7 köyde ~1,9 ms harcıyordu): aynı kurallarla silinir.
	var rates_cache: Dictionary = {}   # VillageState → {"net", "cap"}
	var iterations := 0
	while true:
		iterations += 1
		if iterations > MAX_EVENTS_PER_ADVANCE:
			push_error("Simulation.advance: %d olaydan sonra ilerlemesiz döngü; t=%.1f, hedef %.1f" % [
					MAX_EVENTS_PER_ADVANCE, s.last, now])
			break
		# Köy olayları: her türün tüm oyuncuların tüm köylerindeki en erkeni (eşitlikte oyuncu ve köy sırası).
		var job: ConstructionJob = null
		var job_time := INF
		var job_at: Array = []
		var delivery_time := INF
		var delivery_at: Array = []
		var governor_time := INF
		var governor_at: Array = []
		var order_time := INF
		var order_at: Array = []
		var auto_raid_time := INF
		var auto_raid_at: Array = []
		var blessing_time := INF
		var blessing_at: Array = []
		var workshop_time := INF
		var workshop_at: Array = []
		for p in s.players:
			s.player = p
			for v in p.villages:
				s.village = v
				Economy.begin_memo()   # aşağıdaki "sıradaki an" hesapları saf: net üretim köy başına bir kez
				var due := Construction.next_due_job(s, now)
				if due != null and due.end_time < job_time:
					job = due
					job_time = due.end_time
					job_at = [p, v]
				var delivery := Training.next_delivery_time(db, s)
				if delivery <= now and delivery < delivery_time:
					delivery_time = delivery
					delivery_at = [p, v]
				var action: float
				if governor_cache.has(v):
					action = governor_cache[v]
				else:
					action = Governor.next_action_time(db, s)
					governor_cache[v] = action
				if action <= now and action < governor_time:
					governor_time = action
					governor_at = [p, v]
				var order: float
				if order_cache.has(v):
					order = order_cache[v]
				else:
					order = AutoTrain.next_action_time(db, s)
					# Bekleyen emir (hold) INF döner ama yalnızca bir sonraki olaya kadar: önbelleğe yazılırsa başka
					# köylerin olaylarında yeniden bakılmıyor, emir saatlerce takılıyordu (2026-12-18). Bekleyen köy ucuz.
					if v.auto_train_hold < s.last:
						order_cache[v] = order
				if order <= now and order < order_time:
					order_time = order
					order_at = [p, v]
				var auto_raid: float
				if raid_order_cache.has(v):
					auto_raid = raid_order_cache[v]
				else:
					auto_raid = AutoRaid.next_action_time(db, s)
					if v.auto_raid_hold < s.last:   # bekleyen yağma emri önbelleğe yazılmaz (köy emri gibi)
						raid_order_cache[v] = auto_raid
				if auto_raid <= now and auto_raid < auto_raid_time:
					auto_raid_time = auto_raid
					auto_raid_at = [p, v]
				var blessing := Blessings.next_time(v)
				var workshop := Workshop.next_time(v)
				if workshop <= now and workshop < workshop_time:
					workshop_time = workshop
					workshop_at = [p, v]
				Economy.end_memo()
				if blessing <= now and blessing < blessing_time:
					blessing_time = blessing
					blessing_at = [p, v]
		# Oyuncu olayları (seferler, baskın, araştırma, kahraman, maceralar): tüm oyunculardaki en erkeni.
		var arrival_time := INF
		var arrival_player: PlayerState = null
		var raid_time := INF
		var raid_player: PlayerState = null
		var research_time := INF
		var research_player: PlayerState = null
		var tree_time := INF
		var tree_player: PlayerState = null
		var ruler_time := INF
		var ruler_player: PlayerState = null
		var revive_time := INF
		var revive_player: PlayerState = null
		var adventure_time := INF
		var adventure_player: PlayerState = null
		var caravan_time := INF
		var caravan_player: PlayerState = null
		var bot_time := INF
		var bot_player: PlayerState = null
		for p in s.players:
			s.player = p
			s.village = s.capital()
			var arrival := Expeditions.next_arrival_time(s)
			if arrival <= now and arrival < arrival_time:
				arrival_time = arrival
				arrival_player = p
			var raid := Raids.next_event_time(db, s)
			if raid <= now and raid < raid_time:
				raid_time = raid
				raid_player = p
			var research := Research.next_time(s)
			if research <= now and research < research_time:
				research_time = research
				research_player = p
			var tree := ResearchTree.next_time(s)
			if tree <= now and tree < tree_time:
				tree_time = tree
				tree_player = p
			var ruler := Rulers.next_time(s)
			if ruler <= now and ruler < ruler_time:
				ruler_time = ruler
				ruler_player = p
			var revive := Hero.revive_due_time(s)
			if revive <= now and revive < revive_time:
				revive_time = revive
				revive_player = p
			var adventure := Adventures.next_event_time(db, s)
			if adventure <= now and adventure < adventure_time:
				adventure_time = adventure
				adventure_player = p
			var caravan := maxf(Caravans.next_check_time(db, s), s.last)
			if caravan <= now and caravan < caravan_time:
				caravan_time = caravan
				caravan_player = p
			var bot := maxf(Bots.next_time(s), s.last)
			if bot <= now and bot < bot_time:
				bot_time = bot
				bot_player = p
		# Dünya olayları (rakipler, tabi beylikler, rakip orduları, tur).
		s.player = context_player
		var rival_time := Rivals.next_event_time(db, s)
		if rival_time > now:
			rival_time = INF
		var rival_attack_time := Rivals.next_attack_event_time(s)
		if rival_attack_time > now:
			rival_attack_time = INF
		var round_time := Victory.end_time(db, s)
		if round_time > now:
			round_time = INF
		var joint_time := JointAttacks.next_event_time(s)
		if joint_time > now:
			joint_time = INF
		var bazaar_time := Bazaar.next_event_time(db, s)
		if bazaar_time > now:
			bazaar_time = INF
		var battle_time := Battles.next_time(s)
		if battle_time > now:
			battle_time = INF
		# Mevsim değişimi (Seasons): üretim ve sürü hızları değişir; olay değilken uzun ilerletmede köyler eski mevsimin
		# hızıyla sürüyordu (2026-12-18). Önbellekler silinir (aşağıda "touched" yok: hepsi), başka bir şey olmaz.
		var season_time := INF
		if not s.round_over:
			season_time = s.last + Seasons.days_left(db, s) * Victory.SECONDS_PER_DAY / maxf(s.speed, 0.001)
			if season_time <= s.last or season_time > now:
				season_time = INF   # sınırın tam üstündeyken ilerlemesiz döngü olmasın
		var first := minf(minf(minf(job_time, delivery_time), minf(arrival_time, raid_time)),
				minf(minf(minf(research_time, governor_time), minf(revive_time, adventure_time)),
				minf(minf(rival_time, rival_attack_time), minf(round_time, minf(caravan_time,
				minf(minf(order_time, minf(tree_time, ruler_time)), minf(minf(auto_raid_time, bot_time), blessing_time)))))))
		first = minf(minf(minf(minf(minf(first, joint_time), bazaar_time), battle_time), workshop_time), season_time)
		if first == INF:
			break
		var event_time := maxf(first, s.last)
		var events_before := events.size()
		_accumulate(db, s, event_time, events, rates_cache)
		if events.size() > events_before:
			governor_cache.clear()   # açlıktan terk eden birlik (destekler başka oyuncunun köyünde olabilir)
			order_cache.clear()
			raid_order_cache.clear()
			rates_cache.clear()
		# Olayın yalnızca kendi oyuncusunu etkileyen türleri: o oyuncunun köylerinde vali yeniden hesaplanır.
		var touched: PlayerState = null
		if job_time == first:
			touched = job_at[0]
		elif research_time == first:
			touched = research_player
		elif ruler_time == first:
			touched = ruler_player
		elif blessing_time == first:
			touched = blessing_at[0]
		elif workshop_time == first:
			touched = workshop_at[0]
		elif tree_time == first:
			touched = tree_player
		elif adventure_time == first:
			touched = adventure_player
		elif revive_time == first:
			touched = revive_player
		elif governor_time == first:
			touched = governor_at[0]
		elif order_time == first:
			touched = order_at[0]
		elif auto_raid_time == first:
			touched = auto_raid_at[0]
		elif bot_time == first:
			touched = bot_player
		elif caravan_time == first:
			touched = caravan_player
		elif delivery_time == first:
			touched = delivery_at[0]
		# Yalnızca kendi köyünü etkileyen olaylar (inşaat, teslim, vali, köy emri, güçlendirme; otomatik yağma değil:
		# yoldaki birliklerin tüketimi başkentte sayılır):
		# o köyün önbelleği silinir (her köyün kaynağı ve kuyrukları ayrı; 2026-12-13, uzun boşlukların yetiştirmesi
		# olay başına ~6 ms'ydi). Oyuncu olaylarında o oyuncunun köyleri, diğerlerinde hepsi.
		var touched_village: VillageState = null
		if job_time == first:
			touched_village = job_at[1]
		elif blessing_time == first:
			touched_village = blessing_at[1]
		elif workshop_time == first:
			touched_village = workshop_at[1]
		elif governor_time == first:
			touched_village = governor_at[1]
		elif order_time == first:
			touched_village = order_at[1]
		elif delivery_time == first:
			touched_village = delivery_at[1]
		if adventure_time == first or bazaar_time == first:
			pass   # çarşı yalnızca altını ve çantayı değiştirir; maceranın belirmesi / kaybolması köylerin üretimini, valiyi, köy emrini etkilemez
		elif touched == null or round_time == first or raid_time == first or rival_time == first \
				or rival_attack_time == first or arrival_time == first or joint_time == first \
				or battle_time == first or season_time == first:
			governor_cache.clear()   # baskın, sefer varışı, rakipler, tur: başka oyuncuları da etkileyebilir
			order_cache.clear()
			raid_order_cache.clear()
			rates_cache.clear()
		elif touched_village != null:
			governor_cache.erase(touched_village)
			order_cache.erase(touched_village)
			raid_order_cache.erase(touched_village)
			rates_cache.erase(touched_village)
		else:
			for tv in touched.villages:
				governor_cache.erase(tv)
				order_cache.erase(tv)
				raid_order_cache.erase(tv)
				rates_cache.erase(tv)
		if round_time == first:
			events.append({"type": EVENT_ROUND_END, "time": event_time, "standings": Victory.finish(db, s)})
			Victory.end_hostilities(db, s, event_time)
			break   # oyun bitti: dünya bu anda durur
		elif battle_time == first:
			for result in Battles.tick(db, s, event_time):
				var battle_event := {"type": EVENT_EXPEDITION if result["kind"] != "battle_round" else EVENT_BATTLE,
						"time": event_time, "result": result}
				if result.has("player"):
					battle_event["player"] = int(result["player"])
				events.append(battle_event)
		elif bazaar_time == first:
			for result in Bazaar.tick(db, s, event_time):
				var bazaar_event := {"type": EVENT_BAZAAR, "time": event_time, "result": result}
				if int(result["player"]) != Bazaar.MERCHANT:
					bazaar_event["player"] = int(result["player"])   # satış: yalnızca satıcıya
				events.append(bazaar_event)
		elif joint_time == first:
			for result in JointAttacks.tick(db, s, event_time):
				# Ortak ordu insan oyuncunun köyüne vardıysa turlu savaşın sonuçları (Battles; tur sonucunda oyuncu yok).
				var joint_event := {"type": EVENT_JOINT_ATTACK if not str(result["kind"]).begins_with("battle_round")
						else EVENT_BATTLE, "time": event_time, "result": result}
				if result.has("player"):
					joint_event["player"] = int(result["player"])
				events.append(joint_event)
		elif raid_time == first:
			_use(s, raid_player, null)
			var raid_result := Raids.tick(db, s, event_time, now)
			if raid_result["kind"] == "arrived":
				events.append({"type": EVENT_RAID, "time": event_time, "report": raid_result["report"],
						"player": raid_player.id})
			else:
				events.append({"type": EVENT_RAID_MARCH, "time": event_time, "result": raid_result,
						"player": raid_player.id})
		elif job_time == first:
			_use(s, job_at[0], job_at[1])
			Construction.complete(s, job)
			events.append({"type": EVENT_CONSTRUCTION_FINISHED, "time": event_time, "job": job, "village": job_at[1].id,
					"player": job_at[0].id})
		elif research_time == first:
			_use(s, research_player, null)
			events.append({"type": EVENT_RESEARCH_FINISHED, "time": event_time, "job": Research.complete(s),
					"player": research_player.id})
		elif ruler_time == first:
			_use(s, ruler_player, null)
			events.append({"type": EVENT_RULER, "time": event_time, "job": Rulers.complete(s), "player": ruler_player.id})
		elif workshop_time == first:
			_use(s, workshop_at[0], workshop_at[1])
			events.append({"type": EVENT_WORKSHOP, "time": event_time, "results": Workshop.complete(db, s, event_time),
					"village": workshop_at[1].id, "player": workshop_at[0].id})
		elif blessing_time == first:
			_use(s, blessing_at[0], blessing_at[1])
			events.append({"type": EVENT_BLESSING_FINISHED, "time": event_time, "job": Blessings.complete(blessing_at[1]),
					"village": blessing_at[1].id, "player": blessing_at[0].id})
		elif tree_time == first:
			_use(s, tree_player, null)
			events.append({"type": EVENT_TREE_FINISHED, "time": event_time, "job": ResearchTree.complete(s),
					"player": tree_player.id})
		elif adventure_time == first:
			_use(s, adventure_player, null)
			for result in Adventures.tick(db, s, event_time):
				events.append({"type": EVENT_ADVENTURE, "time": event_time, "result": result, "player": adventure_player.id})
		elif rival_time == first:
			for result in Rivals.tick(db, s, event_time):
				var rival_event := {"type": EVENT_RIVAL, "time": event_time, "site": result["site"],
						"level": int(result.get("level", (result["site"] as MapSite).level))}
				if result.has("news"):   # beyliğin gelişmesi (RivalGrowth): köy, vaha, bölge
					rival_event["news"] = result["news"]
					rival_event["text"] = result["text"]
				events.append(rival_event)
		elif rival_attack_time == first:
			for result in Rivals.attack_tick(db, s, event_time, now):
				var event := {"type": EVENT_RIVAL_ATTACK, "time": event_time, "result": result}
				if result.has("player"):
					event["player"] = result["player"]
				events.append(event)
		elif revive_time == first:
			_use(s, revive_player, null)
			Hero.complete_revive(db, s)
			events.append({"type": EVENT_HERO_REVIVED, "time": event_time, "player": revive_player.id})
		elif governor_time == first:
			_use(s, governor_at[0], governor_at[1])
			governor_cache.erase(governor_at[1])   # eşzamanlı olayda önbellek başka köy için silinmiş olabilir
			for result in Governor.act(db, s, event_time):
				events.append({"type": EVENT_GOVERNOR, "time": event_time, "result": result, "village": governor_at[1].id,
						"player": governor_at[0].id})
		elif order_time == first:
			_use(s, order_at[0], order_at[1])
			order_cache.erase(order_at[1])   # eşzamanlı olayda önbellek başka köy için silinmiş olabilir
			var ordered := AutoTrain.act(db, s, event_time)
			if not ordered.is_empty():
				events.append({"type": EVENT_AUTO_TRAIN, "time": event_time, "unit_id": ordered["unit_id"],
						"count": ordered["count"], "village": order_at[1].id, "player": order_at[0].id})
			else:
				# Sipariş verilemedi (beklenmedik): aynı ana takılmamak için emir bir sonraki olaya kadar bekler.
				s.village.auto_train_hold = event_time
		elif auto_raid_time == first:
			_use(s, auto_raid_at[0], auto_raid_at[1])
			# Eşzamanlı olayda (ör. başka köyde aynı anda teslim) önbellek o köy için silinmişti; bu köyün eski
			# zamanı kalıp yağma aynı ana sonsuza dek yeniden kuruluyordu (2026-12-22, sunucu donardı).
			raid_order_cache.erase(auto_raid_at[1])
			var raid := AutoRaid.act(db, s, event_time)
			if not raid.is_empty():
				events.append({"type": EVENT_AUTO_RAID, "time": event_time, "site": raid["site"], "move": raid["move"],
						"village": auto_raid_at[1].id, "player": auto_raid_at[0].id})
		elif bot_time == first:
			_use(s, bot_player, null)
			for result in Bots.tick(db, s, event_time):
				events.append({"type": EVENT_BOT, "time": event_time, "result": result, "player": bot_player.id})
			if bot_player.bot_check_at <= event_time:
				bot_player.bot_check_at = event_time + Bots.check_seconds(db, s)
		elif caravan_time == first:
			_use(s, caravan_player, null)
			for result in Caravans.tick(db, s, event_time):
				events.append({"type": EVENT_CARAVAN, "time": event_time, "result": result, "player": caravan_player.id})
		elif season_time == first:
			pass   # yalnızca önbellekler (yukarıda): sonraki adım yeni mevsimin hızıyla
		elif arrival_time == first:
			_use(s, arrival_player, null)
			for result in Expeditions.arrive(db, s, Expeditions.next_arrival(s)):
				events.append({"type": EVENT_EXPEDITION, "time": event_time, "result": result,
						"player": int(result.get("player", arrival_player.id))})
		else:
			_use(s, delivery_at[0], delivery_at[1])
			var unit_id: String = Training.next_batch(db, s).unit_id
			var finished := Training.deliver_next(db, s)
			events.append({"type": EVENT_UNIT_TRAINED, "time": event_time, "unit_id": unit_id, "village": delivery_at[1].id,
					"player": delivery_at[0].id})
			if finished != null:
				events.append({"type": EVENT_TRAINING_FINISHED, "time": event_time, "batch": finished,
						"village": delivery_at[1].id, "player": delivery_at[0].id})
		for p in s.players:
			s.player = p
			var promoted := Titles.update(db, s)
			if promoted >= 0:
				events.append({"type": EVENT_TITLE, "time": event_time, "rank": promoted, "player": p.id})
				governor_cache.clear()   # yeni unvan yeni binalar / köy hakkı açabilir
				order_cache.clear()
				raid_order_cache.clear()
				rates_cache.clear()
	if Victory.is_finished(s):
		s.last = now   # tur bu çağrıda bitti: bitiş anından sonrası işlenmez
	else:
		_accumulate(db, s, now, events)
		for p in s.players:
			s.player = p
			Raids.postpone_if_disabled(db, s, now)
	_restore_village_contexts(s, contexts)
	s.player = context_player if s.players.has(context_player) else s.players[0]
	return events


## Bağlamı oyuncuya ve köyüne (null: başkenti) çevirir.
static func _use(s: GameStateData, p: PlayerState, v: VillageState) -> void:
	s.player = p
	s.village = v if v != null else s.capital()


## Her oyuncunun bağlam köyü (sonunda geri konur).
static func _village_contexts(s: GameStateData) -> Dictionary:
	var contexts := {}
	for p in s.players:
		contexts[p] = p.village
	return contexts


static func _restore_village_contexts(s: GameStateData, contexts: Dictionary) -> void:
	var context_player := s.player
	for p in s.players:
		s.player = p
		var v: VillageState = contexts.get(p, null)
		p.village = v if v != null and p.villages.has(v) else s.capital()
	s.player = context_player


## Her köyün kaynaklarını `t` anına biriktirir; açlıktan köyü terk eden birlikleri olay olarak ekler.
static func _accumulate(db: GameDb, s: GameStateData, t: float, events: Array[Dictionary],
		rates_cache: Dictionary = {}) -> void:
	var context_player := s.player
	var contexts := _village_contexts(s)
	for p in s.players:
		s.player = p
		for v in p.villages:
			s.village = v
			if not rates_cache.has(v):
				rates_cache[v] = Economy.village_rates(db, s)
			var starved := {}
			for unit_id in Economy.accumulate(db, s, t - s.last, rates_cache[v], starved):
				events.append({"type": EVENT_DESERTION, "time": t, "unit_id": unit_id, "village": v.id, "player": p.id})
			if not starved.is_empty():
				events.append({"type": EVENT_HERD_STARVED, "time": t, "animals": starved, "village": v.id, "player": p.id})
		Hero.regenerate(db, s, t - s.last)
		Gold.accumulate(db, s, t - s.last)
	_restore_village_contexts(s, contexts)
	s.player = context_player
	Victory.accumulate(db, s, t - s.last)
	s.last = t
