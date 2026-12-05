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
	data.use_village(data.village_or_capital(data.active_village))   # komutların ve görünümlerin köyü
	var away := now - data.last
	var events := Simulation.advance(db, data, now)
	var built := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_CONSTRUCTION_FINISHED).size()
	var trained := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_UNIT_TRAINED).size()
	var reports := events.filter(func(e: Dictionary) -> bool:
		return (e["type"] == Simulation.EVENT_EXPEDITION and e["result"]["kind"] == "report") \
				or e["type"] == Simulation.EVENT_RAID).size()
	var deserted := events.filter(func(e: Dictionary) -> bool: return e["type"] == Simulation.EVENT_DESERTION).size()
	print("[GameState] Kayıt yüklendi: %s, %s çevrimdışı, %d inşaat tamamlandı, %d birlik eğitildi" % [
			data.village_name, UiText.duration(maxf(away, 0.0)), built, trained])
	EventBus.state_loaded.emit()
	if away >= AWAY_SUMMARY_MIN_SEC:
		var summary := "Hoş geldin! Sen yokken %s geçti." % UiText.duration(away)
		if built > 0:
			summary += " %d inşaat tamamlandı." % built
		if trained > 0:
			summary += " %d birlik eğitildi." % trained
		var governed := events.filter(func(e: Dictionary) -> bool:
			return e["type"] == Simulation.EVENT_GOVERNOR and e["result"]["kind"] == "started").size()
		if governed > 0:
			summary += " Vali %d inşaat başlattı." % governed
		if reports > 0:
			summary += " %d yeni rapor var." % reports
		if deserted > 0:
			summary += " Açlıktan %d birlik köyü terk etti." % deserted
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

## Alanı yükseltir; hemen başlayamıyorsa ve vali atandıysa sıraya ekler.
func request_upgrade_field(index: int) -> bool:
	return _run_construction_command(GameStateData.SLOT_FIELD,
			func(now: float) -> String: return Construction.start_field_upgrade(db, data, index, now),
			PlanItem.for_field(index))


## Binayı yükseltir; hemen başlayamıyorsa ve vali atandıysa sıraya ekler.
func request_upgrade_building(building_id: String) -> bool:
	return _run_construction_command(GameStateData.SLOT_VILLAGE,
			func(now: float) -> String: return Construction.start_building_upgrade(db, data, building_id, now),
			PlanItem.for_building(building_id))


## Kahramanın bir puanını dağıtır (HeroDef.POINT_*).
func request_hero_point(key: String) -> bool:
	if data == null:
		return false
	advance(GameClock.now())
	var result := Hero.assign_point(db, data, key)
	if result != Hero.RESULT_OK:
		return false
	EventBus.hero_changed.emit()
	EventBus.resources_changed.emit()
	return true


## Ölmüş kahramanı diriltmeye başlar (bedelli, süreli).
func request_revive_hero() -> bool:
	if data == null:
		return false
	var now := GameClock.now()
	advance(now)
	var result := Hero.start_revive(db, data, now)
	if result != Hero.RESULT_OK:
		EventBus.notification_posted.emit(UiText.hero_failure(result), "error")
		return false
	EventBus.hero_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%s diriltiliyor" % data.hero_name, "info")
	return true


## Kahraman baskınlarda köyü savunsun mu.
func request_set_hero_defends(enabled: bool) -> void:
	if data == null or data.hero_defends == enabled:
		return
	advance(GameClock.now())
	data.hero_defends = enabled
	EventBus.hero_changed.emit()
	EventBus.notification_posted.emit("%s baskınlarda %s" % [data.hero_name,
			"köyü savunacak" if enabled else "saklanacak"], "info")


## Kahramanın adını değiştirir (boşluklar kırpılır, köy adıyla aynı uzunluk sınırı).
func request_rename_hero(new_name: String) -> bool:
	if data == null:
		return false
	var clean := new_name.strip_edges().left(db.balance.village_name_max_length)
	if clean.is_empty() or clean == data.hero_name:
		return false
	data.hero_name = clean
	EventBus.hero_changed.emit()
	return true


## Vali ata (ücretsiz).
func request_appoint_governor() -> bool:
	if data == null:
		return false
	advance(GameClock.now())
	if not Governor.appoint(db, data):
		return false
	EventBus.governor_changed.emit()
	EventBus.notification_posted.emit("Vali atandı. Kuyruk doluyken veya kaynak yetmezken yükseltmeler sıraya eklenir.", "success")
	return true


## Valiyi görevden al; sırası silinir.
func request_dismiss_governor() -> bool:
	if data == null:
		return false
	advance(GameClock.now())
	if not Governor.dismiss(data):
		return false
	EventBus.governor_changed.emit()
	EventBus.notification_posted.emit("Vali görevden alındı, sırası temizlendi", "info")
	return true


## Yuvanın sırasındaki `index`. işi çıkarır.
func request_remove_plan_item(slot: String, index: int) -> bool:
	if data == null or not Governor.remove(data, slot, index):
		return false
	EventBus.governor_changed.emit()
	return true


func request_train(unit_id: String, count: int) -> bool:
	if data == null:
		return false
	var now := GameClock.now()
	advance(now)
	var result := Training.start(db, data, unit_id, count, now)
	if result != Training.RESULT_OK:
		EventBus.notification_posted.emit(UiText.training_failure(db, data, unit_id, result), "error")
		return false
	EventBus.training_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%d %s eğitim sırasına alındı" % [count, db.units[unit_id].name], "info")
	return true


## Birliğin donanımını bir seviye yükseltmek için araştırma başlatır (Silahhane).
func request_research(unit_id: String) -> bool:
	if data == null:
		return false
	var now := GameClock.now()
	advance(now)
	var result := Research.start(db, data, unit_id, now)
	if result != Research.RESULT_OK:
		EventBus.notification_posted.emit(UiText.research_failure(db, data, unit_id, result), "error")
		return false
	EventBus.research_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%s donanımı araştırılıyor (seviye %d)" % [
			db.units[unit_id].name, data.research.to_level], "info")
	return true


func request_cancel_research() -> bool:
	if data == null:
		return false
	advance(GameClock.now())
	if not Research.cancel(db, data):
		return false
	EventBus.research_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Araştırma iptal edildi, kaynaklar iade edildi", "info")
	return true


## Sefer gönderir. `type`: Expedition.TYPE_ATTACK veya TYPE_SCOUT. `with_hero`: kahraman da katılır.
func request_send(type: String, x: int, y: int, troops: Dictionary[String, int], with_hero: bool = false) -> bool:
	if data == null:
		return false
	var now := GameClock.now()
	advance(now)
	var result := Expeditions.send(db, data, type, x, y, troops, now, with_hero)
	if result != Expeditions.RESULT_OK:
		EventBus.notification_posted.emit(UiText.send_failure(result), "error")
		return false
	var move: Expedition = data.moves.back()
	EventBus.moves_changed.emit()
	EventBus.troops_changed.emit()
	if with_hero:
		EventBus.hero_changed.emit()
	EventBus.notification_posted.emit("Gözcüler yola çıktı" if move.type == Expedition.TYPE_SCOUT
			else "Birlikler yola çıktı", "info")
	return true


func request_annex(x: int, y: int) -> bool:
	if data == null:
		return false
	var now := GameClock.now()
	advance(now)
	var site := data.site_at(x, y)
	var result := World.annex(db, data, MapSite.key_of(x, y), now)
	if result != World.RESULT_OK:
		EventBus.notification_posted.emit(UiText.annex_failure(db, data, result), "error")
		return false
	EventBus.sites_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("%s ilhak edildi: +%%%d %s" % [UiText.site_name(db, site),
			roundi(db.world.oases.production_bonus * 100), db.resources[site.resource].name], "success")
	return true


func request_set_raids_enabled(enabled: bool) -> void:
	if data == null or data.raid_enabled == enabled:
		return
	advance(GameClock.now())
	Raids.set_enabled(db, data, enabled, GameClock.now())
	EventBus.raid_changed.emit()
	EventBus.notification_posted.emit("Eşkıya baskınları %s" % ("açıldı" if enabled else "kapatıldı"), "info")


## Etkin köyü değiştirir: komutlar ve görünümler bu köye geçer (tüm arayüz yeniden kurulur).
func request_switch_village(village_id: int) -> void:
	if data == null:
		return
	var v := data.village_by_id(village_id)
	if v == null or v == data.village:
		return
	advance(GameClock.now())
	data.active_village = v.id
	data.use_village(v)
	EventBus.active_village_changed.emit()
	EventBus.state_loaded.emit()


## Etkin köyden bir sonraki / önceki köye geçer (köy sırasıyla, döngüsel).
func request_cycle_village(step: int) -> void:
	if data == null or data.villages.size() < 2:
		return
	var index := data.villages.find(data.village)
	request_switch_village(data.villages[posmod(index + step, data.villages.size())].id)


func request_release_vassal(x: int, y: int) -> void:
	if data == null:
		return
	var site := data.site_at(x, y)
	if site == null or not site.is_rival() or not site.vassal:
		return
	advance(GameClock.now())
	Rivals.release(db, data, site, GameClock.now())
	EventBus.sites_changed.emit()
	EventBus.resources_changed.emit()
	EventBus.raid_changed.emit()
	EventBus.notification_posted.emit("%s serbest bırakıldı; yeniden rakibin" % site.name, "info")


func request_set_rival_attacks_enabled(enabled: bool) -> void:
	if data == null or data.rival_attacks_enabled == enabled:
		return
	advance(GameClock.now())
	Rivals.set_attacks_enabled(db, data, enabled, GameClock.now())
	EventBus.raid_changed.emit()
	EventBus.sites_changed.emit()
	EventBus.notification_posted.emit("Rakip saldırıları %s" % ("açıldı" if enabled else "kapatıldı (yoldaki ordular geri çekildi)"), "info")


## "Nasıl oynanır" görüldü (bir daha kendiliğinden açılmaz).
func request_mark_help_seen() -> void:
	if data != null:
		data.help_seen = true


## Rehber kartını gizler/gösterir (arayüz tercihi; kayda yazılır).
func request_set_guide_hidden(hidden: bool) -> void:
	if data == null or data.guide_hidden == hidden:
		return
	data.guide_hidden = hidden
	EventBus.guide_changed.emit()


func request_trade(give: String, get_res: String, amount: int) -> bool:
	if data == null:
		return false
	advance(GameClock.now())
	var outcome := Market.trade(db, data, give, get_res, amount)
	if outcome["result"] != Market.RESULT_OK:
		EventBus.notification_posted.emit(UiText.trade_failure(db, outcome["result"], give), "error")
		return false
	EventBus.resources_changed.emit()
	var lost: float = outcome["lost"]
	EventBus.notification_posted.emit("%s %s → %s %s%s" % [UiText.number(amount), db.resources[give].name,
			UiText.number(outcome["received"]), db.resources[get_res].name,
			" (bir kısmı depoya sığmadı)" if lost > 0.0 else ""], "success")
	return true


func request_claim_quest(quest_id: String) -> bool:
	if data == null:
		return false
	advance(GameClock.now())
	var outcome := Quests.claim(db, data, quest_id)
	if outcome["result"] != Quests.RESULT_OK:
		return false
	EventBus.quests_changed.emit()
	EventBus.resources_changed.emit()
	var lost: float = outcome["lost"]
	EventBus.notification_posted.emit("Ödül alındı: her kaynaktan +%d%s" % [Quests.find(db, quest_id).reward_each,
			" (bir kısmı depoya sığmadı)" if lost > 0.0 else ""], "success")
	return true


## Köyün adını değiştirir (boşluklar kırpılır, en fazla village_name_max_length karakter).
func request_rename(new_name: String) -> bool:
	if data == null:
		return false
	var clean := new_name.strip_edges().left(db.balance.village_name_max_length)
	if clean.is_empty() or clean == data.village_name:
		return false
	data.village_name = clean
	EventBus.village_renamed.emit()
	EventBus.resources_changed.emit()
	return true


## Yeni oyun: eski kayıt kenara alınır (silinmez), yeni köy kurulur.
func request_new_game() -> void:
	SaveSystem.delete_save()
	new_game(GameClock.now())
	SaveSystem.save_state(data)


func request_mark_reports_read() -> void:
	if data == null or Expeditions.unread_count(data) == 0:
		return
	Expeditions.mark_all_read(data)
	EventBus.reports_changed.emit()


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


## Test aracı (balance.test_tools): tüm hammaddeleri depo kapasitesine kadar doldurur.
func request_fill_resources() -> bool:
	if data == null or not db.balance.test_tools:
		return false
	advance(GameClock.now())
	var added := Economy.fill_to_capacity(db, data)
	EventBus.resources_changed.emit()
	EventBus.notification_posted.emit("Test: hammaddeler dolduruldu (+%s)" % UiText.number(added), "info")
	advance(GameClock.now())  # Vali sırası kaynak bekliyorsa hemen başlasın.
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

## Yükseltmeyi hemen başlatmayı dener. Başlayamazsa (kuyruk dolu, kaynak veya kapasite yok,
## gereksinim eksik) ve vali atandıysa işi valinin sırasına ekler.
func _run_construction_command(slot: String, command: Callable, plan_item: PlanItem) -> bool:
	if data == null:
		return false
	var now := GameClock.now()
	advance(now)
	var result: String = command.call(now)
	if result == Construction.RESULT_OK:
		EventBus.construction_changed.emit()
		EventBus.resources_changed.emit()
		return true
	if Governor.is_appointed(data) and result not in [Construction.FAIL_INVALID, Construction.FAIL_MAX_LEVEL]:
		var plan_result := Governor.add(db, data, plan_item)
		if plan_result == Governor.RESULT_OK:
			EventBus.governor_changed.emit()
			EventBus.notification_posted.emit("Sıraya eklendi: %s → %d" % [UiText.plan_item_name(db, plan_item),
					Governor.target_level(data, plan_item)], "info")
			advance(now)  # Kuyruk boş ve kaynak yetiyorsa vali hemen başlatır.
			return true
		EventBus.notification_posted.emit(UiText.plan_failure(db, data, plan_result), "error")
		return false
	EventBus.notification_posted.emit(UiText.construction_failure(result, slot), "error")
	return false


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
		Simulation.EVENT_UNIT_TRAINED:
			EventBus.troops_changed.emit()
		Simulation.EVENT_TRAINING_FINISHED:
			var batch: TrainingBatch = event["batch"]
			EventBus.training_changed.emit()
			EventBus.notification_posted.emit("%d %s eğitimi tamamlandı" % [
					batch.count, db.units[batch.unit_id].name], "success")
		Simulation.EVENT_EXPEDITION:
			_handle_expedition(event["result"])
		Simulation.EVENT_RAID:
			var report: Dictionary = event["report"]
			EventBus.troops_changed.emit()
			EventBus.resources_changed.emit()
			EventBus.reports_changed.emit()
			EventBus.raid_changed.emit()
			_notify_hero(report)
			if report["win"]:
				EventBus.notification_posted.emit("Eşkıya baskını püskürtüldü!%s" % UiText.healed_suffix(report), "success")
			else:
				EventBus.notification_posted.emit("Eşkıyalar köyü yağmaladı: −%s kaynak" % UiText.number(
						Combat.total(report["loot"])), "error")
		Simulation.EVENT_RESEARCH_FINISHED:
			var job: ResearchJob = event["job"]
			EventBus.research_changed.emit()
			EventBus.notification_posted.emit("%s donanımı seviye %d oldu" % [
					db.units[job.unit_id].name, job.to_level], "success")
		Simulation.EVENT_ADVENTURE:
			var result: Dictionary = event["result"]
			EventBus.adventures_changed.emit()
			if result["kind"] == "spawned":
				var a: Adventure = result["adventure"]
				EventBus.notification_posted.emit("Yeni macera: %s" % UiText.coord(a.x, a.y), "info")
		Simulation.EVENT_TITLE:
			var title: Dictionary = db.titles.titles[int(event["rank"])]
			EventBus.title_changed.emit()
			EventBus.troops_changed.emit()   # kilitli birim satırları yenilensin
			EventBus.notification_posted.emit("Yeni unvan: %s! Köy hakkın %d oldu" % [title["name"],
					int(title["village_slots"])], "success")
		Simulation.EVENT_ROUND_END:
			EventBus.round_ended.emit()
			var standings: Array[Dictionary] = event["standings"]
			if Victory.player_won(data):
				EventBus.notification_posted.emit("Tur bitti: kazandın! %s ZP" % UiText.number(
						floori(float(standings[0]["vp"]))), "success")
			else:
				EventBus.notification_posted.emit("Tur bitti: %s kazandı" % str(standings[0]["name"]), "warning")
			EventBus.view_requested.emit("standings")
		Simulation.EVENT_VASSAL:
			var vassal_result: Dictionary = event["result"]
			var vassal: MapSite = vassal_result["site"]
			EventBus.sites_changed.emit()
			if vassal_result["kind"] == "unrest":
				EventBus.notification_posted.emit("%s huzursuz: ordun zayıf kalırsa isyan edecek" % vassal.name, "warning")
			else:
				EventBus.resources_changed.emit()
				EventBus.reports_changed.emit()
				EventBus.raid_changed.emit()
				EventBus.notification_posted.emit("%s isyan etti! Haraç kesildi, yeniden rakibin" % vassal.name, "error")
		Simulation.EVENT_RIVAL_ATTACK:
			var result: Dictionary = event["result"]
			var attacker: MapSite = result["site"]
			var attacker_name: String = attacker.name if attacker != null else "Rakip beylik"
			EventBus.raid_changed.emit()
			EventBus.sites_changed.emit()
			if result["kind"] == "launched":
				EventBus.notification_posted.emit("%s ordusu köyüne yürüyor! (%s)" % [UiText.with_genitive(attacker_name),
						UiText.duration(result["army"].end_time - GameClock.now())], "error")
			else:
				var report: Dictionary = result["report"]
				EventBus.troops_changed.emit()
				EventBus.resources_changed.emit()
				EventBus.reports_changed.emit()
				_notify_hero(report)
				if report["win"]:
					EventBus.notification_posted.emit("%s saldırısı püskürtüldü!%s" % [attacker_name,
							UiText.healed_suffix(report)], "success")
				else:
					EventBus.notification_posted.emit("%s köyü yağmaladı: −%s kaynak" % [attacker_name,
							UiText.number(Combat.total(report["loot"]))], "error")
		Simulation.EVENT_RIVAL:
			var rival: MapSite = event["site"]
			EventBus.sites_changed.emit()
			EventBus.notification_posted.emit("%s güçlendi: seviye %d" % [rival.name, int(event["level"])], "warning")
		Simulation.EVENT_HERO_REVIVED:
			EventBus.hero_changed.emit()
			EventBus.resources_changed.emit()
			EventBus.notification_posted.emit("%s dirildi ve köye döndü" % data.hero_name, "success")
		Simulation.EVENT_GOVERNOR:
			var result: Dictionary = event["result"]
			EventBus.governor_changed.emit()
			if result["kind"] == "started":
				var job: ConstructionJob = result["job"]
				EventBus.construction_changed.emit()
				EventBus.notification_posted.emit("Vali başlattı: %s → %d" % [UiText.job_target_name(db, job), job.to_level],
						"info")
			else:
				EventBus.notification_posted.emit("Vali sıradan çıkardı: %s (yapılamıyor)" % UiText.plan_item_name(
						db, result["item"]), "warning")
		Simulation.EVENT_DESERTION:
			EventBus.troops_changed.emit()
			EventBus.notification_posted.emit("Açlık! Bir %s köyü terk etti." % db.units[event["unit_id"]].name, "error")


## Raporda kahraman varsa: seviye atladıysa veya öldüyse bildirim.
func _notify_hero(report: Dictionary) -> void:
	var hero: Dictionary = report.get("hero", {})
	if hero.is_empty():
		return
	EventBus.hero_changed.emit()
	if hero.get("died", false):
		EventBus.notification_posted.emit("%s öldü. Ordu sayfasından diriltebilirsin." % data.hero_name, "error")
	elif int(hero.get("levels", 0)) > 0:
		EventBus.notification_posted.emit("%s seviye %d oldu (+%d puan)" % [data.hero_name, int(hero["level"]),
				int(hero["levels"]) * db.hero.points_per_level], "success")


func _handle_expedition(result: Dictionary) -> void:
	var move: Expedition = result["move"]
	EventBus.moves_changed.emit()
	match result["kind"]:
		"returned":
			EventBus.troops_changed.emit()
			if move.hero:
				EventBus.hero_changed.emit()
			EventBus.resources_changed.emit()
			var total := Combat.total(move.loot)
			if total > 0:
				var lost: float = result["lost"]
				EventBus.notification_posted.emit("Birlikler %s ganimetle döndü%s" % [UiText.number(total),
						" (depo taştı)" if lost > 0.0 else ""], "success")
			else:
				EventBus.notification_posted.emit("Birlikler köye döndü", "info")
		"bounced":
			EventBus.notification_posted.emit("Hedefte savaşacak kimse yok, birlikler dönüyor", "info")
		"founded":
			var founded: VillageState = result["village"]
			EventBus.villages_changed.emit()
			EventBus.troops_changed.emit()
			EventBus.sites_changed.emit()
			EventBus.notification_posted.emit("Yeni köy kuruldu: %s %s" % [founded.name, UiText.coord(founded.x, founded.y)],
					"success")
		"conquered":
			var conquered: VillageState = result["village"]
			EventBus.villages_changed.emit()
			EventBus.sites_changed.emit()
			EventBus.raid_changed.emit()
			EventBus.notification_posted.emit("Fetih! %s artık senin köyün %s" % [conquered.name,
					UiText.coord(conquered.x, conquered.y)], "success")
		"reinforced":
			var target: VillageState = result["village"]
			EventBus.troops_changed.emit()
			if move.hero:
				EventBus.hero_changed.emit()
			EventBus.notification_posted.emit("Takviye %s köyüne ulaştı" % target.name, "success")
		"report":
			var report: Dictionary = result["report"]
			var name := UiText.report_site_name(db, report)
			EventBus.sites_changed.emit()
			EventBus.reports_changed.emit()
			EventBus.troops_changed.emit()
			_notify_hero(report)
			if report["kind"] == Expeditions.REPORT_ADVENTURE:
				EventBus.adventures_changed.emit()
				if report["win"]:
					EventBus.notification_posted.emit("Macera tamamlandı: +%s kaynak, +%s deneyim" % [
							UiText.number(Combat.total(report["loot"])), UiText.number(report["hero"]["xp"])], "success")
			elif report["kind"] == Expeditions.REPORT_SCOUT:
				EventBus.notification_posted.emit("Keşif raporu geldi: %s" % name, "info")
			elif report["win"] and report.has("conquest") and report["conquest"].get("result", "") != "conquered":
				EventBus.notification_posted.emit("Zafer! %s: sadakat %d → %d%s" % [name, int(report["conquest"]["before"]),
						int(report["conquest"]["after"]), UiText.healed_suffix(report)],
						"warning" if report["conquest"]["result"] == "no_slot" else "success")
			elif report["win"] and report.has("conquest"):
				pass  # fetih bildirimi "conquered" olayında
			elif report["win"] and report.get("vassal", "") == "vassal":
				EventBus.resources_changed.emit()
				EventBus.raid_changed.emit()
				EventBus.notification_posted.emit("Zafer! %s tabi oldu, haraç ödeyecek%s" % [name,
						UiText.healed_suffix(report)], "success")
			elif report["win"]:
				var no_slot := " (tabi etmek için hak yok: Konak'ı yükselt)" if report.get("vassal", "") == "no_slot" else ""
				EventBus.notification_posted.emit("Zafer! %s yağmalandı%s%s" % [name, UiText.healed_suffix(report), no_slot],
						"success")
			else:
				EventBus.notification_posted.emit("Yenilgi: %s savunmayı tuttu" % name, "error")
