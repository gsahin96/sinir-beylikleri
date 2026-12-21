class_name Commands
extends RefCounted
## Oyuncu komutları (saf; çok oyunculu tasarım §7): komut adı + argümanlar → sonuç. Yerel oyunda GameState,
## çevrimiçide sunucu aynı fonksiyonu çağırır. Durum çağrıdan önce `now` anına ilerletilmiş olmalıdır
## (Simulation.advance; olayları çağıran işler). Komut oyuncunun bağlamında çalışır, bağlam sonra geri konur.
## Köye ait komutlar isteğe bağlı "village" (köy kimliği; oyuncunun kendi köyü) alır, yoksa oyuncunun bağlam köyü.
## Argümanlar SPECS'e göre doğrulanır (ağdan gelen JSON'da sayılar ondalıklı gelebilir; tam sayıya çevrilir).
## Dönen: {"ok": bool, "code": String (FAIL_* veya ilgili çekirdek sınıfın kodu), ...komuta özel alanlar}
## Türkçe metin üretmez (UiText istemcide).

const RESULT_OK := ""
const FAIL_UNKNOWN_COMMAND := "unknown_command"
const FAIL_BAD_ARGS := "bad_args"
const FAIL_NOT_ALLOWED := "not_allowed"
const FAIL_UNKNOWN_PLAYER := "unknown_player"
const FAIL_NOT_OWN_VILLAGE := "not_own_village"
const FAIL_NO_CHANGE := "no_change"
const FAIL_ROUND_OVER := "round_over"

## Komut → argüman adı → tür. Yönetici komutları (dünya ayarları, test araçları) ADMIN'de; yalnızca izin
## verilince (yerel oyun veya sunucu sahibi) çalışır.
const SPECS := {
	"upgrade_field": {"index": TYPE_INT},
	"upgrade_building": {"building_id": TYPE_STRING},
	"cancel_construction": {"slot": TYPE_STRING},
	"train": {"unit_id": TYPE_STRING, "count": TYPE_INT},
	"research": {"unit_id": TYPE_STRING},
	"cancel_research": {},
	"research_tree": {"node_id": TYPE_STRING},
	"cancel_tree_research": {},
	"research_blessing": {"blessing": TYPE_STRING},
	"cancel_blessing": {},
	"train_ruler": {"ruler_id": TYPE_STRING},
	"cancel_ruler": {},
	"send": {"type": TYPE_STRING, "x": TYPE_INT, "y": TYPE_INT, "troops": TYPE_DICTIONARY, "with_hero": TYPE_BOOL},
	"annex": {"x": TYPE_INT, "y": TYPE_INT},
	"release_oasis": {"x": TYPE_INT, "y": TYPE_INT},
	"release_vassal": {"x": TYPE_INT, "y": TYPE_INT},
	"trade": {"give": TYPE_STRING, "get": TYPE_STRING, "amount": TYPE_INT},
	"send_caravan": {"target": TYPE_INT, "amounts": TYPE_DICTIONARY},
	"claim_quest": {"quest_id": TYPE_STRING},
	"rename_village": {"name": TYPE_STRING},
	"hero_point": {"key": TYPE_STRING},
	"revive_hero": {},
	"scroll_revive_hero": {},
	"scroll_reset_hero": {},
	"set_hero_defends": {"enabled": TYPE_BOOL},
	"rename_hero": {"name": TYPE_STRING},
	"queue_adventure": {"adventure_id": TYPE_INT},
	"unqueue_adventure": {"adventure_id": TYPE_INT},
	"equip_item": {"index": TYPE_INT},
	"unequip_item": {"slot": TYPE_STRING},
	"sell_item": {"index": TYPE_INT},
	"upgrade_item": {"index": TYPE_INT, "slot": TYPE_STRING, "scroll_tier": TYPE_INT},
	"bazaar_list": {"index": TYPE_INT, "price": TYPE_INT, "scroll_tier": TYPE_INT},
	"bazaar_cancel": {"listing_id": TYPE_INT},
	"retreat_battle": {"battle_id": TYPE_INT},
	"combine_items": {"item_id": TYPE_STRING},
	"bazaar_buy": {"listing_id": TYPE_INT},
	"sell_animals": {"animal": TYPE_STRING, "batches": TYPE_INT},
	# Hayvancılık 2. sürüm (Livestock, Workshop):
	"slaughter": {"count": TYPE_INT},
	"craft_item": {"slot": TYPE_STRING, "tier": TYPE_INT},
	"cook_food": {"food": TYPE_STRING},
	"cancel_workshop": {"kind": TYPE_STRING},
	"collect_workshop": {"kind": TYPE_STRING},
	"eat_food": {"food": TYPE_STRING},
	"scribe_revive": {},
	"scribe_reset": {},
	"appoint_governor": {},
	"dismiss_governor": {},
	"set_auto_develop": {"enabled": TYPE_BOOL},
	"set_auto_focus": {"mode": TYPE_STRING},
	"set_auto_supply": {"enabled": TYPE_BOOL},
	"set_supply_reserve": {"percent": TYPE_INT},
	"set_auto_train": {"unit_id": TYPE_STRING},
	"set_auto_train_threshold": {"percent": TYPE_INT},
	"remove_plan_item": {"slot": TYPE_STRING, "index": TYPE_INT},
	"set_raids_enabled": {"enabled": TYPE_BOOL},
	"switch_village": {"village_id": TYPE_INT},
	"mark_reports_read": {},
	"set_guide_hidden": {"hidden": TYPE_BOOL},
	"mark_help_seen": {},
	# Takım arkadaşlarına destek (yalnızca çok oyunculu; bkz. Support):
	"recall_support": {"host_village": TYPE_INT},
	"send_back_support": {"from_village": TYPE_INT},
	# Ortak saldırı (yalnızca çok oyunculu takımlar; bkz. JointAttacks; katılma "send" ile, tür "join"):
	"open_joint_attack": {"target_x": TYPE_INT, "target_y": TYPE_INT, "camp_x": TYPE_INT, "camp_y": TYPE_INT},
	"launch_joint_attack": {"joint_id": TYPE_INT},
	"cancel_joint_attack": {"joint_id": TYPE_INT},
	"recall_joint_group": {"joint_id": TYPE_INT},
	# Yönetici komutları:
	"set_speed": {"speed": TYPE_INT},
	"set_rival_attacks_enabled": {"enabled": TYPE_BOOL},
	"fill_resources": {},
}
const ADMIN: Array[String] = ["set_speed", "set_rival_attacks_enabled", "fill_resources"]
## Başka oyuncuları da ilgilendiren komutlar (sunucu herkese görüntü yollar).
const AFFECTS_OTHERS: Array[String] = ["send", "recall_support", "send_back_support", "open_joint_attack",
		"launch_joint_attack", "cancel_joint_attack", "recall_joint_group"]


## Komutu `player_id` oyuncusunun bağlamında çalıştırır. `allow_admin`: yönetici komutlarına izin.
static func execute(db: GameDb, s: GameStateData, player_id: int, command: String, raw_args: Dictionary, now: float,
		allow_admin: bool = false) -> Dictionary:
	if not SPECS.has(command):
		return _fail(FAIL_UNKNOWN_COMMAND)
	if command in ADMIN and not allow_admin:
		return _fail(FAIL_NOT_ALLOWED)
	var args := _validate(SPECS[command], raw_args)
	if args.is_empty() and not (SPECS[command] as Dictionary).is_empty():
		return _fail(FAIL_BAD_ARGS)
	if command == "send":
		# İsteğe bağlı: seferdeki hükümdarlar (eski istemciler ve araçlar göndermez).
		var raw_rulers: Variant = raw_args.get("rulers", [])
		if not raw_rulers is Array:
			return _fail(FAIL_BAD_ARGS)
		var rulers: Array[String] = []
		for ruler_id: Variant in raw_rulers:
			if not ruler_id is String:
				return _fail(FAIL_BAD_ARGS)
			rulers.append(ruler_id)
		args["rulers"] = rulers
		# İsteğe bağlı: mancınıkların hedef binası (bkz. Siege; eski istemciler göndermez = rastgele).
		var raw_target: Variant = raw_args.get("siege_target", "")
		if not raw_target is String:
			return _fail(FAIL_BAD_ARGS)
		args["siege_target"] = raw_target
	var player := s.player_by_id(player_id)
	if player == null:
		return _fail(FAIL_UNKNOWN_PLAYER)
	# Oyun durdurulmuşken her şey kilitli (Görkem'in kararı, 2026-12-13): yalnızca görünüş komutları ve yönetici.
	if Pause.is_paused(s) and not Pause.allows(command) and command not in ADMIN:
		return _fail(Pause.FAIL_PAUSED)
	if Victory.is_finished(s) and not Pause.allows(command):
		return _fail(FAIL_ROUND_OVER)   # oyun bitti (Görkem'in kararı, 2026-12-13): yalnızca bakılır
	var previous_player := s.use_player(player)
	var previous_village := s.village
	if raw_args.has("village"):
		var wanted: Variant = _as_int(raw_args["village"])
		var v: VillageState = s.village_by_id(int(wanted)) if wanted != null else null
		if v == null:
			s.use_player(previous_player)
			return _fail(FAIL_NOT_OWN_VILLAGE)
		s.use_village(v)
	var result := _run(db, s, command, args, now)
	if command != "switch_village" or not result["ok"]:
		s.use_village(previous_village)
	s.use_player(previous_player)
	return result


static func _run(db: GameDb, s: GameStateData, command: String, a: Dictionary, now: float) -> Dictionary:
	match command:
		"upgrade_field":
			return _construction(db, s, GameStateData.SLOT_FIELD, now,
					func() -> String: return Construction.start_field_upgrade(db, s, a["index"], now),
					PlanItem.for_field(a["index"]))
		"upgrade_building":
			return _construction(db, s, GameStateData.SLOT_VILLAGE, now,
					func() -> String: return Construction.start_building_upgrade(db, s, a["building_id"], now),
					PlanItem.for_building(a["building_id"]))
		"cancel_construction":
			return _bool(Construction.cancel(db, s, a["slot"]))
		"train":
			var trained := Training.start(db, s, a["unit_id"], a["count"], now)
			return {"ok": trained == RESULT_OK, "code": trained}
		"research":
			var research := _or_queue(db, s, Research.start(db, s, a["unit_id"], now), [Research.FAIL_BUSY,
					Research.FAIL_BUILDING_LEVEL, Research.FAIL_CAPACITY, Research.FAIL_RESOURCES],
					PlanItem.for_target(Governor.SLOT_RESEARCH, a["unit_id"]))
			if research["ok"] and not research["queued"]:
				research["to_level"] = s.research.to_level
			return research
		"cancel_research":
			return _bool(Research.cancel(db, s))
		"research_blessing":
			var blessing := _or_queue(db, s, Blessings.start(db, s, a["blessing"], now), [Blessings.FAIL_BUSY,
					Blessings.FAIL_BUILDING_LEVEL, Blessings.FAIL_CAPACITY, Blessings.FAIL_RESOURCES],
					PlanItem.for_target(Governor.SLOT_BLESSING, a["blessing"]))
			if blessing["ok"] and not blessing["queued"]:
				blessing["to_level"] = s.village.blessing_job.to_level
			return blessing
		"cancel_blessing":
			return _bool(Blessings.cancel(db, s))
		"queue_adventure":
			var queued := _code(Adventures.enqueue(db, s, a["adventure_id"]))
			if queued["ok"]:
				queued["position"] = Adventures.queue_position(s, a["adventure_id"])
			return queued
		"unqueue_adventure":
			return _bool(Adventures.dequeue(s, a["adventure_id"]))
		"equip_item":
			return _code(HeroItems.equip(db, s, a["index"]))
		"unequip_item":
			return _code(HeroItems.unequip(db, s, a["slot"]))
		"sell_item":
			var item_id: String = s.hero_items[a["index"]] if a["index"] >= 0 and a["index"] < s.hero_items.size() else ""
			var sold := _code(HeroItems.sell(db, s, a["index"]))
			if sold["ok"]:
				sold["item"] = item_id
			return sold
		"bazaar_list":
			var listed := Bazaar.list_good(db, s, a["index"], a["price"], now, a["scroll_tier"])
			listed["ok"] = listed["code"] == Bazaar.RESULT_OK
			return listed
		"combine_items":
			var combined := HeroItems.combine(db, s, a["item_id"])
			combined["ok"] = combined["code"] == HeroItems.RESULT_OK
			return combined
		"retreat_battle":
			# Raporlar oyuncuların raporlarına yazılır; sonuçta yalnızca kod döner (ağdan gider).
			return _code(str(Battles.retreat(db, s, a["battle_id"], now)["code"]))
		"bazaar_cancel":
			return _code(Bazaar.cancel(db, s, a["listing_id"]))
		"slaughter":
			var cut := Livestock.slaughter(db, s, a["count"])
			cut["ok"] = cut["code"] == Livestock.RESULT_OK
			return cut
		"craft_item":
			return _code(Workshop.start_craft(db, s, a["slot"], a["tier"], now))
		"cook_food":
			return _code(Workshop.start_cook(db, s, a["food"], now))
		"scribe_revive":
			return _code(Workshop.start_scribe(db, s, now))
		"scribe_reset":
			return _code(Workshop.start_scribe(db, s, now, Workshop.SCRIBE_RESET))
		"cancel_workshop":
			return _bool(Workshop.cancel(db, s, a["kind"]))
		"collect_workshop":
			return _code(Workshop.collect(db, s, a["kind"]))
		"eat_food":
			var eaten := Workshop.eat(db, s, a["food"])
			eaten["ok"] = eaten["code"] == Workshop.RESULT_OK
			return eaten
		"sell_animals":
			var sold_herd := _code(Livestock.sell(db, s, a["animal"], a["batches"]))
			if sold_herd["ok"]:
				sold_herd["gold"] = Livestock.sale_gold(db, a["animal"], a["batches"])
			return sold_herd
		"bazaar_buy":
			var bought := Bazaar.buy(db, s, a["listing_id"], now)
			bought["ok"] = bought["code"] == Bazaar.RESULT_OK
			return bought
		"upgrade_item":
			var upgraded := HeroItems.upgrade(db, s, a["index"], a["slot"], a["scroll_tier"])
			upgraded["ok"] = upgraded["code"] == HeroItems.RESULT_OK
			return upgraded
		"research_tree":
			var started := _or_queue(db, s, ResearchTree.start(db, s, a["node_id"], now), [ResearchTree.FAIL_BUSY,
					ResearchTree.FAIL_TIER, ResearchTree.FAIL_REQUIREMENTS, ResearchTree.FAIL_CAPACITY,
					ResearchTree.FAIL_RESOURCES], PlanItem.for_target(Governor.SLOT_TREE, a["node_id"]))
			if started["ok"] and not started["queued"]:
				started["to_level"] = s.tree_job.to_level
			return started
		"cancel_tree_research":
			return _bool(ResearchTree.cancel(db, s))
		"train_ruler":
			return _code(Rulers.start(db, s, a["ruler_id"], now))
		"cancel_ruler":
			return _bool(Rulers.cancel(db, s))
		"send_caravan":
			var amounts := {}
			for res_id: Variant in a["amounts"]:
				var n: Variant = _as_int(a["amounts"][res_id])
				if n == null:
					return _fail(FAIL_BAD_ARGS)
				amounts[str(res_id)] = n
			return _code(Caravans.send(db, s, a["target"], amounts, now))
		"send":
			var troops: Dictionary[String, int] = {}
			for unit_id: Variant in a["troops"]:
				var n: Variant = _as_int(a["troops"][unit_id])
				if n == null:
					return _fail(FAIL_BAD_ARGS)
				troops[str(unit_id)] = n
			var sent := _code(Expeditions.send(db, s, a["type"], a["x"], a["y"], troops, now, a["with_hero"],
					a["rulers"], a["siege_target"]))
			if sent["ok"]:
				sent["move_type"] = s.moves.back().type
			return sent
		"annex":
			return _code(World.annex(db, s, MapSite.key_of(a["x"], a["y"]), now))
		"release_oasis":
			return _code(World.release(db, s, MapSite.key_of(a["x"], a["y"]), now))
		"release_vassal":
			var site := s.site_at(a["x"], a["y"])
			# Yalnızca beyliğin bağlı olduğu oyuncu serbest bırakabilir.
			if site == null or not site.is_rival() or not site.vassal or s.village_by_id(World.owner_id(s, site)) == null:
				return _fail(FAIL_NOT_ALLOWED)
			Rivals.release(db, s, site, now)
			return {"ok": true, "code": RESULT_OK, "name": site.name}
		"trade":
			var trade := Market.trade(db, s, a["give"], a["get"], a["amount"])
			return {"ok": trade["result"] == Market.RESULT_OK, "code": trade["result"],
					"received": trade.get("received", 0), "lost": trade.get("lost", 0.0)}
		"claim_quest":
			var claim := Quests.claim(db, s, a["quest_id"])
			return {"ok": claim["result"] == Quests.RESULT_OK, "code": claim["result"], "lost": claim["lost"]}
		"rename_village":
			var clean := str(a["name"]).strip_edges().left(db.balance.village_name_max_length)
			if clean.is_empty() or clean == s.village_name:
				return _fail(FAIL_NO_CHANGE)
			s.village_name = clean
			return _ok()
		"hero_point":
			return _code(Hero.assign_point(db, s, a["key"]))
		"revive_hero":
			return _code(Hero.start_revive(db, s, now))
		"scroll_revive_hero":
			return _code(Hero.scroll_revive(db, s))
		"scroll_reset_hero":
			return _code(Hero.scroll_reset(db, s))
		"set_hero_defends":
			if s.hero_defends == a["enabled"]:
				return _fail(FAIL_NO_CHANGE)
			s.hero_defends = a["enabled"]
			return _ok()
		"rename_hero":
			var hero_name := str(a["name"]).strip_edges().left(db.balance.village_name_max_length)
			if hero_name.is_empty() or hero_name == s.hero_name:
				return _fail(FAIL_NO_CHANGE)
			s.hero_name = hero_name
			return _ok()
		"appoint_governor":
			return _bool(Governor.appoint(db, s))
		"dismiss_governor":
			return _bool(Governor.dismiss(s))
		"set_auto_train":
			if s.village.auto_train == a["unit_id"]:
				return _fail(FAIL_NO_CHANGE)
			return _code(AutoTrain.set_order(db, s, a["unit_id"]))
		"set_auto_train_threshold":
			return _code(AutoTrain.set_threshold(db, s, a["percent"] / 100.0))
		"set_supply_reserve":
			var ratio: float = a["percent"] / 100.0
			var chosen := -1.0
			for option in Caravans.reserve_options(db):
				if is_equal_approx(option, ratio):
					chosen = option
			if chosen < 0.0:
				return _fail(FAIL_BAD_ARGS)
			if is_equal_approx(Caravans.reserve_of(db, s.village), chosen):
				return _fail(FAIL_NO_CHANGE)
			s.village.supply_reserve = chosen
			return _ok()
		"set_auto_supply":
			if Caravans.building(db) == null or s.building_level(Caravans.building(db).id) <= 0:
				return _fail(FAIL_NOT_ALLOWED)
			if s.village.auto_supply == a["enabled"]:
				return _fail(FAIL_NO_CHANGE)
			s.village.auto_supply = a["enabled"]
			if a["enabled"]:
				s.player.caravan_check_at = now   # ilk denetim hemen
			return _ok()
		"set_auto_develop":
			if not Governor.is_appointed(s):
				return _fail(Governor.FAIL_NOT_APPOINTED)
			if a["enabled"] and not AutoBuild.allowed(s):
				return _fail(FAIL_NOT_ALLOWED)
			if s.village.auto_develop == a["enabled"]:
				return _fail(FAIL_NO_CHANGE)
			s.village.auto_develop = a["enabled"]
			return _ok()
		"set_auto_focus":
			if AutoBuild.focus_rules(db, a["mode"]).is_empty():
				return _fail(FAIL_BAD_ARGS)
			if AutoBuild.focus(db, s) == a["mode"]:
				return _fail(FAIL_NO_CHANGE)
			s.village.auto_focus = a["mode"]
			return _ok()
		"remove_plan_item":
			return _bool(Governor.remove(s, a["slot"], a["index"]))
		"set_raids_enabled":
			if s.raid_enabled == a["enabled"]:
				return _fail(FAIL_NO_CHANGE)
			if s.is_multiplayer() and not a["enabled"]:
				return _fail(FAIL_NOT_ALLOWED)   # çevrimiçinde baskınlar kapatılamaz (Görkem, 2026-12-15)
			Raids.set_enabled(db, s, a["enabled"], now)
			return _ok()
		"switch_village":
			var v := s.village_by_id(a["village_id"])
			if v == null:
				return _fail(FAIL_NOT_OWN_VILLAGE)
			if v == s.village and s.active_village == v.id:
				return _fail(FAIL_NO_CHANGE)
			s.active_village = v.id
			s.use_village(v)
			return _ok()
		"mark_reports_read":
			if Expeditions.unread_count(s) == 0:
				return _fail(FAIL_NO_CHANGE)
			Expeditions.mark_all_read(s)
			return _ok()
		"set_guide_hidden":
			if s.guide_hidden == a["hidden"]:
				return _fail(FAIL_NO_CHANGE)
			s.guide_hidden = a["hidden"]
			return _ok()
		"mark_help_seen":
			s.help_seen = true
			return _ok()
		"recall_support":
			return _code(Support.recall(db, s, a["host_village"], now))
		"send_back_support":
			return _code(Support.send_back(db, s, a["from_village"], now))
		"open_joint_attack":
			var opened := _code(JointAttacks.open(db, s, a["target_x"], a["target_y"], a["camp_x"], a["camp_y"], now))
			if opened["ok"]:
				opened["joint_id"] = JointAttacks.opened_by(s, s.player.id).id
			return opened
		"launch_joint_attack":
			return _code(JointAttacks.launch(db, s, a["joint_id"], now))
		"cancel_joint_attack":
			return _code(JointAttacks.cancel(db, s, a["joint_id"], now))
		"recall_joint_group":
			return _code(JointAttacks.recall(db, s, a["joint_id"], now))
		"set_speed":
			if a["speed"] not in db.balance.speed_options or a["speed"] == s.speed:
				return _fail(FAIL_NO_CHANGE)
			s.speed = a["speed"]
			return _ok()
		"set_rival_attacks_enabled":
			if s.rival_attacks_enabled == a["enabled"]:
				return _fail(FAIL_NO_CHANGE)
			Rivals.set_attacks_enabled(db, s, a["enabled"], now)
			return _ok()
		"fill_resources":
			if not db.balance.test_tools:
				return _fail(FAIL_NOT_ALLOWED)
			return {"ok": true, "code": RESULT_OK, "added": Economy.fill_to_capacity(db, s)}
	return _fail(FAIL_UNKNOWN_COMMAND)


## Yükseltmeyi hemen başlatmayı dener; başlayamazsa (kuyruk dolu, kaynak/kapasite/gereksinim) ve vali
## atandıysa işi valinin sırasına ekler. Dönen: başladıysa {"ok", "queued": false}; sıraya eklendiyse
## {"ok", "queued": true, "item": PlanItem, "target_level"}; olmadıysa {"ok": false, "code": inşaat kodu,
## "plan_code": vali kodu (denendiyse), "slot"}.
static func _construction(db: GameDb, s: GameStateData, slot: String, now: float, start: Callable,
		plan_item: PlanItem) -> Dictionary:
	var result: String = start.call()
	if result == Construction.RESULT_OK:
		return {"ok": true, "code": RESULT_OK, "queued": false}
	if Governor.is_appointed(s) and result not in [Construction.FAIL_INVALID, Construction.FAIL_MAX_LEVEL]:
		var plan_result := Governor.add(db, s, plan_item)
		if plan_result == Governor.RESULT_OK:
			return {"ok": true, "code": RESULT_OK, "queued": true, "item": plan_item,
					"target_level": Governor.target_level(s, plan_item)}
		return {"ok": false, "code": result, "plan_code": plan_result, "slot": slot}
	return {"ok": false, "code": result, "slot": slot}


## Araştırma, donanım ve güçlendirme: başladıysa {"ok", "queued": false}; başlayamadıysa (`queueable`
## kodlarından biri) ve vali atandıysa sıraya eklenir: {"ok", "queued": true, "item", "target_level"}; olmadıysa
## {"ok": false, "code", "plan_code" (denendiyse)}. (Görkem'in isteği, 2026-12-11.)
static func _or_queue(db: GameDb, s: GameStateData, code: String, queueable: Array, plan_item: PlanItem) -> Dictionary:
	if code == RESULT_OK:
		return {"ok": true, "code": RESULT_OK, "queued": false}
	if Governor.is_appointed(s) and code in queueable:
		var plan_result := Governor.add(db, s, plan_item)
		if plan_result == Governor.RESULT_OK:
			return {"ok": true, "code": RESULT_OK, "queued": true, "item": plan_item,
					"target_level": Governor.target_level(s, plan_item)}
		return {"ok": false, "code": code, "plan_code": plan_result}
	return {"ok": false, "code": code}


## Argümanları türlerine çevirir; eksik veya yanlış türde argüman varsa boş sözlük.
static func _validate(spec: Dictionary, raw: Dictionary) -> Dictionary:
	var args := {}
	for key: String in spec:
		if not raw.has(key):
			return {}
		var value: Variant = raw[key]
		match int(spec[key]):
			TYPE_INT:
				var n: Variant = _as_int(value)
				if n == null:
					return {}
				args[key] = n
			TYPE_STRING:
				if not value is String:
					return {}
				args[key] = value
			TYPE_BOOL:
				if not value is bool:
					return {}
				args[key] = value
			TYPE_DICTIONARY:
				if not value is Dictionary:
					return {}
				args[key] = value
	return args


## Ağdan gelen sayıların sınırı: maliyet × adet çarpımı 64 bitte taşıp eksiye düşmesin (eksi maliyet ödenince
## kaynak artıyordu; denetim 2026-12-18).
const MAX_ARG := 1_000_000_000


## Tam sayı (JSON'dan gelen tam değerli ondalık dahil); değilse ya da ±MAX_ARG'ı aşıyorsa null.
static func _as_int(value: Variant) -> Variant:
	if value is float and is_finite(value) and floorf(value) == value and absf(value) <= MAX_ARG:
		return int(value)
	if value is int and absi(value) <= MAX_ARG:
		return value
	return null


static func _ok() -> Dictionary:
	return {"ok": true, "code": RESULT_OK}


static func _fail(code: String) -> Dictionary:
	return {"ok": false, "code": code}


static func _code(code: String) -> Dictionary:
	return {"ok": code == RESULT_OK, "code": code}


static func _bool(done: bool) -> Dictionary:
	return _ok() if done else _fail(FAIL_NOT_ALLOWED)
